#!/usr/bin/env bash
#
# CampsCast — orquestrador de episódio.
# Tick determinístico (launchd) -> execução agêntica (claude -p headless).
#
# Uso:
#   scripts/run_episode.sh                       # pipeline completo, data = hoje
#   scripts/run_episode.sh --date 2026-08-24     # data específica
#   scripts/run_episode.sh --only research       # só uma etapa
#   scripts/run_episode.sh --skip publish,notify # pula etapas
#   scripts/run_episode.sh --dry-run             # mostra o que faria, não executa
#   scripts/run_episode.sh --overwrite           # regrava um episódio existente
#   scripts/run_episode.sh --force               # roda em dia sem episódio
#
# Etapas: research, tts, publish, relatorio (só no último episódio da semana),
# notify, site (no fim, só se o episódio foi publicado) e verifica (depois de
# tudo, só com VERIFICADOR=1).
#
# Janela de notícias: calculada por scripts/window.py a partir do último dia já
# coberto por algum episódio. Rodar no sábado ou no domingo é permitido e não
# duplica pauta — a execução seguinte simplesmente começa de onde esta parou.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# ---------- .env ----------
# Uma variável já presente no ambiente TEM PRECEDÊNCIA sobre o .env. Isso
# importa: `source .env` com `set -a` sobrescreveria um CLAUDE_BIN passado na
# linha de comando, e os testes (que injetam um CLI falso) acabariam chamando
# o Claude de verdade. Mesma semântica do os.environ.setdefault dos scripts .py.
if [[ -f .env ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ -z "${line// }" || "$line" == \#* || "$line" != *=* ]]; then
      continue
    fi
    key="${line%%=*}"
    val="${line#*=}"
    key="${key// }"
    if [[ -z "$key" ]]; then continue; fi
    val="${val%\"}"; val="${val#\"}"
    val="${val%\'}"; val="${val#\'}"
    if [[ -z "${!key:-}" ]]; then export "$key=$val"; fi
  done < .env
fi

# Qual Claude Code roda o agente. Na produção, o .env aponta para uma cópia só
# do CampsCast (~/CampsCast-cli/claude, link para a versão em uso, numa pasta
# só leitura), e não para o /usr/local/bin/claude: aquele é de quem rodar
# `npm i -g` nesta máquina, e o CampsVerso, que mora no mesmo Mac, atualiza os
# componentes dele (05/12). Trocar de versão é pasta nova e o link apontando
# para ela, depois da sombra (docs/setup-macos.md). Sem o .env, o do PATH.
CLAUDE_BIN="${CLAUDE_BIN:-claude}"
# E a cópia não se atualiza sozinha: a versão só muda por decisão.
export DISABLE_AUTOUPDATER="${DISABLE_AUTOUPDATER:-1}"
# Modelo do agente fixado aqui, e não deixado no padrão da assinatura: a ficha
# técnica diz em voz alta quem escreveu, e isso só é verdade por construção.
CLAUDE_MODEL="${CLAUDE_MODEL:-claude-opus-5-5}"
# Esforço fixado pelo mesmo motivo. As transcrições mostram que o Opus 5 rodou
# em "high" em todas as chamadas; o padrão do Opus 5.5 na API é "medium", um
# degrau abaixo. Trocar de modelo sem fixar isto trocaria duas coisas de uma
# vez, e qualquer diferença no episódio ficaria sem dono.
# Variável própria, e não CLAUDE_EFFORT: o app do Claude Code exporta
# CLAUDE_EFFORT=xhigh nas sessões dele (desde 18/10), e o orquestrador rodado à
# mão de dentro de uma sessão iria a xhigh sem aviso (o ensaio a seco de 14/12,
# feito em 13/12, saiu assim). O herdado é guardado para o log e tirado do
# ambiente, para nem chegar ao CLI. A produção não sente: o launchd só passa o PATH.
ESFORCO_HERDADO="${CLAUDE_EFFORT:-}"
unset CLAUDE_EFFORT
EDITOR_ESFORCO="${EDITOR_ESFORCO:-high}"
# Prazo do agente, em tempo de Mac acordado (scripts/prazo.py). Agente travado
# prende o job, e com o job preso o launchd não dispara as repescagens. As
# execuções longas medidas até 25/11 eram sono, não trava; a pesquisa mais longa
# acordada levou 21 minutos. 45 minutos acordados deixam a das 05:00 terminar
# antes da repescagem das 06:00.
PRAZO_AGENTE_S="${PRAZO_AGENTE_S:-2700}"
# Leitura de páginas fixada também: WebFetch no próprio agente (ADR 0013). De 05
# a 08/11/2026 um experimento da Anthropic, ligado por interruptor remoto e sem
# mudança de versão, trocou o WebFetch por um subagente "web-fetch": +57% de
# custo e as medições cegas por quatro dias. Com isto a produção sai do sorteio;
# scripts/confere_claude.py avisa se o experimento voltar mesmo assim.
export CLAUDE_CODE_WEB_FETCH_AGENT="${CLAUDE_CODE_WEB_FETCH_AGENT:-0}"
# E o modelo pequeno, que resume as páginas do WebFetch e faz as buscas: o da
# ficha (modelo_pequeno em config/agentes.json; a suíte confere). Em 21/11 o
# CLI 2.1.323 trocou o Haiku 4.5 pelo 5.5 sem ninguém pedir; sem isto, atualizar
# o CLI mudaria também o leitor das páginas. Um ensaio pode pedir outro.
# Desde 30/11 (Editor 1.3, CLI 2.1.326) é o Haiku 5.5, o padrão do CLI novo,
# por decisão do autor; fica fixado assim mesmo, para a próxima troca do CLI
# não mudar o leitor sem ninguém pedir. Na sombra de 24 a 27/11, com o CLI
# 2.1.323 e o Editor 1.2: 6 erros em 74 contra 4 em 76 do Haiku 4.5, e uns
# US$ 1,50 a menos por dia.
export ANTHROPIC_DEFAULT_HAIKU_MODEL="${ANTHROPIC_DEFAULT_HAIKU_MODEL:-claude-haiku-5-5}"
# A memória das sessões de desenvolvimento. Quem roda o CLI na pasta do
# repositório recebe o índice ~/.claude/projects/<pasta>/memory/MEMORY.md, o
# que se anota conversando com o autor, e as instruções de memória automática.
# Medido em 12/12 nos episódios de 07 a 11/12: entravam as duas, com linha
# sobre audiência, que mora em privado/. Nenhuma sessão da produção escreveu
# lá. No ensaio e na sombra a cópia roda noutra pasta, de memória vazia, e só
# as instruções entram. MEMORIA_DEV=0 corta as duas
# (CLAUDE_CODE_DISABLE_AUTO_MEMORY=1; no CLI 2.1.326, 1.563 tokens a menos numa
# chamada mínima, e o CLAUDE.md fica). Ligada (1) por padrão até o ensaio e a
# decisão do autor.
MEMORIA_DEV="${MEMORIA_DEV:-1}"
if [[ "$MEMORIA_DEV" == "0" ]]; then
  export CLAUDE_CODE_DISABLE_AUTO_MEMORY=1
fi
# Jornalista (docs/plano-leitura-por-subagente.md): com JORNALISTA=1 as páginas
# são lidas por um subagente nosso, com prompt e modelo próprios, e o WebFetch
# do agente principal fica barrado por um hook. Desligado por padrão: com 0 o
# prompt e os argumentos do CLI são os de sempre. Testado por ensaio
# (scripts/ensaio.sh) antes de qualquer decisão sobre a produção.
JORNALISTA="${JORNALISTA:-0}"
JORNALISTA_MODELO="${JORNALISTA_MODELO:-claude-sonnet-5-5}"
# Busca na web: com BUSCA=parallel, o servidor MCP do Parallel (mcp.parallel.ai)
# entra no lugar do WebSearch do CLI; a leitura de páginas segue no WebFetch, e
# o leitor do Parallel só entra na página que o WebFetch não abre (em 21/11 ele
# leu 15 das 16 que tinham recusado o agente de 16 a 19/11, as da OpenAI todas).
# Desligado por padrão: só em ensaio e sombra, até haver medida. A chave fica
# no .env (PARALLEL_API_KEY) e nunca vai a argumento, log ou arquivo: a
# configuração leva ${PARALLEL_API_KEY}, que o próprio CLI expande. O modo
# "advanced" é o que a Artificial Analysis mediu (US$ 5 por mil buscas).
BUSCA="${BUSCA:-claude}"
PARALLEL_MODO="${PARALLEL_MODO:-advanced}"
# Que versão de cada agente rodou (config/agentes.json): vai para o log e para
# o registro, para custo e qualidade serem lidos por versão.
AGENTES_VERSOES=""; CLI_VERSAO=""

# ---------- args ----------
EPISODE_DATE=""
DRY_RUN=0
OVERWRITE=0
FORCE_DAY=0
ONLY=""
SKIP=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --date)    EPISODE_DATE="$2"; shift 2 ;;
    --only)    ONLY="$2"; shift 2 ;;
    --skip)    SKIP="$2"; shift 2 ;;
    --dry-run)   DRY_RUN=1; shift ;;
    --overwrite) OVERWRITE=1; shift ;;
    --force)     FORCE_DAY=1; shift ;;
    -h|--help)   sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "Argumento desconhecido: $1" >&2; exit 2 ;;
  esac
done

EPISODE_DATE="${EPISODE_DATE:-$(date +%F)}"

# ---------- manter o Mac acordado ----------
# O episódio leva uns 8 minutos. `pmset -c sleep 0` impede o sono por
# inatividade, mas não o sono por tampa fechada — e o despertar agendado do
# pmset devolve a máquina para o sono pouco depois se nada a segurar. Sem isto,
# a execução pode ser cortada no meio, deixando episódio ou upload pela metade.
# O caffeinate morre junto com este script (-w $$), então nada fica preso.
if command -v caffeinate >/dev/null 2>&1; then
  caffeinate -i -m -s -w $$ &
fi

# ---------- logging ----------
mkdir -p logs
LOG="logs/${EPISODE_DATE}.log"
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" | tee -a "$LOG"; }
die() { ULTIMO_ERRO="$*"; log "ERRO: $*"; exit 1; }

# O episódio roda na assinatura Max. Com ANTHROPIC_API_KEY no ambiente, o CLI
# cobraria na API sem avisar ninguém. A chave do verificador mora no .env com
# outro nome (ANTHROPIC_API_KEY_VERIFICADOR); esta trava cobre o engano.
if [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
  log "AVISO: ANTHROPIC_API_KEY no ambiente; removida para o episódio rodar no Max (docs/custos.md)"
  unset ANTHROPIC_API_KEY
fi

# ---------- registro de execução e custo ----------
# Uma linha por execução em metricas/execucoes.jsonl (scripts/registro.py):
# horários de cada etapa, sono do Mac, tokens do Claude, créditos da ElevenLabs
# e o tamanho da memória que o agente lê. Só entra execução que chegou a
# trabalhar — dia sem episódio e repescagem sem nada a fazer não viram linha.
# Nunca derruba o pipeline: falha no registro vai para o log e segue.
T_INICIO="$(date +%s)"
REGISTRAR=0; CONCLUIDO=0; ULTIMO_ERRO=""; ETAPA_ATUAL="inicio"
AVISOS_ROTEIRO=""; ROTEIRO_CONFERIDO=0; GERAR_RELATORIO=0
T_PESQUISA=""; T_NARRACAO=""; T_PUBLICACAO=""; T_AVISO=""
BASE_REGISTRO="logs/${EPISODE_DATE}-${T_INICIO}"
finaliza() {
  local rc=$?
  local estado="falhou"
  if [[ $rc -eq 0 && $CONCLUIDO -eq 1 ]]; then estado="ok"; fi
  if [[ $REGISTRAR -eq 1 && $DRY_RUN -eq 0 ]]; then
    python3 scripts/registro.py fecha --data "$EPISODE_DATE" --estado "$estado" \
      --inicio "$T_INICIO" --pesquisa "$T_PESQUISA" --narracao "$T_NARRACAO" \
      --publicacao "$T_PUBLICACAO" --aviso "$T_AVISO" --modelo "${CLAUDE_MODEL:-}" \
      --agente "${BASE_REGISTRO}-agente.json" --tts "${BASE_REGISTRO}-tts.json" \
      --indicadores "${BASE_REGISTRO}-indicadores.json" --erro "$ULTIMO_ERRO" \
      --conferido "$ROTEIRO_CONFERIDO" --avisos "$AVISOS_ROTEIRO" --agentes "${AGENTES_VERSOES:-}" --cli "${CLI_VERSAO:-}" \
      --max-antes "${BASE_REGISTRO}-max-antes.json" --max-depois "${BASE_REGISTRO}-max-depois.json" \
      >>"$LOG" 2>&1 || true
    # Pesquisa que falhou no meio: roteiro, log e a memória que o agente mexeu
    # vão para logs/, e a memória volta à foto de antes dele, para a
    # repescagem recomeçar limpa (scripts/retomada.py). Sem foto, não faz nada.
    if [[ "$estado" == "falhou" && "$ETAPA_ATUAL" == "pesquisa" ]]; then
      while IFS= read -r l; do if [[ -n "$l" ]]; then log "$l"; fi; done \
        < <(python3 scripts/retomada.py desfaz --data "$EPISODE_DATE" 2>>"$LOG" || true)
    fi
    # Relatório do autor: junta o que pede decisão e o que deu errado na semana
    # (scripts/relatorio.py). Não bloqueia nada: falhar aqui não derruba um
    # episódio já publicado. O resumo, só com contagens, vai no estado.json, e
    # o vigia na nuvem avisa no celular.
    if [[ $GERAR_RELATORIO -eq 1 && "$estado" == "ok" ]]; then
      local semana
      semana="$(python3 -c "import datetime as d; a,s,_=d.date.fromisoformat('$EPISODE_DATE').isocalendar(); print(f'{a}-W{s:02d}')")"
      if python3 scripts/relatorio.py --data "$EPISODE_DATE" --saida "memoria/autor/${semana}.md" \
          --resumo "${BASE_REGISTRO}-relatorio.json" >/dev/null 2>>"$LOG"; then
        log "Relatório do autor: memoria/autor/${semana}.md"
      else
        log "AVISO: relatório do autor falhou; o episódio não é afetado."
      fi
      # Tráfego do repositório no GitHub (scripts/trafego_github.py): o GitHub
      # só guarda 14 dias, e a sexta do relatório cobre a semana com folga. Vai
      # para privado/, nunca para o relatório, que é público. TRAFEGO_GITHUB=0
      # desliga.
      if [[ "${TRAFEGO_GITHUB:-1}" == "1" ]]; then
        python3 scripts/trafego_github.py >>"$LOG" 2>&1 \
          || log "AVISO: tráfego do GitHub não lido; o episódio não é afetado."
      fi
      # Termômetro da semana (scripts/termometro.py): o que esquentou fora do
      # programa, das paradas de podcast ao Hacker News, em logs/. Sombra do
      # Divulgador 2.0 (docs/plano-divulgador-2.md): não entra em prompt
      # nenhum, e falha vira aviso. TERMOMETRO=0 desliga.
      if [[ "${TERMOMETRO:-1}" == "1" ]]; then
        python3 scripts/termometro.py --data "$EPISODE_DATE" >>"$LOG" 2>&1 \
          || log "AVISO: termômetro da semana falhou; o episódio não é afetado."
      fi
    fi
    # Acessos ao site (scripts/acessos_site.py): os registros do CloudFront
    # ficam 7 dias no bucket privado; lendo todo dia, nenhum se perde. Só
    # contagens, em privado/. ACESSOS_SITE=0 desliga.
    if [[ "${ACESSOS_SITE:-1}" == "1" ]]; then
      python3 scripts/acessos_site.py >>"$LOG" 2>&1 \
        || log "AVISO: acessos ao site não lidos; o episódio não é afetado."
    fi
    # Estado público no S3. É o único aviso que chega a quem está longe do Mac:
    # notificação do macOS morre na tela de casa. Sucesso também sobe — vigia
    # que só enxerga fracasso não distingue "falhou" de "nem chegou a rodar".
    # Array vazio + set -u quebra no bash 3.2 do macOS; daí a forma ${a[@]+...}.
    ARGS_ESTADO=()
    [[ -s "${BASE_REGISTRO}-relatorio.json" ]] && ARGS_ESTADO+=(--relatorio "${BASE_REGISTRO}-relatorio.json")
    python3 scripts/estado.py --data "$EPISODE_DATE" --estado "$estado" \
      --etapa "$ETAPA_ATUAL" --motivo "$ULTIMO_ERRO" ${ARGS_ESTADO[@]+"${ARGS_ESTADO[@]}"} \
      >>"$LOG" 2>&1 || true
    # Site: o estúdio e a capa com os números de hoje (scripts/estudio.py) e a
    # subida (scripts/publica_site.py). Só depois de um episódio publicado, e
    # depois do registro, que dá ao café a hora de saída e o custo. Não derruba
    # nada: o episódio já está no ar, e sem isto o site fica com a gravação
    # anterior e, depois das 08:00, avisa que a de hoje não chegou.
    if [[ "$estado" == "ok" ]] && stage_enabled publish && stage_enabled site; then
      if python3 scripts/estudio.py --date "$EPISODE_DATE" >>"$LOG" 2>&1 \
          && python3 scripts/publica_site.py >>"$LOG" 2>&1; then
        log "Site atualizado com a gravação de hoje."
      else
        log "AVISO: site não atualizado; o episódio não é afetado." \
            "À mão: python3 scripts/estudio.py && python3 scripts/publica_site.py"
      fi
    fi
    # Verificador diário (scripts/verificador.py): confere o roteiro publicado
    # contra as fontes, no Max, e grava as contagens em
    # metricas/verificador.jsonl. Por último, porque o episódio, o estado e o
    # site já saíram: falhar aqui não muda nada do dia. Desligado por padrão;
    # na produção, VERIFICADOR=1 no .env desde 14/12 (decisão do autor).
    if [[ "$estado" == "ok" && "${VERIFICADOR:-0}" == "1" ]] && stage_enabled verifica; then
      python3 scripts/verificador.py --data "$EPISODE_DATE" >>"$LOG" 2>&1 \
        || log "AVISO: verificador não terminou; o episódio não é afetado."
      # Na sexta o relatório já saiu, sem a conferência do dia, que roda por
      # último: refeito com ela (ou com a falha dela), a semana inclui a sexta.
      # O resumo do estado.json fica como saiu; só leva contagens do resto.
      if [[ $GERAR_RELATORIO -eq 1 && -n "${semana:-}" ]]; then
        if python3 scripts/relatorio.py --data "$EPISODE_DATE" --saida "memoria/autor/${semana}.md" \
            >/dev/null 2>>"$LOG"; then
          log "Relatório do autor refeito com a conferência do dia."
        else
          log "AVISO: relatório do autor não refeito; fica o de antes do Verificador."
        fi
      fi
    fi
  fi
  exit $rc
}
trap finaliza EXIT

stage_enabled() {
  local s="$1"
  if [[ -n "$ONLY" ]]; then [[ ",$ONLY," == *",$s,"* ]] && return 0 || return 1; fi
  [[ ",$SKIP," == *",$s,"* ]] && return 1 || return 0
}

run() {
  if [[ $DRY_RUN -eq 1 ]]; then log "DRY-RUN: $*"; return 0; fi
  "$@"
}

# Começo e fim de cada etapa em logs/AAAA-MM-DD-etapas.json, para a execução
# seguinte do dia saber de onde recomeçar (scripts/retomada.py). Nunca para o
# pipeline: sem a marca, o dia só perde a retomada automática.
marca() {
  [[ $DRY_RUN -eq 1 ]] && return 0
  python3 scripts/retomada.py "$1" --data "$EPISODE_DATE" --etapa "$2" >>"$LOG" 2>&1 || true
}

# Em 11/09 uma repescagem morreu com ENOTFOUND logo depois de o Mac acordar: o
# agendador dispara antes de o Wi-Fi voltar, e esperar o DNS uns segundos
# resolve. Em 28/10, com o Mac fora de casa e sem internet, esperar e seguir
# assim mesmo prendeu a execução por 4h27: o Mac dormiu no meio da espera (um
# minuto em tentativas virou quase três horas) e o agente ficou mais 1h35 tentando a
# API. Com o job preso, o launchd não dispara a repescagem das 06:00 e 07:00.
# Agora o prazo é de relógio, não de tentativas, e sem rede a execução sai com
# erro antes de chamar o agente e de mexer na memória.
REDE_HOST="${REDE_HOST:-api.anthropic.com}"
REDE_ESPERA_S="${REDE_ESPERA_S:-60}"
espera_rede() {
  local inicio fim i=0
  inicio="$(date +%s)"; fim=$(( inicio + REDE_ESPERA_S ))
  while :; do
    i=$((i + 1))
    if python3 -c "import socket, sys; socket.getaddrinfo(sys.argv[1], 443)" "$REDE_HOST" 2>/dev/null; then
      [[ $i -gt 1 ]] && log "Rede respondeu depois de $(( $(date +%s) - inicio ))s de espera."
      return 0
    fi
    [[ $(date +%s) -ge $fim ]] && break
    sleep 5
  done
  die "Sem rede: o DNS de $REDE_HOST não resolveu em $(( $(date +%s) - inicio ))s. Saindo para a repescagem tentar de novo."
}

# ---------- há episódio hoje? ----------
# Dias úteis, feriados e exceções vivem em config/schedule.json, não aqui:
# quem clonar o projeto pode estar em outro país, ou querer publicar no sábado.
# Pular um dia não perde notícia — a janela do episódio seguinte cobre o buraco.
if [[ $FORCE_DAY -eq 0 ]]; then
  if ! MOTIVO="$(python3 scripts/schedule.py --date "$EPISODE_DATE" 2>/dev/null)"; then
    mkdir -p logs
    printf '[%s] %s\n' "$(date +%H:%M:%S)" "${MOTIVO:-sem episódio hoje}" \
      | tee -a "logs/${EPISODE_DATE}.log"
    printf '[%s] Nada a fazer. Use --force para rodar assim mesmo.\n' \
      "$(date +%H:%M:%S)" | tee -a "logs/${EPISODE_DATE}.log"
    # Os registros de acesso do site somem em 7 dias e o tráfego do GitHub, em
    # 14, e os dois só eram lidos no fim de um episódio. Numa folga longa os
    # dias do meio se perdiam. Reler não faz mal: os dois juntam por dia.
    if [[ $DRY_RUN -eq 0 && "${ACESSOS_SITE:-1}" == "1" ]]; then
      python3 scripts/acessos_site.py >>"$LOG" 2>&1 \
        || log "AVISO: acessos ao site não lidos neste dia sem episódio."
    fi
    if [[ $DRY_RUN -eq 0 && "${TRAFEGO_GITHUB:-1}" == "1" ]]; then
      python3 scripts/trafego_github.py >>"$LOG" 2>&1 \
        || log "AVISO: tráfego do GitHub não lido neste dia sem episódio."
    fi
    exit 0
  fi
fi

# ---------- retomada ----------
# O dia que parou no meio recomeça de onde parou (scripts/retomada.py). Em
# 25/11 o filtro de segurança do modelo cortou o agente depois do roteiro, e
# as repescagens das 06:00 e 07:00 viram o roteiro pela metade, leram o
# window_end dele e não fizeram nada. Pesquisa interrompida recomeça do zero,
# com a memória de antes dela; pesquisa terminada recomeça na primeira etapa
# que não terminou, sem chamar o agente de novo. Vem antes da janela: o roteiro
# interrompido sai de episodes/ e a janela volta a ser a do dia. --only,
# --overwrite e --skip research são escolha de quem chamou, e ela não se mete.
if [[ -z "$ONLY" && $OVERWRITE -eq 0 && ",$SKIP," != *",research,"* ]]; then
  RETOMADA=""; RETOMADA_PULA=""; RETOMADA_MSG=""
  eval "$(python3 scripts/retomada.py decide --data "$EPISODE_DATE" 2>>"$LOG" || true)"
  case "$RETOMADA" in
    refaz)
      log "$RETOMADA_MSG"
      if [[ $DRY_RUN -eq 1 ]]; then
        log "DRY-RUN: python3 scripts/retomada.py desfaz --data $EPISODE_DATE"
      else
        while IFS= read -r l; do if [[ -n "$l" ]]; then log "$l"; fi; done \
          < <(python3 scripts/retomada.py desfaz --data "$EPISODE_DATE" 2>>"$LOG" || true)
      fi ;;
    narracao|publicacao|aviso)
      log "$RETOMADA_MSG"
      SKIP="${SKIP:+$SKIP,}$RETOMADA_PULA" ;;
  esac
fi

# ---------- janela de notícias ----------
# Regra: cobre do dia seguinte ao último dia já coberto até ontem. Hoje nunca
# entra. Ver scripts/window.py — inclusive para o comportamento de partida a frio.
WINDOW_EVAL="$(python3 scripts/window.py --date "$EPISODE_DATE")" \
  || die "Falha ao calcular a janela de notícias para $EPISODE_DATE."
eval "$WINDOW_EVAL"

# ---------- tamanho do roteiro ----------
# Derivado do ritmo da voz configurada: trocar de voz muda quantas palavras
# cabem nos 5 a 10 minutos do formato.
BUDGET_EVAL="$(python3 scripts/tts.py --budget 2>/dev/null)" || BUDGET_EVAL=""
if [[ -n "$BUDGET_EVAL" ]]; then eval "$BUDGET_EVAL"; fi

# ---------- ficha técnica e número do episódio ----------
# O agente cita quem escreveu e quem narrou. Os nomes são derivados dos ids em
# uso, nunca de um campo mantido à mão: o antigo _nome_falado continuou dizendo
# "Flash 2.5" por quatro episódios depois da troca para o Multilingual v2.
TTS_NOME="$(python3 scripts/nomes.py tts 2>/dev/null || echo "")"
AGENTE_NOME="$(python3 scripts/nomes.py agente "$CLAUDE_MODEL" 2>/dev/null || echo "")"
# O número é gravado no front-matter no dia em que o episódio nasce e nunca
# recalculado: contar arquivos renumeraria tudo ao apagar um episódio.
EPISODE_NUMBER="$(python3 scripts/nomes.py numero "$EPISODE_DATE" 2>/dev/null || echo "")"
TTS_VOZ="$(python3 -c "
import json;d=json.load(open('config/tts.json'))
print(d.get('_voz_falada','uma voz sintetizada'))" 2>/dev/null || echo "")"

SCRIPT_PATH="episodes/${EPISODE_DATE}.md"
AUDIO_PATH="audio/${EPISODE_DATE}.mp3"

DOW="$(date -j -f %Y-%m-%d "$EPISODE_DATE" +%u)"

log "════ CampsCast — episódio ${EPISODE_DATE} ════"
if [[ $DRY_RUN -eq 1 ]]; then log "MODO DRY-RUN — nada será executado de verdade."; fi
if [[ "$DOW" -ge 6 ]]; then
  log "Fim de semana: execução manual. A janela abaixo já evita duplicar pauta."
fi

log "Último episódio: ${LAST_EPISODE:-nenhum} — ${WINDOW_ORIGIN}"

# A janela só governa a etapa de pesquisa. Renarrar ou republicar um episódio
# que já existe não depende dela — e bloquear isso impediria retomar um
# pipeline que falhou no meio.
if [[ "$WINDOW_STATUS" != "ok" ]]; then
  if stage_enabled research; then
    log "$NEWS_WINDOW"
    log "Nada a fazer. Para forçar assim mesmo, apague ou ajuste o episódio anterior."
    exit 0
  fi
  log "Janela vazia, mas a etapa de pesquisa está fora desta execução — seguindo."
fi

if [[ "$WINDOW_STATUS" == "ok" ]]; then
  log "Janela: ${WINDOW_START} → ${WINDOW_END} (${WINDOW_DAYS} dia(s))"
fi
if [[ -n "${WORD_TARGET:-}" ]]; then
  log "Roteiro: ${WORD_MIN}–${WORD_MAX} palavras, alvo ${WORD_TARGET} (voz a ${WORDS_PER_MINUTE} ppm)"
fi
if [[ "$WINDOW_CLAMPED" == "1" ]]; then
  log "AVISO: janela truncada em 7 dias após uma parada longa."
fi

# Não sobrepor um episódio que já existe.
if [[ -f "$SCRIPT_PATH" && $OVERWRITE -eq 0 ]] && stage_enabled research; then
  die "$SCRIPT_PATH já existe. Use --overwrite para regravar, ou --skip research para reaproveitá-lo."
fi

# ---------- rede ----------
# Pesquisa, narração e publicação dependem de rede. A falta dela entra no
# registro e no estado, com a etapa "rede", para o relatório e o vigia.
if [[ $DRY_RUN -eq 0 ]] && { stage_enabled research || stage_enabled tts || stage_enabled publish; }; then
  REGISTRAR=1; ETAPA_ATUAL="rede"
  espera_rede
fi

# ---------- 1. pesquisa + roteiro (agente) ----------
if stage_enabled research; then
  log "── [1/4] Pesquisa e roteiro (claude -p headless)"
  REGISTRAR=1; T_PESQUISA="$(date +%s)"; ETAPA_ATUAL="pesquisa"
  if [[ $DRY_RUN -eq 0 ]]; then
    python3 scripts/registro.py indicadores --data "$EPISODE_DATE" \
      > "${BASE_REGISTRO}-indicadores.json" 2>/dev/null || true
  fi

  if ! command -v "$CLAUDE_BIN" >/dev/null 2>&1; then
    MSG="'$CLAUDE_BIN' não encontrado no PATH. Instale o Claude Code CLI (npm i -g @anthropic-ai/claude-code) ou defina CLAUDE_BIN no .env."
    # Em dry-run isso é só um aviso: a etapa não vai rodar mesmo.
    if [[ $DRY_RUN -eq 1 ]]; then log "AVISO: $MSG"; else die "$MSG"; fi
  fi

  [[ -f prompts/master.md ]] || die "prompts/master.md não encontrado."

  # Fio sem marco há 30 dias sai da leitura diária para memoria/fios-expirados/
  # antes de o agente ler a memória (ADR 0008, adendo de 25/10). Nada se apaga.
  # Falhar aqui não derruba o episódio: o fio só fica mais um dia na lista.
  if [[ $DRY_RUN -eq 0 ]]; then
    EXPIRADOS="$(python3 scripts/expira_fios.py --data "$EPISODE_DATE" 2>>"$LOG" || true)"
  else
    EXPIRADOS="$(python3 scripts/expira_fios.py --data "$EPISODE_DATE" --dry-run 2>>"$LOG" || true)"
  fi
  if [[ -n "$EXPIRADOS" ]]; then log "Fios expirados (30 dias sem marco): $EXPIRADOS"; fi

  export EPISODE_DATE NEWS_WINDOW WINDOW_START WINDOW_END WINDOW_DAYS
  export WORD_MIN WORD_TARGET WORD_MAX WORDS_PER_MINUTE
  # Mudanças no próprio podcast que a abertura anuncia (config/novidades.json).
  # Cada uma tem data de fim, então o anúncio some sozinho.
  NOVIDADES="$(python3 scripts/novidades.py "$EPISODE_DATE" 2>>"$LOG" || true)"
  if [[ -n "$NOVIDADES" ]]; then
    log "Novidade na abertura: $(printf '%s' "$NOVIDADES" | head -1 | cut -c3-100)…"
  fi
  # Chamada para seguir o podcast: dias em config/show.json, texto do agente.
  CHAMADA_SEGUIR="$(python3 scripts/chamada.py "$EPISODE_DATE" 2>>"$LOG" || echo "não")"
  if [[ "$CHAMADA_SEGUIR" == "sim" ]]; then
    log "Dia de chamada para seguir o podcast, depois da primeira pauta."
  fi
  export TTS_NOME TTS_VOZ AGENTE_NOME EPISODE_NUMBER NOVIDADES CHAMADA_SEGUIR
  [[ -n "$EPISODE_NUMBER" ]] || die "não foi possível calcular o número do episódio."
  log "Episódio nº $EPISODE_NUMBER · escrito por ${AGENTE_NOME:-?} · narrado por ${TTS_NOME:-?}"

  # Os valores vão escritos no prompt, não só no ambiente. O agente nunca
  # conseguiu lê-los de lá: sem Bash liberado, todo env/printenv/echo das
  # transcrições de produção voltou "requires approval". O episódio saía certo
  # porque o agente reconstruía tudo e porque, em produção, a data do episódio
  # é sempre hoje. Num reprocessamento a coincidência acaba — foi assim que um
  # teste de 26/09 gravou o episódio de 25 com a data e a janela erradas.
  PARAMETROS="## Parâmetros desta execução

Calculados pelo orquestrador. São a fonte da verdade: use exatamente estes
valores, sem recalcular e sem consultar o relógio do sistema.

- EPISODE_DATE: $EPISODE_DATE
- EPISODE_NUMBER: $EPISODE_NUMBER
- WINDOW_START: $WINDOW_START
- WINDOW_END: $WINDOW_END
- WINDOW_DAYS: $WINDOW_DAYS
- NEWS_WINDOW: $NEWS_WINDOW
- WORD_MIN: ${WORD_MIN:-}
- WORD_TARGET: ${WORD_TARGET:-}
- WORD_MAX: ${WORD_MAX:-}
- WORDS_PER_MINUTE: ${WORDS_PER_MINUTE:-}
- AGENTE_NOME: ${AGENTE_NOME:-}
- TTS_NOME: ${TTS_NOME:-}
- TTS_VOZ: ${TTS_VOZ:-}
- CHAMADA_SEGUIR: ${CHAMADA_SEGUIR:-não}
- NOVIDADES: ${NOVIDADES:-(nenhuma)}"

  # Memória longa: uma linha por pauta já coberta, derivada do covered-index.json.
  # O índice inteiro não cabe mais numa leitura do agente, e o meio do período
  # ficava de fora. Escrita no prompt, a lista chega inteira todo dia.
  if PAUTAS="$(python3 scripts/pautas.py 2>>"$LOG")"; then
    log "Pautas já cobertas no prompt: $(printf '%s\n' "$PAUTAS" | grep -c '^- ') linhas, $(printf '%s' "$PAUTAS" | wc -c | tr -d ' ') bytes"
  else
    PAUTAS="(indisponível: não foi possível ler o covered-index.json. Consulte o arquivo por busca, título a título, antes de escolher as pautas.)"
    log "AVISO: lista de pautas indisponível; o agente vai consultar o índice direto."
  fi
  LEITURA=""
  if [[ "$JORNALISTA" == "1" ]]; then
    LEITURA="

$(cat prompts/leitura-pelo-jornalista.md)"
  fi
  if [[ "$BUSCA" == "parallel" ]]; then
    LEITURA="$LEITURA

$(cat prompts/busca-pelo-parallel.md)"
  fi
  PROMPT_AGENTE="$(cat prompts/master.md)$LEITURA

$PARAMETROS

## Pautas já cobertas

Tudo que já foi ao ar, desde o primeiro episódio: data em que foi ao ar,
título e domínio da fonte. Derivado do covered-index.json nesta execução.

$PAUTAS"

  log "Esforço do Editor: $EDITOR_ESFORCO"
  if [[ -n "$ESFORCO_HERDADO" && "$ESFORCO_HERDADO" != "$EDITOR_ESFORCO" ]]; then
    log "  (CLAUDE_EFFORT=$ESFORCO_HERDADO veio do ambiente, de uma sessão do Claude Code, e foi ignorado; o do Editor é EDITOR_ESFORCO)"
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    log "Parâmetros no prompt: $(printf '%s' "$PARAMETROS" | grep -c '^- ') valores"
    log "DRY-RUN: $CLAUDE_BIN -p \"\$(cat prompts/master.md) + parâmetros\" --model $CLAUDE_MODEL --effort $EDITOR_ESFORCO --output-format json --permission-mode acceptEdits"
    [[ "$JORNALISTA" == "1" ]] && log "DRY-RUN: Jornalista ligado ($JORNALISTA_MODELO): --agents, hook do WebFetch e prompts/leitura-pelo-jornalista.md"
  else
    # Experimentos do Claude Code: o estado no cache do CLI vai para o log, e
    # experimento vigiado ligado vira aviso no registro (ADR 0013).
    # A versão do CLI vai ao log e ao registro; a que mudou desde a execução
    # anterior vira aviso, porque CLI novo pede ensaio como modelo novo.
    CC_ERR="$(mktemp)"
    CLI_VERSAO="$("$CLAUDE_BIN" --version 2>/dev/null | head -1 | awk '{print $1}' || true)"
    [[ "$CLI_VERSAO" =~ ^[0-9]+\.[0-9]+ ]] || CLI_VERSAO=""
    # E qual binário: a cópia do CampsCast e o /usr/local/bin/claude podem ter
    # a mesma versão, e só o caminho diz qual rodou. A pasta do usuário vira ~.
    CLI_ONDE="$CLAUDE_BIN"
    [[ -n "${HOME:-}" && "$CLI_ONDE" == "$HOME"/* ]] && CLI_ONDE="~${CLI_ONDE#"$HOME"}"
    log "Claude CLI: ${CLI_VERSAO:-versão não lida} em $CLI_ONDE"
    # O mesmo para o Python, que vem do PATH do agendamento (python_bin.sh).
    PY_ONDE="$(command -v python3 || true)"
    [[ -n "${HOME:-}" && "$PY_ONDE" == "$HOME"/* ]] && PY_ONDE="~${PY_ONDE#"$HOME"}"
    log "Python: $(python3 -c 'import platform; print(platform.python_version())' 2>/dev/null || echo "versão não lida") em $PY_ONDE"
    if [[ "$MEMORIA_DEV" == "0" ]]; then
      log "Memória das sessões de desenvolvimento: cortada (MEMORIA_DEV=0)"
    else
      log "Memória das sessões de desenvolvimento: no contexto"
    fi
    AVISOS_CLAUDE="$(python3 scripts/confere_claude.py antes --cli "$CLI_VERSAO" 2>"$CC_ERR" || true)"
    while IFS= read -r l; do log "$l"; done < "$CC_ERR"; rm -f "$CC_ERR"

    # Limite do Max: uma leitura antes e outra depois do agente; a diferença é o
    # que o episódio gastou da janela de 5 horas e da semana (docs/custos.md).
    # Chamada mínima ao Haiku, fora da pasta do projeto, com prazo; falhar só
    # deixa a leitura sem número. LIMITES_MAX=0 desliga.
    if [[ "${LIMITES_MAX:-1}" == "1" ]]; then
      python3 scripts/limites_max.py > "${BASE_REGISTRO}-max-antes.json" 2>>"$LOG" || true
    fi

    # A etapa demora vários minutos e a saída do CLI só chega no fim, porque
    # precisa ser capturada inteira para ser validada. Sem isso o terminal fica
    # mudo e parece travado. O watcher lê a transcrição que o próprio CLI grava
    # e espelha a atividade no terminal e no log, em segundo plano.
    # stdout fica solto de propósito: é ele que aparece no terminal ao vivo.
    python3 scripts/watch_agent.py --newer-than "$(date +%s)" \
      --log "$LOG" --prefix "           " --quiet 2>/dev/null &
    WATCHER_PID=$!

    AGENTES_VERSOES="$(python3 scripts/agentes.py ativos --jornalista "$JORNALISTA" 2>>"$LOG" || true)"
    log "Agentes: $(printf '%s' "$AGENTES_VERSOES" | python3 -c 'import json,sys
try: print(" · ".join(f"{k} {v}" for k, v in json.load(sys.stdin).items()))
except ValueError: print("ficha ilegível")' 2>/dev/null)"
    FERRAMENTAS="Read,Write,Edit,Glob,Grep,WebSearch,WebFetch"
    EXTRA_CLAUDE=()
    if [[ "$JORNALISTA" == "1" ]]; then
      FERRAMENTAS="$FERRAMENTAS,Agent"
      EXTRA_CLAUDE=(--agents "$(python3 scripts/jornalista.py agentes --modelo "$JORNALISTA_MODELO")"
                    --settings "$(python3 scripts/jornalista.py hook)")
      log "Jornalista ligado: lê as páginas no $JORNALISTA_MODELO; o WebFetch do agente principal fica barrado"
    fi
    if [[ "$BUSCA" == "parallel" ]]; then
      [[ -n "${PARALLEL_API_KEY:-}" ]] || die "BUSCA=parallel sem PARALLEL_API_KEY no .env."
      MCP_PARALLEL="$(mktemp)"
      python3 - "$MCP_PARALLEL" "$PARALLEL_MODO" <<'PY'
import json, sys
modo = json.dumps({"web_search": {"override": {"mode": sys.argv[2]}}})
json.dump({"mcpServers": {"parallel": {
    "type": "http", "url": "https://mcp.parallel.ai/mcp?tools=web_search,web_fetch",
    "headers": {"Authorization": "Bearer ${PARALLEL_API_KEY}", "x-parallel-mcp-config": modo}}}},
    open(sys.argv[1], "w"))
PY
      FERRAMENTAS="${FERRAMENTAS/WebSearch/mcp__parallel__web_search},mcp__parallel__web_fetch"
      EXTRA_CLAUDE+=(--mcp-config "$MCP_PARALLEL" --disallowedTools WebSearch)
      log "Busca pelo Parallel ($PARALLEL_MODO): mcp__parallel__web_search no lugar do WebSearch, e mcp__parallel__web_fetch para página fechada"
    fi

    # Foto da memória e marca de começo da pesquisa (scripts/retomada.py): se
    # o agente parar no meio, a execução seguinte recomeça daqui, com a
    # memória de antes dele.
    python3 scripts/retomada.py comeca --data "$EPISODE_DATE" --etapa pesquisa >>"$LOG" 2>&1 \
      || log "AVISO: sem foto da memória; se o agente falhar, a repescagem não recomeça sozinha."

    # --strict-mcp-config e --disable-slash-commands: o agente do podcast não
    # herda servidores MCP nem skills da configuração de usuário do Claude Code.
    # Em 04/10 o Agent Toolkit for AWS instalou os dele para o Mac inteiro.
    set +e
    AGENT_RAW="$(
      python3 scripts/prazo.py "$PRAZO_AGENTE_S" "$CLAUDE_BIN" -p "$PROMPT_AGENTE" \
        --model "$CLAUDE_MODEL" \
        --effort "$EDITOR_ESFORCO" \
        --output-format json \
        --permission-mode acceptEdits \
        --allowedTools "$FERRAMENTAS" \
        --strict-mcp-config --disable-slash-commands \
        ${EXTRA_CLAUDE[@]+"${EXTRA_CLAUDE[@]}"} \
        2>>"$LOG"
    )"
    AGENT_RC=$?
    set -e

    if [[ -n "$WATCHER_PID" ]]; then
      kill "$WATCHER_PID" 2>/dev/null || true
      wait "$WATCHER_PID" 2>/dev/null || true
    fi
    if [[ "${LIMITES_MAX:-1}" == "1" ]]; then
      python3 scripts/limites_max.py > "${BASE_REGISTRO}-max-depois.json" 2>>"$LOG" || true
      log "$(python3 scripts/limites_max.py --resumo "${BASE_REGISTRO}-max-antes.json" \
        "${BASE_REGISTRO}-max-depois.json" 2>/dev/null || echo 'Max: sem leitura')"
    fi
    # A saída vem em JSON, com tokens e custo; o texto final do agente fica no
    # campo result. Stub de teste ou CLI antigo devolve texto puro, que vale como
    # está. JSON com is_error vira falha mesmo com código 0: login expirado sai
    # com rc=0 e só a mensagem denuncia.
    printf '%s\n' "$AGENT_RAW" > "${BASE_REGISTRO}-agente.json"
    set +e
    AGENT_OUT="$(python3 scripts/registro.py resultado "${BASE_REGISTRO}-agente.json" 2>/dev/null)"
    RC_JSON=$?
    set -e
    case $RC_JSON in
      0) ;;
      4) if [[ $AGENT_RC -eq 0 ]]; then AGENT_RC=1; fi ;;
      *) AGENT_OUT="$AGENT_RAW" ;;
    esac
    log "Agente retornou: ${AGENT_OUT:-<vazio>} (rc=$AGENT_RC)"
    if [[ $AGENT_RC -eq 124 ]]; then
      die "Agente passou do prazo de $(( PRAZO_AGENTE_S / 60 )) min de Mac acordado e foi encerrado; a repescagem refaz a pesquisa."
    fi

    # Falta de login é o tropeço mais comum na primeira execução: instalar o
    # CLI não autentica, e o armazenamento de credenciais dele é separado do
    # app desktop. Vale diagnosticar em vez de repassar o erro cru.
    if [[ "$AGENT_OUT" == *"Not logged in"* || "$AGENT_OUT" == *"/login"* \
          || "$AGENT_OUT" == *"Invalid API key"* || "$AGENT_OUT" == *"authentication"* \
          || "$AGENT_OUT" == *"Failed to authenticate"* || "$AGENT_OUT" == *"OAuth"* ]]; then
      log "──────────────────────────────────────────────────────────────"
      log "O Claude Code CLI está instalado mas não autenticado."
      log "Rode uma vez, no Terminal (é interativo):"
      log "    claude"
      log "e dentro dele: /login  — depois /exit."
      log "Instalar o CLI não autentica, e o login do app desktop não vale"
      log "para o CLI: são armazenamentos de credenciais diferentes."
      log "──────────────────────────────────────────────────────────────"
      die "Agente não autenticado."
    fi

    if [[ $AGENT_RC -ne 0 ]]; then die "claude -p falhou (rc=$AGENT_RC). Veja $LOG."; fi
    if [[ "$AGENT_OUT" == FAIL* ]]; then die "Agente reportou falha: $AGENT_OUT"; fi
  fi

  if [[ $DRY_RUN -eq 0 && ! -f "$SCRIPT_PATH" ]]; then
    die "Roteiro não foi criado em $SCRIPT_PATH."
  fi
  log "Roteiro: $SCRIPT_PATH"

  # Quem escreveu o texto que vai ao ar (scripts/confere_autoria.py). A ficha
  # técnica diz no ar o modelo pedido ao CLI; em 25/11 o filtro de segurança
  # marcou a sessão e o CLI passou o resto dela ao Opus 4.8 sem perguntar.
  # Outro modelo só no cabeçalho vira aviso. No corpo, a ficha passa a dizer
  # quem escreveu ("... e terminado pelo Claude Opus quatro ponto oito, depois
  # que o filtro de segurança interrompeu a sessão") e o episódio sai com a
  # pauta escolhida: a sombra de 25/11 mostrou que refazer a pesquisa, no dia
  # de uma pauta que o filtro corta, é cortado de novo. Sem a frase da ficha
  # para corrigir, não sai, e a repescagem refaz (scripts/retomada.py).
  AVISOS_AUTORIA=""
  if [[ $DRY_RUN -eq 0 ]]; then
    set +e
    AVISOS_AUTORIA="$(python3 scripts/confere_autoria.py --agente "${BASE_REGISTRO}-agente.json" \
      --modelo "$CLAUDE_MODEL" --roteiro "$SCRIPT_PATH" --corrige 2>>"$LOG")"
    RC_AUTORIA=$?
    set -e
    if [[ $RC_AUTORIA -eq 3 ]]; then die "Autoria: $AVISOS_AUTORIA"; fi
  fi

  # Varredura dos feeds (H2, docs/plano-varredura-por-feeds.md), em sombra: o
  # que as fontes publicaram na janela, lido dos feeds sem modelo nenhum, para
  # comparar com o que o agente leu e com o que foi ao ar. Roda DEPOIS do
  # agente e não entra no prompt: o agente tem Glob e Grep, e a lista do dia
  # nunca existe enquanto ele trabalha. Como a janela termina ontem, rodar
  # agora dá a mesma lista que às 05:00. Não bloqueia: tem prazo total, e
  # falha vira aviso. VARREDURA=0 desliga.
  if [[ "${VARREDURA:-1}" == "1" ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      log "DRY-RUN: python3 scripts/varredura.py --de $WINDOW_START --ate $WINDOW_END (sombra, fora do prompt)"
    elif VARR_OUT="$(python3 scripts/varredura.py --de "$WINDOW_START" --ate "$WINDOW_END" \
        --episodio "$EPISODE_DATE" --saida "logs/varredura-${EPISODE_DATE}" \
        --estado "logs/varredura-vistos.json" 2>>"$LOG")"; then
      log "$VARR_OUT"
    else
      log "AVISO: varredura dos feeds falhou; o episódio não é afetado."
    fi
  fi

  # Abertura e encerramento variam livremente; o que é compromisso de
  # transparência é conferido aqui. Não bloqueia, registra: é a medição de
  # quanto a liberdade do agente custa em regra quebrada.
  if [[ $DRY_RUN -eq 0 ]]; then
    ARGS_CONF=("$SCRIPT_PATH")
    [[ -n "${EPISODE_NUMBER:-}" ]] && ARGS_CONF+=(--numero "$EPISODE_NUMBER")
    # Ficha corrigida pela autoria já diz quem escreveu, e pode não ter o AGENTE_NOME.
    if [[ -n "${AGENTE_NOME:-}" && "$AVISOS_AUTORIA" != *"ficha técnica corrigida"* ]]; then
      ARGS_CONF+=(--agente "$AGENTE_NOME")
    fi
    [[ -n "${CHAMADA_SEGUIR:-}" ]] && ARGS_CONF+=(--chamada "$CHAMADA_SEGUIR")
    AVISOS_ROTEIRO="$(python3 scripts/confere_roteiro.py "${ARGS_CONF[@]}" 2>>"$LOG" || true)"
    # O backlog deve guardar só pauta ativa; o histórico de saídas mora em
    # saved-items/historico/. Os avisos vão para o registro junto com os do roteiro.
    AVISOS_BACKLOG="$(python3 scripts/confere_backlog.py "${BACKLOG_ARQ:-saved-items/backlog.md}" \
      --data "$EPISODE_DATE" 2>>"$LOG" || true)"
    # Fios em aberto (ADR 0008) e pauta repetida, pelo link ou pelo fio que
    # volta do episódio anterior — também só registram.
    AVISOS_FIOS="$(python3 scripts/confere_fios.py "${FIOS_ARQ:-memoria/fios.md}" \
      --temas "${TEMAS_ARQ:-memoria/temas.md}" \
      --sugestoes "${SUGESTOES_ARQ:-memoria/temas-sugeridos.md}" \
      --data "$EPISODE_DATE" 2>>"$LOG" || true)"
    AVISOS_REPETICAO="$(python3 scripts/confere_repeticao.py "$SCRIPT_PATH" \
      --indice "${PAUTAS_INDICE:-covered-index.json}" --fios "${FIOS_ARQ:-memoria/fios.md}" \
      --data "$EPISODE_DATE" 2>>"$LOG" || true)"
    # O que a sessão de fato fez: o cache do CLI é só indício (ADR 0013).
    CC_ERR="$(mktemp)"
    ARGS_CC=(--agente "${BASE_REGISTRO}-agente.json" --modelo "$CLAUDE_MODEL")
    [[ "$JORNALISTA" == "1" ]] && ARGS_CC+=(--jornalista "$JORNALISTA_MODELO")
    AVISOS_SESSAO="$(python3 scripts/confere_claude.py depois "${ARGS_CC[@]}" 2>"$CC_ERR" || true)"
    while IFS= read -r l; do log "$l"; done < "$CC_ERR"; rm -f "$CC_ERR"
    for extra in "${AVISOS_CLAUDE:-}" "$AVISOS_SESSAO" "$AVISOS_AUTORIA" "$AVISOS_BACKLOG" "$AVISOS_FIOS" "$AVISOS_REPETICAO"; do
      [[ -n "$extra" ]] && AVISOS_ROTEIRO="${AVISOS_ROTEIRO:+$AVISOS_ROTEIRO
}$extra"
    done
    ROTEIRO_CONFERIDO=1
    if [[ -n "$AVISOS_ROTEIRO" ]]; then
      while IFS= read -r aviso; do log "AVISO no roteiro: $aviso"; done <<< "$AVISOS_ROTEIRO"
    else
      log "Roteiro conferido: abertura e ficha técnica com tudo o que é obrigatório."
    fi
  fi
  marca termina pesquisa
else
  log "── [1/4] Pesquisa — PULADA"
fi

# ---------- 2. TTS ----------
if stage_enabled tts; then
  log "── [2/4] TTS (ElevenLabs)"
  REGISTRAR=1; T_NARRACAO="$(date +%s)"; ETAPA_ATUAL="narracao"
  if [[ $DRY_RUN -eq 0 && ! -f "$SCRIPT_PATH" ]]; then
    die "Sem roteiro em $SCRIPT_PATH para narrar."
  fi
  marca comeca narracao
  run python3 scripts/tts.py --script "$SCRIPT_PATH" --out "$AUDIO_PATH" \
    --metricas "${BASE_REGISTRO}-tts.json" 2>&1 | tee -a "$LOG"
  log "Áudio: $AUDIO_PATH"
  marca termina narracao
else
  log "── [2/4] TTS — PULADA"
fi

# ---------- 3. publicação ----------
if stage_enabled publish; then
  log "── [3/4] Publicação (feed.xml + S3)"
  REGISTRAR=1; T_PUBLICACAO="$(date +%s)"; ETAPA_ATUAL="publicacao"
  # A capa do dia (verde, com número e data) antes do feed; se falhar, o
  # episódio sai com a capa do programa, como até 18/11 — não vale parar.
  marca comeca publicacao
  run python3 scripts/capa.py "$EPISODE_DATE" 2>&1 | tee -a "$LOG" \
    || log "AVISO: capa do dia não gerada; o episódio sai com a capa do programa."
  run python3 scripts/publish.py --date "$EPISODE_DATE" 2>&1 | tee -a "$LOG"
  marca termina publicacao
else
  log "── [3/4] Publicação — PULADA"
fi

# ---------- relatório do autor (último episódio da semana) ----------
# Só marca: o relatório é gerado em finaliza(), depois de o registro do dia ser
# gravado — antes disso o episódio de sexta ficava fora da tabela (09/10).
if stage_enabled relatorio && [[ $DRY_RUN -eq 0 ]] \
    && python3 scripts/relatorio.py --fecha-semana "$EPISODE_DATE" 2>>"$LOG"; then
  GERAR_RELATORIO=1
fi

# ---------- 4. notificação ----------
if stage_enabled notify; then
  log "── [4/4] Notificação"
  T_AVISO="$(date +%s)"; ETAPA_ATUAL="aviso"
  marca comeca aviso
  run python3 scripts/notify.py --date "$EPISODE_DATE" --script "$SCRIPT_PATH" --audio "$AUDIO_PATH" 2>&1 | tee -a "$LOG"
  marca termina aviso
else
  log "── [4/4] Notificação — PULADA"
fi

ETAPA_ATUAL="concluido"
CONCLUIDO=1
log "════ Concluído ════"
