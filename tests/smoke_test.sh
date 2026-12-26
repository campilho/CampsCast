#!/usr/bin/env bash
#
# CampsCast — smoke test da Fase 1.
# Valida estrutura, parsers, roteiro->fala e geração de feed, SEM chamar
# ElevenLabs, AWS ou a API do Claude. Não deixa resíduo no repositório.
#
#   bash tests/smoke_test.sh
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# A suíte roda numa cópia temporária do repositório, sem episódios, áudio, logs
# nem dados pessoais. Antes ela movia episodes/*.md para um abrigo e devolvia no
# fim, e escrevia no .env real para testar precedência: duas vezes quase custou
# episódios (interrupção no meio do cleanup; SIGPIPE com `| head`), e impedia
# rodar a suíte com o pipeline em andamento. Na cópia, nada do real é tocado, e
# o invólucro abaixo confere isso antes e depois.
if [[ -z "${SMOKE_SANDBOX:-}" ]]; then
  impressao_do_real() {
    ( cd "$ROOT" && { ls -l episodes; shasum .env covered-index.json \
        saved-items/backlog.md metricas/execucoes.jsonl 2>/dev/null; } ) | shasum
  }
  ANTES="$(impressao_do_real)"
  SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/campscast-smoke.XXXXXX")"
  trap 'rm -rf "$SANDBOX"' EXIT INT TERM HUP
  rsync -a --exclude '.git/' --exclude 'audio/' --exclude 'logs/' \
    --exclude 'privado/' --exclude 'gravacoes/' --exclude 'referencias/' \
    --exclude 'amostras-voz/' --exclude '.cache/' --exclude '.smoke-backup/' \
    --exclude 'episodes/*.md' --exclude 'feed/feed.xml' --exclude '*.zip' \
    "$ROOT/" "$SANDBOX/"
  mkdir -p "$SANDBOX/audio" "$SANDBOX/logs" "$SANDBOX/episodes" "$SANDBOX/feed"
  SMOKE_SANDBOX="$SANDBOX" SMOKE_ORIGEM="$ROOT" bash "$SANDBOX/tests/smoke_test.sh" "$@"
  RC=$?
  if [[ "$(impressao_do_real)" != "$ANTES" ]]; then
    printf '\n\033[31m✗ o repositório real mudou durante a suíte\033[0m (episódios, .env, índice,\n' >&2
    printf '  backlog ou registro). Se o pipeline rodou ao mesmo tempo, é ele; senão, é bug.\n' >&2
    RC=1
  else
    printf '  \033[32m✓\033[0m repositório real intacto: episódios, .env, índice, backlog e registro\n'
  fi
  exit $RC
fi
cd "$ROOT"
# A suíte roda com o ambiente do launchd, não com o de quem a chama. Em 18/10 o
# app do Claude Code passou a exportar CLAUDE_EFFORT=xhigh nas sessões, o mesmo
# nome da variável do orquestrador: o dry-run saiu com --effort xhigh e o teste
# que fixa o esforço falhou sem nada ter mudado no código.
unset CLAUDE_EFFORT CLAUDE_MODEL

PASS=0; FAIL=0
FIXTURE_DATE="1970-01-01"
TMP_EP="episodes/${FIXTURE_DATE}.md"
TMP_AUDIO="audio/${FIXTURE_DATE}.mp3"

# O registro de execução nunca escreve no arquivo real durante o teste: toda
# execução do orquestrador aqui dentro vai para um arquivo temporário.
METRICAS_REAL_ANTES="$(shasum metricas/execucoes.jsonl 2>/dev/null || echo ausente)"
export METRICAS_ARQ="$(mktemp)"
export REGISTRO_SEM_SONO=1
# Sem isto o orquestrador publicaria estado no S3 de produção a cada teste.
export ESTADO_ARQ="$(mktemp)"
# O mesmo para o site, que o orquestrador sobe no fim de cada episódio.
export SITE_ARQ="$(mktemp)"
# Os interruptores do Claude Code vêm de um cache vazio, não do ~/.claude.json
# da máquina: um experimento ligado de verdade viraria aviso em todo teste.
export CLAUDE_JSON="$(mktemp)"; printf '{}' > "$CLAUDE_JSON"
export INTERRUPTORES_ARQ="$(mktemp)"; rm -f "$INTERRUPTORES_ARQ"
export CLI_VERSAO_ARQ="$(mktemp)"; rm -f "$CLI_VERSAO_ARQ"
# Sem rede o orquestrador para de cara; a suíte é offline e checa um nome que
# sempre resolve. O teste de falta de rede troca por um que nunca resolve.
export REDE_HOST=localhost
# A varredura dos feeds roda depois do agente e iria à internet de verdade em
# todo teste do orquestrador. Desligada aqui; a seção dela liga com feeds locais.
export VARREDURA=0
# A leitura do limite do Max chama o Claude CLI antes e depois do agente; com o
# stub dos testes não haveria o que ler. Desligada aqui; a seção dela liga.
export LIMITES_MAX=0
# O tráfego do GitHub vai à API de verdade pelo gh, na sexta do relatório.
# Desligado aqui; a seção dele usa um gh falso.
export TRAFEGO_GITHUB=0
# Os acessos ao site leem o bucket dos registros na AWS; desligado aqui, e a
# seção dele lê arquivos locais.
export ACESSOS_SITE=0
# O termômetro da semana lê as paradas de podcast e o Hacker News de verdade, na
# sexta do relatório. Desligado aqui; a seção dele usa arquivos locais.
export TERMOMETRO=0
# O Verificador diário roda o agente depois do episódio; desligado aqui, e a
# seção dele liga com um agente falso.
export VERIFICADOR=0

ok()   { printf '  \033[32m✓\033[0m %s\n' "$1"; PASS=$((PASS+1)); }
bad()  { printf '  \033[31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL+1)); }
head_() { printf '\n\033[1m%s\033[0m\n' "$1"; }

# ---------------------------------------------------------------- 1 estrutura
head_ "1. Estrutura do repositório"
for d in config prompts episodes saved-items analysis audio scripts docs/decisions logs feed tests; do
  [[ -d "$d" ]] && ok "diretório $d/" || bad "faltando diretório $d/"
done
for f in PROJETO.md README.md .gitignore .env.example covered-index.json \
         config/briefing.md config/sources.yaml config/show.json config/tts.json \
         prompts/master.md saved-items/backlog.md \
         scripts/run_episode.sh scripts/tts.py scripts/publish.py scripts/notify.py \
         scripts/window.py scripts/watch_agent.py scripts/s3.py \
         scripts/calibrate_pace.py scripts/schedule.py scripts/set_base_url.py; do
  [[ -f "$f" ]] && ok "arquivo $f" || bad "faltando arquivo $f"
done
[[ -x scripts/run_episode.sh ]] && ok "run_episode.sh executável" || bad "run_episode.sh sem +x"

# -------------------------------------------------------------- 2 config/JSON
head_ "2. Configuração"
python3 -c "import json;json.load(open('config/show.json'))" 2>/dev/null \
  && ok "show.json é JSON válido" || bad "show.json inválido"
python3 -c "import json;json.load(open('config/tts.json'))" 2>/dev/null \
  && ok "tts.json é JSON válido" || bad "tts.json inválido"
python3 -c "import json;d=json.load(open('covered-index.json'));assert isinstance(d['items'],list)" 2>/dev/null \
  && ok "covered-index.json tem forma esperada" || bad "covered-index.json inválido"

# ------------------------------------------------------------------ 3 sintaxe
head_ "3. Sintaxe dos scripts"
bash -n scripts/run_episode.sh 2>/dev/null && ok "run_episode.sh compila" || bad "run_episode.sh com erro de sintaxe"
for p in scripts/tts.py scripts/publish.py scripts/notify.py scripts/window.py \
         scripts/watch_agent.py scripts/s3.py scripts/calibrate_pace.py \
         scripts/schedule.py scripts/set_base_url.py tests/make_silent_mp3.py; do
  python3 -m py_compile "$p" 2>/dev/null && ok "$p compila" || bad "$p com erro de sintaxe"
done

# ------------------------------------------------------------------ 4 parsers
head_ "4. Parsers (front-matter, markdown->fala, chunking)"
python3 - <<'PYEOF' && ok "parsers do roteiro" || bad "parsers do roteiro"
import sys, pathlib
sys.path.insert(0, "scripts")
from tts import strip_front_matter, to_speakable, chunk, MAX_CHARS
from publish import parse_front_matter, mp3_duration_seconds, hhmmss, duration_from_mmss

raw = pathlib.Path("tests/fixtures/sample-episode.md").read_text(encoding="utf-8")

fm = parse_front_matter(raw)
assert fm["date"] == "1970-01-01", fm
assert fm["window_end"] == "1969-12-31", fm
assert len(fm["topics"]) == 3, fm
assert fm["topics"][0]["source_name"] == "PROJETO.md", fm
assert fm["from_backlog"] == [], fm

body = to_speakable(strip_front_matter(raw))
assert "---" not in body.split("\n")[0]
assert "http" not in body, "URL vazou para o texto falado"
assert "#" not in body and "**" not in body, "markdown vazou para o texto falado"

parts = chunk(body)
assert parts and all(len(p) <= MAX_CHARS for p in parts), [len(p) for p in parts]
assert sum(len(p.split()) for p in parts) == len(body.split()), "chunking perdeu palavras"

assert hhmmss(459) == "7:39" and hhmmss(3661) == "1:01:01"
assert duration_from_mmss("7:39") == 459 and duration_from_mmss("lixo") is None
print(f"    {len(body.split())} palavras, {len(parts)} trechos")
PYEOF

# -------------------------------------------------------------- 5 tts dry-run
head_ "5. TTS (dry-run, sem chamar a API)"
if python3 scripts/tts.py --script tests/fixtures/sample-episode.md \
     --out /dev/null --dry-run >/dev/null 2>&1; then
  ok "tts.py --dry-run roda sem erro"
else
  bad "tts.py --dry-run falhou"
fi
if python3 scripts/tts.py --script tests/fixtures/nao-existe.md \
     --out /dev/null --dry-run >/dev/null 2>&1; then
  bad "tts.py deveria falhar com roteiro inexistente"
else
  ok "tts.py falha corretamente com roteiro inexistente"
fi
if python3 scripts/tts.py >/dev/null 2>&1; then
  bad "tts.py sem argumentos deveria falhar"
else
  ok "tts.py exige --script/--out ou --check"
fi
# --check sem chave não pode tentar rede nem gastar caractere.
OUT_CHK="$(ELEVENLABS_API_KEY="" python3 scripts/tts.py --check 2>&1 || true)"
if [[ "$OUT_CHK" == *"ELEVENLABS_API_KEY"* ]]; then
  ok "--check avisa sobre chave ausente antes de chamar a API"
else
  bad "--check deveria exigir a chave primeiro"
fi
# A voz configurada precisa ser real, não o placeholder.
if python3 -c "
import json,sys
v=json.load(open('config/tts.json'))['voice_id']
sys.exit(0 if v and not v.startswith('PLACEHOLDER') else 1)"; then
  ok "config/tts.json tem voice_id configurado"
fi
# A faixa de palavras deriva do ritmo da voz e precisa caber nos 5–10 minutos.
python3 - <<'PYEOF' && ok "faixa de palavras deriva do ritmo da voz e cabe no formato" || bad "faixa de palavras incoerente"
import sys
sys.path.insert(0, "scripts")
from tts import load_cfg, word_budget, wpm

cfg = load_cfg()
assert cfg.get("words_per_minute"), "config/tts.json não declara words_per_minute"
b = word_budget(cfg)
rate = b["wpm"]
assert b["min"] < b["target"] < b["max"], b
# O formato manda 5 a 10 minutos; a faixa tem de caber com folga nos dois lados.
assert b["min"] / rate >= 5.0, f"piso de {b['min']} palavras fica abaixo de 5 min"
assert b["max"] / rate <= 10.0, f"teto de {b['max']} palavras passa de 10 min"
assert 7.5 <= b["target"] / rate <= 8.5, "alvo longe dos 8 minutos"

# Trocar a voz precisa mover a faixa junto — é o bug que originou este teste.
lento = word_budget({"words_per_minute": 125})
rapido = word_budget({"words_per_minute": 163})
assert lento["max"] < rapido["max"], "faixa não acompanha a velocidade da voz"
print(f"    {rate} ppm -> {b['min']}-{b['max']} palavras, alvo {b['target']}")
PYEOF

# O teto de palavras não pode estourar 10 minutos ao ritmo REALMENTE medido nos
# episódios publicados. Um words_per_minute otimista passa despercebido — foi
# assim que ele foi parar em 165 com o real em 155, e o teto virou 10,1 min.
python3 - <<'PYEOF' && ok "teto de palavras cabe em 10 min ao ritmo medido" || bad "teto de palavras estoura 10 min"
import statistics, sys
sys.path.insert(0, "scripts")
from calibrate_pace import medicoes
from tts import load_cfg, word_budget

dados = medicoes("2026-09-01")
if len(dados) < 2:
    print("    (menos de 2 episódios medíveis — checagem pulada)")
    raise SystemExit(0)
medido = statistics.median(d[3] for d in dados)
teto = word_budget(load_cfg())["max"]
minutos = teto / medido
print(f"    ritmo medido {medido:.0f} ppm, teto {teto} palavras = {minutos:.2f} min")
assert minutos <= 10.0, f"teto daria {minutos:.2f} min, acima do limite rígido"
PYEOF

# O prompt não pode ter a faixa fixa no texto: ela vem por variável de ambiente.
if grep -qE '(WORD_MIN|WORD_TARGET|WORD_MAX)' prompts/master.md; then
  ok "prompt recebe a faixa por variável, sem número fixo"
else
  bad "prompt deveria referenciar WORD_MIN/WORD_TARGET/WORD_MAX"
fi

# ------------------------------------------------- 5b costura dos MP3
head_ "5b. Costura dos trechos de MP3"
python3 - <<'PYEOF' && ok "concatenação remove tags e cabeçalho Xing/Info" || bad "costura de MP3"
import sys
sys.path.insert(0, "scripts")
from tts import strip_container, _frame_len, _id3v2_len

FRAME = 417                                   # MPEG1 L3, 128 kbps, 44.1 kHz
HDR = bytes([0xFF, 0xFB, 0x90, 0x00])
frame = HDR + b"\x00" * (FRAME - 4)

assert _frame_len(frame) == FRAME, _frame_len(frame)
assert _frame_len(b"\x00\x00\x00\x00") == 0        # não é frame

# ID3v2: tamanho é synchsafe (7 bits por byte).
id3 = b"ID3\x03\x00\x00" + bytes([0, 0, 0x01, 0x00]) + b"\x00" * 128
assert _id3v2_len(id3) == 10 + 128, _id3v2_len(id3)
assert _id3v2_len(frame) == 0

# Um frame de metadados Info tem de sumir; os de áudio, não.
info = HDR + b"\x00" * 32 + b"Info" + b"\x00" * (FRAME - 40)
assert len(info) == FRAME, len(info)
saida = strip_container(id3 + info + frame + frame)
assert saida == frame + frame, f"{len(saida)} != {2*FRAME}"

# Sem Info, nada é descartado.
assert strip_container(frame + frame) == frame + frame
# ID3v1 no fim também sai.
assert strip_container(frame + b"TAG" + b"\x00" * 125) == frame

# É este o bug que truncava o episódio: concatenar quatro respostas cruas
# deixava quatro cabeçalhos Info, e o player parava no primeiro trecho.
trechos = [id3 + info + frame * 3 for _ in range(4)]
juntado = b"".join(strip_container(c) for c in trechos)
assert b"Info" not in juntado and b"Xing" not in juntado
assert len(juntado) == 12 * FRAME, len(juntado)
print(f"    4 trechos costurados: {len(juntado)} bytes, 0 cabeçalhos de metadados")
PYEOF

# Nenhum MP3 entregue pode conter cabeçalho de metadados no meio do arquivo.
python3 - <<'PYEOF' && ok "MP3 gerados não têm Xing/Info embutido" || bad "MP3 com metadados embutidos"
import pathlib
maus = []
for f in pathlib.Path("audio").glob("*.mp3"):
    d = f.read_bytes()
    if b"Xing" in d or b"Info" in d:
        maus.append(f.name)
if maus:
    print("    arquivos afetados:", ", ".join(sorted(maus)))
    raise SystemExit(1)
PYEOF

# ----------------------------------------------------------------- 6 mp3+feed
head_ "6. Duração de MP3 e geração do feed"
[[ -f feed/feed.xml ]] && { FEED_BAK="feed/feed.xml.bak"; mv feed/feed.xml "$FEED_BAK"; }

cp tests/fixtures/sample-episode.md "$TMP_EP"
python3 tests/make_silent_mp3.py "$TMP_AUDIO" 459 >/dev/null 2>&1

python3 - <<'PYEOF' && ok "duração lida do MP3 bate com o esperado" || bad "duração do MP3 divergente"
import sys, pathlib
sys.path.insert(0, "scripts")
from publish import mp3_duration_seconds
d = mp3_duration_seconds(pathlib.Path("audio/1970-01-01.mp3"))
assert d is not None and abs(d - 459) <= 1, d
print(f"    {d}s")
PYEOF

if python3 scripts/publish.py --no-upload >/dev/null 2>&1; then
  ok "publish.py gera feed.xml"
else
  bad "publish.py falhou"
fi

python3 - <<'PYEOF' && ok "feed.xml é XML válido e tem o item do episódio" || bad "feed.xml inválido"
import xml.etree.ElementTree as ET
ns = {"itunes": "http://www.itunes.com/dtds/podcast-1.0.dtd"}
root = ET.parse("feed/feed.xml").getroot()
ch = root.find("channel")
assert ch.findtext("title"), "feed sem título"
assert ch.findtext("language") == "pt-BR"
items = ch.findall("item")
assert len(items) == 1, f"esperava 1 item, achei {len(items)}"
it = items[0]
enc = it.find("enclosure")
assert enc.get("type") == "audio/mpeg" and int(enc.get("length")) > 0
assert it.findtext("itunes:duration", namespaces=ns) == "7:39", it.findtext("itunes:duration", namespaces=ns)
assert it.findtext("guid") == "campscast-1970-01-01"
assert ch.find("itunes:category", ns) is not None, "feed sem categoria iTunes"
print(f"    1 item, duração {it.findtext('itunes:duration', namespaces=ns)}")
PYEOF

# ------------------------------------------------------- 7 janela de notícias
head_ "7. Janela de notícias (window.py)"
python3 - <<'PYEOF' && ok "regras da janela" || bad "regras da janela"
import pathlib, shutil, sys, tempfile
from datetime import date
sys.path.insert(0, "scripts")
import window

EP = pathlib.Path("episodes")
backup = tempfile.mkdtemp()
existing = [p for p in EP.glob("*.md")]
for p in existing:
    shutil.move(str(p), backup)

def put(day, w_start, w_end):
    (EP / f"{day}.md").write_text(
        f"---\ndate: {day}\nwindow_start: {w_start}\nwindow_end: {w_end}\n"
        f"title: t\n---\n\ncorpo\n", encoding="utf-8")

def clear():
    for p in EP.glob("*.md"):
        p.unlink()

def w(day):
    return window.compute(date.fromisoformat(day))

try:
    # 2026-08-21 sex | 22 sáb | 23 dom | 24 seg | 25 ter
    clear()
    r = w("2026-08-23")   # partida a frio no domingo -> sexta + sábado, sem hoje
    assert (str(r["start"]), str(r["end"]), r["days"]) == ("2026-08-21", "2026-08-22", 2), r
    assert r["last_episode"] is None

    clear()
    r = w("2026-08-24")   # partida a frio na segunda -> sex + sáb + dom
    assert (str(r["start"]), str(r["end"]), r["days"]) == ("2026-08-21", "2026-08-23", 3), r

    clear()
    r = w("2026-08-25")   # partida a frio na terça -> só o dia anterior
    assert (str(r["start"]), str(r["end"]), r["days"]) == ("2026-08-24", "2026-08-24", 1), r

    clear()
    r = w("2026-08-22")   # partida a frio no sábado -> só sexta
    assert (str(r["start"]), str(r["end"])) == ("2026-08-21", "2026-08-21"), r

    # encadeamento: manual no sábado (cobriu sexta) -> segunda pega sáb + dom
    clear(); put("2026-08-22", "2026-08-21", "2026-08-21")
    r = w("2026-08-24")
    assert (str(r["start"]), str(r["end"]), r["days"]) == ("2026-08-22", "2026-08-23", 2), r
    assert r["last_episode"] == "2026-08-22"

    # e se também rodou domingo -> segunda pega só domingo
    put("2026-08-23", "2026-08-22", "2026-08-22")
    r = w("2026-08-24")
    assert (str(r["start"]), str(r["end"]), r["days"]) == ("2026-08-23", "2026-08-23", 1), r

    # nada novo a cobrir
    put("2026-08-24", "2026-08-23", "2026-08-23")
    r = w("2026-08-24")
    assert r["status"] == "empty", r

    # episódio em formato antigo (sem window_end) -> assume véspera
    clear()
    (EP / "2026-08-24.md").write_text("---\ndate: 2026-08-24\ntitle: t\n---\n\nx\n",
                                      encoding="utf-8")
    r = w("2026-08-25")
    assert (str(r["start"]), str(r["end"])) == ("2026-08-24", "2026-08-24"), r

    # parada longa -> janela truncada em 7 dias
    clear(); put("2026-06-01", "2026-05-29", "2026-05-31")
    r = w("2026-08-25")
    assert r["clamped"] and r["days"] == 7, r

    # hoje nunca entra, em nenhum cenário
    clear()
    for d in ["2026-08-21", "2026-08-22", "2026-08-23", "2026-08-24", "2026-08-25"]:
        assert str(w(d)["end"]) < d, (d, w(d))
    print("    10 cenários de janela")
finally:
    clear()
    for p in pathlib.Path(backup).glob("*.md"):
        shutil.move(str(p), EP)
    shutil.rmtree(backup, ignore_errors=True)
PYEOF

# --------------------------------------------------------- 8 orquestrador dry
head_ "8. Orquestrador (dry-run)"
# O feed da seção 6 já foi validado; o episódio-fixture sai de cena agora para
# não entrar no cálculo da janela (ele fingiria uma parada de 56 anos).
rm -f "$TMP_EP" "$TMP_AUDIO"

# 2026-08-24 é uma segunda-feira comum, sem feriado.
OUT_SEG="$(bash scripts/run_episode.sh --date 2026-08-24 --dry-run --skip research 2>&1)"
if [[ "$OUT_SEG" == *"Concluído"* ]]; then
  ok "run_episode.sh --dry-run completa"
else
  bad "run_episode.sh --dry-run falhou"
fi
if [[ "$OUT_SEG" == *"Janela: 2026-08-21 → 2026-08-23 (3 dia(s))"* ]]; then
  ok "segunda em partida a frio cobre sexta, sábado e domingo"
else
  bad "janela da segunda errada"
fi

# Domingo agora é barrado pelo calendário, e --force é a válvula de escape.
OUT_DOM="$(bash scripts/run_episode.sh --date 2026-08-23 --dry-run --skip research 2>&1)"
if [[ "$OUT_DOM" == *"sem episódio"* && "$OUT_DOM" == *"weekdays"* ]]; then
  ok "domingo é barrado pelo calendário"
else
  bad "domingo deveria ser barrado"
fi
OUT_DOMF="$(bash scripts/run_episode.sh --date 2026-08-23 --dry-run --force --skip research 2>&1)"
if [[ "$OUT_DOMF" == *"Concluído"* ]]; then
  ok "--force roda em dia sem episódio"
else
  bad "--force deveria rodar no domingo"
fi

OUT_TUE="$(bash scripts/run_episode.sh --date 2026-08-25 --dry-run --skip research 2>&1)"
if [[ "$OUT_TUE" == *"Janela: 2026-08-24 → 2026-08-24 (1 dia(s))"* ]]; then
  ok "dia comum cobre apenas o dia anterior"
else
  bad "janela do dia comum errada"
fi

# Guarda de sobreposição. Nota: o smoke test roda com `pipefail`, então o
# resultado é capturado numa variável — `cmd | grep` devolveria o rc do cmd.
cp tests/fixtures/sample-episode.md episodes/2026-08-25.md

OUT_DUP="$(bash scripts/run_episode.sh --date 2026-08-25 --dry-run 2>&1 || true)"
if [[ "$OUT_DUP" == *"já existe"* ]]; then
  ok "recusa sobrepor episódio existente"
else
  bad "deveria recusar sobrepor episódio existente"
fi

OUT_OVW="$(bash scripts/run_episode.sh --date 2026-08-25 --dry-run --overwrite 2>&1 || true)"
if [[ "$OUT_OVW" != *"já existe"* && "$OUT_OVW" == *"Concluído"* ]]; then
  ok "--overwrite libera a regravação"
else
  bad "--overwrite não liberou a regravação"
fi
if [[ "$OUT_OVW" == *"AVISO:"*"não encontrado no PATH"* ]]; then
  ok "dry-run avisa sobre o claude ausente em vez de abortar"
else
  ok "claude presente no PATH (aviso não se aplica)"
fi
rm -f episodes/2026-08-25.md

# Falha de autenticação: o erro mais provável na primeira execução real.
# Um CLI falso reproduz a saída exata do `claude -p` sem login.
FAKE="$(mktemp -d)"
printf '#!/bin/sh\necho "Not logged in · Please run /login"\nexit 1\n' > "$FAKE/claude"
chmod +x "$FAKE/claude"
OUT_AUTH="$(CLAUDE_BIN="$FAKE/claude" bash scripts/run_episode.sh \
             --date 2026-08-25 --only research 2>&1 || true)"
rm -rf "$FAKE"
if [[ "$OUT_AUTH" == *"não autenticado"* && "$OUT_AUTH" == *"/login"* ]]; then
  ok "diagnostica CLI sem autenticação em vez de repassar o erro cru"
else
  bad "falta de login deveria virar mensagem acionável"
fi
if [[ ! -f episodes/2026-08-25.md ]]; then
  ok "falha do agente não deixa episódio pela metade"
else
  bad "episódio não deveria ter sido criado"
fi

# Esforço herdado (13/12): o app do Claude Code exporta CLAUDE_EFFORT=xhigh nas
# sessões dele, e o orquestrador escolhia o esforço por essa mesma variável.
# Rodado à mão de dentro de uma sessão, o Editor iria a xhigh sem aviso; o
# ensaio a seco de 14/12 saiu assim. O esforço do Editor tem variável própria,
# vai ao log, e o CLAUDE_EFFORT herdado nem chega ao CLI.
OUT_EF="$(CLAUDE_EFFORT=xhigh bash scripts/run_episode.sh --date 2026-08-25 --dry-run 2>&1 || true)"
OUT_EF2="$(CLAUDE_EFFORT=xhigh EDITOR_ESFORCO=max bash scripts/run_episode.sh --date 2026-08-25 --dry-run 2>&1 || true)"
FAKE_EF="$(mktemp -d)"
cat > "$FAKE_EF/claude" <<STUB
#!/bin/sh
if [ "\$1" = "--version" ]; then echo "2.1.326 (Claude Code)"; exit 0; fi
env > "$FAKE_EF/env"
printf '%s\n' "\$@" > "$FAKE_EF/args"
echo "Not logged in · Please run /login"
exit 1
STUB
chmod +x "$FAKE_EF/claude"
OUT_EF3="$(CLAUDE_EFFORT=xhigh CLAUDE_BIN="$FAKE_EF/claude" bash scripts/run_episode.sh \
             --date 2026-08-25 --only research 2>&1 || true)"
ARGS_EF="$(cat "$FAKE_EF/args" 2>/dev/null)"; ENV_EF="$(cat "$FAKE_EF/env" 2>/dev/null)"
rm -rf "$FAKE_EF"
if [[ "$OUT_EF" == *"--effort high "* && "$OUT_EF" != *"--effort xhigh"* && "$OUT_EF" == *"Esforço do Editor: high"* \
      && "$OUT_EF" == *"CLAUDE_EFFORT=xhigh"*"ignorado"* && "$OUT_EF2" == *"--effort max "* \
      && "$ARGS_EF" == *$'--effort\nhigh\n'* && -n "$ENV_EF" && "$ENV_EF" != *"CLAUDE_EFFORT="* \
      && "$OUT_EF3" == *"Esforço do Editor: high"* ]]; then
  ok "esforço do Editor por variável própria: o CLAUDE_EFFORT de uma sessão do app não muda o agente"
else
  bad "esforço herdado: $(printf '%s' "$OUT_EF" | grep -m2 -- '--effort\|Esforço') / args: $(printf '%s' "$ARGS_EF" | grep -A1 -- '--effort' | tr '\n' ' ') / CLAUDE_EFFORT no agente: $(printf '%s' "$ENV_EF" | grep -c '^CLAUDE_EFFORT=')"
fi

rm -f logs/2026-08-23.log logs/2026-08-24.log logs/2026-08-25.log

# ------------------------------------------------------ 9 acompanhamento vivo
head_ "9. Acompanhamento do agente (watch_agent.py)"
python3 - <<'PYEOF' && ok "watch_agent: slug, detecção de sessão e resumo" || bad "watch_agent"
import json, pathlib, sys, tempfile
sys.path.insert(0, "scripts")
import watch_agent as wa

# O slug do CLI troca barras E espaços por "-" ("Claude Code" -> "Claude-Code").
d = wa.session_dir()
if d is not None:
    assert " " not in d.name and "/" not in d.name, d.name

assert wa.summarize("WebSearch", {"query": "anthropic news"}) == 'buscando: "anthropic news"'
assert wa.summarize("WebFetch", {"url": "https://x.ai/news"}) == "lendo: https://x.ai/news"
assert "escrevendo" in wa.summarize("Write", {"file_path": "episodes/x.md"})
assert wa.summarize("Bash", {}) == "Bash"          # ferramenta sem resumo próprio

tmp = pathlib.Path(tempfile.mkdtemp())
head = {"message": {"role": "user", "content": "Você é o produtor e roteirista do CampsCast"}}
(tmp / "headless.jsonl").write_text(json.dumps(head) + "\n", encoding="utf-8")
(tmp / "outra.jsonl").write_text(json.dumps({"message": {"role": "user",
                                 "content": "outro assunto"}}) + "\n", encoding="utf-8")

assert wa.is_headless_run(tmp / "headless.jsonl")
assert not wa.is_headless_run(tmp / "outra.jsonl")
# Só a sessão do pipeline é escolhida, mesmo com outra mais recente ao lado.
assert wa.newest_session(tmp).name == "headless.jsonl"
# Filtro de mtime: nada antigo o suficiente passa.
assert wa.newest_session(tmp, newer_than=2**40) is None
print("    slug, detecção e resumo conferidos")
PYEOF

# O watcher não pode deixar processo órfão nem segurar a etapa.
#
# Para o teste valer, o watcher tem de estar vivo. Na cópia da suíte não há
# transcrição no caminho derivado da cópia, e até 05/12 ele saía sozinho em
# 0,05 s ("Nenhuma transcrição encontrada"): não sobrava nada para o
# orquestrador encerrar. Com TRANSCRICOES_DIR vazia, ele espera a sessão como na
# produção (até 120 s) e só sai quando o orquestrador o encerra; o stub confere
# que ele está vivo enquanto o "agente" roda.
#
# O tempo medido vai do fim do agente até o $(...) voltar. Pega as duas formas de
# segurar: o `wait` do orquestrador preso num watcher que não sai, e o watcher
# esquecido vivo, que segura a captura porque herda o stdout. As duas dão uns
# 115 s, o que falta para ele desistir da sessão; o normal é 0 ou 1. Antes media
# a etapa inteira: ela leva uns 5 s, e passou de 30 s em 03/12 com o Mac lento,
# sem watcher vivo.
#
# O padrão do pgrep traz o log desta data, que só o teste usa: o antigo
# `pkill -f watch_agent.py` mataria o watcher da produção rodando ao mesmo tempo.
FAKE2="$(mktemp -d)"
mkdir "$FAKE2/transcricoes"
WATCHER_TESTE='scripts/watch_agent.py --newer-than [0-9]+ --log logs/2026-08-25.log'
cat > "$FAKE2/claude" <<'STUB'
#!/bin/sh
pgrep -f "$WATCHER_TESTE" >/dev/null 2>&1 && touch "$FAKE_W/watcher-vivo"
python3 -c "import time; time.sleep(2)"
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
echo "OK episodes/2026-08-25.md 10 00:04"
date +%s > "$FAKE_W/agente-fim"
STUB
chmod +x "$FAKE2/claude"
OUT_W="$(WATCHER_TESTE="$WATCHER_TESTE" FAKE_W="$FAKE2" TRANSCRICOES_DIR="$FAKE2/transcricoes" \
          CLAUDE_BIN="$FAKE2/claude" bash scripts/run_episode.sh \
          --date 2026-08-25 --only research 2>&1 || true)"
SEGURA=$(( $(date +%s) - $(cat "$FAKE2/agente-fim" 2>/dev/null || date +%s) ))
VIVO=0; [[ -f "$FAKE2/watcher-vivo" ]] && VIVO=1
ORFAO=0; pgrep -f "$WATCHER_TESTE" >/dev/null 2>&1 && ORFAO=1
pkill -f "$WATCHER_TESTE" 2>/dev/null || true

# E o SIGTERM o encerra na hora, que é como o orquestrador o encerra.
TRANSCRICOES_DIR="$FAKE2/transcricoes" python3 scripts/watch_agent.py \
  --newer-than "$(date +%s)" --quiet >/dev/null 2>&1 &
W_PID=$!
sleep 1
W_VIVO=0; kill -0 "$W_PID" 2>/dev/null && W_VIVO=1
T_W=$(date +%s)
kill "$W_PID" 2>/dev/null || true
wait "$W_PID" 2>/dev/null || true
PARADA=$(( $(date +%s) - T_W ))
rm -rf "$FAKE2" episodes/2026-08-25.md logs/2026-08-25.log

if [[ "$OUT_W" == *"Concluído"* ]]; then
  ok "etapa de pesquisa completa com o watcher ativo"
else
  bad "watcher quebrou a etapa de pesquisa"
fi
if [[ $VIVO -eq 1 ]]; then
  ok "watcher vivo enquanto o agente roda, como na produção"
else
  bad "watcher não estava vivo durante o agente: o teste não exercita o encerramento"
fi
if [[ $SEGURA -lt 60 ]]; then
  ok "watcher não segura a execução (${SEGURA}s do fim do agente à volta da captura)"
else
  bad "watcher segurou a execução por ${SEGURA}s depois do fim do agente"
fi
if [[ $W_VIVO -eq 1 && $PARADA -le 5 ]]; then
  ok "SIGTERM encerra o watcher que espera a sessão (${PARADA}s)"
elif [[ $W_VIVO -eq 0 ]]; then
  bad "watcher saiu sozinho antes do SIGTERM: não há o que encerrar"
else
  bad "watcher levou ${PARADA}s para sair depois do SIGTERM"
fi
if [[ $ORFAO -eq 1 ]]; then
  bad "watcher ficou órfão depois da etapa"
else
  ok "watcher encerrado sem deixar órfão"
fi

# --------------------------------------------------- 9b calendário de publicação
head_ "9b. Calendário de publicação"
python3 - <<'PYEOF' && ok "dias úteis, feriados e exceções" || bad "calendário"
import sys
from datetime import date
sys.path.insert(0, "scripts")
from schedule import avaliar, feriados_br, pascoa

# Páscoa: âncora dos feriados móveis. Valores conferidos contra calendário.
assert pascoa(2026) == date(2026, 4, 5), pascoa(2026)
assert pascoa(2027) == date(2027, 3, 28), pascoa(2027)

f26 = feriados_br(2026)
assert f26[date(2026, 9, 7)] == "Independência"
assert date(2026, 4, 3) in f26, "Sexta-feira Santa de 2026"
assert date(2026, 2, 17) in f26, "Carnaval de 2026"
assert date(2026, 6, 4) in f26, "Corpus Christi de 2026"
assert date(2026, 11, 20) in f26, "Consciência Negra"

padrao = {"weekdays": [1,2,3,4,5], "holidays": "BR",
          "skip_dates": [], "force_dates": []}
assert avaliar(date(2026, 9, 4), padrao)[0] is True,  "sexta comum"
assert avaliar(date(2026, 9, 5), padrao)[0] is False, "sábado"
assert avaliar(date(2026, 9, 7), padrao)[0] is False, "feriado"
assert "Independência" in avaliar(date(2026, 9, 7), padrao)[1]
assert avaliar(date(2026, 9, 8), padrao)[0] is True,  "terça depois do feriado"

# force_dates vence feriado e fim de semana; skip_dates vence dia útil.
forcado = {**padrao, "force_dates": ["2026-09-07", "2026-09-05"]}
assert avaliar(date(2026, 9, 7), forcado)[0] is True
assert avaliar(date(2026, 9, 5), forcado)[0] is True
pulado = {**padrao, "skip_dates": ["2026-09-08"]}
assert avaliar(date(2026, 9, 8), pulado)[0] is False

# Quem clonar pode querer publicar todo dia, ou ignorar feriados brasileiros.
todo_dia = {**padrao, "weekdays": [1,2,3,4,5,6,7], "holidays": None}
assert avaliar(date(2026, 9, 5), todo_dia)[0] is True, "sábado liberado"
assert avaliar(date(2026, 9, 7), todo_dia)[0] is True, "feriado ignorado"
print("    Páscoa, feriados móveis, fim de semana e exceções conferidos")
PYEOF

# O feriado não pode fazer a notícia sumir: o dia seguinte tem de cobri-lo.
python3 - <<'PYEOF' && ok "dia pulado é coberto pela janela seguinte" || bad "notícia perdida no feriado"
import pathlib, shutil, sys, tempfile
from datetime import date
sys.path.insert(0, "scripts")
import window

EP = pathlib.Path("episodes")
abrigo = tempfile.mkdtemp()
for p in EP.glob("*.md"):
    shutil.move(str(p), abrigo)
try:
    # Sexta 04/09 cobriu até quinta 03/09. Segunda 07/09 é feriado.
    linhas = ["---", "date: 2026-09-04", "window_start: 2026-09-03",
              "window_end: 2026-09-03", "title: t", "---", "", "x"]
    (EP / "2026-09-04.md").write_text(chr(10).join(linhas) + chr(10),
                                      encoding="utf-8")
    r = window.compute(date(2026, 9, 8))       # terça seguinte
    assert str(r["start"]) == "2026-09-04", r
    assert str(r["end"]) == "2026-09-07", r    # inclui o feriado
    assert r["days"] == 4, r
    print(f"    terça cobre {r['start']} a {r['end']} — o feriado entra")
finally:
    for p in EP.glob("*.md"):
        p.unlink()
    for p in pathlib.Path(abrigo).glob("*.md"):
        shutil.move(str(p), EP)
    shutil.rmtree(abrigo, ignore_errors=True)
PYEOF

# Folga planejada (19/12): de 24/12/2026 a 03/01/2027 são 12 dias entre a última
# notícia coberta e a volta. O teto de 7 dias da janela existe para parada que
# ninguém planejou e perderia 23 a 27/12; e nove fios expirariam sem que houvesse
# um episódio sequer para dar marco a eles. Folga é o trecho seguido sem episódio
# que tem data em skip_dates; fim de semana e feriado sozinhos não são folga.
python3 - <<'PYEOF' && ok "folga planejada não encolhe a janela da volta nem expira fio" || bad "folga planejada"
import json, pathlib, shutil, sys, tempfile
from datetime import date, timedelta
sys.path.insert(0, "scripts")
import estudio, expira_fios, schedule, window

tmp = pathlib.Path(tempfile.mkdtemp())
EP = pathlib.Path("episodes")
abrigo = tempfile.mkdtemp()
for p in EP.glob("*.md"):
    shutil.move(str(p), abrigo)
original = schedule.CONFIG
schedule.CONFIG = tmp / "schedule.json"

def agenda(*pulados):
    schedule.CONFIG.write_text(json.dumps({"weekdays": [1, 2, 3, 4, 5], "holidays": "BR",
                                           "skip_dates": list(pulados), "force_dates": []}))

def ultimo(dia, cobriu):
    for p in EP.glob("*.md"):
        p.unlink()
    (EP / f"{dia}.md").write_text(f"---\ndate: {dia}\nwindow_start: {cobriu}\n"
                                  f"window_end: {cobriu}\ntitle: t\n---\n\nx\n", encoding="utf-8")

RECESSO = ["2026-12-24", "2026-12-28", "2026-12-29", "2026-12-30", "2026-12-31"]
VOLTA = date(2027, 1, 4)
FIO = ("# Fios\n\n---\n\n## F-001 · Parado\n- aberto: 2026-12-04 (ep. 70)\n- pergunta: sai?\n"
       "- marcos:\n- situação: aberto\n- rever até: 2027-03-31\n")
try:
    agenda()
    assert schedule.folgas() == set(), "fim de semana e feriado não são folga"
    ultimo("2026-12-23", "2026-12-22")
    r = window.compute(VOLTA)
    assert r["clamped"] and r["days"] == 7, ("sem folga marcada o teto vale", r)

    agenda(*RECESSO)
    assert schedule.folgas() == {date(2026, 12, 24) + timedelta(days=i) for i in range(11)}, schedule.folgas()
    r = window.compute(VOLTA)
    assert (str(r["start"]), str(r["end"]), r["days"], r["clamped"]) == \
        ("2026-12-23", "2027-01-03", 12, False), r

    # Falhou o último episódio antes da folga: o dia dele também entra.
    ultimo("2026-12-22", "2026-12-21")
    r = window.compute(VOLTA)
    assert (str(r["start"]), r["days"], r["clamped"]) == ("2026-12-22", 13, False), r

    # Parada longa que não foi planejada, emendada na folga: o teto continua.
    ultimo("2026-12-11", "2026-12-10")
    r = window.compute(VOLTA)
    assert (str(r["start"]), r["clamped"]) == ("2026-12-17", True), r

    fios = tmp / "memoria" / "fios.md"
    fios.parent.mkdir()
    fios.write_text(FIO, encoding="utf-8")
    assert expira_fios.expira(fios, VOLTA) == [], "31 dias, 11 deles de folga: ainda não"
    assert expira_fios.expira(fios, date(2027, 1, 13)) == [], "29 dias fora a folga"
    assert expira_fios.expira(fios, date(2027, 1, 14)) == ["F-001"], "30 dias fora a folga"
    c = (tmp / "memoria" / "fios-expirados" / "2027.md").read_text(encoding="utf-8")
    assert "sem marco desde 2026-12-04 (30 dias, fora 11 de folga)" in c, c
    agenda()
    fios.write_text(FIO, encoding="utf-8")
    assert expira_fios.expira(fios, VOLTA, simular=True) == ["F-001"], "sem folga, 31 dias expiram"

    agenda(*RECESSO)
    assert estudio.folga(schedule.avaliar(date(2026, 12, 24))[1]) == "recesso do programa"
    assert estudio.folga(schedule.avaliar(date(2026, 12, 25))[1]) == "feriado de Natal"
    assert estudio.folga(schedule.avaliar(date(2026, 12, 26))[1]) == "sábado"

    # O aviso de férias do site: as datas vão no ultimo.json até 14 dias antes,
    # e a página compara com o dia de hoje. Ponte de um dia não é férias.
    FERIAS = {"de": "2026-12-24", "ate": "2027-01-03", "volta": "2027-01-04"}
    for dia in ("2026-12-21", "2026-12-22", "2026-12-23"):
        assert estudio.agenda(dia)["ferias"] == FERIAS, (dia, estudio.agenda(dia))
    assert estudio.agenda("2026-12-04")["ferias"] is None, "cedo demais"
    assert estudio.agenda("2027-01-04")["ferias"] is None, "a equipe já voltou"
    agenda("2026-12-24")
    assert estudio.agenda("2026-12-23")["ferias"] is None, "véspera de Natal sozinha é emenda"
    print("    12 dias cobertos na volta; fio conta 30 dias fora a folga; site diz recesso e férias")
finally:
    schedule.CONFIG = original
    for p in EP.glob("*.md"):
        p.unlink()
    for p in pathlib.Path(abrigo).glob("*.md"):
        shutil.move(str(p), EP)
    shutil.rmtree(abrigo, ignore_errors=True)
    shutil.rmtree(tmp, ignore_errors=True)
PYEOF

# O estúdio nas férias, pelo motor de cena de verdade, com a última gravação em
# 23/12. Fora das datas, tudo como sempre; e a capa tem a faixa, escondida.
if command -v node >/dev/null 2>&1; then
  MOTOR="$(mktemp -d)"; cp site/estudio/motor.js site/estudio/planta.js "$MOTOR/"
  echo '{"type":"module"}' > "$MOTOR/package.json"
  cat > "$MOTOR/t.js" <<'JS'
import { readFileSync } from "node:fs";
import { criaMotor, msDe } from "./motor.js";
const le = n => JSON.parse(readFileSync(process.argv[2] + "/site/estudio/" + n));
const dia = le("ultimo.json");
dia.data = "2026-12-23";
dia.agenda = { gravacao: "05:00", repescagem: ["06:00", "07:00"], vigia: "07:30", noite: "19:00",
  proximos: ["2027-01-04", "2027-01-05"],
  folgas: Object.fromEntries(["2026-12-24", "2026-12-25", "2026-12-26", "2027-01-03"].map(d => [d, "recesso do programa"])),
  ferias: { de: "2026-12-24", ate: "2027-01-03", volta: "2027-01-04" } };
const q = (m, d, h) => m.quadro(msDe(d, h));
const m = criaMotor(le("elenco.json"), dia), falhas = [];
for (const [d, h] of [["2026-12-24", "00:01"], ["2026-12-26", "14:00"], ["2027-01-03", "23:59"]]) {
  const x = q(m, d, h);
  if (x.rotulo !== "FÉRIAS" || x.placa !== "A equipe volta segunda, 04/01, às 05:00" || !x.estado.includes("“férias”")) falhas.push(`${d} ${h}: ${x.rotulo} / ${x.placa} / ${x.estado}`);
}
for (const [d, h, r] of [["2026-12-23", "14:00", "DIA"], ["2026-12-23", "23:59", "NOITE"], ["2027-01-04", "00:01", "NOITE"], ["2027-01-04", "05:10", "GRAVANDO"]])
  if (q(m, d, h).rotulo !== r) falhas.push(`${d} ${h}: ${q(m, d, h).rotulo}, e não ${r}`);
delete dia.agenda.ferias;      // dados antigos, sem o campo: folga de sempre
const a = q(criaMotor(le("elenco.json"), dia), "2026-12-25", "14:00");
if (a.rotulo !== "FOLGA" || !a.placa.includes("segunda, 04/01")) falhas.push(`sem o campo: ${a.rotulo} / ${a.placa}`);
console.log(falhas.join("; ") || "ok");
JS
  FER="$(node "$MOTOR/t.js" "$PWD" 2>&1 | tail -3)"; rm -rf "$MOTOR"
else
  FER="ok"; echo "    (sem node: motor do estúdio não conferido)"
fi
if [[ "$FER" == "ok" ]] && grep -q '<aside class="ferias gutter" id="ferias"[^>]* hidden>' site/index.html \
    && grep -q 'ferias((d.agenda || {}).ferias)' site/capa/capa.js; then
  ok "site avisa as férias só entre o primeiro e o último dia, e some na volta"
else
  bad "aviso de férias no site: $FER"
fi

# Os registros de acesso do site somem em 7 dias e o tráfego do GitHub, em 14, e
# os dois só eram lidos no fim de um episódio: a folga de 12 dias abriria um
# buraco. Dia sem episódio também lê. Os dois scripts são trocados por dublês,
# porque os de verdade iriam à rede com o .env copiado.
DUBLE="$(mktemp -d)"; cp scripts/acessos_site.py scripts/trafego_github.py "$DUBLE/"
echo 'print("DUBLE acessos")' > scripts/acessos_site.py
echo 'print("DUBLE trafego")' > scripts/trafego_github.py
rm -f logs/2026-08-23.log
ACESSOS_SITE=1 TRAFEGO_GITHUB=1 bash scripts/run_episode.sh --date 2026-08-23 --dry-run >/dev/null 2>&1
FOLGA_SECO="$(cat logs/2026-08-23.log 2>/dev/null)"; rm -f logs/2026-08-23.log
ACESSOS_SITE=0 TRAFEGO_GITHUB=0 bash scripts/run_episode.sh --date 2026-08-23 >/dev/null 2>&1
FOLGA_OFF="$(cat logs/2026-08-23.log 2>/dev/null)"; rm -f logs/2026-08-23.log
ACESSOS_SITE=1 TRAFEGO_GITHUB=1 bash scripts/run_episode.sh --date 2026-08-23 >/dev/null 2>&1; FOLGA_RC=$?
FOLGA_ON="$(cat logs/2026-08-23.log 2>/dev/null)"; rm -f logs/2026-08-23.log
echo 'raise SystemExit(1)' > scripts/acessos_site.py
ACESSOS_SITE=1 TRAFEGO_GITHUB=0 bash scripts/run_episode.sh --date 2026-08-23 >/dev/null 2>&1; FOLGA_RC2=$?
rm -f logs/2026-08-23.log
cp "$DUBLE/acessos_site.py" "$DUBLE/trafego_github.py" scripts/; rm -rf "$DUBLE"
if [[ $FOLGA_RC -eq 0 && $FOLGA_RC2 -eq 0 && "$FOLGA_ON" == *"Nada a fazer"* \
      && "$FOLGA_ON" == *"DUBLE acessos"* && "$FOLGA_ON" == *"DUBLE trafego"* \
      && "$FOLGA_OFF" == *"Nada a fazer"* && "$FOLGA_OFF" != *"DUBLE"* \
      && "$FOLGA_SECO" == *"Nada a fazer"* && "$FOLGA_SECO" != *"DUBLE"* ]]; then
  ok "dia sem episódio também guarda os acessos do site e o tráfego do GitHub"
else
  bad "acessos em dia sem episódio — rc $FOLGA_RC/$FOLGA_RC2, ligado: ${FOLGA_ON:0:200} / seco: ${FOLGA_SECO:0:120}"
fi

# O launchd tem de disparar exatamente nos dias de config/schedule.json.
python3 - <<'PYEOF' && ok "launchd e schedule.json concordam nos dias" || bad "launchd diverge do schedule"
import json, os, pathlib, plistlib, sys
cfg = json.loads(pathlib.Path("config/schedule.json").read_text(encoding="utf-8"))
esperados = set(cfg.get("weekdays") or [1,2,3,4,5])
plist = pathlib.Path(os.path.expanduser("~/Library/LaunchAgents/com.camps.campscast.plist"))
if not plist.exists():
    print("    (agendamento não instalado — checagem pulada)")
    raise SystemExit(0)
d = plistlib.loads(plist.read_bytes())
achados = {e["Weekday"] for e in d["StartCalendarInterval"]}
assert achados == esperados, f"plist dispara em {sorted(achados)}, config diz {sorted(esperados)}"
print(f"    dias {sorted(achados)} em ambos")
PYEOF

# ------------------------------------------------------- 10 assinatura AWS S3
head_ "10. Upload S3 (assinatura SigV4, sem AWS CLI)"
python3 - <<'PYEOF' && ok "SigV4: vetor oficial da AWS, encoding e requisição canônica" || bad "SigV4"
import sys
sys.path.insert(0, "scripts")
from s3 import (Credentials, S3Error, authorization_header, canonical_request,
                signing_key, uri_encode)

# Vetor de teste publicado pela AWS na documentação do SigV4. Valida a cadeia
# HMAC inteira (data -> região -> serviço -> aws4_request), que é a parte mais
# fácil de errar e a mais difícil de depurar contra o S3 de verdade.
k = signing_key("wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY",
                "20150830", "us-east-1", "iam")
assert k.hex() == "c4afb1cc5771d871763a393e44b703571b55cc28424d1a5e86da6ed3c154a4b9", k.hex()

# Percent-encoding do SigV4: maiúsculas, e ~ - _ . nunca escapados.
assert uri_encode("audio/2026-08-24.mp3", encode_slash=False) == "audio/2026-08-24.mp3"
assert uri_encode("a b") == "a%20b"
assert uri_encode("a/b") == "a%2Fb"
assert uri_encode("a/b", encode_slash=False) == "a/b"
assert uri_encode("~-_.") == "~-_."
assert uri_encode("ção") == "%C3%A7%C3%A3o"        # UTF-8, dois bytes por char

# Requisição canônica: cabeçalhos minúsculos, ordenados, valores normalizados.
creq, signed = canonical_request(
    "PUT", "/feed.xml", "",
    {"Host": "b.s3.us-east-1.amazonaws.com", "X-Amz-Date": "20260824T000000Z",
     "Content-Type": "application/rss+xml", "x-amz-content-sha256": "abc"},
    "abc")
assert signed == "content-type;host;x-amz-content-sha256;x-amz-date", signed
linhas = creq.split("\n")
assert linhas[0] == "PUT", linhas
assert linhas[1] == "/feed.xml", linhas
assert linhas[2] == "", "query string vazia deve virar linha vazia"
assert linhas[3:7] == [
    "content-type:application/rss+xml",
    "host:b.s3.us-east-1.amazonaws.com",
    "x-amz-content-sha256:abc",
    "x-amz-date:20260824T000000Z",
], linhas
# O bloco de cabeçalhos termina em \n e o join acrescenta outra: a linha em
# branco entre os cabeçalhos e a lista de assinados é exigida pela especificação.
assert linhas[7] == "", "falta a linha em branco depois dos cabeçalhos"
assert linhas[8] == signed
assert linhas[9] == "abc"
assert len(linhas) == 10, linhas

# Espaços internos colapsam, conforme a especificação.
creq2, _ = canonical_request("PUT", "/x", "", {"a": "  1   2  "}, "h")
assert "a:1 2\n" in creq2, creq2

# A assinatura precisa ser determinística para as mesmas entradas.
c = Credentials("AKIDEXAMPLE", "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY")
a1 = authorization_header(c, "us-east-1", "20260824T000000Z", "20260824", creq, signed)
a2 = authorization_header(c, "us-east-1", "20260824T000000Z", "20260824", creq, signed)
assert a1 == a2
assert a1.startswith("AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20260824/us-east-1/s3/aws4_request")
assert f"SignedHeaders={signed}" in a1
# Trocar qualquer entrada tem de mudar a assinatura.
a3 = authorization_header(c, "sa-east-1", "20260824T000000Z", "20260824", creq, signed)
assert a3 != a1
print("    vetor AWS confere; encoding e canonical request corretos")
PYEOF

# Bucket com ponto no nome quebra HTTPS no endereço virtual do S3 — tem de ser
# recusado antes da requisição, não virar erro de certificado confuso.
python3 - <<'PYEOF' && ok "recusa bucket com ponto no nome" || bad "bucket com ponto deveria ser recusado"
import sys
sys.path.insert(0, "scripts")
from s3 import Credentials, S3Error, put_object
try:
    put_object("meu.bucket", "k", b"x", "text/plain",
               region="us-east-1", creds=Credentials("A", "B"))
except S3Error as e:
    assert "ponto no nome" in str(e), e
else:
    raise AssertionError("deveria ter recusado")
PYEOF

# Sem bucket ou sem credenciais, o upload é pulado — nunca explode.
python3 - <<'PYEOF' && ok "publish pula o upload sem bucket ou sem credenciais" || bad "publish deveria pular o upload"
import os, sys
sys.path.insert(0, "scripts")
import publish

os.environ["S3_BUCKET"] = ""
assert publish.upload("2026-08-24", {"base_url": "https://x"}) is False

# Com bucket mas sem credencial nenhuma, também pula em vez de estourar.
os.environ["S3_BUCKET"] = "bucket-de-teste"
os.environ["AWS_ACCESS_KEY_ID"] = ""
os.environ["AWS_SECRET_ACCESS_KEY"] = ""
os.environ["AWS_PROFILE"] = "perfil-que-nao-existe-campscast"
assert publish.upload("2026-08-24", {"base_url": "https://x"}) is False
PYEOF

# A AWS CLI não pode voltar a ser pré-requisito.
if grep -qE '(shutil\.which\("aws"\)|subprocess.*"aws")' scripts/publish.py; then
  bad "publish.py voltou a depender da AWS CLI"
else
  ok "publish.py não depende da AWS CLI"
fi

# As policies geradas precisam referenciar o bucket real: ARN divergente é o
# que produz o "Policy has invalid resource" do console.
python3 - <<'PYEOF' && ok "policies geradas usam o bucket configurado" || bad "policies com bucket errado"
import json, sys
sys.path.insert(0, "scripts")
from s3 import bucket_policy, iam_policy, resolve_bucket

bucket = resolve_bucket(None)
assert bucket, "S3_BUCKET não resolvido a partir do .env"
assert "SEU-BUCKET" not in json.dumps(bucket_policy(bucket))

bp = bucket_policy("meu-bucket")
recursos = bp["Statement"][0]["Resource"]
assert recursos == [
    "arn:aws:s3:::meu-bucket/feed.xml",
    "arn:aws:s3:::meu-bucket/estado.json",
    "arn:aws:s3:::meu-bucket/cover.jpg",
    "arn:aws:s3:::meu-bucket/audio/*",
    "arn:aws:s3:::meu-bucket/referencias/*",
    "arn:aws:s3:::meu-bucket/capas/*",
], recursos
assert all(r.startswith("arn:aws:s3:::") for r in recursos), "ARN mal formado"
assert not any("s3://" in r for r in recursos), "ARN não usa esquema s3://"
assert bp["Statement"][0]["Principal"] == "*"
assert bp["Statement"][0]["Action"] == "s3:GetObject", "leitura apenas"

ip = iam_policy("meu-bucket")
assert ip["Statement"][0]["Action"] == "s3:PutObject", "upload só escreve"
assert ip["Statement"][0]["Resource"] == "arn:aws:s3:::meu-bucket/*"
assert "Principal" not in ip["Statement"][0], "policy de IAM não leva Principal"
# Registros de acesso (20/11): só listar e ler, só no bucket deles.
leitura = {st["Sid"]: st for st in ip["Statement"][1:]}
assert leitura["ListaOsRegistrosDeAcesso"]["Action"] == "s3:ListBucket"
assert leitura["ListaOsRegistrosDeAcesso"]["Resource"] == "arn:aws:s3:::meu-bucket-registros"
assert leitura["LeOsRegistrosDeAcesso"]["Action"] == "s3:GetObject"
assert leitura["LeOsRegistrosDeAcesso"]["Resource"] == "arn:aws:s3:::meu-bucket-registros/*"
assert not any("Put" in st["Action"] or "Delete" in st["Action"] for st in ip["Statement"][1:])
print(f"    bucket resolvido do .env: {bucket}")
PYEOF

# Placeholder em comando de shell é inofensivo (o leitor substitui e vê o erro
# na hora). Dentro de um bloco JSON de policy, não: gera o "Policy has invalid
# resource", que não diz o que houve. Esse é o caso que o teste veda.
python3 - <<'PYEOF' && ok "nenhuma policy JSON na doc com placeholder" || bad "policy JSON com placeholder"
import pathlib, re, sys
doc = pathlib.Path("docs/setup-s3.md").read_text(encoding="utf-8")
for bloco in re.findall(r"```json\n(.*?)```", doc, re.S):
    if "arn:aws:s3:::" in bloco and "SEU-BUCKET" in bloco:
        print("    bloco problemático:", bloco.strip()[:80])
        sys.exit(1)
PYEOF

# s3.py roda como script além de biblioteca: sozinho, precisa ler o .env por
# conta própria — antes só o publish.py fazia isso, e o CLI ficava sem credencial.
python3 - <<'PYEOF' && ok "s3.py lê o .env quando roda como script" || bad "s3.py não carrega o .env"
import os, pathlib, sys, tempfile
sys.path.insert(0, "scripts")
import s3

original = s3.ROOT
tmp = pathlib.Path(tempfile.mkdtemp())
(tmp / ".env").write_text(
    "# comentário\nAWS_ACCESS_KEY_ID=AKIDOENV\n"
    'AWS_SECRET_ACCESS_KEY="segredo-do-env"\n', encoding="utf-8")
for k in ("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "AWS_SESSION_TOKEN"):
    os.environ.pop(k, None)
try:
    s3.ROOT = tmp
    c = s3.load_credentials()
    assert c.access_key == "AKIDOENV", c.access_key
    assert c.secret_key == "segredo-do-env", c.secret_key   # aspas removidas

    # Ambiente explícito continua vencendo o .env.
    os.environ["AWS_ACCESS_KEY_ID"] = "DO-AMBIENTE"
    os.environ["AWS_SECRET_ACCESS_KEY"] = "s"
    assert s3.load_credentials().access_key == "DO-AMBIENTE"
finally:
    s3.ROOT = original
    for k in ("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY"):
        os.environ.pop(k, None)
PYEOF

# Coerência entre S3_PREFIX e base_url: divergência gera feed apontando para
# objetos inexistentes, e isso só apareceria no app do ouvinte.
python3 - <<'PYEOF' && ok "recusa S3_PREFIX incoerente com base_url" || bad "coerência de prefixo"
import os, sys
sys.path.insert(0, "scripts")
import publish

os.environ["S3_BUCKET"] = "campscast"
os.environ["AWS_ACCESS_KEY_ID"] = "AKIDEXAMPLE"
os.environ["AWS_SECRET_ACCESS_KEY"] = "segredo"

# Prefixo declarado, base_url sem ele -> tem de recusar antes de subir nada.
os.environ["S3_PREFIX"] = "podcast"
assert publish.upload("2026-08-24", {
    "base_url": "https://campscast.s3.us-east-1.amazonaws.com"}) is False

# Prefixo e base_url coerentes: passa da checagem (falha depois, na rede).
os.environ["S3_PREFIX"] = ""
show = {"base_url": "https://campscast.s3.us-east-1.amazonaws.com"}
PYEOF

# O feed publicado precisa apontar para o bucket configurado.
python3 - <<'PYEOF' && ok "show.json e .env descrevem o mesmo destino" || bad "show.json e .env divergem"
import json, pathlib, re, sys

show = json.loads(pathlib.Path("config/show.json").read_text(encoding="utf-8"))
base = show["base_url"].rstrip("/")
assert not base.startswith("https://exemplo.invalid"), "base_url ainda é de exemplo"

env = pathlib.Path(".env")
if env.exists():
    vals = dict(
        ln.split("=", 1) for ln in env.read_text(encoding="utf-8").splitlines()
        if "=" in ln and not ln.strip().startswith("#")
    )
    bucket = vals.get("S3_BUCKET", "").strip()
    prefix = vals.get("S3_PREFIX", "").strip().strip("/")
    if bucket:
        assert bucket in base, f"base_url {base} não menciona o bucket {bucket}"
        if prefix:
            assert base.endswith(prefix), f"base_url não termina no prefixo {prefix}"
    # A capa referenciada no feed precisa estar sob a mesma base.
    assert show["cover_url"].startswith(base), "cover_url fora da base_url"
print(f"    {base}")
PYEOF

# set_base_url só grava se o domínio já servir os arquivos. Trocar antes disso
# publica um feed cujos episódios apontam para o nada — e depois da submissão
# aos diretórios isso vira download falhando em silêncio no app do ouvinte.
OUT_BU="$(python3 scripts/set_base_url.py https://dominio-que-nao-existe-campscast.invalid --dry-run 2>&1 || true)"
if [[ "$OUT_BU" == *"Não gravei nada"* ]]; then
  ok "set_base_url recusa domínio que não responde"
else
  bad "set_base_url deveria recusar domínio inexistente"
fi
python3 - <<'PYEOF' && ok "set_base_url exige https" || bad "set_base_url deveria exigir https"
import subprocess, sys
r = subprocess.run([sys.executable, "scripts/set_base_url.py", "http://campscast.com.br"],
                   capture_output=True, text=True)
assert r.returncode == 2, r.returncode
assert "https" in r.stderr
PYEOF
python3 -c "
import json,pathlib,sys
s=json.loads(pathlib.Path('config/show.json').read_text(encoding='utf-8'))
sys.exit(0 if s['base_url'].startswith('https://') else 1)"   && ok "base_url do projeto usa https" || bad "base_url não usa https"

# ----------------------------------------------------- 11 precedência do .env
head_ "11. Precedência de variáveis (.env vs ambiente)"
# Um CLAUDE_BIN no .env não pode sobrescrever o que veio do ambiente: era assim
# que um teste com CLI falso acabava chamando o Claude de verdade.
ENV_BAK=""
if [[ -f .env ]]; then ENV_BAK="$(mktemp)"; cp .env "$ENV_BAK"; fi
printf 'CLAUDE_BIN=/bin/echo\n' >> .env

STUB_DIR="$(mktemp -d)"
printf '#!/bin/sh\necho "STUB-VENCEU"\nexit 1\n' > "$STUB_DIR/claude"
chmod +x "$STUB_DIR/claude"
OUT_PREC="$(CLAUDE_BIN="$STUB_DIR/claude" bash scripts/run_episode.sh \
             --date 2026-08-25 --only research 2>&1 || true)"
rm -rf "$STUB_DIR"
if [[ -n "$ENV_BAK" ]]; then mv "$ENV_BAK" .env; else rm -f .env; fi
rm -f logs/2026-08-25.log

if [[ "$OUT_PREC" == *"STUB-VENCEU"* ]]; then
  ok "variável do ambiente vence o .env"
else
  bad "o .env sobrescreveu uma variável passada no ambiente"
fi

# Um .env em branco não pode virar CLAUDE_BIN vazio nem quebrar o parse.
if grep -qE '^\s*CLAUDE_BIN=' .env.example 2>/dev/null; then
  bad ".env.example define CLAUDE_BIN sem comentário — é armadilha"
else
  ok ".env.example deixa CLAUDE_BIN comentado"
fi

# ------------------------------------------------- 12 métricas de áudio
head_ "12. Métricas de áudio (ganho e codec)"
# Dois bugs achados comparando MacBook e iPhone gravando o mesmo minuto:
#  - o limiar de silêncio era absoluto (-50 dBFS), então o aparelho de ganho
#    maior era julgado "sem silêncio" só por amplificar mais;
#  - o codec era adivinhado pelo bitrate, e ALAC mono de 16 bits comprime tanto
#    que caía abaixo do corte e era rotulado "com perdas".
AUD_DIR="$(mktemp -d)"
python3 - "$AUD_DIR" <<'PY'
import math, random, struct, sys, wave, pathlib
saida = pathlib.Path(sys.argv[1])
TAXA = 44100
random.seed(7)

def escreve(caminho, ganho_db, ruido=40, silencio_s=4, dur_s=12):
    g = 10 ** (ganho_db / 20)
    quadros = []
    for i in range(TAXA * dur_s):
        t = i / TAXA
        r = random.gauss(0, ruido)              # piso constante
        if t > silencio_s:                      # silêncio, depois "fala"
            fase = 2 * math.pi * 180 * t
            voz = 4000 * math.sin(fase) * (0.6 + 0.4 * math.sin(2 * math.pi * 3 * t))
        else:
            voz = 0.0
        v = max(-32000, min(32000, int((voz + r) * g)))
        quadros.append(v)
    with wave.open(str(caminho), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(TAXA)
        w.writeframes(b"".join(struct.pack("<h", v) for v in quadros))

escreve(saida / "baixo.wav", 0)
escreve(saida / "ruidoso.wav", 0, ruido=900)   # mesmo eco, S/R baixo
escreve(saida / "quase_tudo_fala.wav", 0, silencio_s=3, dur_s=33)
escreve(saida / "alto.wav", 14)    # mesmo conteúdo, 14 dB de ganho a mais
                                   # (piso vai a -44 dBFS, acima do antigo limiar fixo)
PY

# ALAC mono de 16 bits: bitrate baixo, mas sem perdas.
afconvert -f m4af -d alac "$AUD_DIR/baixo.wav" "$AUD_DIR/baixo.m4a" 2>/dev/null

MET="$(python3 - "$AUD_DIR" <<'PY'
import sys, pathlib
sys.path.insert(0, "scripts")
from audio_metrics import analisa
d = pathlib.Path(sys.argv[1])
b = analisa(d / "baixo.wav")
a = analisa(d / "alto.wav")
m = analisa(d / "baixo.m4a")
n = analisa(d / "ruidoso.wav")
q = analisa(d / "quase_tudo_fala.wav")
print(f"{b['silencio_s']:.1f} {a['silencio_s']:.1f} {b['snr']:.1f} {a['snr']:.1f} "
      f"{m['tipo_codec']} {m['taxa_bits']} {int(b['reverb_confiavel'])} "
      f"{int(n['reverb_confiavel'])} {n['snr']:.1f} {q['piso']:.1f}")
PY
)" || MET=""
read -r SIL_B SIL_A SNR_B SNR_A CODEC1 CODEC2 KBPS REV_OK REV_RUIM SNR_N PISO_Q <<< "$MET"
rm -rf "$AUD_DIR"

if [[ -z "$MET" ]]; then
  bad "analisa() falhou nos arquivos sintéticos"
else
  # O arquivo com mais ganho tem que achar silêncio igual ao outro.
  if awk -v a="$SIL_A" 'BEGIN{exit !(a >= 1.5)}'; then
    ok "silêncio detectado apesar do ganho maior (${SIL_A}s)"
  else
    bad "ganho maior escondeu o silêncio (${SIL_A}s contra ${SIL_B}s) — limiar absoluto"
  fi
  # S/R é uma razão: não pode mudar quando só o ganho muda.
  if awk -v x="$SNR_B" -v y="$SNR_A" 'BEGIN{exit !((x-y < 2) && (y-x < 2))}'; then
    ok "S/R não muda com o ganho (${SNR_B} contra ${SNR_A} dB)"
  else
    bad "S/R mudou só por causa do ganho (${SNR_B} contra ${SNR_A} dB)"
  fi
  # Reverberação medida com pouco S/R é ruído, não sala: precisa se declarar
  # não confiável. Somar ruído branco à mesma gravação levava a estimativa de
  # 0,48s para 0,95s sem que a sala mudasse.
  if [[ "$REV_OK" == "1" && "$REV_RUIM" == "0" ]]; then
    ok "reverberação se declara não confiável com S/R baixo (${SNR_N} dB)"
  else
    bad "reverberação não distingue S/R alto de baixo (${REV_OK}/${REV_RUIM})"
  fi
  # Arquivo 90% falado: o piso tem que sair dos 3s de silêncio (-58 dBFS),
  # não das pausas entre palavras. Um limiar por percentil caía dentro da fala
  # e media a voz — deu -41,8 dBFS onde a sala estava a -54.
  if awk -v p="$PISO_Q" 'BEGIN{exit !(p < -50)}'; then
    ok "piso vem do trecho mais silencioso, não das pausas (${PISO_Q} dBFS)"
  else
    bad "piso medido nas pausas da fala (${PISO_Q} dBFS, esperado < -50)"
  fi
  # Sem silêncio, a dinâmica é contada a partir de um piso errado e acusa 0 dB
  # de variação numa fala expressiva. Não pode virar alarme.
  SEMSIL="$(python3 - <<'PYSIL'
import importlib.util, pathlib, sys
sys.path.insert(0, "scripts")
spec = importlib.util.spec_from_file_location("cr", "scripts/check_recording.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
falso = {"dinamica": 0.0, "piso_confiavel": False, "snr": 7.0, "piso": -29.5,
         "fala": -22.1, "pico": -4.6, "clipes": 0, "crista": 20.3, "reverb": 0.7,
         "reverb_confiavel": False, "silencio_s": 0.0, "taxa_bits": 1440,
         "tipo_codec": "sem perdas", "duracao": 115.0}
avisos = " ".join(txt for _, txt in m.veredito(falso))
print("limpo" if "ganho automático" not in avisos else "alarme falso")
PYSIL
)" || SEMSIL="falhou"
if [[ "$SEMSIL" == "limpo" ]]; then
  ok "dinâmica não vira alarme quando o piso não é confiável"
else
  bad "alarme de ganho automático com piso não confiável ($SEMSIL)"
fi
  # Exportar a mesma gravação duas vezes dá contêineres com metadados
  # diferentes: tamanho igual ao byte, hash de arquivo diferente, áudio igual.
  # Só o PCM denuncia, e amostra repetida entra no treino com peso dobrado.
  DUP="$(python3 - <<'PYDUP'
import sys, pathlib, shutil, struct, wave, random, tempfile, importlib.util
sys.path.insert(0, "scripts")
spec = importlib.util.spec_from_file_location("pvs", "scripts/prep_voice_samples.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
d = pathlib.Path(tempfile.mkdtemp())
def grava(nome, semente):
    random.seed(semente)
    q = b"".join(struct.pack("<h", random.randint(-9000, 9000)) for _ in range(44100))
    with wave.open(str(d / nome), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(44100); w.writeframes(q)
grava("a.wav", 1); grava("outro.wav", 2)
shutil.copy(d / "a.wav", d / "copia.wav")
a, b = m._impressao(d / "a.wav"), m._impressao(d / "copia.wav")
c = m._impressao(d / "outro.wav")
shutil.rmtree(d)
print("ok" if a == b and a != c else "falhou")
PYDUP
)" || DUP="erro"
if [[ "$DUP" == "ok" ]]; then
  ok "duplicata é detectada pelo áudio, não pelo arquivo"
else
  bad "detector de duplicata não distingue cópia de original ($DUP)"
fi
  # O afinfo descreve PCM como "Int16" ou "Float32", sem "lpcm". Em 18/10 a
  # gravação do MV7+ (WAV Float32) saiu como "com perdas", e todo WAV de 16 bits
  # sairia igual. Quem decide é o nome do codec, então os dois têm de passar.
  PCM="$(python3 - <<'PYPCM'
import sys, struct, wave, tempfile, pathlib, subprocess
sys.path.insert(0, "scripts")
from audio_metrics import taxa_de_bits
d = pathlib.Path(tempfile.mkdtemp())
with wave.open(str(d / "i16.wav"), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(48000)
    w.writeframes(struct.pack("<h", 1000) * 48000)
subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEF32@48000", str(d / "i16.wav"), str(d / "f32.wav")], check=True)
tipos = [taxa_de_bits(d / n)[1] for n in ("i16.wav", "f32.wav")]
print("ok" if tipos == ["sem perdas", "sem perdas"] else f"falhou {tipos}")
PYPCM
)" || PCM="erro"
  if [[ "$PCM" == "ok" ]]; then
    ok "WAV Int16 e Float32 reconhecidos como sem perdas"
  else
    bad "PCM rotulado errado pelo nome do codec ($PCM)"
  fi
  # Voz sintética não faz pausa de 2s: exigir isso mede fala e achata o piso.
  # Com o arquivo sintético (4s de silêncio + tom), pedir 0,5s e pedir 2s têm
  # que dar o mesmo piso; o que não pode é a exigência longa piorar a medida.
  PAUSA="$(python3 - <<'PYPAUSA'
import sys, math, struct, wave, random, tempfile, pathlib
sys.path.insert(0, "scripts")
from audio_metrics import analisa
d = pathlib.Path(tempfile.mkdtemp())
random.seed(11)
TAXA = 44100
q = []
for i in range(TAXA * 10):
    t = i / TAXA
    voz = 0.0 if (t % 2.0) < 0.6 else 4000 * math.sin(2 * math.pi * 180 * t)
    q.append(max(-32000, min(32000, int(voz + random.gauss(0, 40)))))
caminho = d / "curto.wav"
with wave.open(str(caminho), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(TAXA)
    w.writeframes(b"".join(struct.pack("<h", v) for v in q))
curto = analisa(caminho, pausa_min=0.5)["piso"]
longo = analisa(caminho, pausa_min=2.0)["piso"]
print("ok" if curto < longo - 5 else f"falhou curto={curto:.1f} longo={longo:.1f}")
PYPAUSA
)" || PAUSA="erro"
if [[ "$PAUSA" == "ok" ]]; then
  ok "--pausa curta acha o piso onde a pausa longa não cabe"
else
  bad "pausa curta não melhora a medida em áudio sem silêncio longo ($PAUSA)"
fi
  # ALAC é sem perdas mesmo saindo abaixo de 400 kbps.
  if [[ "$CODEC1 $CODEC2" == "sem perdas" ]]; then
    ok "ALAC reconhecido como sem perdas (${KBPS} kbps)"
  else
    bad "ALAC de ${KBPS} kbps rotulado '$CODEC1 $CODEC2' — corte por bitrate"
  fi
fi

# ------------------------------------------------ 13 monitor de gravação
head_ "13. Monitor de gravação"
# Não dá para testar captura de microfone offline, mas o que quebra sem microfone
# é o resto: as funções puras e o aviso sobre comparar dBFS entre aparelhos.
MON="$(python3 - <<'PYMON'
import importlib.util
spec = importlib.util.spec_from_file_location("mon", "scripts/monitor.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
erros = []
if m.percentil([], 0.5) != -120.0: erros.append("percentil vazio")
if m.percentil([-60, -50, -40], 0.5) != -50: erros.append("percentil mediana")
if m.relogio(125) != "02:05": erros.append("relogio")
if len(m.barra(-40)) != 30: erros.append("largura da barra")
if m.barra(-100) != chr(9617)*30: erros.append("barra no piso")
linhas = m.analisador([-12.0] + [-90.0]*7, [-12.0] + [-90.0]*7)
if len(linhas) != m.ALTURA + 2: erros.append("altura do analisador")
if linhas[0].count(chr(9608)) != 3: erros.append("banda alta não chega ao topo")
if chr(9608) in linhas[m.ALTURA - 1].replace(linhas[m.ALTURA-1][:4], "", 1)[4:]:
    erros.append("banda baixa acendeu coluna errada")
print(";".join(erros) if erros else "ok")
PYMON
)" || MON="import falhou"
if [[ "$MON" == "ok" ]]; then
  ok "funções do monitor conferem"
else
  bad "monitor: $MON"
fi
if grep -q "não descrevem o arquivo dela" scripts/monitor.py; then
  ok "monitor avisa que os dBFS não valem para outro aparelho"
else
  bad "monitor não avisa sobre comparar dBFS entre aparelhos"
fi
if grep -q "localizedName" scripts/monitor.swift; then
  ok "monitor identifica de qual microfone está lendo"
else
  bad "monitor não diz de qual microfone vêm os números"
fi
# Separar voz de ruído por nível é impossível; por banda funciona. Os casos
# abaixo são os medidos nas gravações reais: avião e moto sobem os graves e
# deixam a banda de voz intacta, e a fala faz o contrário.
CLS="$(python3 - <<'PYCLS'
import importlib.util
spec = importlib.util.spec_from_file_location("mon", "scripts/monitor.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
BG, BV = -70.9, -81.1                      # quarto calmo, calibração
casos = [
    ("silêncio",  [-70.9] * 20, [-81.1] * 20, False, False),
    ("fala",      [-31.2] * 20, [-37.8] * 20, True,  True),
    ("avião",     [-56.5] * 20, [-80.0] * 20, False, True),
    ("moto",      [-41.6] * 20, [-79.9] * 20, False, True),
]
erros = []
for nome, g, v, voz_esp, ruido_esp in casos:
    voz, ruido, _ = m.classifica(g, v, BG, BV)
    if voz != voz_esp or ruido != ruido_esp:
        erros.append(f"{nome}(voz={voz},ruido={ruido})")
print(";".join(erros) if erros else "ok")
PYCLS
)" || CLS="erro"
if [[ "$CLS" == "ok" ]]; then
  ok "voz e ruído externo separados por banda, não por nível"
else
  bad "classificação por banda errou: $CLS"
fi

# ------------------------------------------ 14 silêncio, velocidade, pronúncia
head_ "14. Silêncio entre episódios, velocidade e pronúncia"
# Sem folga no fim, o Spotify emenda um episódio no anterior e parece o mesmo.
# O silêncio é montado à mão a partir do cabeçalho real; precisa ter a duração
# pedida e ser lido como MP3 válido pelo mesmo parser do feed.
SIL="$(python3 - <<'PYSIL'
import importlib.util, pathlib, sys, tempfile
sys.path.insert(0, "scripts")
spec = importlib.util.spec_from_file_location("tts", "scripts/tts.py")
tts = importlib.util.module_from_spec(spec); spec.loader.exec_module(tts)
from publish import mp3_duration_seconds
erros = []
ref = bytes.fromhex("fffb90c4") + bytes(413)          # quadro mono 128 kbps 44,1 kHz
s = tts.silencio_mp3(ref, 1.0)
if len(s) != 38 * 417: erros.append(f"tamanho {len(s)}")
if s[:4] != bytes.fromhex("fffb90c4"): erros.append("cabeçalho")
if any(s[k:k+4] != s[:4] for k in range(0, len(s), 417)): erros.append("quadro fora do passo")
arq = pathlib.Path(tempfile.mkdtemp()) / "s.mp3"; arq.write_bytes(s * 3)
d = mp3_duration_seconds(arq)
if not d or abs(d - 3.0) > 0.1: erros.append(f"duração {d}")
if tts.silencio_mp3(b"nao sou mp3", 1.0) != b"": erros.append("formato desconhecido não degradou")
if tts.silencio_mp3(ref, 0) != b"": erros.append("zero segundos gerou quadros")
m = {"Anthropic": "Antrópic"}
if tts.aplica_pronuncia("A Anthropic e a Anthropics.", m) != "A Antrópic e a Anthropics.":
    erros.append("pronúncia não respeita palavra inteira")
print(";".join(erros) if erros else "ok")
PYSIL
)" || SIL="import falhou"
if [[ "$SIL" == "ok" ]]; then
  ok "silêncio MP3 com duração certa e pronúncia por palavra inteira"
else
  bad "silêncio/pronúncia: $SIL"
fi
# "Anthropic" saiu errado em 9 de 10 frases com a grafia original e certo em 10
# de 10 com "Anthrópic" (teste de 10/10, ouvido pelo autor em 18/10). A troca
# vive só na configuração; este teste impede que ela suma sem ninguém ver.
PRON_REAL="$(python3 -c "
import sys; sys.path.insert(0, 'scripts'); import tts
print(tts.aplica_pronuncia('a Anthropic e a IA', tts.carrega_pronuncia()))" 2>&1)"
# "IA" no Eleven v4 saía como sigla em inglês. "I.A." acertou no teste de
# 20/10, mas errou no ar no primeiro episódio no v4 (26/10, "agente de I.A.");
# por ora o áudio diz "inteligência artificial" por extenso.
if [[ "$PRON_REAL" == "a Anthrópic e a inteligência artificial" ]]; then
  ok "config/pronuncia.json lê Anthropic como Anthrópic e IA por extenso"
else
  bad "pronúncia fora da configuração — saiu: $PRON_REAL"
fi
# O exemplo da ficha no prompt citava o sintetizador pelo nome, escrito à mão:
# na troca para o v4, o agente teria um modelo velho de exemplo. O nome vem
# só de TTS_NOME, calculado do config/tts.json.
if grep -qiE "multilingual|eleven ?v[0-9]|flash v" prompts/master.md; then
  bad "prompt cita um modelo de narração pelo nome: $(grep -oiE 'multilingual[^.]*|eleven ?v[0-9][^.]*|flash v[^.]*' prompts/master.md | head -1)"
else
  ok "prompt não cita modelo de narração pelo nome; vem de TTS_NOME"
fi
if python3 scripts/tts.py --script tests/fixtures/sample-episode.md --speed 1.5 --dry-run >/dev/null 2>&1; then
  bad "tts.py aceitou --speed fora do limite da API"
else
  ok "tts.py recusa --speed fora de 0.7–1.2"
fi
if python3 -c "import json;c=json.load(open('config/tts.json'));assert c['silence_end_s']>=1" 2>/dev/null; then
  ok "config/tts.json tem folga de silêncio no fim"
else
  bad "config/tts.json sem silence_end_s"
fi

# ---------------------------------------- 15 número do episódio e ficha técnica
head_ "15. Número do episódio e nomes da ficha técnica"
# A ficha técnica disse "Flash 2.5" por quatro episódios depois da troca para o
# Multilingual v2, porque o nome falado era um campo mantido à mão.
NOM="$(python3 - <<'PYNOM'
import importlib.util, json, pathlib, tempfile
spec = importlib.util.spec_from_file_location("nomes", "scripts/nomes.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
erros = []
for k, v in {"claude-opus-5": "Claude Opus 5", "claude-fable-5-1": "Claude Fable 5.1",
             "claude-haiku-4-5-20251001": "Claude Haiku 4.5"}.items():
    if m.nome_agente(k) != v: erros.append(f"agente {k} -> {m.nome_agente(k)}")
for k, v in {"eleven_multilingual_v2": "ElevenLabs Multilingual v2",
             "eleven_flash_v2_5": "ElevenLabs Flash v2.5", "eleven_v3": "ElevenLabs v3"}.items():
    if m.nome_tts(k) != v: erros.append(f"tts {k} -> {m.nome_tts(k)}")
if "_nome_falado" in json.load(open("config/tts.json")):
    erros.append("_nome_falado voltou ao config")
d = pathlib.Path(tempfile.mkdtemp())
def ep(data, n=None):
    (d / f"{data}.md").write_text(f"---\ndate: {data}\n" + (f"episode: {n}\n" if n else "") + "---\nx\n")
ep("2026-01-01", 1); ep("2026-01-02", 2)
if m.proximo_numero("2026-01-05", d) != 3: erros.append("próximo não é o maior + 1")
if m.proximo_numero("2026-01-02", d) != 2: erros.append("reexecução renumerou")
(d / "2026-01-01.md").unlink()
if m.proximo_numero("2026-01-05", d) != 3: erros.append("apagar episódio renumerou")
e = pathlib.Path(tempfile.mkdtemp()); (e / "2026-01-01.md").write_text("---\ndate: 2026-01-01\n---\n")
if m.proximo_numero("2026-01-02", e) != 2: erros.append("sem número gravado não contou os anteriores")
origem = pathlib.Path(__import__("os").environ.get("SMOKE_ORIGEM", "."))
reais = sorted(p for p in (origem / "episodes").glob("*.md") if p.stem[:4].isdigit())
nums = [m._numero_gravado(p) for p in reais]
if None in nums or any(b <= a for a, b in zip(nums, nums[1:])):
    erros.append(f"episódios reais sem número crescente: {nums}")
print(";".join(erros) if erros else "ok")
PYNOM
)" || NOM="import falhou"
if [[ "$NOM" == "ok" ]]; then
  ok "nomes da ficha derivados dos ids; número não renumera"
else
  bad "nomes/número: $NOM"
fi
PUB="$(python3 - <<'PYPUB'
import json, pathlib, sys
sys.path.insert(0, "scripts")
import publish
show = json.load(open("config/show.json"))
base = {"date": "2026-09-14", "title": "t", "topics": ["a"], "audio_path": pathlib.Path("audio/x.mp3"),
        "size": 1, "duration": 60}
com = publish.build_feed(show, [{**base, "episode": "12"}])
sem = publish.build_feed(show, [base])
print("ok" if "<itunes:episode>12</itunes:episode>" in com and "<itunes:episode>" not in sem else "falhou")
PYPUB
)" || PUB="erro"
if [[ "$PUB" == "ok" ]]; then
  ok "feed leva <itunes:episode> quando o roteiro tem número"
else
  bad "feed sem <itunes:episode> ($PUB)"
fi
CAPA="$(python3 - <<'PYCAPA'
import json, pathlib, sys
sys.path.insert(0, "scripts")
import publish
show = json.load(open("config/show.json"))
base = {"date": "2026-11-19", "title": "t", "topics": ["a"], "audio_path": pathlib.Path("audio/x.mp3"),
        "size": 1, "duration": 60}
com = publish.build_feed(show, [{**base, "capa": "2026-11-19.jpg"}])
png = publish.build_feed(show, [{**base, "capa": "2026-11-19.png"}])
sem = publish.build_feed(show, [base])
item_com = com.split("<item>")[1]; item_sem = sem.split("<item>")[1]
url = show["base_url"].rstrip("/") + "/capas/2026-11-19"
print("ok" if f'<itunes:image href="{url}.jpg"/>' in item_com and "itunes:image" not in item_sem
      and f'<itunes:image href="{url}.png"/>' in png.split("<item>")[1]
      and sem.count("itunes:image") == 1 else "falhou")
PYCAPA
)" || CAPA="erro"
if [[ "$CAPA" == "ok" ]]; then
  ok "capa do episódio entra no feed só quando o arquivo existe"
else
  bad "capa por episódio no feed ($CAPA)"
fi
# A capa do dia é gerada aqui, sem modelo e sem dependência (19/11: o Spotify e a
# Apple leem a do feed). PNG válido de 1400 px, rótulo certo, e nunca troca uma
# capa que já existe — a âmbar de 19/11 é .jpg e também conta.
CAPA_DIR="$(mktemp -d)"
CAPAPY="$(CAPA_DIR="$CAPA_DIR" python3 - <<'PYCAPAPY'
import contextlib, io, os, pathlib, struct, sys, zlib
sys.path.insert(0, "scripts")
import capa, publish
def roda(*args):
    sys.argv = ["capa.py", *args]
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        return capa.main()
d = pathlib.Path(os.environ["CAPA_DIR"])
erros = []
dados = capa.capa(59, "2026-11-23")
if dados[:8] != b"\x89PNG\r\n\x1a\n":
    erros.append("não é PNG")
w, h, prof, cor = struct.unpack(">IIBB", dados[16:26])
if (w, h, prof, cor) != (1400, 1400, 8, 2):
    erros.append(f"cabeçalho {w}x{h} prof {prof} cor {cor}")
i = dados.index(b"IDAT")
n = struct.unpack(">I", dados[i - 4:i])[0]
cru = zlib.decompress(dados[i + 4:i + 4 + n])
if len(cru) != 1400 * (1 + 1400 * 3):
    erros.append(f"{len(cru)} bytes crus")
# verde: o núcleo do cursor é verde quase puro; o canto, escuro
lin = 700; px = cru[lin * 4201 + 1:][1100 * 3:1100 * 3 + 3]
if not (px[1] > 240 and px[0] < 80 and px[2] < 120):
    erros.append(f"cursor não é verde: {tuple(px)}")
if max(cru[1:1 + 30]) > 10:
    erros.append("canto não é escuro")
if len(dados) > 600_000:
    erros.append(f"{len(dados)} bytes, pesado demais para capa")
if capa.rotulo(59, "2026-11-23") != "ep. 59 · 23/11" or capa.rotulo(100, "2027-01-04") != "ep. 100 · 04/01":
    erros.append("rótulo")
# ep. 999 ainda cabe na largura
xs = [x + w for x, y, w, h in capa.retangulos(capa.rotulo(999, "2027-12-31"))]
if max(xs) > 1400 - 60:
    erros.append("ep. 999 não cabe")
# não troca a que existe; o publish acha .png e .jpg
capa.CAPAS = publish.CAPAS = d
capa.EPISODIOS = d
(d / "2026-11-19.jpg").write_bytes(b"ambar")
(d / "2026-11-23.md").write_text("---\ndate: 2026-11-23\nepisode: 59\n---\n")
roda("2026-11-19", "--numero", "58")
if (d / "2026-11-19.jpg").read_bytes() != b"ambar" or (d / "2026-11-19.png").exists():
    erros.append("refez a capa de 19/11")
if roda("2026-11-23") != 0 or not (d / "2026-11-23.png").exists():
    erros.append("não gerou a de 23/11 pelo número do roteiro")
if publish.capa_de("2026-11-19") != "2026-11-19.jpg" or publish.capa_de("2026-11-23") != "2026-11-23.png" \
        or publish.capa_de("2026-11-24") is not None:
    erros.append("publish não acha a capa pela extensão")
if roda("2026-11-24") != 1:
    erros.append("sem roteiro, devia falhar")
print("; ".join(erros) or "ok")
PYCAPAPY
)" || CAPAPY="erro"
rm -rf "$CAPA_DIR"
if [[ "$CAPAPY" == "ok" ]]; then
  ok "capa.py: PNG verde de 1400 px com número e data, sem trocar capa que já existe"
else
  bad "capa.py ($CAPAPY)"
fi
if grep -q 'scripts/capa.py "\$EPISODE_DATE"' scripts/run_episode.sh \
   && [[ $(grep -n 'scripts/capa.py' scripts/run_episode.sh | head -1 | cut -d: -f1) -lt $(grep -n 'scripts/publish.py --date' scripts/run_episode.sh | head -1 | cut -d: -f1) ]]; then
  ok "orquestrador gera a capa antes de publicar"
else
  bad "orquestrador não chama o capa.py antes do publish.py"
fi
if grep -q "EPISODE_NUMBER" prompts/master.md && grep -q "AGENTE_NOME" prompts/master.md \
   && ! grep -qi "observar hoje: " prompts/master.md && ! grep -q "recap em três frases" prompts/master.md; then
  ok "prompt: número na abertura, encerramento só com a ficha"
else
  bad "prompt sem número, sem AGENTE_NOME, ou ainda com recap"
fi
LOG14="logs/2026-09-14.log"; JA_EXISTIA=0; [[ -f "$LOG14" ]] && JA_EXISTIA=1
DRY="$(bash scripts/run_episode.sh --date 2026-09-14 --dry-run 2>&1 || true)"
[[ $JA_EXISTIA -eq 0 ]] && rm -f "$LOG14"
if [[ "$DRY" == *"--model claude-opus-5-5 "* && "$DRY" == *"--effort high "* && "$DRY" == *"Episódio nº "* ]]; then
  ok "orquestrador fixa modelo e esforço e anuncia o número"
else
  bad "dry-run sem --model, sem --effort ou sem número do episódio"
fi

# O esforço padrão muda de um modelo para outro. Só a transcrição diz qual foi
# usado de fato; o registro tem de ler de lá.
if python3 - <<'FIM'
import json, pathlib, sys, tempfile
sys.path.insert(0, "scripts")
from registro import contagem_transcricao
linhas = [
    {"effort": "high", "message": {"id": "m1", "model": "claude-opus-5-5",
     "usage": {"input_tokens": 10, "output_tokens": 5}}},
    {"effort": "high", "message": {"id": "m2", "model": "claude-opus-5-5",
     "usage": {"input_tokens": 3, "output_tokens": 2}}},
]
with tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False) as f:
    f.write("\n".join(json.dumps(l) for l in linhas))
r = contagem_transcricao(pathlib.Path(f.name))
assert r["esforco"] == "high", r
assert r["chamadas"] == 2 and r["entrada"] == 13, r
FIM
then
  ok "registro lê o esforço real da transcrição"
else
  bad "registro não extraiu o esforço da transcrição"
fi

# Desde 05/11/2026 o agente não lê páginas com o WebFetch: chama um subagente
# "web-fetch", e as leituras ficam na transcrição dele, em
# <sessao>/subagents/. Quem lia só a principal contou zero leituras em 05 e
# 06/11, com 46 e 68 páginas lidas de fato.
if SUB_OK="$(python3 - <<'FIM' 2>&1
import json, pathlib, subprocess, sys, tempfile
sys.path.insert(0, "scripts")
from registro import contagem_transcricao
from research_trail import trail
uso = lambda i, nome, inp, mid: {"type": "assistant", "timestamp": "2026-11-06T08:00:00Z",
    "message": {"id": mid, "model": "claude-opus-5-5", "role": "assistant",
                "usage": {"input_tokens": 1, "cache_creation_input_tokens": 100, "output_tokens": 1},
                "content": [{"type": "tool_use", "id": i, "name": nome, "input": inp}]}}
tmp = pathlib.Path(tempfile.mkdtemp())
principal = tmp / "s1.jsonl"
principal.write_text("\n".join(json.dumps(l) for l in [
    uso("b1", "WebSearch", {"query": "openai"}, "m1"),
    uso("g1", "Agent", {"subagent_type": "web-fetch", "description": "Ler duas páginas", "prompt": "x"}, "m2"),
]) + "\n")
sub = tmp / "s1" / "subagents"
sub.mkdir(parents=True)
(sub / "agent-a1.jsonl").write_text("\n".join(json.dumps(l) for l in [
    uso("f1", "WebFetch", {"url": "https://openai.com/index/a", "prompt": "x"}, "m3"),
    uso("f2", "WebFetch", {"url": "https://example.org/b", "prompt": "x"}, "m4"),
]) + "\n")
(sub / "agent-a1.meta.json").write_text('{"agentType": "web-fetch"}')
r = contagem_transcricao(principal)
assert r["leituras"] == 2 and r["buscas"] == 1 and r["subagentes"] == 1, r
assert r["chamadas"] == 4 and r["cache_escrito"] == 400, r
t = trail(principal)
assert t["lidas"] == ["https://openai.com/index/a", "https://example.org/b"], t
# O acompanhamento ao vivo também segue o subagente, e diz o que ele foi fazer.
out = subprocess.run([sys.executable, "scripts/watch_agent.py", "--file", str(principal), "--once"],
                     capture_output=True, text=True).stdout
assert "ajudante: Ler duas páginas" in out and "lendo: https://example.org/b" in out, out
# Na conta do cache, o subagente é outro contexto: o relatório que ele devolve
# é web no contexto principal, e o cache que ele lê fica numa coluna à parte.
from memoria_custo import categoria, lido_subagentes
assert categoria("Agent", {"subagent_type": "web-fetch", "prompt": "x"}) == "web"
for f in sub.glob("agent-*.jsonl"):
    f.write_text(f.read_text().replace('"output_tokens": 1}', '"cache_read_input_tokens": 50, "output_tokens": 1}'))
assert lido_subagentes(principal) == 100, lido_subagentes(principal)
print("ok")
FIM
)" && [[ "$SUB_OK" == "ok" ]]; then
  ok "registro, rastro e acompanhamento contam as leituras feitas por subagente"
else
  bad "leituras do subagente fora da conta: $SUB_OK"
fi

# Desde o CLI 2.1.326 a transcrição guarda também cópias do que foi mandado à API
# ("api-request-blob"), com as mesmas chamadas de ferramenta. De 30/11 a 23/12 o
# registro contou parte das leituras duas vezes; com o Opus 5.6, todas (158
# em vez de 79).
if COPIA_OK="$(python3 - <<'FIM' 2>&1
import json, pathlib, subprocess, sys, tempfile
sys.path.insert(0, "scripts")
from registro import contagem_transcricao
from research_trail import trail
usos = [{"type": "tool_use", "id": "b1", "name": "WebSearch", "input": {"query": "openai"}},
        {"type": "tool_use", "id": "f1", "name": "WebFetch", "input": {"url": "https://openai.com/a"}}]
s = pathlib.Path(tempfile.mkdtemp()) / "s1.jsonl"
s.write_text("\n".join(json.dumps(l) for l in [
    *({"type": "assistant", "timestamp": "2026-12-21T08:00:00Z",
       "message": {"id": "m1", "model": "claude-opus-5-6", "role": "assistant",
                   "usage": {"input_tokens": 1, "output_tokens": 1}, "content": [u]}} for u in usos),
    {"type": "api-request-blob", "sessionId": "s1", "hash": "x",
     "message": {"role": "assistant", "content": usos}},
]) + "\n")
r = contagem_transcricao(s)
assert (r["buscas"], r["leituras"], r["chamadas"]) == (1, 1, 1), r
t = trail(s)
assert t["lidas"] == ["https://openai.com/a"] and t["buscas"] == ["openai"], t
out = subprocess.run([sys.executable, "scripts/watch_agent.py", "--file", str(s), "--once"],
                     capture_output=True, text=True).stdout
assert out.count("lendo: https://openai.com/a") == 1, out
print("ok")
FIM
)" && [[ "$COPIA_OK" == "ok" ]]; then
  ok "registro, rastro e acompanhamento não contam duas vezes a chamada que a transcrição repete"
else
  bad "chamada repetida na transcrição contada em dobro: $COPIA_OK"
fi

# O CLI troca por hífen tudo o que não é letra nem número no caminho da pasta,
# e não só a barra. Nos ensaios em ensaio-1.5 e ensaio-2.0, a conferência de
# autoria procurava a transcrição na pasta errada e não conferia nada.
if PASTA_OK="$(env -u TRANSCRICOES_DIR python3 - <<'FIM' 2>&1
import pathlib, sys
sys.path.insert(0, "scripts")
import memoria_custo
for raiz, nome in (("/Users/a/CampsCast", "-Users-a-CampsCast"),
                   ("/Users/a/ensaio-2.0/2026-12-21/G", "-Users-a-ensaio-2-0-2026-12-21-G")):
    memoria_custo.ROOT = pathlib.Path(raiz)
    assert memoria_custo.transcricoes_dir().name == nome, memoria_custo.transcricoes_dir()
print("ok")
FIM
)" && [[ "$PASTA_OK" == "ok" ]]; then
  ok "a pasta das transcrições é achada também num caminho com ponto"
else
  bad "pasta das transcrições errada num caminho com ponto: $PASTA_OK"
fi

# O experimento de 05/11 (tengu_clever_orbit) chegou sem mudança de versão e só
# foi visto pelo custo, quatro dias depois. Agora cada execução registra o
# estado dele antes do agente e confere depois o que a sessão de fato fez.
CC_DIR="$(mktemp -d)"
CC_OK="$(python3 - "$CC_DIR" <<'FIM' 2>&1
import json, os, pathlib, subprocess, sys
d = pathlib.Path(sys.argv[1])
cfg, snap = d / "claude.json", d / "interruptores.json"
env = {**os.environ, "CLAUDE_JSON": str(cfg), "INTERRUPTORES_ARQ": str(snap),
       "CLAUDE_CODE_WEB_FETCH_AGENT": "0", "TRANSCRICOES_DIR": str(d)}
roda = lambda *a: subprocess.run([sys.executable, "scripts/confere_claude.py", *a],
                                 capture_output=True, text=True, env=env)
cfg.write_text(json.dumps({"cachedGrowthBookFeatures": {"tengu_clever_orbit": True, "tengu_outro": 1}}))
r = roda("antes")
assert r.returncode == 0, r.stderr
assert "tengu_clever_orbit ligado" in r.stdout and "CLAUDE_CODE_WEB_FETCH_AGENT=0" in r.stdout, r.stdout
assert "tengu_clever_orbit: ligado" in r.stderr, r.stderr
cfg.write_text(json.dumps({"cachedGrowthBookFeatures": {"tengu_clever_orbit": False, "tengu_outro": 2}}))
r = roda("antes")
assert r.stdout == "", r.stdout
assert "tengu_clever_orbit: desligado" in r.stderr and "2 interruptores mudaram desde a execução anterior: tengu_clever_orbit, tengu_outro" in r.stderr, r.stderr
# A versão do CLI: a produção ficou na 2.1.283 de setembro a novembro sem que
# nenhum log dissesse. Agora vai ao log a cada execução, e a troca vira aviso.
env["CLI_VERSAO_ARQ"] = str(d / "cli.json")
r = roda("antes", "--cli", "2.1.283")
assert r.stdout == "" and "CLI 2.1.283" in r.stderr, (r.stdout, r.stderr)
r = roda("antes", "--cli", "2.1.283")
assert r.stdout == "", r.stdout
r = roda("antes", "--cli", "2.1.323")
assert "o CLI mudou de 2.1.283 para 2.1.323" in r.stdout, r.stdout
r = roda("antes", "--cli", "")
assert "versão do CLI não lida" in r.stdout, r.stdout
r = roda("antes", "--cli", "2.1.323")
assert r.stdout == "", r.stdout
# Depois: a sessão usou o web-fetch e recebeu página crua, e apareceu um modelo
# que não é o principal nem o pequeno do CLI.
uso = lambda i, nome, inp: {"type": "assistant", "message": {"content": [{"type": "tool_use", "id": i, "name": nome, "input": inp}]}}
(d / "s9.jsonl").write_text(json.dumps(uso("a1", "Agent", {"subagent_type": "web-fetch", "prompt": "x"})) + "\n")
(d / "s9" / "subagents").mkdir(parents=True)
(d / "s9" / "subagents" / "agent-z.jsonl").write_text("\n".join(json.dumps(l) for l in [
    uso("f1", "WebFetch", {"url": "https://example.org"}),
    {"type": "user", "message": {"content": [{"type": "tool_result", "tool_use_id": "f1",
     "content": "Fetched https://example.org (HTTP 200 OK, text/html, 10 characters)."}]}}]) + "\n")
ag = d / "agente.json"
ag.write_text(json.dumps({"session_id": "s9", "modelUsage": {"claude-opus-5-5": {}, "claude-haiku-4-5-20251001": {}, "claude-sonnet-9": {}}}))
r = roda("depois", "--agente", str(ag), "--modelo", "claude-opus-5-5")
assert "1 vez pelo subagente web-fetch" in r.stdout and "1 página crua" in r.stdout, r.stdout
assert "modelo inesperado: claude-sonnet-9" in r.stdout and "inesperado: claude-haiku" not in r.stdout, r.stdout
# Modelo pequeno trocado de propósito (ANTHROPIC_DEFAULT_HAIKU_MODEL, num
# ensaio) é esperado; trocado sem ninguém pedir, aviso.
ag.write_text(json.dumps({"session_id": "s9", "modelUsage": {"claude-opus-5-5": {}, "claude-haiku-5-5": {}}}))
r = roda("depois", "--agente", str(ag), "--modelo", "claude-opus-5-5")
assert "modelo inesperado: claude-haiku-5-5" in r.stdout, r.stdout
env["ANTHROPIC_DEFAULT_HAIKU_MODEL"] = "claude-haiku-5-5"
r = roda("depois", "--agente", str(ag), "--modelo", "claude-opus-5-5")
assert "inesperado" not in r.stdout, r.stdout
del env["ANTHROPIC_DEFAULT_HAIKU_MODEL"]
# Execução como a de antes de 05/11: nada a avisar.
(d / "s8.jsonl").write_text(json.dumps(uso("f2", "WebFetch", {"url": "https://example.org"})) + "\n")
ag.write_text(json.dumps({"session_id": "s8", "modelUsage": {"claude-opus-5-5": {}, "claude-haiku-4-5-20251001": {}}}))
r = roda("depois", "--agente", str(ag), "--modelo", "claude-opus-5-5")
assert r.returncode == 0 and r.stdout == "", (r.stdout, r.stderr)
print("ok")
FIM
)"
rm -rf "$CC_DIR"
if [[ "$CC_OK" == "ok" ]]; then
  ok "experimento do Claude Code vigiado: estado antes do agente, interruptores que mudaram e o que a sessão fez"
else
  bad "vigia do Claude Code: $CC_OK"
fi

# ----------------------------------------------- 16 registro de execução e custo
# A ficha técnica falada já anunciou o modelo errado por quatro episódios. A
# descrição pública do podcast repetiu o mesmo erro por mais tempo, porque
# ninguém a relê. Nome de versão em texto que não é derivado do config vira
# mentira na primeira troca: proíbe-se.
if python3 - <<'FIM'
import json, re, sys
d = json.load(open("config/show.json"))
alvo = d["description"] + " " + d.get("subtitle", "")
proibido = re.findall(r"(?i)(flash\s*v?2\.?5|multilingual\s*v?2|turbo\s*v?2|eleven_[a-z0-9_]+)", alvo)
if proibido:
    print("versão de modelo na descrição pública:", proibido)
    sys.exit(1)
FIM
then
  ok "descrição pública não cita versão de modelo de TTS"
else
  bad "descrição pública cita versão de modelo — vira mentira na próxima troca"
fi

head_ "16. Registro de execução e custo"
REG="$(python3 - <<'PYREG'
import json, os, pathlib, subprocess, sys, tempfile, time
erros = []
d = pathlib.Path(tempfile.mkdtemp())
def grava(nome, obj):
    p = d / nome
    p.write_text(obj if isinstance(obj, str) else json.dumps(obj))
    return p
def resultado(p):
    return subprocess.run([sys.executable, "scripts/registro.py", "resultado", str(p)],
                          capture_output=True, text=True)
r = resultado(grava("ok.json", {"result": "OK episodes/x.md 1 00:01", "is_error": False, "usage": {}}))
if r.returncode != 0 or r.stdout.strip() != "OK episodes/x.md 1 00:01": erros.append("resultado ok")
if resultado(grava("erro.json", {"result": "Failed to authenticate", "is_error": True, "usage": {}})).returncode != 4:
    erros.append("is_error não virou falha")
if resultado(grava("texto.json", "OK episodes/x.md 1 00:01")).returncode != 3:
    erros.append("texto puro não caiu no reserva")
inicio = time.time() - 100
agente = grava("agente.json", {"result": "OK", "is_error": False, "num_turns": 7, "total_cost_usd": 1.5,
    "duration_api_ms": 60000, "session_id": "sem-transcricao", "usage": {"input_tokens": 9},
    "modelUsage": {"claude-opus-5": {"inputTokens": 10, "outputTokens": 20, "cacheReadInputTokens": 300, "cacheCreationInputTokens": 40},
                   "claude-haiku": {"inputTokens": 1, "outputTokens": 2, "cacheReadInputTokens": 3, "cacheCreationInputTokens": 4}}})
tts = grava("tts.json", {"creditos": 4600, "creditos_exatos": True, "caracteres": 8300})
velho = grava("velho.json", {"indice_pautas_bytes": 1})
os.utime(velho, (inicio - 3600, inicio - 3600))
destino = d / "execucoes.jsonl"
subprocess.run([sys.executable, "scripts/registro.py", "fecha", "--data", "2026-01-02", "--estado", "ok",
    "--inicio", str(inicio), "--pesquisa", str(inicio + 10), "--narracao", str(inicio + 80),
    "--agente", str(agente), "--tts", str(tts), "--indicadores", str(velho), "--modelo", "claude-opus-5", "--cli", "2.1.283"],
    env={**os.environ, "METRICAS_ARQ": str(destino)}, capture_output=True, check=True)
l = json.loads(destino.read_text().splitlines()[-1])
if l["claude"]["cache_lido"] != 303: erros.append(f"soma entre modelos: {l['claude']['cache_lido']}")
if l["claude"]["custo_estimado_usd"] != 1.5: erros.append("custo estimado")
if l["elevenlabs"]["creditos"] != 4600: erros.append("créditos")
if l["indicadores"] is not None: erros.append("aproveitou arquivo de outra execução")
if l.get("claude_cli") != "2.1.283": erros.append(f"versão do CLI: {l.get('claude_cli')}")
if set(l["etapas_s"]) != {"pesquisa", "narracao"} or l["etapas_s"]["pesquisa"] != 70:
    erros.append(f"etapas {l['etapas_s']}")
print(";".join(erros) if erros else "ok")
PYREG
)" || REG="import falhou"
if [[ "$REG" == "ok" ]]; then
  ok "registro lê o JSON do agente, soma modelos e ignora arquivo de outra execução"
else
  bad "registro: $REG"
fi

# Sono pelo pmset: trecho real das falhas de 11/09. "Wake Requests" não é
# despertar (o primeiro cálculo registrou 3 s onde houve 14 min), e DarkWake é
# sistema acordado de tela apagada (o segundo pôs para dormir uma execução que
# concluiu). Parado é só de "Entering Sleep" até o próximo despertar.
SONO="$(python3 - <<'PYSONO'
import datetime as dt, importlib.util
spec = importlib.util.spec_from_file_location("registro", "scripts/registro.py")
r = importlib.util.module_from_spec(spec); spec.loader.exec_module(r)
log = """2026-09-11 06:50:00 -0300 Wake                	Wake from Normal Sleep [CDNVA] : due to lid
2026-09-11 06:55:00 -0300 Sleep               	Entering Sleep state due to 'Clamshell Sleep'
2026-09-11 07:06:39 -0300 DarkWake            	DarkWake from Deep Idle [CDNP] : due to NUB.SPMI0
2026-09-11 07:06:41 -0300 Sleep               	Entering Sleep state due to 'Sleep Service Back to Sleep'
2026-09-11 07:06:44 -0300 Wake Requests       	[*process=dasd request=SleepService deltaSecs=915]
2026-09-11 07:21:20 -0300 Wake                	Wake from Deep Idle [CDNVA] : due to lid
"""
D = lambda s: dt.datetime.fromisoformat("2026-09-11T" + s)
erros = []
s = r.calcula_sono(log, D("07:06:39"), D("07:21:21"))
if s != {"vezes": 1, "segundos": 879}: erros.append(f"falha real: {s}")
segurado = """2026-09-09 05:40:00 -0300 Sleep               	Entering Sleep state due to 'Clamshell Sleep'
2026-09-09 05:50:00 -0300 DarkWake            	DarkWake from Deep Idle [CDNP] : due to RTC Using AC
"""
s = r.calcula_sono(segurado, dt.datetime.fromisoformat("2026-09-09T05:50:02"), dt.datetime.fromisoformat("2026-09-09T06:08:39"))
if s != {"vezes": 0, "segundos": 0}: erros.append(f"DarkWake segurado pelo caffeinate: {s}")
s = r.calcula_sono(log, D("06:51:00"), D("06:54:00"))
if s != {"vezes": 0, "segundos": 0}: erros.append(f"acordado: {s}")
if r.calcula_sono(log, D("06:00:00"), D("06:10:00")) is not None: erros.append("antes do log não é None")
print(";".join(erros) if erros else "ok")
PYSONO
)" || SONO="import falhou"
if [[ "$SONO" == "ok" ]]; then
  ok "sono: Wake Requests não acorda; DarkWake é acordado de tela apagada"
else
  bad "cálculo de sono: $SONO"
fi

# Ponta a ponta: o orquestrador com um agente falso que responde em JSON.
FAKE_REG="$(mktemp -d)"
cat > "$FAKE_REG/claude" <<'STUB'
#!/bin/sh
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":3,"total_cost_usd":0.25,"session_id":"sem-transcricao","usage":{"input_tokens":1},"modelUsage":{"claude-opus-5":{"inputTokens":1,"outputTokens":2,"cacheReadInputTokens":30,"cacheCreationInputTokens":4}}}'
STUB
chmod +x "$FAKE_REG/claude"
OUT_REG="$(CLAUDE_BIN="$FAKE_REG/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
ULTIMA="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
rm -f episodes/2026-08-25.md
if [[ "$OUT_REG" == *"Concluído"* && "$ULTIMA" == *'"estado": "ok"'* && "$ULTIMA" == *'"cache_lido": 30'* ]]; then
  ok "orquestrador lê a saída em JSON e grava a execução no registro"
else
  bad "execução com agente em JSON não foi registrada como ok"
fi

# Login expirado sai com código 0 e só a mensagem denuncia. Foi assim em 13/09.
cat > "$FAKE_REG/claude" <<'STUB'
#!/bin/sh
printf '%s' '{"type":"result","is_error":true,"result":"Failed to authenticate: OAuth session expired and could not be refreshed","usage":{}}'
exit 0
STUB
OUT_EXP="$(CLAUDE_BIN="$FAKE_REG/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
ULTIMA="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
printf '#!/bin/sh\necho "Failed to authenticate: OAuth session expired and could not be refreshed"\nexit 0\n' > "$FAKE_REG/claude"
OUT_TXT="$(CLAUDE_BIN="$FAKE_REG/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
rm -rf "$FAKE_REG"
if [[ "$OUT_EXP" == *"não autenticado"* && "$OUT_TXT" == *"não autenticado"* && "$ULTIMA" == *'"estado": "falhou"'* ]]; then
  ok "login expirado com código 0 vira diagnóstico, em JSON e em texto, e falha registrada"
else
  bad "login expirado com código 0 passou despercebido"
fi
rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-2[345]-*.json

# Em 25/11 o filtro de segurança do modelo cortou o agente depois do roteiro;
# ele parou com FAIL e o roteiro pela metade ficou em episodes/. As repescagens
# das 06:00 e 07:00 leram o window_end dele e não fizeram nada. Agora a falha
# na pesquisa guarda o que o agente deixou em logs/, devolve a memória à de
# antes dele, e a execução seguinte refaz a pesquisa; pesquisa terminada e
# narração não, a seguinte recomeça da narração sem chamar o agente.
rm -rf logs/2026-08-25-*
FAKE_RET="$(mktemp -d)"
cp saved-items/backlog.md "$FAKE_RET/backlog-antes"
cat > "$FAKE_RET/claude" <<'STUB'
#!/bin/sh
if [ "$1" = "--version" ]; then echo "2.1.283 (Claude Code)"; exit 0; fi
echo x >> "$(dirname "$0")/chamadas"
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
echo "log de pesquisa" > research/2026-08-25.md
printf '\n## pauta que o agente pôs\n- data_original: 2026-08-24\n' >> saved-items/backlog.md
if [ -f "$(dirname "$0")/falha" ]; then
  printf '%s' '{"type":"result","is_error":false,"result":"FAIL execução interrompida antes do fim","num_turns":3,"session_id":"sem-transcricao","usage":{}}'
else
  printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":3,"session_id":"sem-transcricao","usage":{}}'
fi
STUB
chmod +x "$FAKE_RET/claude"; touch "$FAKE_RET/falha"
PULA_RET="tts,publish,notify,relatorio"
R1="$(CLAUDE_BIN="$FAKE_RET/claude" bash scripts/run_episode.sh --date 2026-08-25 --skip "$PULA_RET" 2>&1 || true)"
LIMPO=0; [[ ! -f episodes/2026-08-25.md && ! -f research/2026-08-25.md ]] \
  && cmp -s saved-items/backlog.md "$FAKE_RET/backlog-antes" && LIMPO=1
GUARDADO=0; compgen -G "logs/2026-08-25-interrompido-*/episodes/2026-08-25.md" >/dev/null \
  && compgen -G "logs/2026-08-25-interrompido-*/research/2026-08-25.md" >/dev/null \
  && compgen -G "logs/2026-08-25-interrompido-*/saved-items/backlog.md" >/dev/null && GUARDADO=1
rm -f "$FAKE_RET/falha"
R2="$(CLAUDE_BIN="$FAKE_RET/claude" bash scripts/run_episode.sh --date 2026-08-25 --skip "$PULA_RET" 2>&1 || true)"
C2="$(wc -l < "$FAKE_RET/chamadas" | tr -d ' ')"
R3="$(CLAUDE_BIN="$FAKE_RET/claude" bash scripts/run_episode.sh --date 2026-08-25 --skip "$PULA_RET" 2>&1 || true)"
C3="$(wc -l < "$FAKE_RET/chamadas" | tr -d ' ')"
if [[ "$R1" == *"Agente reportou falha"* && $LIMPO -eq 1 && $GUARDADO -eq 1 ]]; then
  ok "agente que falha depois do roteiro: roteiro, log e memória que ele mexeu vão para logs/, e a memória volta à de antes"
else
  bad "falha depois do roteiro deixou o dia pela metade (limpo=$LIMPO guardado=$GUARDADO)"
fi
if [[ "$R2" == *"recomeça do zero"* && "$R2" == *"Concluído"* && "$C2" == "2" && -f episodes/2026-08-25.md ]]; then
  ok "repescagem depois da falha refaz a pesquisa, em vez de ver o roteiro pela metade e dizer que não há nada a fazer"
else
  bad "repescagem não refez a pesquisa interrompida (chamadas=$C2)"
fi
if [[ "$R3" == *"Retomando da narração"* && "$C3" == "2" ]]; then
  ok "pesquisa terminada e narração não: a execução seguinte recomeça da narração sem chamar o agente"
else
  bad "retomada da narração não funcionou (chamadas=$C3)"
fi
cp "$FAKE_RET/backlog-antes" saved-items/backlog.md
rm -rf "$FAKE_RET" episodes/2026-08-25.md research/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*

# As decisões da retomada e o que fica de fora dela: dia sem etapas é legado
# (vale a janela, como antes), tudo terminado não faz nada, desfazer duas
# vezes não muda nada, e a transcrição conta as respostas cortadas pelo filtro.
python3 - <<'PYEOF' && ok "retomada: legado, completo, desfazer repetido, e o filtro de segurança contado no registro" || bad "decisões da retomada"
import contextlib, io, json, pathlib, subprocess, sys, tempfile
sys.path.insert(0, "scripts")
import retomada
d = "2026-08-26"
def decide():
    out = subprocess.run([sys.executable, "scripts/retomada.py", "decide", "--data", d],
                         capture_output=True, text=True, check=True).stdout
    return dict(l.split("=", 1) for l in out.splitlines())["RETOMADA"]
ep = pathlib.Path(f"episodes/{d}.md")
try:
    assert decide() == "nova"
    ep.write_text("---\nwindow_end: 2026-08-25\n---\n")
    assert decide() == "legado"
    with contextlib.redirect_stdout(io.StringIO()):
        for e in retomada.ETAPAS:
            retomada.comeca(d, e); retomada.termina(d, e)
        assert decide() == "completo"
        retomada.comeca(d, "pesquisa")
    assert decide() == "refaz"
    assert retomada.desfaz(d) and not ep.exists()
    assert retomada.desfaz(d) == []
finally:
    ep.unlink(missing_ok=True)
    for p in pathlib.Path("logs").glob(f"{d}-*"):
        subprocess.run(["rm", "-rf", str(p)])
from registro import contagem_transcricao
with tempfile.TemporaryDirectory() as t:
    s = pathlib.Path(t) / "sessao.jsonl"
    s.write_text("\n".join(json.dumps(x) for x in [
        {"type": "assistant", "message": {"id": "m1", "model": "claude-opus-5-5", "content": [],
                                          "usage": {"input_tokens": 1}}},
        {"type": "system", "subtype": "informational",
         "content": "Opus 5.5's safeguards stopped the response above · continuing once with that noted"},
    ]) + "\n")
    assert contagem_transcricao(s)["classificador"] == 1
PYEOF

# O agente não tinha prazo: travado, ele prende o job, e com o job preso o
# launchd não dispara as repescagens. O prazo conta tempo de Mac acordado,
# leva o grupo de processos inteiro e devolve 124; o orquestrador trata como
# pesquisa que falhou, e a repescagem refaz.
PZ_OK=0
python3 - <<'PYEOF' && PZ_OK=1
import subprocess, sys, time
t = time.monotonic()
r = subprocess.run([sys.executable, "scripts/prazo.py", "1", "sleep", "20"], capture_output=True, text=True)
assert r.returncode == 124 and "prazo" in r.stderr and time.monotonic() - t < 10, r
assert subprocess.run([sys.executable, "scripts/prazo.py", "5", "sh", "-c", "echo saida; exit 7"],
                      capture_output=True, text=True).stdout == "saida\n"
assert subprocess.run([sys.executable, "scripts/prazo.py", "5", "sh", "-c", "exit 7"]).returncode == 7
PYEOF
rm -rf logs/2026-08-25-*
FAKE_PZ="$(mktemp -d)"
cat > "$FAKE_PZ/claude" <<'STUB'
#!/bin/sh
if [ "$1" = "--version" ]; then echo "2.1.283 (Claude Code)"; exit 0; fi
printf -- '---\ndate: 2026-08-25\nwindow_start: 2026-08-24\nwindow_end: 2026-08-24\ntitle: teste\nwords: 10\n---\n\nCorpo.\n' > episodes/2026-08-25.md
sleep 60 &
echo $! > "$(dirname "$0")/filho"
wait
printf '%s' '{"type":"result","is_error":false,"result":"OK","session_id":"sem-transcricao","usage":{}}'
STUB
chmod +x "$FAKE_PZ/claude"
T0_PZ="$(date +%s)"
RPZ="$(PRAZO_AGENTE_S=2 CLAUDE_BIN="$FAKE_PZ/claude" bash scripts/run_episode.sh --date 2026-08-25 \
        --skip tts,publish,notify,relatorio 2>&1 || true)"
DUR_PZ=$(( $(date +%s) - T0_PZ ))
FILHO_PZ=0; kill -0 "$(cat "$FAKE_PZ/filho" 2>/dev/null || echo 999999)" 2>/dev/null && FILHO_PZ=1
if [[ $PZ_OK -eq 1 && "$RPZ" == *"passou do prazo"* && $DUR_PZ -lt 40 && $FILHO_PZ -eq 0 \
      && ! -f episodes/2026-08-25.md ]] && compgen -G "logs/2026-08-25-interrompido-*/episodes/2026-08-25.md" >/dev/null; then
  ok "agente travado: o prazo encerra o grupo de processos inteiro, e o roteiro pela metade sai do caminho da repescagem"
else
  bad "prazo do agente (prazo.py=$PZ_OK, ${DUR_PZ}s, filho vivo=$FILHO_PZ)"
fi
kill "$(cat "$FAKE_PZ/filho" 2>/dev/null || echo 999999)" 2>/dev/null || true
rm -rf "$FAKE_PZ" episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*

# Em 25/11 o filtro de segurança marcou a sessão e o CLI passou o resto dela
# ao Opus 4.8 sem perguntar. A ficha técnica diz no ar o modelo pedido: outro
# modelo só no cabeçalho do roteiro vira aviso; no corpo, o episódio não sai.
python3 - <<'PYEOF' && ok "autoria: outro modelo só no cabeçalho avisa; no corpo, pelo Write, pelo Edit ou pelo shell, bloqueia; Write do modelo pedido por cima apaga a escrita alheia" || bad "conferência de autoria"
import json, os, pathlib, subprocess, sys, tempfile
ROT = "episodes/2026-08-27.md"
final = "---\ndate: 2026-08-27\nwords: 1221\nestimated_duration: 07:41\n---\n\nCorpo do roteiro.\n"
def uso(i, modelo, ferramenta, entrada):
    return {"type": "assistant", "timestamp": f"2026-08-27T05:00:{i:02d}Z",
            "message": {"id": f"m{i}", "model": modelo, "content": [
                {"type": "tool_use", "id": f"t{i}", "name": ferramenta, "input": entrada}]}}
caminho = os.path.abspath(ROT)
w55 = lambda i: uso(i, "claude-opus-5-5", "Write", {"file_path": caminho, "content": final})
w48 = lambda i: uso(i, "claude-opus-4-8", "Write", {"file_path": caminho, "content": final})
cab = lambda i: uso(i, "claude-opus-4-8", "Edit", {"file_path": caminho,
                    "old_string": "words: 0\nestimated_duration: 00:00",
                    "new_string": "words: 1221\nestimated_duration: 07:41"})
corpo = lambda i: uso(i, "claude-opus-4-8", "Edit", {"file_path": caminho,
                      "old_string": "Corpo.", "new_string": "Corpo do roteiro."})
shell = lambda i: uso(i, "claude-opus-4-8", "Bash", {"command": f"sed -i '' 's/a/b/' {ROT}"})
conta = lambda i: uso(i, "claude-opus-4-8", "Bash", {"command": f"awk 'c>=2' {ROT} | wc -w"})
def roda(entradas, negadas=()):
    with tempfile.TemporaryDirectory() as t:
        pathlib.Path(t, "s.jsonl").write_text("\n".join(json.dumps(e) for e in entradas) + "\n")
        ag = pathlib.Path(t, "ag.json")
        ag.write_text(json.dumps({"session_id": "s", "permission_denials": [
            {"tool_name": "Bash", "tool_use_id": n} for n in negadas]}))
        r = subprocess.run([sys.executable, "scripts/confere_autoria.py", "--agente", str(ag),
                            "--modelo", "claude-opus-5-5", "--roteiro", ROT],
                           capture_output=True, text=True, env={**os.environ, "TRANSCRICOES_DIR": t})
        return r.returncode, r.stdout
pathlib.Path(ROT).write_text(final)
try:
    rc, out = roda([w55(1), cab(2), conta(3)])
    assert rc == 0 and "só no cabeçalho" in out, (rc, out)
    assert roda([w48(1)])[0] == 3
    assert roda([w55(1), corpo(2)])[0] == 3
    assert roda([w55(1), shell(2)])[0] == 3
    assert roda([w55(1), shell(2)], negadas=["t2"])[0] == 0
    assert roda([w48(1), w55(2)]) == (0, "")
finally:
    pathlib.Path(ROT).unlink(missing_ok=True)
PYEOF

# Decisão do autor em 26/11: outro modelo no corpo não derruba o episódio; a
# ficha passa a dizer quem escreveu. Na sombra de 25/11, refazer a pesquisa no
# dia de uma pauta que o filtro corta foi cortado de novo, seis vezes em seis.
python3 - <<'PYEOF' && ok "autoria com --corrige: a ficha diz quem escreveu e por quê, a contagem do cabeçalho acompanha, e sem a frase da ficha bloqueia" || bad "correção da ficha pela autoria"
import json, os, pathlib, subprocess, sys, tempfile
ROT = "episodes/2026-08-27.md"
caminho = os.path.abspath(ROT)
ficha = ("Este episódio saiu de dez páginas. Escrito pelo Claude Opus cinco ponto cinco e narrado"
         " pelo ElevenLabs versão quatro, com uma cópia sintética da voz. Até o próximo episódio.\n")
pauta = "Notícia sobre o Claude Opus cinco ponto cinco, escrito pelo Claude Opus cinco ponto cinco ontem.\n\n"
final = "---\ndate: 2026-08-27\nwords: 40\n---\n\n" + pauta + ficha
def uso(i, modelo, ferramenta, entrada):
    return {"type": "assistant", "timestamp": f"2026-08-27T05:00:{i:02d}Z",
            "message": {"id": f"m{i}", "model": modelo, "content": [
                {"type": "tool_use", "id": f"t{i}", "name": ferramenta, "input": entrada}]}}
corte = lambda i: {"type": "system", "timestamp": f"2026-08-27T05:00:{i:02d}Z",
                   "content": "Opus 5.5's safeguards flagged this session."}
w55 = lambda i: uso(i, "claude-opus-5-5", "Write", {"file_path": caminho, "content": final})
w48 = lambda i: uso(i, "claude-opus-4-8", "Write", {"file_path": caminho, "content": final})
corpo = lambda i: uso(i, "claude-opus-4-8", "Edit", {"file_path": caminho,
                      "old_string": "onze páginas", "new_string": "dez páginas"})
def roda(entradas, texto=final, corrige=True):
    pathlib.Path(ROT).write_text(texto)
    with tempfile.TemporaryDirectory() as t:
        pathlib.Path(t, "s.jsonl").write_text("\n".join(json.dumps(e) for e in entradas) + "\n")
        ag = pathlib.Path(t, "ag.json")
        ag.write_text(json.dumps({"session_id": "s"}))
        r = subprocess.run([sys.executable, "scripts/confere_autoria.py", "--agente", str(ag),
                            "--modelo", "claude-opus-5-5", "--roteiro", ROT]
                           + (["--corrige"] if corrige else []),
                           capture_output=True, text=True, env={**os.environ, "TRANSCRICOES_DIR": t})
        return r.returncode, r.stdout, pathlib.Path(ROT).read_text()
try:
    # Cortado depois do roteiro, e o 4.8 mexeu no corpo (a sombra B de 25/11).
    rc, out, txt = roda([w55(1), corte(2), corpo(3)])
    assert rc == 0 and "ficha técnica corrigida" in out, (rc, out)
    assert ("Escrito pelo Claude Opus cinco ponto cinco e terminado pelo Claude Opus quatro ponto oito,"
            " depois que o filtro de segurança interrompeu a sessão, e narrado pelo") in txt, txt
    assert txt.startswith(final.split("\n\n")[0].replace("words: 40", "words: 57")), txt[:60]
    # A pauta que cita o modelo fica como estava: só a ficha, a última frase, muda.
    assert pauta in txt, txt
    # Cortado na pesquisa, e o 4.8 escreveu tudo (C, D e E).
    rc, out, txt = roda([corte(1), w48(2)])
    assert rc == 0 and ("Escrito pelo Claude Opus quatro ponto oito, depois que o filtro de segurança"
                        " do Claude Opus cinco ponto cinco interrompeu a sessão, e narrado") in txt, txt
    # Troca de modelo sem o filtro: diz quem escreveu, sem inventar motivo.
    rc, out, txt = roda([w48(1)])
    assert rc == 0 and "Escrito pelo Claude Opus quatro ponto oito e narrado" in txt, txt
    # O 4.8 que já se pôs na ficha com o próprio nome também é corrigido.
    rc, out, txt = roda([corte(1), w48(2)], texto=final.replace("cinco ponto cinco e narrado",
                                                                  "quatro ponto oito e narrado"))
    assert rc == 0 and "Escrito pelo Claude Opus quatro ponto oito, depois que o filtro" in txt, txt
    # Sem a frase da ficha não há o que corrigir; e sem --corrige, bloqueia como antes.
    assert roda([w48(1)], texto="---\nwords: 1\n---\n\nCorpo.\n")[0] == 3
    assert roda([w48(1)], corrige=False)[0] == 3
    # Só o modelo pedido: nada muda.
    rc, out, txt = roda([corte(1), w55(2)])
    assert (rc, out, txt) == (0, "", final), (rc, out)
finally:
    pathlib.Path(ROT).unlink(missing_ok=True)
PYEOF

# E no orquestrador: roteiro escrito por outro modelo, sem a frase da ficha
# para corrigir, não vai ao ar, e o que o agente deixou sai do caminho, para a
# repescagem refazer.
rm -rf logs/2026-08-25-*
FAKE_AU="$(mktemp -d)"; mkdir -p "$FAKE_AU/transcricoes"
python3 - "$FAKE_AU/transcricoes/sessao-autoria.jsonl" "$PWD/episodes/2026-08-25.md" <<'PYEOF'
import json, sys
open(sys.argv[1], "w").write(json.dumps({"type": "assistant", "timestamp": "2026-08-25T05:00:00Z",
    "message": {"id": "m1", "model": "claude-opus-4-8", "usage": {"input_tokens": 1}, "content": [
        {"type": "tool_use", "id": "t1", "name": "Write", "input": {"file_path": sys.argv[2], "content": "x"}}]}}) + "\n")
PYEOF
cat > "$FAKE_AU/claude" <<'STUB'
#!/bin/sh
if [ "$1" = "--version" ]; then echo "2.1.283 (Claude Code)"; exit 0; fi
printf -- '---\ndate: 2026-08-25\nwindow_start: 2026-08-24\nwindow_end: 2026-08-24\ntitle: teste\nwords: 10\n---\n\nCorpo.\n' > episodes/2026-08-25.md
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","session_id":"sessao-autoria","usage":{}}'
STUB
chmod +x "$FAKE_AU/claude"
RAU="$(TRANSCRICOES_DIR="$FAKE_AU/transcricoes" CLAUDE_BIN="$FAKE_AU/claude" bash scripts/run_episode.sh \
        --date 2026-08-25 --skip tts,publish,notify,relatorio 2>&1 || true)"
if [[ "$RAU" == *"Autoria: o roteiro não é só do"*"claude-opus-4-8 reescreveu o roteiro inteiro"* && ! -f episodes/2026-08-25.md ]]; then
  ok "roteiro escrito por outro modelo não segue para a narração, e sai do caminho da repescagem"
else
  bad "orquestrador deixou seguir roteiro de outro modelo"
fi
rm -rf "$FAKE_AU" episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*

# Com a frase da ficha, o mesmo dia segue: a ficha diz quem escreveu, e a
# conferência do roteiro não cobra o nome do modelo pedido.
FAKE_AU="$(mktemp -d)"; mkdir -p "$FAKE_AU/transcricoes"
python3 - "$FAKE_AU/transcricoes/sessao-autoria.jsonl" "$PWD/episodes/2026-08-25.md" <<'PYEOF'
import json, sys
linhas = [{"type": "system", "timestamp": "2026-08-25T05:00:00Z",
           "content": "Opus 5.5's safeguards flagged this session."},
          {"type": "assistant", "timestamp": "2026-08-25T05:00:01Z",
           "message": {"id": "m1", "model": "claude-opus-4-8", "usage": {"input_tokens": 1}, "content": [
               {"type": "tool_use", "id": "t1", "name": "Write", "input": {"file_path": sys.argv[2], "content": "x"}}]}}]
open(sys.argv[1], "w").write("".join(json.dumps(l) + "\n" for l in linhas))
PYEOF
cat > "$FAKE_AU/claude" <<'STUB'
#!/bin/sh
if [ "$1" = "--version" ]; then echo "2.1.283 (Claude Code)"; exit 0; fi
printf -- '---\ndate: 2026-08-25\nwindow_start: 2026-08-24\nwindow_end: 2026-08-24\ntitle: teste\nwords: 30\n---\n\nCorpo.\n\nEscrito pelo Claude Opus cinco ponto cinco e narrado por uma voz sintética. Até o próximo episódio.\n' > episodes/2026-08-25.md
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 30 00:12","session_id":"sessao-autoria","usage":{}}'
STUB
chmod +x "$FAKE_AU/claude"
RAU="$(TRANSCRICOES_DIR="$FAKE_AU/transcricoes" CLAUDE_BIN="$FAKE_AU/claude" bash scripts/run_episode.sh \
        --date 2026-08-25 --skip tts,publish,notify,relatorio 2>&1 || true)"
if [[ "$RAU" == *"ficha técnica corrigida"* && "$RAU" != *"Autoria: o roteiro"* \
      && "$RAU" != *"ficha sem o nome de quem escreveu"* \
      && "$(cat episodes/2026-08-25.md 2>/dev/null)" == *"Escrito pelo Claude Opus quatro ponto oito, depois que o filtro de segurança do Claude Opus cinco ponto cinco interrompeu a sessão, e narrado"* ]]; then
  ok "roteiro do outro modelo com a frase da ficha segue, e a ficha diz no ar quem escreveu"
else
  bad "orquestrador não corrigiu a ficha de quem escreveu"
fi
rm -rf "$FAKE_AU" episodes/2026-08-25.md research/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*

if [[ "$(shasum metricas/execucoes.jsonl 2>/dev/null || echo ausente)" == "$METRICAS_REAL_ANTES" ]]; then
  ok "smoke test não tocou no registro real"
else
  bad "smoke test escreveu em metricas/execucoes.jsonl"
fi

# --------------------------------------------- 17. estado público da execução
head_ "17. Estado público da execução"

EST_TMP="$(mktemp)"
python3 scripts/estado.py --data 2026-09-14 --estado falhou --etapa pesquisa \
  --motivo "falhou em /Users/alguem/CampsCast/logs/x.log com sk_abcdefghijklmnopqrstuvwxyz012345" \
  --saida "$EST_TMP" >/dev/null 2>&1
EST="$(cat "$EST_TMP")"
if [[ "$EST" != *"/Users/alguem"* && "$EST" != *"sk_abcdefghijklmnopqrstuvwxyz012345"* \
      && "$EST" == *"<usuario>"* && "$EST" == *"<omitido>"* ]]; then
  ok "estado público não vaza caminho de usuário nem token"
else
  bad "estado público vazou caminho ou token: $EST"
fi

python3 scripts/estado.py --data 2026-09-14 --estado ok --etapa concluido \
  --saida "$EST_TMP" >/dev/null 2>&1
EST_OK="$(cat "$EST_TMP")"
if [[ "$EST_OK" == *'"episodio"'* && "$EST_OK" == *'"motivo": ""'* ]]; then
  ok "estado de sucesso aponta o episódio e não carrega motivo"
else
  bad "estado de sucesso saiu errado: $EST_OK"
fi

# Motivo longo não pode virar um objeto público de tamanho imprevisível.
LONGO="$(python3 -c 'print("erro " * 200)')"
python3 scripts/estado.py --data 2026-09-14 --estado falhou --etapa narracao \
  --motivo "$LONGO" --saida "$EST_TMP" >/dev/null 2>&1
if [[ $(wc -c < "$EST_TMP") -lt 600 ]]; then
  ok "motivo longo é truncado"
else
  bad "motivo longo passou inteiro ($(wc -c < "$EST_TMP") bytes)"
fi
rm -f "$EST_TMP"

# O estado só serve se for legível de fora; a policy tem de incluí-lo.
if python3 scripts/s3.py --print-policy --bucket exemplo 2>/dev/null | grep -q "exemplo/estado.json"; then
  ok "bucket policy publica o estado.json"
else
  bad "bucket policy não inclui estado.json — o vigia externo receberia 403"
fi

# ESTADO_ARQ existe justamente para que o teste seguinte não suba nada.
EST_RUN="$(mktemp)"
FAKE_EST="$(mktemp -d)"
printf '#!/bin/sh\nexit 7\n' > "$FAKE_EST/claude"
chmod +x "$FAKE_EST/claude"
ESTADO_ARQ="$EST_RUN" CLAUDE_BIN="$FAKE_EST/claude" \
  bash scripts/run_episode.sh --date 2026-08-26 --only research >/dev/null 2>&1 || true
EST_FALHA="$(cat "$EST_RUN" 2>/dev/null)"
rm -rf "$FAKE_EST"; rm -f "$EST_RUN"
rm -f episodes/2026-08-26.md logs/2026-08-26.log logs/2026-08-26-*.json
if [[ "$EST_FALHA" == *'"estado": "falhou"'* && "$EST_FALHA" == *'"etapa": "pesquisa"'* ]]; then
  ok "falha na pesquisa publica estado com a etapa onde parou"
else
  bad "falha na pesquisa não publicou estado: ${EST_FALHA:-<vazio>}"
fi

# Sem rede, parar de cara (28/10). Fora de casa, o Mac acordou às 05:12 sem
# internet; a espera de um minuto pelo DNS virou três horas com o Mac dormindo
# no meio, e o agente seguiu e ficou mais 1h35 tentando a API. Com o job preso,
# o launchd não dispara a repescagem. Sem DNS no prazo, a execução sai com erro
# antes de chamar o agente.
EST_REDE="$(mktemp)"
FAKE_REDE="$(mktemp -d)"
printf '#!/bin/sh\ntouch "%s/chamado"\n' "$FAKE_REDE" > "$FAKE_REDE/claude"
chmod +x "$FAKE_REDE/claude"
T0_REDE="$(date +%s)"
OUT_REDE="$(REDE_HOST=nao.existe.invalid REDE_ESPERA_S=0 ESTADO_ARQ="$EST_REDE" \
  CLAUDE_BIN="$FAKE_REDE/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1)"
RC_REDE=$?
DUR_REDE=$(( $(date +%s) - T0_REDE ))
CHAMOU_REDE=0; [[ -e "$FAKE_REDE/chamado" ]] && CHAMOU_REDE=1
EST_REDE_TXT="$(cat "$EST_REDE" 2>/dev/null)"
rm -rf "$FAKE_REDE"; rm -f "$EST_REDE"
rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ $RC_REDE -ne 0 && $CHAMOU_REDE -eq 0 && "$OUT_REDE" == *"Sem rede"* && $DUR_REDE -lt 30 \
      && "$EST_REDE_TXT" == *'"etapa": "rede"'* ]]; then
  ok "sem rede, sai com erro antes de chamar o agente, e o estado diz onde parou"
else
  bad "sem rede não parou (rc=$RC_REDE, agente chamado=$CHAMOU_REDE, ${DUR_REDE}s): $(printf '%s' "$OUT_REDE" | tail -2)"
fi

# ------------------------------------ 18. novidades e conferência do roteiro
head_ "18. Novidades na abertura e conferência do roteiro"

# Anúncio de mudança tem começo e fim: some sozinho, sem ninguém lembrar.
NOV_TMP="$(mktemp)"
cat > "$NOV_TMP" <<'FIM'
{"novidades": [{"desde": "2026-09-28", "ate": "2026-10-02",
  "fato": "Agora quem escreve é o Claude Opus 5.5.", "como_dizer": "uma frase"}]}
FIM
if python3 - "$NOV_TMP" <<'FIM'
import sys, pathlib
sys.path.insert(0, "scripts")
from novidades import texto
arq = pathlib.Path(sys.argv[1])
assert texto("2026-09-25", arq) == "", "antes da janela"
assert "primeiro dia" in texto("2026-09-28", arq), texto("2026-09-28", arq)
assert "Opus 5.5" in texto("2026-10-02", arq) and "primeiro dia" not in texto("2026-10-02", arq)
assert texto("2026-10-05", arq) == "", "depois da janela"
assert texto("2026-09-28", pathlib.Path("/nao/existe.json")) == ""
FIM
then
  ok "novidade entra na data de início, vale até a de fim e some sozinha"
else
  bad "janela de novidades errada"
fi
rm -f "$NOV_TMP"

# A abertura e a ficha variam livremente; o que é compromisso de transparência
# não pode sumir. A conferência só registra — é a medição da autonomia.
ROT_TMP="$(mktemp)"
cat > "$ROT_TMP" <<'FIM'
---
date: 2026-09-28
episode: 22
---
Manchete do dia numa frase.

Bom dia. Aqui é o CampsCast, episódio vinte e dois. Eu sou um agente de IA.

Corpo do episódio.

Escrito pelo Claude Opus cinco ponto cinco e narrado pelo ElevenLabs, com uma
cópia sintética da voz do Fernando Campilho. Até o próximo episódio.
FIM
BOM="$(python3 scripts/confere_roteiro.py "$ROT_TMP" --numero 22 --agente "Claude Opus 5.5")"
sed -i '' 's/Eu sou um agente de IA\.//; s/Até o próximo episódio\./Até amanhã./; s/voz do Fernando Campilho/voz do Camps/' "$ROT_TMP"
RUIM="$(python3 scripts/confere_roteiro.py "$ROT_TMP" --numero 22 --agente "Claude Opus 5.5")"
rm -f "$ROT_TMP"
if [[ -z "$BOM" && "$RUIM" == *"agente de IA"* && "$RUIM" == *"até o próximo episódio"* \
      && "$RUIM" == *"até amanhã"* && "$RUIM" == *"apelido"* ]]; then
  ok "conferência aceita roteiro completo e aponta cada regra que caiu"
else
  bad "conferência errada — completo: '${BOM}' / incompleto: '${RUIM}'"
fi

if python3 - <<'FIM'
import sys
sys.path.insert(0, "scripts")
from confere_roteiro import extenso, falado
casos = {1: "um", 14: "catorze", 21: "vinte e um", 22: "vinte e dois",
         100: "cem", 101: "cento e um", 250: "duzentos e cinquenta"}
for n, e in casos.items():
    assert extenso(n) == e, (n, extenso(n))
assert falado("Claude Opus 5.5") == "Claude Opus cinco ponto cinco"
assert falado("Claude Opus 5") == "Claude Opus cinco"
FIM
then
  ok "número e versão por extenso, como o agente fala"
else
  bad "extenso errado"
fi

# Duas regras de forma que o ouvinte notou (30/10). Com "IA" por extenso no
# áudio, "seu briefing de inteligência artificial. Eu sou um agente de IA"
# repete a expressão em dois segundos; a manchete pode falar de IA à vontade.
# E "o terceiro assunto é curto" saiu em 15 dos 21 episódios de outubro.
ROT_FORMA="$(mktemp)"
cat > "$ROT_FORMA" <<'FIM'
---
date: 2026-10-30
episode: 45
---
Um índice independente de inteligência artificial mudou de líder.

Este é o CampsCast, episódio quarenta e cinco, o seu briefing de inteligência artificial. Eu sou um agente de IA.

O primeiro assunto é um lançamento. O terceiro assunto é curto, e vem do backlog.

Escrito pelo Claude Opus cinco ponto cinco, com uma cópia sintética da voz do
Fernando Campilho. Até o próximo episódio.
FIM
FORMA_RUIM="$(python3 scripts/confere_roteiro.py "$ROT_FORMA" --numero 45 --agente "Claude Opus 5.5")"
sed -i '' 's/, o seu briefing de inteligência artificial\././; s/O terceiro assunto é curto, e vem/Por último, uma pauta que vem/' "$ROT_FORMA"
FORMA_BOA="$(python3 scripts/confere_roteiro.py "$ROT_FORMA" --numero 45 --agente "Claude Opus 5.5")"
rm -f "$ROT_FORMA"
if [[ "$FORMA_RUIM" == *"duas vezes"* && "$FORMA_RUIM" == *"curto"* && -z "$FORMA_BOA" ]]; then
  ok "conferência registra 'IA' duas vezes na apresentação e assunto anunciado como curto"
else
  bad "conferência de forma errada — ruim: '${FORMA_RUIM}' / boa: '${FORMA_BOA}'"
fi

# O modelo de abertura do prompt é o que o agente copia: foi ele que ensinou o
# "seu briefing de inteligência artificial. Eu sou um agente de IA".
if python3 - <<'FIM'
import re
t = open("prompts/master.md", encoding="utf-8").read()
ref = t.split("Forma de referência", 1)[1].split('"')[1]
assert len(re.findall(r"\b(IA|inteligência artificial)\b", ref)) == 1, ref
FIM
then
  ok "modelo de abertura do prompt diz 'IA' uma vez só"
else
  bad "modelo de abertura do prompt repete 'IA' antes de 'Eu sou um agente de IA'"
fi

# De ponta a ponta: a novidade chega ao agente e o roteiro que ele escreve é
# conferido e registrado. Um export esquecido falharia em silêncio.
FAKE_CONF="$(mktemp -d)"
cat > "$FAKE_CONF/novidades.json" <<'FIM'
{"novidades": [{"desde": "2026-08-25", "ate": "2026-08-25",
  "fato": "novidade de teste", "como_dizer": "uma frase"}]}
FIM
cat > "$FAKE_CONF/claude" <<STUB
#!/bin/sh
printf '%s' "\$NOVIDADES" > "$FAKE_CONF/recebeu.txt"
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
---

Bom dia, episódio um. Corpo sem o aviso de agente. Até o próximo episódio.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":1,"usage":{"input_tokens":1}}'
STUB
chmod +x "$FAKE_CONF/claude"
NOVIDADES_ARQ="$FAKE_CONF/novidades.json" CLAUDE_BIN="$FAKE_CONF/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
RECEBEU="$(cat "$FAKE_CONF/recebeu.txt" 2>/dev/null)"
ULTIMA="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
rm -rf "$FAKE_CONF"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$RECEBEU" == *"novidade de teste"* && "$ULTIMA" == *'"avisos_roteiro": ['*"agente de IA"* ]]; then
  ok "novidade chega ao agente, e regra quebrada no roteiro vai para o registro"
else
  bad "novidade não chegou (${RECEBEU:-vazio}) ou aviso não foi registrado"
fi

# O agente nunca conseguiu ler as variáveis de ambiente: sem Bash liberado, todo
# env/printenv/echo volta "requires approval" (visto em todas as transcrições de
# produção). Os valores precisam estar escritos no próprio prompt.
FAKE_PROMPT="$(mktemp -d)"
cat > "$FAKE_PROMPT/novidades.json" <<'FIM'
{"novidades": [{"desde": "2026-08-25", "ate": "2026-08-25",
  "fato": "novidade que tem de estar no prompt", "como_dizer": "uma frase"}]}
FIM
cat > "$FAKE_PROMPT/claude" <<STUB
#!/bin/sh
printf '%s' "\$2" > "$FAKE_PROMPT/prompt.txt"
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_PROMPT/claude"
NOVIDADES_ARQ="$FAKE_PROMPT/novidades.json" CLAUDE_BIN="$FAKE_PROMPT/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
PROMPT_RECEBIDO="$(cat "$FAKE_PROMPT/prompt.txt" 2>/dev/null)"
rm -rf "$FAKE_PROMPT"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$PROMPT_RECEBIDO" == *"## Parâmetros desta execução"* \
      && "$PROMPT_RECEBIDO" == *"EPISODE_DATE: 2026-08-25"* \
      && "$PROMPT_RECEBIDO" == *"WINDOW_START: "* && "$PROMPT_RECEBIDO" == *"AGENTE_NOME: "* \
      && "$PROMPT_RECEBIDO" == *"CHAMADA_SEGUIR: "* \
      && "$PROMPT_RECEBIDO" == *"novidade que tem de estar no prompt"* ]]; then
  ok "data, janela, nomes e novidades chegam escritos no prompt do agente"
else
  bad "parâmetros não chegaram no prompt do agente"
fi

# Chamada para seguir: dias fixos na configuração, texto livre no roteiro.
SHOW_TMP="$(mktemp)"
printf '%s' '{"chamada_para_seguir": {"desde": "2026-09-29", "dias": ["terça", "quinta"]}}' > "$SHOW_TMP"
if python3 - "$SHOW_TMP" <<'FIM'
import sys, pathlib
sys.path.insert(0, "scripts")
from chamada import chamada_para_seguir as c
arq = pathlib.Path(sys.argv[1])
assert c("2026-09-22", arq) is False, "terça antes do início"
assert c("2026-09-28", arq) is False, "segunda"
assert c("2026-09-29", arq) is True, "terça"
assert c("2026-09-30", arq) is False, "quarta"
assert c("2026-10-01", arq) is True, "quinta"
assert c("2026-09-29", pathlib.Path("/nao/existe.json")) is False
FIM
then
  ok "chamada para seguir só nas terças e quintas, a partir da data de início"
else
  bad "dias da chamada para seguir errados"
fi
rm -f "$SHOW_TMP"

ROT_CTA="$(mktemp)"
printf -- '---\nepisode: 23\n---\nCampsCast, episódio vinte e três. Eu sou um agente de IA.\nPrimeira pauta.\nSe está gostando, siga o CampsCast no seu aplicativo.\nFicha: Claude Opus cinco ponto cinco, cópia sintética da voz. Até o próximo episódio.\n' > "$ROT_CTA"
COM_SIM="$(python3 scripts/confere_roteiro.py "$ROT_CTA" --numero 23 --agente "Claude Opus 5.5" --chamada sim)"
COM_NAO="$(python3 scripts/confere_roteiro.py "$ROT_CTA" --numero 23 --agente "Claude Opus 5.5" --chamada não)"
sed -i '' '/siga o CampsCast/d' "$ROT_CTA"
SEM_SIM="$(python3 scripts/confere_roteiro.py "$ROT_CTA" --numero 23 --agente "Claude Opus 5.5" --chamada sim)"
rm -f "$ROT_CTA"
if [[ -z "$COM_SIM" && "$COM_NAO" == *"chamada"* && "$SEM_SIM" == *"chamada"* ]]; then
  ok "conferência cobra a chamada no dia dela e acusa fora do dia"
else
  bad "conferência da chamada errada — '${COM_SIM}' / '${COM_NAO}' / '${SEM_SIM}'"
fi

head_ "19. Memória do agente"

# O covered-index.json deixou de caber numa leitura (a ferramenta Read recusa
# mais de 25 mil tokens), e o agente passou a ver só começo, títulos e fim. A
# lista compacta é derivada do índice e vai escrita no prompt, inteira.
IDX_TMP="$(mktemp)"
cat > "$IDX_TMP" <<'FIM'
{
  "version": 1,
  "items": [
    {"episode": "2026-08-24", "title": "Primeira pauta de teste", "source_url": "https://www.anthropic.com/news/x", "summary": "resumo longo que não entra"},
    {"episode": "2026-09-15", "title": "Pauta do meio, que a leitura parcial perdia", "source_url": "https://openai.com/index/y"},
    {"episode": "2026-10-02", "title": "Última pauta de teste", "source_url": ""}
  ]
}
FIM
LISTA="$(PAUTAS_INDICE="$IDX_TMP" python3 scripts/pautas.py)"
if [[ "$(printf '%s\n' "$LISTA" | grep -c '^- ')" == 3 \
      && "$LISTA" == *"- 2026-09-15 | Pauta do meio, que a leitura parcial perdia | openai.com"* \
      && "$LISTA" == *"| anthropic.com"* && "$LISTA" == *"| sem fonte"* \
      && "$LISTA" != *"resumo longo"* \
      && "$LISTA" == *"tem 8 linhas"* && "$LISTA" == *"a partir da linha 1."* ]]; then
  ok "lista compacta traz toda pauta numa linha, sem resumo, e diz onde o índice termina"
else
  bad "lista compacta errada: ${LISTA:-vazia}"
fi

FAKE_MEM="$(mktemp -d)"
cat > "$FAKE_MEM/claude" <<STUB
#!/bin/sh
printf '%s' "\$2" > "$FAKE_MEM/prompt.txt"
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_MEM/claude"
PAUTAS_INDICE="$IDX_TMP" CLAUDE_BIN="$FAKE_MEM/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
PROMPT_MEM="$(cat "$FAKE_MEM/prompt.txt" 2>/dev/null)"
rm -rf "$FAKE_MEM"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$PROMPT_MEM" == *"## Pautas já cobertas"* \
      && "$PROMPT_MEM" == *"Pauta do meio, que a leitura parcial perdia"* \
      && "$PROMPT_MEM" == *"3 pautas."* ]]; then
  ok "toda pauta já coberta chega escrita no prompt do agente"
else
  bad "lista de pautas não chegou ao prompt"
fi

PAUTAS_INDICE="/nao/existe.json" python3 scripts/pautas.py >/dev/null 2>&1; RC_PAUTAS=$?
FAKE_MEM="$(mktemp -d)"
cat > "$FAKE_MEM/claude" <<STUB
#!/bin/sh
printf '%s' "\$2" > "$FAKE_MEM/prompt.txt"
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_MEM/claude"
PAUTAS_INDICE="/nao/existe.json" CLAUDE_BIN="$FAKE_MEM/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
PROMPT_MEM="$(cat "$FAKE_MEM/prompt.txt" 2>/dev/null)"
rm -rf "$FAKE_MEM"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
if [[ $RC_PAUTAS -ne 0 && "$PROMPT_MEM" == *"## Pautas já cobertas"* \
      && "$PROMPT_MEM" == *"indisponível"* ]]; then
  ok "sem índice legível, o agente é avisado e a execução segue"
else
  bad "falha da lista de pautas não foi tratada (rc=$RC_PAUTAS)"
fi
rm -f "$IDX_TMP"

# O backlog guardava, dentro dele, o registro de tudo que saiu: 28 dos 39 KB,
# relidos todo dia. O histórico foi para saved-items/historico/; a conferência
# registra (não bloqueia) item vencido que ficou e texto fora do formato.
BKL_DIR="$(mktemp -d)"
cat > "$BKL_DIR/limpo.md" <<'FIM'
# Backlog

```
## <título da pauta>
- validade: YYYY-MM-DD
```

---

## Pauta ativa
- data_original: 2026-10-01
- fonte: Lab — https://exemplo.com
- validade: 2026-10-08
- resumo: duas linhas
  de resumo.
FIM
cp "$BKL_DIR/limpo.md" "$BKL_DIR/sujo.md"
cat >> "$BKL_DIR/sujo.md" <<'FIM'

## Pauta vencida
- validade: 2026-10-02
- resumo: ficou para trás.

---

Podados na execução de 02/10:
- Uma pauta antiga — venceu.
FIM
LIMPO="$(python3 scripts/confere_backlog.py "$BKL_DIR/limpo.md" --data 2026-10-05)"
SUJO="$(python3 scripts/confere_backlog.py "$BKL_DIR/sujo.md" --data 2026-10-05)"
if [[ -z "$LIMPO" && "$SUJO" == *"vencido em 2026-10-02"*"Pauta vencida"* \
      && "$SUJO" == *"fora do formato"*"Podados na execução"* \
      && "$(printf '%s\n' "$SUJO" | grep -c '^backlog: ')" == 2 ]]; then
  ok "conferência do backlog aceita pauta ativa e aponta vencido e histórico de volta"
else
  bad "conferência do backlog errada — limpo: '${LIMPO}' / sujo: '${SUJO}'"
fi

FAKE_BKL="$(mktemp -d)"
cat > "$FAKE_BKL/claude" <<STUB
#!/bin/sh
cat > episodes/2026-08-25.md <<'MD'
---
episode: 2
---
CampsCast, episódio dois. Eu sou um agente de IA. Uma pauta. Ficha: Claude Opus cinco ponto cinco, cópia sintética da voz. Até o próximo episódio.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":1,"usage":{"input_tokens":1}}'
STUB
chmod +x "$FAKE_BKL/claude"
BACKLOG_ARQ="$BKL_DIR/sujo.md" CLAUDE_BIN="$FAKE_BKL/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
ULTIMA="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
rm -rf "$FAKE_BKL" "$BKL_DIR"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$ULTIMA" == *'"avisos_roteiro": ['*"backlog: "*"fora do formato"* ]]; then
  ok "aviso da conferência do backlog chega ao registro"
else
  bad "aviso do backlog não chegou ao registro: ${ULTIMA:-vazio}"
fi

head_ "20. Isolamento do agente e fios em aberto"

# O agente do podcast herda a configuração de usuário do Claude Code. Em 04/10,
# o Agent Toolkit for AWS instalou para o Mac inteiro um servidor MCP da AWS e
# 24 skills; sem isolamento, o agente de produção passaria a tê-los. Ele não
# usa MCP nem skill: só os servidores declarados (nenhum) e nenhuma skill.
FAKE_ISO="$(mktemp -d)"
cat > "$FAKE_ISO/claude" <<STUB
#!/bin/sh
printf '%s\n' "\$@" > "$FAKE_ISO/args.txt"
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_ISO/claude"
CLAUDE_BIN="$FAKE_ISO/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
ARGS_ISO="$(cat "$FAKE_ISO/args.txt" 2>/dev/null)"
rm -rf "$FAKE_ISO"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$ARGS_ISO" == *"--strict-mcp-config"* && "$ARGS_ISO" == *"--disable-slash-commands"* ]]; then
  ok "agente de produção sem servidores MCP nem skills da configuração de usuário"
else
  bad "agente de produção herda MCP ou skills do usuário — argumentos: $(printf '%s' "$ARGS_ISO" | grep -- '^--' | tr '\n' ' ')"
fi

# Fios em aberto (ADR 0008): preocupações, promessas e previsões acompanhadas
# até o desfecho. A conferência registra, não bloqueia.
FIO_DIR="$(mktemp -d)"; mkdir -p "$FIO_DIR/episodes"
for d in 2026-09-14 2026-09-25 2026-09-28; do printf -- '---\ndate: %s\n---\nx\n' "$d" > "$FIO_DIR/episodes/$d.md"; done
cat > "$FIO_DIR/bom.md" <<'FIM'
# Fios em aberto

```
## F-NNN · <título curto>
- situação: aberto
```

---

## F-001 · Agentes fora do controle
- aberto: 2026-09-14 (ep. 12)
- pergunta: quando a pausa acaba?
- marcos:
  - 2026-09-25 (ep. 21) — Austrália
  - 2026-09-28 (ep. 22) — pausa
- situação: aberto
- rever até: 2026-12-31
FIM
cp "$FIO_DIR/bom.md" "$FIO_DIR/ruim.md"
cat >> "$FIO_DIR/ruim.md" <<'FIM'

## F-001 · Repetido e já resolvido
- aberto: 2026-09-14 (ep. 12)
- pergunta: x
- marcos:
  - 2026-09-14 (ep. 12) — a
  - 2026-09-25 (ep. 21) — b
  - 2026-09-28 (ep. 22) — c
  - 2026-09-30 (ep. 24) — d, episódio que não existe
- situação: resolvido
- rever até: 2026-10-01

## F-003 · Sem campos
- pergunta: falta tudo
FIM
BOM="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
RUIM="$(python3 scripts/confere_fios.py "$FIO_DIR/ruim.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$BOM" && "$RUIM" == *"F-001 repetido"* && "$RUIM" == *"fechado"* \
      && "$RUIM" == *"mais de 3 marcos"* && "$RUIM" == *"rever até 2026-10-01"* \
      && "$RUIM" == *"2026-09-30"*"não existe"* && "$RUIM" == *"F-003"*"aberto"* ]]; then
  ok "conferência dos fios aceita fio bem formado e aponta cada problema"
else
  bad "conferência dos fios errada — bom: '${BOM}' / ruim: '${RUIM}'"
fi
# Teto do arquivo: 50 KB desde 05/12, por decisão do autor. Era 30 KB, e a
# semana 49 fechou com 39 KB e 28 fios abertos. 45 KB passa; 51 KB avisa.
python3 - "$FIO_DIR" <<'PYF'
import sys, pathlib
d = pathlib.Path(sys.argv[1])
bom = (d / "bom.md").read_text()
for nome, kb in (("medio.md", 45), ("grande.md", 51)):
    (d / nome).write_text("Texto de preenchimento.\n" * (kb * 1024 // 24 + 1) + bom)
PYF
MEDIO="$(python3 scripts/confere_fios.py "$FIO_DIR/medio.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
GRANDE="$(python3 scripts/confere_fios.py "$FIO_DIR/grande.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$MEDIO" && "$GRANDE" == *"acima do teto de 50 KB"* ]]; then
  ok "fios.md avisa acima de 50 KB, e não antes"
else
  bad "teto do fios.md errado — 45 KB: '${MEDIO}' / 51 KB: '${GRANDE}'"
fi

# Temas: questões de fundo que nunca fecham, criadas pelo autor. Guardam um
# estado reescrito e os episódios recentes; os fios apontam para eles, e não
# o contrário — a lista de fios de um tema é calculada, não armazenada.
cat > "$FIO_DIR/temas.md" <<'FIM'
# Temas

---

## T-01 · Desacelerar a fronteira
- desde: 2026-09-14 (ep. 12)
- pergunta de fundo: a corrida pode desacelerar?
- estado (2026-09-28): pausa da OpenAI.
- recentes: 2026-09-25 (ep. 21), 2026-09-28 (ep. 22)

## T-02 · Tema do autor, ainda sem episódio
- desde: 2026-10-03 (criado pelo autor)
- pergunta de fundo: ainda sem pauta no ar
- estado (2026-10-03): aguardando a primeira pauta.
- recentes:
FIM
python3 - "$FIO_DIR" <<'PYF'
import sys, pathlib
d = pathlib.Path(sys.argv[1])
t = (d / "bom.md").read_text().replace("- situação: aberto", "- temas: T-01, T-09\n- situação: aberto")
(d / "com_tema.md").write_text(t)
PYF
printf '%s\n' "$(cat "$FIO_DIR/temas.md")" "" "## T-01 · Repetido" "- desde: 2026-09-30 (ep. 24)" \
  "- recentes: 2026-09-14 (ep. 12), 2026-09-25 (ep. 21), 2026-09-28 (ep. 22), 2026-09-14 (ep. 12)" > "$FIO_DIR/temas_ruins.md"
TBOM="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --temas "$FIO_DIR/temas.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
TRUIM="$(python3 scripts/confere_fios.py "$FIO_DIR/com_tema.md" --temas "$FIO_DIR/temas_ruins.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$TBOM" && "$TRUIM" == *"temas: T-01 repetido"* && "$TRUIM" == *"T-01 sem pergunta de fundo, estado"* \
      && "$TRUIM" == *"mais de 3 recentes"* && "$TRUIM" == *"2026-09-30"*"não existe"* \
      && "$TRUIM" == *"F-001 aponta para T-09"* ]]; then
  ok "conferência dos temas aceita tema do autor sem episódio e aponta problemas e fio órfão"
else
  bad "conferência dos temas errada — bom: '${TBOM}' / ruim: '${TRUIM}'"
fi

# O teto subiu de 10 para 15 em 19/12, para o T-11 entrar sem tirar um tema do
# autor: 15 passam calados, 16 viram aviso.
python3 - "$FIO_DIR" <<'PYF'
import sys, pathlib
d = pathlib.Path(sys.argv[1])
for n in (15, 16):
    (d / f"temas_{n}.md").write_text("# Temas\n\n---\n" + "".join(
        f"\n## T-{i:02d} · Tema {i}\n- desde: 2026-10-03 (criado pelo autor)\n"
        f"- pergunta de fundo: a {i}ª\n- estado (2026-10-03): nada ainda.\n- recentes:\n"
        for i in range(1, n + 1)))
PYF
T15="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --temas "$FIO_DIR/temas_15.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
T16="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --temas "$FIO_DIR/temas_16.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$T15" && "$T16" == *"16 temas, acima do teto de 15"* ]]; then
  ok "teto de temas: 15 passam, 16 viram aviso"
else
  bad "teto de temas errado — 15: '${T15}' / 16: '${T16}'"
fi

# O estado do tema é reescrito, não acumulado. Na semana de 30/11 o agente passou
# a guardar o anterior atrás de "Antes (data)", e o temas.md triplicou em três
# semanas sem aviso nenhum. O teto é em bytes, e o acento conta dois.
python3 - "$FIO_DIR" <<'PYF'
import sys, pathlib
d = pathlib.Path(sys.argv[1])
for nome, estado in (("cabe", "é" * 600), ("passa", "é" * 600 + "x")):
    (d / f"temas_{nome}.md").write_text(
        "# Temas\n\n---\n\n## T-01 · Tema\n- desde: 2026-10-03 (criado pelo autor)\n"
        f"- pergunta de fundo: qual?\n- estado (2026-10-03): {estado}\n- recentes:\n")
PYF
TCABE="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --temas "$FIO_DIR/temas_cabe.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
TPASSA="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --temas "$FIO_DIR/temas_passa.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$TCABE" && "$TPASSA" == *"temas: T-01 com estado de 1201 bytes, acima do teto de 1200"* ]]; then
  ok "tamanho do estado do tema: 1.200 bytes passam, 1.201 viram aviso"
else
  bad "tamanho do estado do tema errado — cabe: '${TCABE}' / passa: '${TPASSA}'"
fi

# Sugestões de tema: o agente sugere, o autor decide. No futuro, ouvintes também.
cat > "$FIO_DIR/sugestoes.md" <<'FIM'
# Temas sugeridos

---

## S-001 · A energia como limite da IA
- sugerido: 2026-09-28 (ep. 22), pelo agente
- pergunta de fundo: a falta de energia vai frear a corrida?
- por quê: três pautas esbarraram nisso
- situação: pendente

## S-002 · Recusada
- sugerido: 2026-09-25 (ep. 21), pelo agente
- pergunta de fundo: x
- por quê: y
- situação: recusado
- motivo: é pauta, não tema
FIM
cp "$FIO_DIR/sugestoes.md" "$FIO_DIR/sugestoes_ruins.md"
printf '\n## S-002 · Repetida\n- sugerido: 2026-09-30 (ep. 24), pelo agente\n- situação: talvez\n' >> "$FIO_DIR/sugestoes_ruins.md"
SBOM="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --sugestoes "$FIO_DIR/sugestoes.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
SRUIM="$(python3 scripts/confere_fios.py "$FIO_DIR/bom.md" --sugestoes "$FIO_DIR/sugestoes_ruins.md" --data 2026-10-05 --episodios "$FIO_DIR/episodes")"
if [[ -z "$SBOM" && "$SRUIM" == *"sugestões: S-002 repetida"* && "$SRUIM" == *"situação desconhecida: talvez"* \
      && "$SRUIM" == *"S-002 sem pergunta de fundo, por quê"* && "$SRUIM" == *"2026-09-30"*"não existe"* ]]; then
  ok "conferência das sugestões de tema aceita pendente e recusada, e aponta problemas"
else
  bad "conferência das sugestões errada — bom: '${SBOM}' / ruim: '${SRUIM}'"
fi

# Relatório do autor: o que pede decisão e o que deu errado na semana, num
# lugar só. Serve ao /relatorio e ao passo automático de sexta.
REL_DIR="$(mktemp -d)"; mkdir -p "$REL_DIR/episodes"
printf -- '---\ndate: 2026-09-28\nepisode: 22\ntitle: Pauta da segunda\n---\nx\n' > "$REL_DIR/episodes/2026-09-28.md"
printf '%s\n' '{"data": "2026-09-28", "estado": "ok", "claude": {"custo_estimado_usd": 3.77}, "elevenlabs": {"creditos": 4237}, "episodio": {"numero": 22, "palavras": 1339, "audio_s": 529}, "indicadores": {"fios_bytes": 4800, "fios_abertos": 1}, "avisos_roteiro": ["fios: F-001 passou do rever até 2026-09-27"], "agentes": {"editor": "1.0"}}' \
  > "$REL_DIR/metricas.jsonl"
python3 - "$FIO_DIR" "$REL_DIR" <<'PYF'
import sys, pathlib
f, r = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
t = (f / "bom.md").read_text().replace("- rever até: 2026-12-31", "- rever até: 2026-10-01")
t = t.replace("  - 2026-09-28 (ep. 22) — pausa", "  - 2026-09-28 (ep. 22) — pausa\n  - 2026-10-02 (ep. 26) — perícia")
(r / "fios.md").write_text(t)
(r / "temas.md").write_text((f / "temas.md").read_text())
(r / "sugestoes.md").write_text((f / "sugestoes.md").read_text())
PYF
mkdir -p "$REL_DIR/fios-expirados"
printf -- '# Fios expirados\n\n---\n\n## F-090 · Parado\n- aberto: 2026-08-20 (ep. 1)\n- situação: expirado\n- expirado: 2026-09-30 — sem marco desde 2026-08-20 (41 dias)\n' \
  > "$REL_DIR/fios-expirados/2026.md"
METRICAS_ARQ="$REL_DIR/metricas.jsonl" FIOS_ARQ="$REL_DIR/fios.md" TEMAS_ARQ="$REL_DIR/temas.md" \
SUGESTOES_ARQ="$REL_DIR/sugestoes.md" EPISODIOS_DIR="$REL_DIR/episodes" \
  python3 scripts/relatorio.py --data 2026-10-02 --saida "$REL_DIR/rel.md" --resumo "$REL_DIR/resumo.json" >/dev/null 2>&1
REL="$(cat "$REL_DIR/rel.md" 2>/dev/null)"; RESUMO="$(cat "$REL_DIR/resumo.json" 2>/dev/null)"
if [[ "$REL" == *"2026-W40"* && "$REL" == *"Pauta da segunda"* && "$REL" == *"S-001"*"energia"* \
      && "$REL" != *"S-002"* && "$REL" == *"F-001"*"2026-10-01"* && "$REL" == *"T-01"* \
      && "$REL" == *"passou do rever até"* && "$RESUMO" == *'"sugestoes_pendentes": 1'* \
      && "$RESUMO" == *'"fios_vencidos": 1'* && "$RESUMO" == *'"episodios": 1'* \
      && "$REL" == *"(teto de 40)"* && "$REL" == *"1 expirado"* && "$RESUMO" == *'"fios_expirados": 1'* \
      && "$REL" == *"Agentes: editor 1.0 em 1 execução."* ]]; then
  ok "relatório do autor junta episódios, decisões pendentes, temas, fios e avisos da semana"
else
  bad "relatório do autor errado: ${RESUMO:-sem resumo} / $(printf '%s' "$REL" | head -c 300)"
fi

# O resumo do relatório vai para o estado.json público, só com contagens: é
# por ele que o vigia na nuvem avisa no celular que o relatório saiu.
ESTADO_REL="$(python3 scripts/estado.py --data 2026-10-02 --estado ok --etapa concluido \
  --relatorio "$REL_DIR/resumo.json" --saida "$REL_DIR/estado.json" 2>/dev/null)"
rm -rf "$REL_DIR"
if [[ "$ESTADO_REL" == *'"relatorio": {'* && "$ESTADO_REL" == *'"semana": "2026-W40"'* ]]; then
  ok "estado.json leva o resumo do relatório semanal, só com contagens"
else
  bad "estado.json sem o resumo do relatório: ${ESTADO_REL:-vazio}"
fi

# Fonte que falha sempre se distingue de fonte que falha às vezes só com as
# tentativas ao lado: em outubro, openai.com deu 403 em 33 de 33 leituras.
# Uma das leituras vem de um subagente, como desde 05/11.
TR_DIR="$(mktemp -d)"
printf '%s' '{"session_id": "sessao-fontes"}' > logs/2026-09-29-1-agente.json
python3 - "$TR_DIR/sessao-fontes.jsonl" <<'PYF'
import json, pathlib, sys
principal = pathlib.Path(sys.argv[1])
(principal.parent / principal.stem / "subagents").mkdir(parents=True)
arquivos = {}
for i, (url, txt) in enumerate([("https://openai.com/news", "Request failed with status code 403"),
                                ("https://openai.com/index/x", "HTTP 403 Forbidden"),
                                ("https://www.anthropic.com/news", "texto da página")]):
    f = principal.parent / principal.stem / "subagents" / "agent-x.jsonl" if i == 1 else principal
    arquivos.setdefault(f, []).append({"type": "assistant", "message": {"content": [
        {"type": "tool_use", "id": f"t{i}", "name": "WebFetch", "input": {"url": url}}]}})
    arquivos[f].append({"type": "user", "message": {"content": [
        {"type": "tool_result", "tool_use_id": f"t{i}", "content": txt, "is_error": "403" in txt}]}})
for f, linhas in arquivos.items():
    f.write_text("\n".join(json.dumps(l) for l in linhas) + "\n")
PYF
REL_F="$(TRANSCRICOES_DIR="$TR_DIR" METRICAS_ARQ=/dev/null python3 scripts/relatorio.py --data 2026-10-02 2>/dev/null)"
rm -rf "$TR_DIR"; rm -f logs/2026-09-29-1-agente.json
if [[ "$REL_F" == *"| openai.com | 2 de 2 | — |"* && "$REL_F" != *"| anthropic.com"* ]]; then
  ok "fontes que falharam aparecem com as tentativas ao lado"
else
  bad "tabela de fontes sem tentativas: $(printf '%s' "$REL_F" | grep -A4 'Fontes que falharam')"
fi

# O Claude Code troca de versão quase todo dia. Desde 05/12, por pedido do
# autor, o relatório lembra de olhar a versão estável quando a produção passa
# 30 dias na mesma. Conta pelo registro, desde a última troca: 30 dias lembra,
# 29 não, e a contagem recomeça sozinha quando a versão muda.
CLI_DIR="$(mktemp -d)"
python3 - "$CLI_DIR" <<'PYF'
import json, pathlib, sys
d = pathlib.Path(sys.argv[1])
for nome, linhas in (("parado", [("2026-08-20", "2.1.200"), ("2026-09-02", "2.1.250"), ("2026-09-30", "2.1.250")]),
                     ("recente", [("2026-08-20", "2.1.200"), ("2026-09-03", "2.1.250"), ("2026-09-30", "2.1.250")])):
    (d / f"{nome}.jsonl").write_text("".join(json.dumps({"data": a, "claude_cli": v}) + "\n" for a, v in linhas))
PYF
CLI_30="$(METRICAS_ARQ="$CLI_DIR/parado.jsonl" python3 scripts/relatorio.py --data 2026-10-02 2>/dev/null)"
CLI_29="$(METRICAS_ARQ="$CLI_DIR/recente.jsonl" python3 scripts/relatorio.py --data 2026-10-02 2>/dev/null)"
rm -rf "$CLI_DIR"
if [[ "$CLI_30" == *"Claude Code da produção:** a 2.1.250 roda desde 02/09, há 30 dias"* \
      && "$CLI_29" != *"Claude Code da produção"* ]]; then
  ok "relatório lembra de olhar o Claude Code depois de 30 dias na mesma versão, e não antes"
else
  bad "lembrete do Claude Code errado — 30 dias: '$(printf '%s' "$CLI_30" | grep -i 'claude code')' / 29 dias: '$(printf '%s' "$CLI_29" | grep -i 'claude code')'"
fi

# O relatório sai no último episódio da semana, que o calendário decide: na
# semana da Sexta-feira Santa de 2026, é a quinta.
F_QUI="$(python3 scripts/relatorio.py --fecha-semana 2026-08-27; echo $?)"
F_SEX="$(python3 scripts/relatorio.py --fecha-semana 2026-08-28; echo $?)"
F_SANTA="$(python3 scripts/relatorio.py --fecha-semana 2026-04-02; echo $?)"
if [[ "$F_QUI" == 1 && "$F_SEX" == 0 && "$F_SANTA" == 0 ]]; then
  ok "relatório fecha a semana na sexta, ou na quinta quando a sexta é feriado"
else
  bad "fechamento de semana errado — quinta $F_QUI, sexta $F_SEX, quinta santa $F_SANTA"
fi

FAKE_SEX="$(mktemp -d)"
cat > "$FAKE_SEX/claude" <<STUB
#!/bin/sh
cat > episodes/2026-08-28.md <<'MD'
---
episode: 2
title: Sexta de teste
---
CampsCast, episódio dois. Eu sou um agente de IA. Uma pauta. Ficha: Claude Opus cinco ponto cinco, cópia sintética da voz. Até o próximo episódio.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-28.md 10 00:04","num_turns":1,"usage":{"input_tokens":1}}'
STUB
chmod +x "$FAKE_SEX/claude"
: > "$ESTADO_ARQ"
CLAUDE_BIN="$FAKE_SEX/claude" bash scripts/run_episode.sh --date 2026-08-28 --only research,relatorio >/dev/null 2>&1 || true
ESTADO_SEX="$(cat "$ESTADO_ARQ" 2>/dev/null)"; REL_SEX="$(cat memoria/autor/2026-W35.md 2>/dev/null)"
rm -rf "$FAKE_SEX" memoria/autor/2026-W35.md; rm -f episodes/2026-08-28.md logs/2026-08-28.log logs/2026-08-28-*.json
if [[ "$REL_SEX" == *"semana 2026-W35"* && "$ESTADO_SEX" == *'"relatorio": {'*'"semana": "2026-W35"'* ]]; then
  ok "na sexta, o orquestrador grava o relatório do autor e põe o resumo no estado.json"
else
  bad "passo do relatório de sexta falhou — relatório: ${REL_SEX:0:80} / estado: ${ESTADO_SEX:-vazio}"
fi
# Em 09/10 o relatório saiu sem o próprio episódio de sexta: era gerado antes de
# o registro do dia ser gravado, que só fecha no fim da execução.
if [[ "$REL_SEX" == *"| 28/08 | 2 | Sexta de teste |"* ]]; then
  ok "o relatório de sexta inclui o episódio do próprio dia"
else
  bad "relatório de sexta sem o episódio do dia — ${REL_SEX:0:300}"
fi

# Site no fim do episódio (04/11): até aqui os dados do estúdio subiam à mão, e
# sem isso o estúdio dizia "atrasado" a partir das 08:00. Sobe só depois de um
# episódio publicado, e falhar não derruba o episódio. Sem o .env nesta cópia,
# e sem áudio, o publish.py não sobe nada; o site vai para o SITE_ARQ.
ENV_SITE=""
if [[ -f .env ]]; then ENV_SITE="$(mktemp)"; mv .env "$ENV_SITE"; fi
FAKE_SITE="$(mktemp -d)"; EST_SITE="$(mktemp -d)"
cat > "$FAKE_SITE/claude" <<STUB
#!/bin/sh
cat > episodes/2026-08-25.md <<'MD'
---
episode: 2
title: Terça de teste
window_start: 2026-08-24
window_end: 2026-08-24
---
CampsCast, episódio dois. Eu sou um agente de IA. Uma pauta. Ficha: Claude Opus cinco ponto cinco, cópia sintética da voz. Até o próximo episódio.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":1,"usage":{"input_tokens":1}}'
STUB
chmod +x "$FAKE_SITE/claude"
roda_site() {  # $1: etapas; $2: SITE_ARQ
  rm -f episodes/2026-08-25.md logs/2026-08-25.log; : > "$ESTADO_ARQ"
  ESTUDIO_DIR="$EST_SITE" SITE_ARQ="$2" CLAUDE_BIN="$FAKE_SITE/claude" \
    bash scripts/run_episode.sh --date 2026-08-25 --only "$1" >/dev/null 2>&1
  echo "rc=$? $(grep -oE 'Site atualizado|AVISO: site não atualizado' logs/2026-08-25.log | tr '\n' ' ')$(grep -o '"estado": "[a-z]*"' "$ESTADO_ARQ")"
}
: > "$SITE_ARQ"
SITE_OK="$(roda_site research,publish,site "$SITE_ARQ")"; SITE_CHAVES="$(cat "$SITE_ARQ")"
: > "$SITE_ARQ"
SITE_SEM_PUB="$(roda_site research,site "$SITE_ARQ")"; SITE_CHAVES_SEM_PUB="$(cat "$SITE_ARQ")"
SITE_FALHA="$(roda_site research,publish,site /caminho/que/nao/existe/site.txt)"
rm -rf "$FAKE_SITE" "$EST_SITE"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ -n "$ENV_SITE" ]]; then mv "$ENV_SITE" .env; fi
if [[ "$SITE_OK" == 'rc=0 Site atualizado "estado": "ok"' && "$SITE_CHAVES" == *"estudio/ultimo.json"* ]]; then
  ok "episódio publicado sobe o site no fim, com os dados do dia"
else
  bad "site não subiu depois do episódio — $SITE_OK / ${SITE_CHAVES:0:80}"
fi
if [[ "$SITE_SEM_PUB" == 'rc=0 "estado": "ok"' && -z "$SITE_CHAVES_SEM_PUB" ]]; then
  ok "sem a etapa de publicação, o site fica como está"
else
  bad "site subiu sem episódio publicado — $SITE_SEM_PUB / ${SITE_CHAVES_SEM_PUB:0:80}"
fi
if [[ "$SITE_FALHA" == 'rc=0 AVISO: site não atualizado "estado": "ok"' ]]; then
  ok "falha ao subir o site vira aviso no log; o episódio continua ok"
else
  bad "falha no site afetou o episódio — $SITE_FALHA"
fi

# Expiração de fios (25/10): com 20 fios no teto e onze abertos contra um
# fechado em três semanas, fio sem marco há 30 dias sai da leitura diária para
# memoria/fios-expirados/AAAA.md. Nada se apaga, e rodar duas vezes não duplica.
EXP_DIR="$(mktemp -d)"; mkdir -p "$EXP_DIR/memoria"
cat > "$EXP_DIR/memoria/fios.md" <<'FIM'
# Fios em aberto

Cabeçalho.

---

## F-001 · Parado há 40 dias
- aberto: 2026-09-01 (ep. 1)
- pergunta: sai?
- marcos:
  - 2026-09-15 (ep. 2) — marco antigo
- situação: aberto
- rever até: 2027-01-31

## F-002 · Aberto há tempo, marco recente
- aberto: 2026-08-01 (ep. 1)
- pergunta: sai?
- marcos:
  - 2026-10-20 (ep. 3) — marco novo
- situação: aberto
- rever até: 2027-01-31

## F-003 · Aberto há 10 dias, sem marco
- aberto: 2026-10-15 (ep. 4)
- pergunta: sai?
- marcos:
- situação: aberto
- rever até: 2027-01-31
FIM
EXP1="$(FIOS_ARQ="$EXP_DIR/memoria/fios.md" python3 scripts/expira_fios.py --data 2026-10-25 2>&1)"
EXP2="$(FIOS_ARQ="$EXP_DIR/memoria/fios.md" python3 scripts/expira_fios.py --data 2026-10-25 2>&1)"
RESTO="$(cat "$EXP_DIR/memoria/fios.md")"; CEMITERIO="$(cat "$EXP_DIR/memoria/fios-expirados/2026.md" 2>/dev/null)"
rm -rf "$EXP_DIR"
if [[ "$EXP1" == "F-001" && -z "$EXP2" && "$RESTO" != *"F-001"* && "$RESTO" == *"F-002"* \
      && "$RESTO" == *"F-003"* && "$RESTO" == *"Cabeçalho."* \
      && "$CEMITERIO" == *"## F-001 · Parado há 40 dias"* && "$CEMITERIO" == *"- situação: expirado"* \
      && "$CEMITERIO" == *"- expirado: 2026-10-25 — sem marco desde 2026-09-15 (40 dias)"* \
      && "$(printf '%s' "$CEMITERIO" | grep -c '^## F-001')" == "1" ]]; then
  ok "fio sem marco há 30 dias vai para fios-expirados, sem apagar e sem duplicar"
else
  bad "expiração de fios errada — 1ª: '$EXP1', 2ª: '$EXP2' / cemitério: ${CEMITERIO:0:200}"
fi

# Repetição de pauta por link: rede de segurança para quando a lista no prompt
# tiver teto. As pautas do próprio dia já estão no índice e não contam.
cat > "$FIO_DIR/indice.json" <<'FIM'
{"items": [
  {"episode": "2026-09-14", "title": "Pauta antiga", "source_url": "https://www.openai.com/index/coisa/"},
  {"episode": "2026-10-05", "title": "Pauta de hoje", "source_url": "https://anthropic.com/news/nova"},
  {"episode": "2026-08-20", "title": "Mesmo link, mais antiga ainda", "source_url": "https://openai.com/index/coisa"},
  {"episode": "2026-08-24", "title": "Listagem genérica", "source_url": "https://developers.openai.com/changelog"}
]}
FIM
cat > "$FIO_DIR/roteiro.md" <<'FIM'
---
date: 2026-10-05
topics:
  - title: Pauta que repete
    source_name: OpenAI
    source_url: http://openai.com/index/coisa?utm=x
  - title: Pauta nova
    source_name: Anthropic
    source_url: https://anthropic.com/news/nova
  - title: Outra notícia na mesma página de listagem
    source_name: OpenAI
    source_url: https://developers.openai.com/changelog/
---
corpo
FIM
REP="$(python3 scripts/confere_repeticao.py "$FIO_DIR/roteiro.md" --indice "$FIO_DIR/indice.json" --data 2026-10-05)"
if [[ "$(printf '%s\n' "$REP" | grep -c '^repetição: ')" == 1 && "$REP" == *"2026-09-14"*"Pauta antiga"* ]]; then
  ok "repetição de pauta pelo link, ignorando esquema, www, barra, parâmetros e páginas de listagem"
else
  bad "conferência de repetição errada: '${REP}'"
fi

# Fio que volta do episódio anterior (26/11: Riemann abriu o 61 e o 62). Conta
# aberto, marco e fechado, nos fios em aberto e nos fechados; a pauta vem da
# nota do índice, e a abertura, da primeira pauta de cada roteiro.
SEG_DIR="$(mktemp -d)"; mkdir -p "$SEG_DIR/memoria/fios-fechados" "$SEG_DIR/episodes"
cat > "$SEG_DIR/memoria/fios.md" <<'FIM'
# Fios
## F-010 · Abre ontem e hoje
- aberto: 2026-10-02 (ep. 4)
- marcos:
  - 2026-10-05 (ep. 5) — volta
## F-011 · Pula um episódio
- aberto: 2026-09-30 (ep. 3)
- marcos:
  - 2026-10-05 (ep. 5) — volta
## F-012 · Sem nota no índice
- aberto: 2026-09-30 (ep. 3)
- marcos:
  - 2026-10-02 (ep. 4) — um
  - 2026-10-05 (ep. 5) — dois
## F-013 · Episódio anterior só na pergunta
- aberto: 2026-09-30 (ep. 3)
- pergunta: o que saiu em 2026-10-02 (ep. 4) se confirma?
- marcos:
  - 2026-10-05 (ep. 5) — confirma
FIM
cat > "$SEG_DIR/memoria/fios-fechados/2026.md" <<'FIM'
## F-009 · Fecha hoje, fora da abertura
- aberto: 2026-09-28 (ep. 2)
- marcos:
  - 2026-10-02 (ep. 4) — quase
- fechado: 2026-10-05 (ep. 5) — cumprido
FIM
for par in "2026-10-02 4 https://a.com/x https://b.com/y" "2026-10-05 5 https://c.com/z https://d.com/w"; do
  set -- $par
  printf -- '---\ndate: %s\nepisode: %s\ntopics:\n  - title: Abertura\n    source_url: %s\n  - title: Segunda\n    source_url: %s\n---\ncorpo\n' \
    "$1" "$2" "$3" "$4" > "$SEG_DIR/episodes/$1.md"
done
cat > "$SEG_DIR/indice.json" <<'FIM'
{"items": [
  {"episode": "2026-10-02", "title": "Abertura de ontem", "source_url": "https://a.com/x", "note": "Marcos: F-010 aberto."},
  {"episode": "2026-10-02", "title": "Segunda de ontem", "source_url": "https://b.com/y", "note": "Marco em F-009."},
  {"episode": "2026-10-05", "title": "Abertura de hoje", "source_url": "https://www.c.com/z/", "note": "Marcos: F-010 e F-0120."},
  {"episode": "2026-10-05", "title": "Segunda de hoje", "source_url": "https://d.com/w", "note": "Fecha F-009."}
]}
FIM
SEG="$(python3 scripts/confere_repeticao.py "$SEG_DIR/episodes/2026-10-05.md" --indice "$SEG_DIR/indice.json" \
  --fios "$SEG_DIR/memoria/fios.md" --data 2026-10-05)"
SEG_SEM="$(printf -- '---\ndate: 2026-10-05\ntopics:\n  - title: x\n    source_url: https://c.com/z\n---\n' > "$SEG_DIR/sem.md"; \
  python3 scripts/confere_repeticao.py "$SEG_DIR/sem.md" --indice "$SEG_DIR/indice.json" --fios "$SEG_DIR/memoria/fios.md" --data 2026-10-05)"
rm -rf "$SEG_DIR"
if [[ "$(printf '%s\n' "$SEG" | grep -c 'volta do episódio anterior')" == 3 \
      && "$SEG" == *"F-010 (Abre ontem e hoje) volta do episódio anterior (4), e a pauta abriu os dois episódios"* \
      && "$SEG" == *"F-009 (Fecha hoje, fora da abertura) volta do episódio anterior (4); o fio fechou hoje"* \
      && "$SEG" == *"F-012 (Sem nota no índice) volta do episódio anterior (4); a nota do índice de hoje não diz em que pauta"* \
      && "$SEG" != *"F-011"* && "$SEG" != *"F-013"* && -z "$SEG_SEM" ]]; then
  ok "fio que volta do episódio anterior vira aviso, com a pauta e se ela abriu os dois"
else
  bad "conferência de fio em episódios seguidos errada: '${SEG}' / sem número: '${SEG_SEM}'"
fi

FAKE_FIO="$(mktemp -d)"
cat > "$FAKE_FIO/claude" <<STUB
#!/bin/sh
cat > episodes/2026-08-25.md <<'MD'
---
episode: 2
topics:
  - title: Repetida
    source_url: https://openai.com/index/coisa
---
CampsCast, episódio dois. Eu sou um agente de IA. Uma pauta. Ficha: Claude Opus cinco ponto cinco, cópia sintética da voz. Até o próximo episódio.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK episodes/2026-08-25.md 10 00:04","num_turns":1,"usage":{"input_tokens":1}}'
STUB
chmod +x "$FAKE_FIO/claude"
printf '%s' '{"cachedGrowthBookFeatures": {"tengu_clever_orbit": true}}' > "$FIO_DIR/claude.json"
FIOS_ARQ="$FIO_DIR/ruim.md" PAUTAS_INDICE="$FIO_DIR/indice.json" CLAUDE_BIN="$FAKE_FIO/claude" \
  CLAUDE_JSON="$FIO_DIR/claude.json" INTERRUPTORES_ARQ="$FIO_DIR/interruptores.json" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
ULTIMA="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
LOG_CC="$(grep -c 'Claude Code — tengu_clever_orbit: ligado' logs/2026-08-25.log 2>/dev/null)"
rm -rf "$FAKE_FIO" "$FIO_DIR"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$ULTIMA" == *'"avisos_roteiro": ['*"fios: "* && "$ULTIMA" == *"repetição: "* \
      && "$ULTIMA" == *'"fios_abertos": '* ]]; then
  ok "avisos de fios e de repetição chegam ao registro, com o tamanho dos fios"
else
  bad "fios ou repetição não chegaram ao registro: ${ULTIMA:-vazio}"
fi
if [[ "$ULTIMA" == *"claude code: experimento tengu_clever_orbit ligado"* && "$LOG_CC" == "1" ]]; then
  ok "experimento do Claude Code ligado vira linha no log e aviso no registro, que o relatório da semana mostra"
else
  bad "experimento ligado não chegou ao log ($LOG_CC) ou ao registro: ${ULTIMA:0:200}"
fi

# ------------------------------------------------------------- dados do estúdio
# O site mostra cada personagem fazendo um pedaço do prompt-mestre. Passo novo
# no prompt sem dono no site precisa falhar aqui, não sumir da página.
if ORF="$(python3 scripts/estudio.py --orfaos 2>&1)"; then
  ok "todo passo e toda seção do prompt-mestre têm personagem no site"
else
  bad "passo do prompt sem personagem no site: $ORF"
fi

EST_DIR="$(mktemp -d)"
cat > "episodes/${FIXTURE_DATE}.md" <<'MD'
---
date: 1970-01-01
episode: 1
title: Teste do estúdio
words: 10
topics:
  - title: Pauta de teste
    source_name: Teste
    source_url: https://example.com/a
---
Corpo.
MD
cat > "research/${FIXTURE_DATE}.md" <<'MD'
# Log de pesquisa — 1970-01-01

## Páginas lidas, na ordem
1. openai.com/news/ — não abriu (403)

## Escolhas
- terceira vaga: A em vez de B — B não tinha fonte
  primária na janela

## Descartadas
MD
printf '%s\n' '{"data": "1970-01-01", "estado": "ok", "claude": {"sessao": "sessao-teste"}}' > "$EST_DIR/metricas.jsonl"
python3 - "$ROOT" "$EST_DIR/sessao-teste.jsonl" <<'PY'
import json, sys
raiz, saida = sys.argv[1], sys.argv[2]
uso = lambda ts, i, nome, inp: {"type": "assistant", "timestamp": ts, "message": {"content": [{"type": "tool_use", "id": i, "name": nome, "input": inp}]}}
linhas = [
    uso("1970-01-01T08:00:00Z", "a", "Read", {"file_path": f"{raiz}/memoria/temas.md"}),
    uso("1970-01-01T08:00:05Z", "b", "WebFetch", {"url": "https://openai.com/news", "prompt": "x"}),
    {"type": "user", "timestamp": "1970-01-01T08:00:06Z", "message": {"content": [{"type": "tool_result", "tool_use_id": "b", "content": "The server returned HTTP 403 Forbidden."}]}},
    {"type": "assistant", "timestamp": "1970-01-01T08:00:07Z", "message": {"content": [{"type": "text", "text": "Duas pautas firmes. Procurando a terceira."}]}},
    uso("1970-01-01T08:00:09Z", "c", "Write", {"file_path": f"{raiz}/episodes/1970-01-01.md", "content": "x"}),
]
open(saida, "w").write("\n".join(json.dumps(l) for l in linhas) + "\n")
# A leitura feita por um subagente (desde 05/11) entra na linha do tempo; o
# relatório que ele devolve, em inglês e longo, não vira fala de ninguém.
import pathlib
sub = pathlib.Path(saida).with_suffix("") / "subagents"
sub.mkdir(parents=True)
linhas = [
    uso("1970-01-01T08:00:08Z", "d", "WebFetch", {"url": "https://example.org/pagina", "prompt": "x"}),
    {"type": "user", "timestamp": "1970-01-01T08:00:08Z", "message": {"content": [{"type": "tool_result", "tool_use_id": "d", "content": "HTTP 404 Not Found"}]}},
    {"type": "assistant", "timestamp": "1970-01-01T08:00:08Z", "message": {"content": [{"type": "text", "text": "1. example.org/pagina: HTTP 404."}]}},
    # no subagente a leitura que abriu também diz o código: 200 não é porta fechada
    uso("1970-01-01T08:00:08Z", "e", "WebFetch", {"url": "https://example.org/aberta", "prompt": "x"}),
    {"type": "user", "timestamp": "1970-01-01T08:00:08Z", "message": {"content": [{"type": "tool_result", "tool_use_id": "e", "content": "Fetched https://example.org/aberta (HTTP 200 OK, text/html, 10 characters)."}]}},
]
(sub / "agent-s.jsonl").write_text("\n".join(json.dumps(l) for l in linhas) + "\n")
PY
ESTUDIO_DIR="$EST_DIR/saida" TRANSCRICOES_DIR="$EST_DIR" METRICAS_ARQ="$EST_DIR/metricas.jsonl" \
  python3 scripts/estudio.py --date "$FIXTURE_DATE" >/dev/null 2>&1
# 29/11: os episódios de antes de 03/11 ganham página. 03/12: o modelo das
# páginas mudou (endereço oficial, links entre elas), e o --refaz-paginas
# refaz a de todos, sem mexer no ultimo.json.
cat > "episodes/1969-12-31.md" <<'MD'
---
date: 1969-12-31
episode: 1
title: Episódio antigo de teste
words: 5
---
Antigo.
MD
echo "<!-- marca -->" >> "$EST_DIR/saida/roteiros/${FIXTURE_DATE}.html"
ESTUDIO_DIR="$EST_DIR/saida" TRANSCRICOES_DIR="$EST_DIR" METRICAS_ARQ="$EST_DIR/metricas.jsonl" \
  python3 scripts/estudio.py --refaz-paginas >/dev/null 2>&1
REFEITA="$(grep -c '<!-- marca -->' "$EST_DIR/saida/roteiros/${FIXTURE_DATE}.html")"
# No dia seguinte, o roteiro do episódio anterior é refeito com o "próximo".
echo "<!-- marca -->" >> "$EST_DIR/saida/roteiros/1969-12-31.html"
ESTUDIO_DIR="$EST_DIR/saida" TRANSCRICOES_DIR="$EST_DIR" METRICAS_ARQ="$EST_DIR/metricas.jsonl" \
  python3 scripts/estudio.py --date "$FIXTURE_DATE" >/dev/null 2>&1
EST_OK="$(REFEITA="$REFEITA" python3 - "$EST_DIR/saida/${FIXTURE_DATE}.json" "$ROOT" <<'PY' 2>&1
import json, sys
texto = open(sys.argv[1]).read()
d = json.loads(texto)
quem = [e["quem"] for e in d["eventos"]]
assert quem == ["editor", "jornalista", "jornalista", "editor", "jornalista", "jornalista", "jornalista", "roteirista"], quem
assert not any("example.org/pagina: HTTP" in e["texto"] for e in d["eventos"]), d["eventos"]
assert [l["ok"] for l in d["pesquisa"]["leituras"]] == [False, False, True], d["pesquisa"]["leituras"]
assert d["eventos"][0]["t"] == "1970-01-01T05:00:00-03:00", d["eventos"][0]["t"]
assert d["eventos"][2]["texto"] == "openai.com/news não abriu (403)", d["eventos"][2]
assert d["eventos"][3]["origem"] == "agente"
assert d["eventos"][1]["nota"] == "não abriu (403)", d["eventos"][1]
assert d["pesquisa"]["escolhas"] == ["terceira vaga: A em vez de B — B não tinha fonte primária na janela"], d["pesquisa"]["escolhas"]
assert sys.argv[2] not in texto, "caminho da máquina no arquivo público"
# Em 03/11 os links do roteiro e do log iam para o GitHub e davam 404 até o
# commit da noite. Agora o estúdio gera uma cópia de cada um no próprio site.
import pathlib
saida = pathlib.Path(sys.argv[1]).parent
base = json.load(open("config/show.json"))["base_url"].rstrip("/")
assert d["episodio"]["roteiro_url"] == f"{base}/estudio/roteiros/1970-01-01.html", d["episodio"]["roteiro_url"]
assert d["pesquisa"]["url"] == f"{base}/estudio/pesquisa/1970-01-01.html", d["pesquisa"]["url"]
rot = (saida / "roteiros" / "1970-01-01.html").read_text()
pes = (saida / "pesquisa" / "1970-01-01.html").read_text()
assert "Teste do estúdio" in rot and "<p>Corpo.</p>" in rot and 'href="https://example.com/a"' in rot, rot
assert "openai.com/news/ — não abriu (403)" in pes and "<h1>Log de pesquisa — 1970-01-01</h1>" in pes, pes
assert sys.argv[2] not in rot + pes, "caminho da máquina na página pública"
# 29/11: o mapa do site para o Search Console, na raiz, com todo roteiro que
# tem cópia na pasta (o de hoje e os que já estavam), e sem o log de pesquisa.
import xml.etree.ElementTree as ET
antigo = (saida / "roteiros" / "1969-12-31.html").read_text()
assert "Episódio antigo de teste" in antigo and "<p>Antigo.</p>" in antigo, antigo
assert "Log de pesquisa" not in antigo and not (saida / "pesquisa" / "1969-12-31.html").exists(), "log que não existe"
import os
assert os.environ["REFEITA"] == "0", "o --refaz-paginas não refez a página de quem já tinha"
assert "<!-- marca -->" not in antigo, "o dia seguinte não refez o roteiro anterior"
assert json.load(open(saida / "ultimo.json"))["data"] == "1970-01-01", "mexeu no ultimo.json"
# 03/12: cada página diz o próprio endereço oficial, e os roteiros se ligam
# entre si e à lista de todos os episódios.
canon = lambda t: t.split('<link rel="canonical" href="', 1)[1].split('"', 1)[0]
assert canon(rot) == f"{base}/estudio/roteiros/1970-01-01.html", canon(rot)
assert canon(antigo) == f"{base}/estudio/roteiros/1969-12-31.html", canon(antigo)
assert canon(pes) == f"{base}/estudio/pesquisa/1970-01-01.html", canon(pes)
# 26/12: o título de toda página de roteiro era "Roteiro do episódio N", sem a
# notícia, e a capa não dizia "inteligência artificial" nenhuma vez: quem
# procura (gente, buscador ou assistente de IA) não tinha como achar.
assert "<title>Teste do estúdio · CampsCast</title>" in rot, rot[:600]
desc = lambda t: t.split('<meta name="description" content="', 1)[1].split('"', 1)[0]
assert desc(rot) == ("Podcast diário de notícias de IA em português. Episódio 1, de 01/01/1970. "
                     "Teste do estúdio. Roteiro completo e fontes."), desc(rot)
assert all("podcast diário de notícias de inteligência artificial em português" in t for t in (rot, pes, antigo)), "sem a frase"
capa = pathlib.Path("site/index.html").read_text()
frase = "podcast diário de notícias de inteligência artificial em português"
assert frase in capa.split("<title>", 1)[1].split("</title>", 1)[0], "título da capa"
assert capa.split('<p class="lead">', 1)[1].lower().startswith(frase), "primeira frase da capa"
assert '<a rel="prev" href="/estudio/roteiros/1969-12-31.html">Episódio 1: Episódio antigo de teste</a>' in rot, rot
assert 'rel="next"' not in rot, "próximo no episódio mais novo"
assert '<a rel="next" href="/estudio/roteiros/1970-01-01.html">Episódio 1: Teste do estúdio</a>' in antigo, antigo
assert 'rel="prev"' not in antigo, "anterior no episódio mais antigo"
assert all('href="/estudio/roteiros/">Todos os episódios' in t for t in (rot, antigo)), "sem link para a lista"
lista = (saida / "roteiros" / "index.html").read_text()
assert canon(lista) == f"{base}/estudio/roteiros/", canon(lista)
assert "<h2>Janeiro de 1970</h2>" in lista and "<h2>Dezembro de 1969</h2>" in lista, lista
assert 0 < lista.index('href="/estudio/roteiros/1970-01-01.html">Teste do estúdio') \
    < lista.index('href="/estudio/roteiros/1969-12-31.html">Episódio antigo de teste'), "lista fora de ordem"
(saida / "roteiros" / "LEIAME.html").write_text("x")
import importlib; sys.path.insert(0, "scripts"); paginas = importlib.import_module("paginas")
mapa, robots = paginas.mapa_do_site([p.stem for p in (saida / "roteiros").glob("*.html")], base + "/")
ns = "{http://www.sitemaps.org/schemas/sitemap/0.9}"
urls = [(u.findtext(f"{ns}loc"), u.findtext(f"{ns}lastmod")) for u in ET.fromstring(mapa).findall(f"{ns}url")]
assert urls == [(f"{base}/", "1970-01-01"), (f"{base}/estudio/", "1970-01-01"),
                (f"{base}/estudio/roteiros/", "1970-01-01"), (f"{base}/sugestao/", None),
                (f"{base}/privacidade/", None), (f"{base}/estudio/roteiros/1970-01-01.html", "1970-01-01"),
                (f"{base}/estudio/roteiros/1969-12-31.html", "1969-12-31")], urls
assert robots.endswith(f"Sitemap: {base}/sitemap.xml\n") and "Disallow:\n" in robots, robots
# o que o estudio.py gravou na raiz do site é o mesmo mapa, com o roteiro do dia
gravado = (saida.parent / "sitemap.xml").read_text()
assert f"<loc>{base}/estudio/roteiros/1970-01-01.html</loc>" in gravado and "pesquisa" not in gravado, gravado
assert f"<loc>{base}/estudio/roteiros/1969-12-31.html</loc>" in gravado, gravado
assert (saida.parent / "robots.txt").read_text() == robots
# 26/12: os títulos de todas as páginas mudaram, e o mapa seguiu dizendo que a
# de 24/08 era de 24/08: o Google não tinha sinal para reler. A última mudança
# é a data do arquivo, e página que sai igual não é regravada.
import datetime, subprocess
velha, nova = saida / "roteiros" / "1969-12-31.html", saida / "roteiros" / "1970-01-01.html"
fev = datetime.datetime(1970, 2, 3, 12).timestamp()
nova.write_text(nova.read_text() + "<!-- marca -->")
for arq in (velha, nova):
    os.utime(arq, (fev, fev))
subprocess.run([sys.executable, "scripts/estudio.py", "--refaz-paginas"], check=True, capture_output=True,
               env={**os.environ, "ESTUDIO_DIR": str(saida)})
quando = {u.findtext(f"{ns}loc"): u.findtext(f"{ns}lastmod")
          for u in ET.parse(saida.parent / "sitemap.xml").getroot().findall(f"{ns}url")}
assert quando[f"{base}/estudio/roteiros/1969-12-31.html"] == "1970-02-03", "página que não mudou ganhou data nova"
assert quando[f"{base}/estudio/roteiros/1970-01-01.html"] == str(datetime.date.today()), "página refeita com a data velha"
print("ok")
PY
)"
rm -rf "$EST_DIR"; rm -f "episodes/${FIXTURE_DATE}.md" "research/${FIXTURE_DATE}.md" "episodes/1969-12-31.md"
if [[ "$EST_OK" == "ok" ]]; then
  ok "estúdio: transcrição e subagentes viram eventos por personagem, no fuso de São Paulo, com a nota do log e sem caminho da máquina; roteiro e log viram páginas do site, com endereço oficial, anterior, próximo e a lista de todos, e o sitemap lista os roteiros"
else
  bad "dados do estúdio errados: $EST_OK"
fi

# 27/11: título do backlog com dois-pontos ("58 empresas: poucas demissões")
# vira dicionário no leitor do cabeçalho, e o estúdio quebrava; o site ficou
# sem a gravação do dia. O episódio não é afetado.
BKL="$(python3 - <<'PY' 2>&1
import sys; sys.path.insert(0, "scripts")
from publish import parse_front_matter
from estudio import do_backlog
fm = parse_front_matter("""---
from_backlog:
  - Anthropic entrevista 58 empresas: poucas demissões, menos contratação
  - OpenAI e Cisco abrem o Shirudo
---
corpo
""")
assert do_backlog(fm) == ["Anthropic entrevista 58 empresas: poucas demissões, menos contratação",
                          "OpenAI e Cisco abrem o Shirudo"], do_backlog(fm)
assert do_backlog({}) == [] and do_backlog({"from_backlog": None}) == []
print("ok")
PY
)"
if [[ "$BKL" == "ok" ]]; then
  ok "estúdio: título do backlog com dois-pontos não derruba o site"
else
  bad "título do backlog com dois-pontos: $BKL"
fi

# O log de pesquisa é Markdown, e a página dele no site sai de um conversor
# nosso, sem dependências: só o que os logs usam. Texto do log é dado de fora
# (títulos e trechos de páginas), então nada dele vira HTML de verdade.
MDH="$(python3 - <<'PY' 2>&1
import re, sys
sys.path.insert(0, "scripts")
from paginas import md_html
h = md_html("""# Log de pesquisa — 1970-01-01

Janela: um parágrafo
que continua na linha de baixo.

## Páginas lidas
1. openai.com/news — não abriu (403); **7** fechadas
2. https://example.com/a?x=1&y=2 (lido); e `config/x.yaml`
   continuação do item dois

### 1. Uma pauta
- fonte: OpenAI — https://openai.com/index/b/, lido
  - sub-item <script>alert(1)</script>
""")
assert "<h1>Log de pesquisa — 1970-01-01</h1>" in h, h
assert "<p>Janela: um parágrafo que continua na linha de baixo.</p>" in h, h
assert "<h2>Páginas lidas</h2>" in h and "<h3>1. Uma pauta</h3>" in h, h
assert h.count("<ol>") == 1 and h.count("<li>") == 4, h
assert "<b>7</b> fechadas" in h and "<code>config/x.yaml</code>" in h, h
assert re.search(r'<li><a href="https://example.com/a\?x=1&amp;y=2">[^<]+</a> \(lido\); e <code>config/x.yaml</code> continuação do item dois</li>', h), h
assert '<a href="https://openai.com/index/b/">https://openai.com/index/b/</a>, lido' in h, h
assert re.search(r"<li>fonte: .*?<ul>\s*<li>sub-item &lt;script&gt;", h, re.S), h
assert "<script" not in h, h
print("ok")
PY
)"
if [[ "$MDH" == "ok" ]]; then
  ok "log de pesquisa em HTML: títulos, listas com continuação, negrito, código e links, sem HTML do texto"
else
  bad "conversor do log de pesquisa: $MDH"
fi

# Em 03/11 o estúdio tinha uma gravação inteira às 16:38, de "Abrindo o
# estúdio" a "Gravação concluída", que nunca houve: um --dry-run de 02/11 com
# a data de 03/11 escreveu no mesmo log, e o parser leu como gravação.
DRY_EST="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "scripts")
from estudio import ROOT, eventos_log
log = ROOT / "logs" / "1970-01-01.log"
log.write_text("""[16:38:08] ════ CampsCast — episódio 1970-01-01 ════
[16:38:08] MODO DRY-RUN — nada será executado de verdade.
[16:38:08] ── [3/4] Publicação (feed.xml + S3)
[16:38:08] ════ Concluído ════
[05:00:06] ════ CampsCast — episódio 1970-01-01 ════
[05:00:06] ── [1/4] Pesquisa e roteiro (claude -p headless)
[05:15:18] ════ Concluído ════
[06:00:04] ════ CampsCast — episódio 1970-01-01 ════
Nada novo a cobrir: o último dia de notícia disponível já foi coberto.
""", encoding="utf-8")
try:
    horas = [e["t"][11:16] for e in eventos_log("1970-01-01", {})]
finally:
    log.unlink()
assert horas == ["05:00", "05:00", "05:15", "06:00"], horas
print("ok")
PY
)"
if [[ "$DRY_EST" == "ok" ]]; then
  ok "estúdio: execução em --dry-run no log do dia não vira gravação"
else
  bad "estúdio lê dry-run como gravação: $DRY_EST"
fi

# Em 03/11 o café disse "8 portas fecharam na minha cara, 5 da OpenAI" com só
# 2 da OpenAI: as consultas ao archive.org levam openai.com no ?url= e
# contavam como dela. Conta pelo site que respondeu, não pelo texto do endereço.
CAF="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "scripts")
from estudio import conversa
leituras = [{"url": u, "ok": False} for u in (
    "https://openai.com/index/x", "https://help.openai.com/en/articles/1",
    "https://archive.org/wayback/available?url=openai.com/index/x", "https://www.axios.com/a")]
leituras.append({"url": "https://deploymentsafety.openai.com/y", "ok": True})
frase = conversa({"pautas": []}, {"paginas": 5, "sites": 4, "buscas": 0}, {}, leituras)[0]["texto"]
assert frase.endswith("4 portas fecharam na minha cara, 2 da OpenAI."), frase
# Em 04/11 só uma porta fechou, e o café disse "1 portas fecharam".
uma = conversa({"pautas": []}, {"paginas": 5, "sites": 4, "buscas": 0}, {}, leituras[3:])[0]["texto"]
assert uma.endswith("1 porta fechou na minha cara."), uma
print("ok")
PY
)"
if [[ "$CAF" == "ok" ]]; then
  ok "café do estúdio: porta da OpenAI contada pelo site que respondeu, não pelo ?url= do arquivo"
else
  bad "café do estúdio conta portas da OpenAI errado: $CAF"
fi

# O formato do log de pesquisa está no prompt e o site o lê: o exemplo do
# próprio prompt tem de sair do parser com nota por página e escolha.
FMT="$(python3 - <<'PY' 2>&1
import re, sys, textwrap
sys.path.insert(0, "scripts")
from estudio import secao, itens
t = open("prompts/master.md", encoding="utf-8").read()
crase = chr(96)  # sem crase literal: o bash 3.2 do macOS tropeça nela dentro de $( )
passo8 = t.split("8. Escreva " + crase + "research/", 1)[1].split("\n9. ", 1)[0]
cerca = crase * 3
modelo = textwrap.dedent(passo8.split(cerca + "markdown", 1)[1].split(cerca, 1)[0])
notas = [i.partition(" — ")[2] for i in itens(secao(modelo, "Páginas lidas"), r"\d+\. ")]
escolhas = itens(secao(modelo, "Escolhas"), r"- ")
assert len(notas) == 3 and all(notas), notas
assert len(escolhas) == 1 and " em vez de " in escolhas[0], escolhas
print("ok")
PY
)"
if [[ "$FMT" == "ok" ]]; then
  ok "o modelo de log de pesquisa do prompt sai do parser do site com notas e escolhas"
else
  bad "prompt e parser do log de pesquisa divergem: $FMT"
fi

# Os temas do site saem de memoria/temas.md. Em 30/10 os dez viraram um só,
# com o arquivo inteiro no título do T-01.
TEM="$(python3 - <<'PY' 2>&1
import sys
sys.path.insert(0, "scripts")
from estudio import le_temas
t = """## T-NN · <título>
- estado (AAAA-MM-DD): <onde está>

---

## T-01 · Primeiro
- desde: 2026-09-08 (ep. 8)
- estado (2026-10-26): parado.

## T-02 · Segundo
- estado (2026-10-30): andou.
"""
temas = le_temas(t)
assert [x["id"] for x in temas] == ["T-01", "T-02"], temas
assert [x["titulo"] for x in temas] == ["Primeiro", "Segundo"], temas
assert [x["estado_em"] for x in temas] == ["2026-10-26", "2026-10-30"], temas
assert temas[1]["estado"] == "andou.", temas
print("ok")
PY
)"
if [[ "$TEM" == "ok" ]]; then
  ok "temas do site: um por título, cada um com seu estado"
else
  bad "temas do site colados ou sem estado: $TEM"
fi

# ------------------------------------------------------------------- ensaio
# O ensaio roda o agente num dia passado sem tocar na produção: cópia fora do
# repositório, com o estado do commit anterior ao dia, só o token do Claude no
# .env, S3 e aviso desligados, ambiente do launchd (sem o METRICAS_ARQ daqui).
ENS="$(mktemp -d)"
ORI="$ENS/origem"
mkdir -p "$ORI/episodes" "$ORI/memoria"
git -C "$ORI" init -q -b main
ens_dia() {
  printf -- '---\ndate: %s\nwindow_start: %s\nwindow_end: %s\nepisode: %s\ntitle: t\nwords: 10\ntopics: []\n---\nx\n' \
    "$1" "$2" "$2" "$3" > "$ORI/episodes/$1.md"
  printf 'fios de %s\n' "$1" > "$ORI/memoria/fios.md"
  git -C "$ORI" add -A && git -C "$ORI" -c user.name=t -c user.email=t@t commit -qm "$1"
}
ens_dia 2026-10-27 2026-10-26 1
ens_dia 2026-10-28 2026-10-27 2
ens_dia 2026-10-29 2026-10-28 3
cat > "$ENS/claude" <<STUB
#!/bin/sh
env > "$ENS/ambiente"
pwd > "$ENS/onde"
printf -- '---\ndate: 2026-10-29\nwindow_start: 2026-10-28\nwindow_end: 2026-10-28\nepisode: 3\ntitle: ensaio\nwords: 10\ntopics: []\n---\nx\n' > episodes/2026-10-29.md
printf 'fios do ensaio\n' > memoria/fios.md
printf '%s' '{"type":"result","is_error":false,"result":"OK","num_turns":3,"total_cost_usd":0.25,"session_id":"sem-transcricao","usage":{"input_tokens":1},"modelUsage":{"claude-opus-5-5":{"inputTokens":1,"outputTokens":2,"cacheReadInputTokens":30,"cacheCreationInputTokens":4}}}'
STUB
chmod +x "$ENS/claude"
printf 'AWS_SECRET_ACCESS_KEY=nao-pode-ir\nCLAUDE_CODE_OAUTH_TOKEN=token-de-teste\nCLAUDE_BIN=%s\n' "$ENS/claude" > "$ENS/env"
METRICAS_ANTES="$(shasum "$METRICAS_ARQ")"
ens() { ENSAIO_ORIGEM="$ORI" ENSAIO_ENV="$ENS/env" ENSAIO_PLIST="$ENS/sem-plist" bash scripts/ensaio.sh "$@" 2>&1; }
# A sombra do dia parte de uma foto do projeto (o que a produção vai ver), não
# de um commit: --estado PASTA. Foto que já tem o episódio do dia é recusada.
mkdir -p "$ENS/foto"; git -C "$ORI" archive HEAD~1 | tar -x -C "$ENS/foto"
printf 'nao commitado\n' > "$ENS/foto/memoria/rascunho.md"
OUT_FOTO="$(ens --data 2026-10-29 --estado "$ENS/foto" --pasta "$ENS/da-foto")" && RC_FOTO=0 || RC_FOTO=$?
mkdir -p "$ENS/foto-feita"; git -C "$ORI" archive HEAD | tar -x -C "$ENS/foto-feita"
OUT_FOTOFEITA="$(ens --data 2026-10-29 --estado "$ENS/foto-feita" --pasta "$ENS/da-foto-feita" --dry-run)" && RC_FOTOFEITA=0 || RC_FOTOFEITA=$?
# JORNALISTA_MODELO sozinho não liga nada: só prova que a chave da variante passa.
OUT_ENS="$(JORNALISTA_MODELO=claude-haiku-5-5 ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5 \
  ens --data 2026-10-29 --pasta "$ENS/copia")" && RC_ENS=0 || RC_ENS=$?
OUT_INEXATO="$(ens --data 2026-10-29 --de "$(git -C "$ORI" rev-parse HEAD~2)" --pasta "$ENS/inexato" --dry-run)"
OUT_FEITO="$(ens --data 2026-10-29 --de "$(git -C "$ORI" rev-parse HEAD)" --pasta "$ENS/feito")" && RC_FEITO=0 || RC_FEITO=$?
# Outro CLI só no ensaio (--cli): é assim que se mede uma versão nova do Claude
# Code antes de atualizar a produção. O caminho vence o CLAUDE_BIN do .env.
{ printf '#!/bin/sh\n[ "$1" = "--version" ] && { echo "9.9.9 (Claude Code)"; exit 0; }\ntouch "%s/cli2-rodou"\n' "$ENS"; tail -n +2 "$ENS/claude" | sed 's|/ambiente|/ambiente2|; s|/onde|/onde2|'; } > "$ENS/claude2"
chmod +x "$ENS/claude2"
OUT_CLI="$(MEMORIA_DEV=0 ens --data 2026-10-29 --pasta "$ENS/outro-cli" --cli "$ENS/claude2")" && RC_CLI=0 || RC_CLI=$?
OUT_SEMCLI="$(ens --data 2026-10-29 --pasta "$ENS/sem-cli" --cli "$ENS/nao-existe" --dry-run)" && RC_SEMCLI=0 || RC_SEMCLI=$?
ENS_OK="$(python3 - "$ENS" "$RC_ENS" "$(git -C "$ORI" status --porcelain)" "$METRICAS_ANTES" "$(shasum "$METRICAS_ARQ")" <<'PY' 2>&1
import json, os, pathlib, re, subprocess, sys
ens, rc, sujo, antes, depois = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
copia = ens / "copia"
assert rc == "0", f"rc={rc}"
git = lambda *a: subprocess.run(["git", "-C", str(copia), *a], capture_output=True, text=True).stdout
assert git("show", "HEAD:memoria/fios.md") == "fios de 2026-10-28\n", "estado não é o do commit anterior ao dia"
assert (copia / "memoria" / "fios.md").read_text() == "fios do ensaio\n", "o agente não escreveu na cópia"
assert not sujo and (ens / "origem" / "memoria" / "fios.md").read_text() == "fios de 2026-10-29\n", "origem mexida"
assert antes.split()[0] == depois.split()[0], "registro de fora da cópia mexido"
assert (copia / ".env").read_text().splitlines() == [l for l in (ens / "env").read_text().splitlines() if not l.startswith("AWS")], "chave a mais no .env"
amb = (ens / "ambiente").read_text()
assert "AWS_SECRET_ACCESS_KEY" not in amb and "METRICAS_ARQ" not in amb, "ambiente não é o do launchd"
assert f"ESTADO_ARQ={copia}/logs/estado.json" in amb, "estado não desviado"
# De 05 a 08/11 um experimento da Anthropic trocou o WebFetch por um subagente
# (ADR 0013). O orquestrador fixa o modo de leitura; não fica no sorteio.
assert "CLAUDE_CODE_WEB_FETCH_AGENT=0" in amb.splitlines(), "modo de leitura não fixado"
# A versão do Claude Code só muda por decisão: a cópia do CampsCast
# (~/CampsCast-cli) não se atualiza sozinha.
assert "DISABLE_AUTOUPDATER=1" in amb.splitlines(), "o CLI pode se atualizar sozinho"
assert "JORNALISTA_MODELO=claude-haiku-5-5" in amb.splitlines(), "chave da variante não passou ao ensaio"
assert "ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5" in amb.splitlines(), "modelo pequeno da variante não passou"
# O que lê a AWS ou o GitHub de verdade não roda no ensaio (20/11: os quatro
# ensaios do Editor 1.2 tentaram ler os registros de acesso do site).
assert "ACESSOS_SITE=0" in amb.splitlines() and "TRAFEGO_GITHUB=0" in amb.splitlines(), "acessos/tráfego ligados no ensaio"
assert "TERMOMETRO=0" in amb.splitlines(), "termômetro ligado no ensaio"
assert os.path.realpath((ens / "onde").read_text().strip()) == os.path.realpath(copia), "agente fora da cópia"
assert json.loads((copia / "logs" / "estado.json").read_text())["estado"] == "ok"
reg = json.loads((copia / "metricas" / "execucoes.jsonl").read_text().splitlines()[-1])
assert reg["data"] == "2026-10-29" and reg["estado"] == "ok", reg
r = subprocess.run([sys.executable, "-c", "import s3"], cwd=copia / "scripts", capture_output=True, text=True)
assert r.returncode != 0 and "desligado" in r.stderr, "S3 ligado na cópia"
outro = json.loads((ens / "outro-cli" / "ENSAIO.json").read_text())
assert (ens / "cli2-rodou").exists(), "o ensaio não rodou o CLI pedido"
assert outro["cli"] == str(ens / "claude2") and outro["cli_versao"] == "9.9.9", outro
# O log diz qual binário rodou, não só a versão: a cópia do CampsCast
# (~/CampsCast-cli) e o /usr/local/bin/claude podem ter a mesma.
log2 = (ens / "outro-cli" / "logs" / "2026-10-29.log").read_text()
assert f"Claude CLI: 9.9.9 em {ens / 'claude2'}" in log2, [l for l in log2.splitlines() if "CLI" in l]
# E qual Python: o da produção é uma cópia só do CampsCast, e o da máquina muda.
assert re.search(r"Python: 3\.\d+\.\d+ em \S*python3", log2), [l for l in log2.splitlines() if "Python" in l]
assert json.loads((copia / "ENSAIO.json").read_text())["cli"] is None
reg2 = json.loads((ens / "outro-cli" / "metricas" / "execucoes.jsonl").read_text().splitlines()[-1])
foto = json.loads((ens / "da-foto" / "ENSAIO.json").read_text())
assert foto["estado_commit"] == f"foto:{ens / 'foto'}" and foto["estado_exato"], foto
assert (ens / "da-foto" / "memoria" / "rascunho.md").read_text() == "nao commitado\n", "a foto não foi copiada"
assert (ens / "da-foto" / "episodes" / "2026-10-29.md").exists(), "o agente da foto não rodou"
assert reg2["claude_cli"] == "9.9.9", reg2.get("claude_cli")
# O modelo pequeno fica fixado no da ficha: em 21/11 o CLI 2.1.323 trocou o
# Haiku 4.5 pelo 5.5 sozinho. Pedido de fora (o primeiro ensaio) ainda vence.
ficha = json.load(open("config/agentes.json"))["agentes"]["editor"]["historico"][-1]["modelo_pequeno"]
amb2 = (ens / "ambiente2").read_text().splitlines()
assert any(l.startswith(f"ANTHROPIC_DEFAULT_HAIKU_MODEL={ficha}") for l in amb2), [l for l in amb2 if "HAIKU" in l]
# A memória das sessões de desenvolvimento (~/.claude/projects/<pasta>/memory)
# entrava no contexto do agente da produção: o índice MEMORY.md, com linha sobre
# audiência, e as instruções de memória automática (medido em 12/12, nos
# episódios de 07 a 11/12). MEMORIA_DEV=0 corta as duas
# (CLAUDE_CODE_DISABLE_AUTO_MEMORY=1) e passa ao ensaio; sem pedir, nada muda,
# até o ensaio e a decisão do autor. O log diz qual dos dois rodou.
assert not any(l.startswith("CLAUDE_CODE_DISABLE_AUTO_MEMORY=") for l in amb.splitlines()), "memória cortada sem pedir"
assert "CLAUDE_CODE_DISABLE_AUTO_MEMORY=1" in amb2, "MEMORIA_DEV=0 não chegou ao CLI do ensaio"
assert "Memória das sessões de desenvolvimento: cortada (MEMORIA_DEV=0)" in log2, [l for l in log2.splitlines() if "emória" in l]
log1 = (copia / "logs" / "2026-10-29.log").read_text()
assert "Memória das sessões de desenvolvimento: no contexto" in log1, [l for l in log1.splitlines() if "emória" in l]
print("ok")
PY
)"
rm -rf "$ENS"
if [[ "$ENS_OK" == "ok" && "$OUT_INEXATO" == *"estado inexato"* && "$OUT_ENS" != *"estado inexato"* && $RC_FEITO -ne 0 \
      && $RC_CLI -eq 0 && $RC_SEMCLI -ne 0 && "$OUT_SEMCLI" == *"--cli"* \
      && $RC_FOTO -eq 0 && $RC_FOTOFEITA -ne 0 && "$OUT_FOTOFEITA" == *"já tem episódio"* ]]; then
  ok "ensaio: dia passado numa cópia com o estado certo, sem chave a mais, sem S3, sem tocar no real, e com outro CLI se pedido"
else
  bad "ensaio: $ENS_OK | rc do commit que já tem o dia: $RC_FEITO | --cli: $RC_CLI, inexistente: $RC_SEMCLI $OUT_SEMCLI | foto: $RC_FOTO, feita: $RC_FOTOFEITA $OUT_FOTOFEITA"
fi

# --------------------------------------------------------------------- site
# A página de privacidade promete "sem rastreamento". Fonte, estilo ou script
# vindo de outro servidor entrega o IP de quem visita; em 01/11 todas as
# páginas pediam as fontes ao Google. Link para clicar (<a>) não conta, nem o
# <link rel="canonical"> (03/12): ele diz ao buscador o endereço oficial e o
# navegador não baixa nada dele.
FORA="$(python3 - <<'PY' 2>&1
import pathlib, re
achados = []
for p in sorted(pathlib.Path("site").rglob("*.html")):
    for m in re.finditer(r"<(link|script)\b[^>]*\b(href|src)\s*=\s*[\"']?(https?:)?//[^\s\"'>]+",
                         p.read_text(encoding="utf-8"), flags=re.I):
        if re.match(r'<link\s+rel="canonical"', m.group(0)):
            continue
        achados.append(f"{p}: {m.group(0)}")
for p in sorted(pathlib.Path("site").rglob("*.css")):
    for m in re.finditer(r"(@import|url\()\s*[\"']?(https?:)?//[^\s\"')]+", p.read_text(encoding="utf-8"), flags=re.I):
        achados.append(f"{p}: {m.group(0)}")
print("ok" if not achados else "\n".join(achados))
PY
)"
if [[ "$FORA" == "ok" ]]; then
  ok "site: nenhuma página carrega fonte, estilo ou script de outro servidor"
else
  bad "site carrega coisa de fora: $FORA"
fi

# O site sobe para o mesmo bucket do podcast. O publica_site.py não pode
# escrever em cima do feed, do áudio ou do estado, tem de subir o HTML por
# último e não pode subir nada que a bucket policy deixe fechado (daria 403 no
# ar, em silêncio).
PUB="$(python3 - <<'PY' 2>&1
import contextlib, io, pathlib, sys, tempfile
sys.path.insert(0, "scripts")
import publica_site as ps
from s3 import bucket_policy

with tempfile.TemporaryDirectory() as d:
    s = pathlib.Path(d)
    for nome in ["index.html", "capa/capa.css", "capa/capa-960.jpg", "estudio/index.html", "estudio/app.js",
                 "estudio/elenco.json", "estudio/ultimo.json", "estudio/2026-10-30.json", "estudio/LEIAME.md",
                 "estudio/folha.html", "sugestao/index.html", "privacidade/index.html", "fontes/a.woff2",
                 "fontes/OFL.txt", ".DS_Store", "capa/.DS_Store", "sitemap.xml", "robots.txt"]:
        (s / nome).parent.mkdir(parents=True, exist_ok=True)
        (s / nome).write_text("x")
    # As páginas do roteiro e do log ficam na pasta de um dia para o outro; sobem
    # as do dia que o site mostra e o roteiro anterior, que ganhou o "próximo"
    # (03/12); as mais antigas continuam no bucket. A lista sobe sempre.
    (s / "estudio/ultimo.json").write_text('{"data": "2026-11-03"}')
    for nome in ["estudio/roteiros/2026-11-03.html", "estudio/pesquisa/2026-11-03.html",
                 "estudio/roteiros/2026-10-30.html", "estudio/pesquisa/2026-10-30.html",
                 "estudio/roteiros/2026-10-29.html", "estudio/roteiros/index.html"]:
        (s / nome).parent.mkdir(parents=True, exist_ok=True)
        (s / nome).write_text("x")
    itens = ps.lista(s)
    chaves = [c for _, c, _, _ in itens]
    assert set(chaves) == {"index.html", "capa/capa.css", "capa/capa-960.jpg", "estudio/index.html", "estudio/app.js",
                           "estudio/elenco.json", "estudio/ultimo.json", "sugestao/index.html",
                           "privacidade/index.html", "fontes/a.woff2", "fontes/OFL.txt",
                           "estudio/roteiros/2026-11-03.html", "estudio/pesquisa/2026-11-03.html",
                           "estudio/roteiros/2026-10-30.html", "estudio/roteiros/index.html",
                           "sitemap.xml", "robots.txt"}, chaves
    assert chaves[-1] == "index.html" and all(c.endswith(".html") for c in chaves[-4:]), chaves
    tipos = {c: (t, k) for _, c, t, k in itens}
    assert tipos["estudio/index.html"] == ("text/html; charset=utf-8", "max-age=300"), tipos
    assert tipos["fontes/a.woff2"] == ("font/woff2", "max-age=86400"), tipos
    # o mapa muda a cada episódio; o robots.txt quase nunca
    assert tipos["sitemap.xml"] == ("application/xml; charset=utf-8", "max-age=300"), tipos
    assert tipos["robots.txt"] == ("text/plain; charset=utf-8", "max-age=86400"), tipos
    # uma vez, depois do --refaz-paginas: sobem também as páginas dos dias anteriores
    todas = {c for _, c, _, _ in ps.lista(s, todas_as_paginas=True)}
    assert todas - set(chaves) == {"estudio/roteiros/2026-10-29.html", "estudio/pesquisa/2026-10-30.html"}, \
        todas - set(chaves)

    # cada chave que sobe está aberta na policy
    abertos = bucket_policy("b")["Statement"][1]["Resource"]
    for c in chaves:
        assert any(r == f"arn:aws:s3:::b/{c}" or (r.endswith("/*") and f"arn:aws:s3:::b/{c}".startswith(r[:-1]))
                   for r in abertos), f"{c} sobe mas fica fechado na policy"

    # sobe tudo pelo put dado, na ordem da lista
    feitos = []
    with contextlib.redirect_stdout(io.StringIO()):
        ps.publica(itens, lambda b, k, dados, t, cache_control: feitos.append(k), "b")
    assert feitos == chaves, feitos

    # sem os dados do estúdio, para antes de subir
    (s / "estudio/ultimo.json").unlink()
    try:
        ps.lista(s); raise AssertionError("subiria sem o ultimo.json")
    except ps.Recusa as e:
        assert "estudio.py" in str(e), e
    (s / "estudio/ultimo.json").write_text("x")

    # arquivo com nome de coisa do podcast: recusa tudo
    for intruso in ["feed.xml", "audio/2026-10-30.mp3", "estado.json"]:
        (s / intruso).parent.mkdir(parents=True, exist_ok=True)
        (s / intruso).write_text("x")
        try:
            ps.lista(s); raise AssertionError(f"subiria {intruso}")
        except ps.Recusa:
            pass
        (s / intruso).unlink()
print("ok")
PY
)"
if [[ "$PUB" == "ok" ]]; then
  ok "publica_site: não toca no podcast, HTML por último, tudo aberto na policy"
else
  bad "publica_site: $PUB"
fi

# 03/12: o www, o /index.html e os links com ?de= entregam a mesma página; a
# tag canonical diz ao Google qual é o endereço oficial. Escrita à mão nas
# páginas fixas, ela tem de bater com o base_url e com a pasta de cada uma.
CANON="$(python3 - <<'PY' 2>&1
import json, pathlib, re
base = json.load(open("config/show.json"))["base_url"].rstrip("/")
for arq, caminho in [("site/index.html", "/"), ("site/estudio/index.html", "/estudio/"),
                     ("site/sugestao/index.html", "/sugestao/"), ("site/privacidade/index.html", "/privacidade/")]:
    achadas = re.findall(r'<link rel="canonical" href="([^"]+)">', pathlib.Path(arq).read_text())
    assert achadas == [base + caminho], (arq, achadas)
print("ok")
PY
)"
if [[ "$CANON" == "ok" ]]; then
  ok "site: as páginas fixas dizem o próprio endereço oficial, no domínio do feed"
else
  bad "site, endereço oficial: $CANON"
fi

# A função do CloudFront roda na frente do feed e dos MP3: tem de deixar passar
# intacto tudo o que tem extensão. Roda no Node ou no JavaScript do macOS.
CF_JS="$(mktemp)"
{ cat config/cloudfront-site.js; cat <<'JS'
var falhas = [];
function ev(uri, qs) { return { request: { uri: uri, querystring: qs || {} } }; }
function confere(nome, obtido, esperado) { if (obtido !== esperado) falhas.push(nome + ": " + obtido); }
confere("raiz", handler(ev("/")).uri, "/index.html");
confere("pasta", handler(ev("/estudio/")).uri, "/estudio/index.html");
confere("sem barra", handler(ev("/estudio", { replay: { value: "1" } })).headers.location.value, "/estudio/?replay=1");
confere("studio", handler(ev("/studio")).headers.location.value, "/estudio/");
confere("studio fundo", handler(ev("/studio/x", { sim: { value: "05:07" } })).headers.location.value, "/estudio/?sim=05:07");
confere("multi", handler(ev("/sugestao", { a: { value: "1", multiValue: [{ value: "1" }, { value: "2" }] } })).headers.location.value, "/sugestao/?a=1&a=2");
["/feed.xml", "/audio/2026-10-30.mp3", "/cover.jpg", "/estado.json", "/capa/capa.css", "/estudio/ultimo.json"].forEach(function (u) {
  var r = handler(ev(u)); confere(u, r.uri + "|" + (r.statusCode || ""), u + "|");
});
falhas.length ? falhas.join("; ") : "ok";
JS
} > "$CF_JS"
if command -v node >/dev/null 2>&1; then
  CF="$(node -p "$(cat "$CF_JS")" 2>&1)"
elif command -v osascript >/dev/null 2>&1; then
  CF="$(osascript -l JavaScript "$CF_JS" 2>&1)"
else
  CF="sem node nem osascript"
fi
rm -f "$CF_JS"
if [[ "$CF" == "ok" ]]; then
  ok "função do CloudFront: índice das pastas, /studio, e feed e MP3 intactos"
else
  bad "função do CloudFront: $CF"
fi

head_ "21. Jornalista e custo de modelo que o CLI não conhece"

# O CLI 2.1.283 não conhece o Haiku 5.5 nem o Sonnet 5.5: marca o custo deles
# como "unknown" e cobra como Opus 5.5 (ADR 0013). O registro refaz a conta
# desses pela tabela própria e guarda a do CLI ao lado.
if CUSTO_OK="$(python3 - <<'FIM' 2>&1
import sys
sys.path.insert(0, "scripts")
from registro import resumo_claude
u = lambda **k: {"inputTokens": 0, "outputTokens": 0, "cacheReadInputTokens": 0, "cacheCreationInputTokens": 0, **k}
d = {"usage": {"input_tokens": 1}, "total_cost_usd": 10.5, "modelUsage": {
    "claude-opus-5-5": u(costUSD=5.0, costBasis="list"),
    "claude-sonnet-5-5": u(inputTokens=1_000_000, outputTokens=100_000, cacheReadInputTokens=1_000_000,
                           cacheCreationInputTokens=400_000, costUSD=5.5, costBasis="unknown")}}
r = resumo_claude(d, "claude-opus-5-5")
# Sonnet 5.5 como subagente: 2 + 1 + 0,2 + 0,4 × 2 × 1,25 = 4,2; mais os 5 do Opus.
assert abs(r["custo_estimado_usd"] - 9.2) < 1e-9 and r["custo_cli_usd"] == 10.5, r
r = resumo_claude({"usage": {}, "total_cost_usd": 7.83, "modelUsage": {"claude-opus-5-5": u(costUSD=7.83, costBasis="list")}},
                  "claude-opus-5-5")
assert r["custo_estimado_usd"] == 7.83 and "custo_cli_usd" not in r, r
# O modelo pequeno faz as buscas, e cada uma custa US$ 0,01 em qualquer modelo:
# o CLI soma no costUSD, e a conta refeita também (ensaio de 08/11 com o Haiku 5.5).
d = {"usage": {}, "total_cost_usd": 1.0, "modelUsage": {
    "claude-haiku-5-5": u(inputTokens=1_000_000, outputTokens=100_000, webSearchRequests=18, costUSD=1.0, costBasis="unknown")}}
r = resumo_claude(d, "claude-opus-5-5")
assert abs(r["custo_estimado_usd"] - (0.10 + 0.05 + 0.18)) < 1e-9, r
print("ok")
FIM
)" && [[ "$CUSTO_OK" == "ok" ]]; then
  ok "custo de modelo que o CLI não conhece sai da tabela própria, não do preço do Opus"
else
  bad "custo de modelo desconhecido do CLI: $CUSTO_OK"
fi

# Com JORNALISTA=1, um hook barra o WebFetch fora do Jornalista. A tentativa
# barrada fica na transcrição como erro, e não pode virar leitura nem porta
# fechada em nenhuma medição.
JN_DIR="$(mktemp -d)"
JN_OK="$(python3 - "$JN_DIR" <<'FIM' 2>&1
import json, os, pathlib, subprocess, sys
d = pathlib.Path(sys.argv[1])
sys.path.insert(0, "scripts")
import jornalista
from transcricoes import BARRADA
barra = lambda e: subprocess.run([sys.executable, "scripts/jornalista.py", "barra"], input=json.dumps(e),
                                 capture_output=True, text=True)
r = barra({"tool_name": "WebFetch", "tool_input": {"url": "https://x"}})
assert r.returncode == 2 and BARRADA in r.stderr and '"jornalista"' in r.stderr, r
assert barra({"tool_name": "WebFetch", "agent_id": "a1", "agent_type": "jornalista"}).returncode == 0
assert barra({"tool_name": "WebFetch", "agent_id": "a1", "agent_type": "general-purpose"}).returncode == 2
assert barra({"tool_name": "Read"}).returncode == 0
r = subprocess.run([sys.executable, "scripts/jornalista.py", "barra"], input="não é json", capture_output=True, text=True)
assert r.returncode == 0, "entrada estranha não pode barrar"
ag = jornalista.agentes("claude-haiku-5-5")["jornalista"]
assert ag["tools"] == ["WebFetch", "Read"] and ag["model"] == "claude-haiku-5-5", ag
assert ag["prompt"] == pathlib.Path("prompts/jornalista.md").read_text(), "prompt do Jornalista"
cmd = jornalista.hook()["hooks"]["PreToolUse"][0]
assert cmd["matcher"] == "WebFetch" and cmd["hooks"][0]["command"].endswith("/scripts/jornalista.py barra"), cmd
assert pathlib.Path(cmd["hooks"][0]["command"].split()[1]).exists(), cmd
# 1.2: o Editor espera o relatório parado. Um segundo hook põe
# run_in_background false em todo pedido ao Jornalista, para o relatório voltar
# como resposta da ferramenta, e não pela fila de notificações.
esp = jornalista.hook()["hooks"]["PreToolUse"][1]
assert esp["matcher"] == "Agent" and esp["hooks"][0]["command"].endswith("/scripts/jornalista.py espera"), esp
espera = lambda e: subprocess.run([sys.executable, "scripts/jornalista.py", "espera"], input=json.dumps(e),
                                  capture_output=True, text=True)
r = espera({"tool_name": "Agent", "tool_input": {"subagent_type": "jornalista", "prompt": "p", "run_in_background": True}})
s = json.loads(r.stdout)["hookSpecificOutput"]
assert r.returncode == 0 and s["hookEventName"] == "PreToolUse", r
assert s["updatedInput"] == {"subagent_type": "jornalista", "prompt": "p", "run_in_background": False}, s
r = espera({"tool_name": "Agent", "tool_input": {"subagent_type": "jornalista", "prompt": "p"}})
assert json.loads(r.stdout)["hookSpecificOutput"]["updatedInput"]["run_in_background"] is False, r
for e in ({"tool_name": "Agent", "tool_input": {"subagent_type": "jornalista", "run_in_background": False}},
          {"tool_name": "Agent", "tool_input": {"subagent_type": "general-purpose", "run_in_background": True}},
          {"tool_name": "WebFetch", "tool_input": {"url": "https://x"}}):
    r = espera(e)
    assert r.returncode == 0 and r.stdout.strip() == "", (e, r)
r = subprocess.run([sys.executable, "scripts/jornalista.py", "espera"], input="não é json", capture_output=True, text=True)
assert r.returncode == 0 and r.stdout.strip() == "", "entrada estranha não pode mexer no pedido"
# Uma sessão: o principal tenta o WebFetch, é barrado, chama o Jornalista,
# e o Jornalista lê duas páginas, uma fechada.
uso = lambda i, nome, inp, mid: {"type": "assistant", "timestamp": "2026-11-09T08:00:00Z",
    "message": {"id": mid, "model": "claude-opus-5-5", "role": "assistant",
                "usage": {"input_tokens": 1, "output_tokens": 1},
                "content": [{"type": "tool_use", "id": i, "name": nome, "input": inp}]}}
res = lambda i, texto, erro=False: {"type": "user", "timestamp": "2026-11-09T08:00:01Z",
    "message": {"role": "user", "content": [{"type": "tool_result", "tool_use_id": i, "content": texto, "is_error": erro}]}}
(d / "s1.jsonl").write_text("\n".join(json.dumps(l) for l in [
    uso("w1", "WebFetch", {"url": "https://openai.com/index/barrada", "prompt": "x"}, "m1"),
    res("w1", f"PreToolUse:WebFetch hook error: [python3 jornalista.py barra]: {jornalista.MOTIVO}", True),
    uso("g1", "Agent", {"subagent_type": "jornalista", "description": "Ler os labs", "prompt": "x"}, "m2"),
]) + "\n")
sub = d / "s1" / "subagents"; sub.mkdir(parents=True)
(sub / "agent-j1.jsonl").write_text("\n".join(json.dumps(l) for l in [
    uso("f1", "WebFetch", {"url": "https://openai.com/index/a", "prompt": "x"}, "m3"),
    res("f1", "Request failed with status code 403", True),
    uso("f2", "WebFetch", {"url": "https://example.org/b", "prompt": "x"}, "m4"),
    res("f2", "# Resumo\nPublicado em 6 de novembro."),
]) + "\n")
(sub / "agent-j1.meta.json").write_text('{"agentType": "jornalista"}')
from registro import contagem_transcricao
from research_trail import trail
from estudio import eventos_agente
r = contagem_transcricao(d / "s1.jsonl")
assert r["leituras"] == 2 and r["subagentes"] == 1, r
assert trail(d / "s1.jsonl")["lidas"] == ["https://openai.com/index/a", "https://example.org/b"]
fechadas = [e["url"] for e in eventos_agente(d / "s1.jsonl") if e.get("acao") == "fechada"]
assert fechadas == ["https://openai.com/index/a"], fechadas
# O vigia: com o Jornalista, o modelo dele é esperado; conta pedidos e barradas.
env = {**os.environ, "TRANSCRICOES_DIR": str(d)}
agj = d / "agente.json"
agj.write_text(json.dumps({"session_id": "s1", "modelUsage": {"claude-opus-5-5": {}, "claude-haiku-4-5-20251001": {},
                                                               "claude-haiku-5-5": {}}}))
vig = lambda *a: subprocess.run([sys.executable, "scripts/confere_claude.py", "depois", "--agente", str(agj),
                                 "--modelo", "claude-opus-5-5", *a], capture_output=True, text=True, env=env)
r = vig("--jornalista", "claude-haiku-5-5")
assert r.stdout == "" and "jornalista 1, barradas 1" in r.stderr, (r.stdout, r.stderr)
assert "modelo inesperado: claude-haiku-5-5" in vig().stdout, "sem o Jornalista, o modelo dele é inesperado"
# Jornalista ligado e não chamado; ou o hook falhou e o principal leu direto.
(d / "s2.jsonl").write_text(json.dumps(uso("w2", "WebFetch", {"url": "https://x"}, "m5")) + "\n")
agj.write_text(json.dumps({"session_id": "s2", "modelUsage": {"claude-opus-5-5": {}}}))
r = vig("--jornalista", "claude-haiku-5-5")
assert "nunca chamado" in r.stdout and "leu 1 página direto" in r.stdout, r.stdout
print("ok")
FIM
)"
rm -rf "$JN_DIR"
if [[ "$JN_OK" == "ok" ]]; then
  ok "Jornalista: hook barra o WebFetch fora dele, e a tentativa barrada não vira leitura nem porta fechada"
else
  bad "Jornalista: $JN_OK"
fi

# A ficha dos agentes (config/agentes.json) é a versão de cada um. Prompt,
# modelo ou ferramentas que mudam sem versão nova fazem o teste falhar: é
# assim que o registro pode dizer que versão rodou.
FICHA_DIR="$(mktemp -d)"
if FICHA_OK="$(python3 - "$FICHA_DIR" <<'FIM' 2>&1
import json, os, pathlib, re, subprocess, sys
d = pathlib.Path(sys.argv[1])
sys.path.insert(0, "scripts")
import agentes, jornalista, estudio
r = subprocess.run([sys.executable, "scripts/agentes.py", "confere"], capture_output=True, text=True)
assert r.returncode == 0, r.stdout
f = agentes.ficha()["agentes"]
orq = pathlib.Path("scripts/run_episode.sh").read_text()
padrao = lambda var: re.search(rf'^{var}="\$\{{{var}:-([^}}]+)\}}"', orq, re.M).group(1)
ed, jn = f["editor"]["historico"][-1], f["jornalista"]["historico"][-1]
assert ed["modelo"] == padrao("CLAUDE_MODEL") and ed["esforco"] == padrao("EDITOR_ESFORCO"), "modelo do Editor fora da ficha"
assert ",".join(ed["ferramentas"]) == re.search(r'^\s*FERRAMENTAS="([^"$]+)"', orq, re.M).group(1), "ferramentas do Editor"
assert jn["modelo"] == padrao("JORNALISTA_MODELO"), "modelo do Jornalista fora da ficha"
# O resumidor das páginas: fixado no orquestrador desde 21/11 (o CLI 2.1.323 trocava sozinho).
m = re.search(r'ANTHROPIC_DEFAULT_HAIKU_MODEL="\$\{ANTHROPIC_DEFAULT_HAIKU_MODEL:-([^}]+)\}"', orq)
# O orquestrador fixa o ID completo ("claude-haiku-4-5-20251001"); a ficha, o modelo.
assert (m.group(1) if m else "claude-haiku-4-5").startswith(ed["modelo_pequeno"]), "modelo pequeno do Editor fora da ficha"
assert jn["ferramentas"] == jornalista.agentes(jn["modelo"])["jornalista"]["tools"], "ferramentas do Jornalista"
assert set(jn["prompts"]) == {"prompts/jornalista.md", "prompts/leitura-pelo-jornalista.md"}
for nome, ag in f.items():
    vs = [v["versao"] for v in ag["historico"]]
    assert len(set(vs)) == len(vs) and all(re.fullmatch(r"\d+\.\d+(\.\d+)?", v) for v in vs), vs
    assert set(ag["personagens"]) <= {p["id"] for p in estudio.ELENCO}, ag["personagens"]
ativos = lambda j: subprocess.run([sys.executable, "scripts/agentes.py", "ativos", "--jornalista", j],
                                  capture_output=True, text=True, env={**os.environ, **extra})
extra = {}
assert json.loads(ativos("0").stdout) == {"editor": ed["versao"]}
assert json.loads(ativos("1").stdout) == {"editor": ed["versao"], "jornalista": jn["versao"]}
# Prompt mudado sem versão nova: a execução registra, com aviso no log.
falsa = json.loads(pathlib.Path("config/agentes.json").read_text())
falsa["agentes"]["editor"]["historico"][-1]["prompts"]["prompts/master.md"] = "000000000000"
(d / "agentes.json").write_text(json.dumps(falsa))
extra = {"AGENTES_ARQ": str(d / "agentes.json")}
r = ativos("0")
assert json.loads(r.stdout) == {"editor": ed["versao"] + "+mudado"} and "mudou e a ficha não" in r.stderr, (r.stdout, r.stderr)
# O estúdio: quem faz o Jornalista hoje é o Editor, porque o Jornalista não está na produção.
assert estudio.quem_faz("jornalista")["id"] == "editor" and estudio.quem_faz("locutor") is None
assert set(estudio.ficha_agentes()) == {"editor", "jornalista", "divulgador"}
# O Divulgador roda à parte (scripts/divulga.py): o modelo, o esforço e as
# ferramentas da ficha são os do script, e ele não entra na ficha do episódio.
import divulga
dv = f["divulgador"]["historico"][-1]
assert (dv["modelo"], dv["esforco"], dv["ferramentas"]) == (divulga.MODELO, divulga.ESFORCO, divulga.FERRAMENTAS), "Divulgador fora da ficha"
assert set(dv["prompts"]) == {"prompts/divulgador.md", "config/divulgacao.md"}
assert not f["divulgador"]["producao"] and "WebFetch" not in dv["ferramentas"] and "Bash" not in dv["ferramentas"]
print("ok")
FIM
)" && [[ "$FICHA_OK" == "ok" ]]; then
  ok "ficha dos agentes bate com prompts, modelos e ferramentas; prompt mudado sem versão vira aviso"
else
  bad "ficha dos agentes: $FICHA_OK"
fi
rm -rf "$FICHA_DIR"

# Desligado, o orquestrador chama o CLI como sempre; ligado, passa o Jornalista,
# o hook e o acréscimo ao prompt, e libera a ferramenta Agent.
FAKE_JN="$(mktemp -d)"
cat > "$FAKE_JN/claude" <<STUB
#!/bin/sh
printf '%s\n' "\$@" > "$FAKE_JN/args.txt"
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_JN/claude"
CLAUDE_BIN="$FAKE_JN/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
ARGS_DESL="$(cat "$FAKE_JN/args.txt" 2>/dev/null)"
JORNALISTA=1 JORNALISTA_MODELO=claude-haiku-5-5 CLAUDE_BIN="$FAKE_JN/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
ARGS_LIG="$(cat "$FAKE_JN/args.txt" 2>/dev/null)"
LOG_LIG="$(cat logs/2026-08-25.log 2>/dev/null)"
REG_LIG="$(tail -1 "$METRICAS_ARQ" 2>/dev/null | python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin).get("agentes"), sort_keys=True))' 2>/dev/null)"
VERS_LIG="$(python3 scripts/agentes.py ativos --jornalista 1 | python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin), sort_keys=True))')"
rm -rf "$FAKE_JN"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$ARGS_DESL" != *"--agents"* && "$ARGS_DESL" != *"--settings"* && "$ARGS_DESL" != *"Leitura de páginas nesta execução"* \
      && "$ARGS_DESL" == *"WebSearch,WebFetch"* && "$ARGS_DESL" != *",Agent"* \
      && "$ARGS_LIG" == *"--agents"* && "$ARGS_LIG" == *'"model": "claude-haiku-5-5"'* \
      && "$ARGS_LIG" == *"jornalista.py barra"* && "$ARGS_LIG" == *"jornalista.py espera"* \
      && "$ARGS_LIG" == *"WebFetch,Agent"* \
      && "$ARGS_LIG" == *"## Leitura de páginas nesta execução: pelo Jornalista"* \
      && "$LOG_LIG" == *"Jornalista ligado: lê as páginas no claude-haiku-5-5"* \
      && "$LOG_LIG" == *"Agentes: editor "*" · jornalista "* && -n "$VERS_LIG" && "$REG_LIG" == "$VERS_LIG" ]]; then
  ok "Jornalista desligado por padrão; ligado, o CLI recebe o subagente, o hook e o acréscimo ao prompt, e o registro guarda as versões"
else
  bad "chave do Jornalista no orquestrador — desligado: $(printf '%s' "$ARGS_DESL" | grep -c -- '--agents') --agents; ligado: $(printf '%s' "$ARGS_LIG" | grep -- '^--' | tr '\n' ' ')"
fi

# A busca pelo Parallel (BUSCA=parallel): desligada por padrão; ligada, o
# servidor MCP do Parallel entra no lugar do WebSearch, o WebFetch fica (o do
# Parallel só para página que ele não abre), e a
# chave não aparece em argumento, log nem arquivo (o CLI expande a variável).
FAKE_PL="$(mktemp -d)"
cat > "$FAKE_PL/claude" <<STUB
#!/bin/sh
printf '%s\n' "\$@" > "$FAKE_PL/args.txt"
proximo=0
for a in "\$@"; do
  [ "\$proximo" = 1 ] && cat "\$a" > "$FAKE_PL/mcp.json" && proximo=0
  [ "\$a" = "--mcp-config" ] && proximo=1
done
printf '%s' '{"type":"result","is_error":true,"result":"parado de propósito","usage":{}}'
STUB
chmod +x "$FAKE_PL/claude"
CLAUDE_BIN="$FAKE_PL/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
PL_DESL="$(cat "$FAKE_PL/args.txt" 2>/dev/null)"
BUSCA=parallel PARALLEL_API_KEY=chave-de-teste-123 CLAUDE_BIN="$FAKE_PL/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research >/dev/null 2>&1 || true
PL_LIG="$(cat "$FAKE_PL/args.txt" 2>/dev/null)"
PL_MCP="$(cat "$FAKE_PL/mcp.json" 2>/dev/null)"
PL_LOG="$(cat logs/2026-08-25.log 2>/dev/null)"
rm -rf "$FAKE_PL"; rm -f logs/2026-08-25.log logs/2026-08-25-*.json
PL_OK="$(PL_MCP="$PL_MCP" python3 -c '
import json, os
c = json.loads(os.environ["PL_MCP"])["mcpServers"]["parallel"]
assert c["type"] == "http" and c["url"] == "https://mcp.parallel.ai/mcp?tools=web_search,web_fetch", c
assert c["headers"]["Authorization"] == "Bearer ${PARALLEL_API_KEY}", "a chave foi escrita no arquivo"
assert json.loads(c["headers"]["x-parallel-mcp-config"]) == {"web_search": {"override": {"mode": "advanced"}}}
print("ok")' 2>&1)"
if [[ "$PL_OK" == "ok" && "$PL_DESL" != *"--mcp-config"* && "$PL_DESL" != *"Busca na web nesta execução"* \
      && "$PL_LIG" == *"Read,Write,Edit,Glob,Grep,mcp__parallel__web_search,WebFetch,mcp__parallel__web_fetch"* \
      && "$PL_LIG" == *"--disallowedTools"*"WebSearch"* && "$PL_LIG" == *"--strict-mcp-config"* \
      && "$PL_LIG" == *"## Busca na web nesta execução: pelo Parallel"* && "$PL_LIG" == *"### Página que o WebFetch não abre"* \
      && "$PL_LOG" == *"Busca pelo Parallel (advanced)"* \
      && "$PL_LIG$PL_LOG$PL_MCP" != *"chave-de-teste-123"* ]]; then
  ok "busca pelo Parallel desligada por padrão; ligada, entra no lugar do WebSearch, e a chave não aparece em lugar nenhum"
else
  bad "busca pelo Parallel: $PL_OK | $(printf '%s' "$PL_LIG" | grep -- '^--' | tr '\n' ' ')"
fi

# A sombra do dia (scripts/sombra.py): foto do projeto antes da produção,
# variantes uma depois da outra (nunca juntas: batem nos mesmos sites), cada
# uma com o seu ambiente, e nada roda se a produção não terminar bem.
SOMBRA_OK="$(python3 - <<'FIM' 2>&1
import json, os, pathlib, subprocess, sys, tempfile, time
T = pathlib.Path(tempfile.mkdtemp())
o = T / "origem"; (o / "episodes").mkdir(parents=True); (o / "memoria").mkdir()
(o / "episodes" / "2026-11-20.md").write_text("ep\n"); (o / "memoria" / "fios.md").write_text("fios\n")
(o / ".gitignore").write_text(".env\nlogs/\n"); (o / ".env").write_text("SEGREDO=1\n")
g = lambda *a: subprocess.run(["git", "-C", str(o), *a], capture_output=True, check=True)
g("init", "-q", "-b", "main"); g("add", "-A"); g("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x")
(o / "memoria" / "novo.md").write_text("ainda sem commit\n")
cli = T / "cli-falso"; cli.write_text("#!/bin/sh\necho 9.9.9\n"); cli.chmod(0o755)
sobre = T / "sobre" / "prompts"; sobre.mkdir(parents=True); (sobre / "master.md").write_text("PROMPT 1.3\n")
falso = T / "ensaio-falso"
falso.write_text("""#!/bin/sh
pasta=""; data=""; prev=""
for a in "$@"; do [ "$prev" = "--pasta" ] && pasta="$a"; [ "$prev" = "--data" ] && data="$a"; prev="$a"; done
echo "inicio $(python3 -c 'import time;print(time.time())') ${BUSCA:-} ${ANTHROPIC_DEFAULT_HAIKU_MODEL:-} $*" >> "%s/chamadas"
sleep 1
mkdir -p "$pasta/metricas" "$pasta/episodes"
printf '{"data": "%%s", "estado": "ok", "origem": "registrado", "claude": {"custo_estimado_usd": 1.5}}\\n' "$data" > "$pasta/metricas/execucoes.jsonl"
printf -- '---\\ntitle: Huang volta a NVIDIA, e um Claude interno diz ter provado algo\\nwords: 1200\\ntopics:\\n  - title: Pauta da variante\\n---\\nx\\n' > "$pasta/episodes/$data.md"
mkdir -p "$pasta/research"
printf -- '## Escolhas\\n- nenhuma disputa\\n\\n## Título\\n- termo: Huang — o nome mais procurado do dia\\n\\n## Entraram no episódio\\n' > "$pasta/research/$data.md"
echo "fim $(python3 -c 'import time;print(time.time())')" >> "%s/chamadas"
""" % (T, T)); falso.chmod(0o755)
met = T / "metricas.jsonl"; met.write_text(json.dumps({"data": "2026-11-24", "estado": "ok", "origem": "registrado"}) + "\n")
cfg = {"ate": "2099-12-31", "espera_producao_ate": "23:59",
       "variantes": [{"id": "X", "nome": "cli e busca", "cli": str(cli), "env": {"BUSCA": "parallel"}},
                     {"id": "Y", "nome": "editor novo", "sobrepoe": str(T / "sobre")}],
       "verificador": {"ligado": True}, "parallel_usd": {"busca": 0.005, "leitura": 0.001}}
(T / "sombra.json").write_text(json.dumps(cfg))
env = {**os.environ, "SOMBRA_DIR": str(T / "sombra"), "SOMBRA_CONFIG": str(T / "sombra.json"),
       "SOMBRA_ORIGEM": str(o), "SOMBRA_ENSAIO": str(falso), "METRICAS_ARQ": str(met),
       "SOMBRA_INTERVALO": "0.1", "BUSCA": "claude"}
roda = lambda *a, **k: subprocess.run([sys.executable, "scripts/sombra.py", *a], capture_output=True, text=True,
                                      env={**env, **k})
r = roda("--data", "2026-11-24", "--sem-verificador")
assert r.returncode == 0, r.stdout + r.stderr
dia = T / "sombra" / "2026-11-24"; foto = dia / "foto"
assert (foto / "memoria" / "novo.md").exists() and (foto / "episodes" / "2026-11-20.md").exists(), "foto incompleta"
assert not (foto / ".env").exists(), "a foto levou o .env"
ch = (T / "chamadas").read_text().splitlines()
assert [l.split()[0] for l in ch] == ["inicio", "fim", "inicio", "fim"], ch
assert float(ch[2].split()[1]) >= float(ch[1].split()[1]), "variantes ao mesmo tempo"
assert " parallel " in ch[0] and f"--cli {cli}" in ch[0] and f"--estado {foto}" in ch[0], ch[0]
assert " parallel " not in ch[2] and f"--codigo {dia / 'codigo-Y'}" in ch[2], ch[2]
assert (dia / "codigo-Y" / "prompts" / "master.md").read_text() == "PROMPT 1.3\n"
assert (dia / "codigo-Y" / "scripts" / "sombra.py").exists(), "o código da variante não veio da produção"
comp = (o / "logs" / "sombra-2026-11-24.md").read_text()
assert "| A | Produção |" in comp and "| X |" in comp and "| Y |" in comp and "Pauta da variante" in comp, comp
# O título de cada uma, lado a lado (Editor 1.5): inteiro, o pedaço que as
# listas do celular mostram e o termo que o agente anotou no log.
tit = comp.split("## Títulos", 1)[-1].split("## Pautas", 1)[0] if "## Títulos" in comp else ""
assert "Huang volta a NVIDIA, e um Claude interno diz ter provado algo (62)" in tit, comp
assert 'nas listas: "Huang volta a NVIDIA, e um Claude intern"' in tit, tit
assert "termo: Huang — o nome mais procurado do dia" in tit and "(sem roteiro)" in tit, tit
# Ensaio numa foto antiga (SOMBRA_DIR e SOMBRA_CONFIG de outra pasta): a
# comparação vai para SOMBRA_LOGS, e a da sombra daquele dia, em logs/, fica.
(o / "logs" / "sombra-2026-11-24.md").write_text("a sombra de verdade\n")
r = roda("--compara", "--data", "2026-11-24", SOMBRA_LOGS=str(T / "logs-ensaio"))
assert r.returncode == 0, r.stdout + r.stderr
assert (o / "logs" / "sombra-2026-11-24.md").read_text() == "a sombra de verdade\n", "o ensaio regravou a sombra do dia"
assert "## Títulos" in (T / "logs-ensaio" / "sombra-2026-11-24.md").read_text()
# O verificador roda no Max, no ambiente do diário e sem a chave de API; com
# "paga": "api", pela chave e sem o token. Até 26/12 era sempre pela chave.
(T / "claude-ver").write_text("""#!/bin/sh
echo "${CLAUDE_CODE_OAUTH_TOKEN:-sem}|${ANTHROPIC_API_KEY:-sem}|${CLAUDE_CODE_WEB_FETCH_AGENT:-sem}|${SEGREDO:-sem}" >> "%s/ver-env"
echo '{"situacao": "confirmado"}' > afirmacoes.jsonl; echo '{"total_cost_usd": 1}'
""" % T); (T / "claude-ver").chmod(0o755)
(T / "ver.env").write_text("CLAUDE_CODE_OAUTH_TOKEN=tok-max\nANTHROPIC_API_KEY_VERIFICADOR=chave-api\nSEGREDO=1\n")
limpo = {k: x for k, x in env.items() if k not in ("CLAUDE_CODE_OAUTH_TOKEN", "ANTHROPIC_API_KEY", "CLAUDE_CODE_WEB_FETCH_AGENT")}
for alvo, cv in (("max", {}), ("api", {"paga": "api"})):
    r = subprocess.run([sys.executable, "-c", f"""
import pathlib, sys; sys.path.insert(0, 'scripts'); import sombra
e = pathlib.Path({str(T / 'variante.md')!r}); e.write_text('---\\ndate: 2026-11-24\\n---\\nx')
print(sombra.verifica({alvo!r}, e, e, pathlib.Path({str(T / 'ver')!r}), {cv!r}))"""], capture_output=True, text=True,
        env={**limpo, "VERIFICADOR_ENV_ARQ": str(T / "ver.env"), "CLAUDE_BIN_VERIFICADOR": str(T / "claude-ver")})
    assert "'verificaveis': 1" in r.stdout, r.stdout + r.stderr
assert (T / "ver-env").read_text().splitlines() == ["tok-max|sem|0|sem", "sem|chave-api|0|sem"], (T / "ver-env").read_text()
# Produção que não terminou bem: a sombra não roda.
n = len(ch)
r = roda("--data", "2026-11-02", "--sem-verificador", SOMBRA_ESPERA_ATE="00:00")
assert r.returncode == 1 and "não terminou bem" in r.stdout and len((T / "chamadas").read_text().splitlines()) == n, r.stdout
# A produção já começou: a foto não seria mais a de antes dela.
(o / "logs").mkdir(exist_ok=True); (o / "logs" / "2026-11-26.log").write_text("x")
r = roda("--data", "2026-11-26", "--sem-verificador")
assert r.returncode == 1 and "antes da foto" in r.stdout, r.stdout
# Depois do "ate", o agendamento sai sem fazer nada.
cfg["ate"] = "2020-01-01"; (T / "sombra-velha.json").write_text(json.dumps(cfg))
r = roda("--rotina", SOMBRA_CONFIG=str(T / "sombra-velha.json"))
assert r.returncode == 0 and "encerrada" in r.stdout, r.stdout
r = roda("--data", "2026-11-27", "--dry-run")
assert r.stdout.index("  X:") < r.stdout.index("  Y:") and "BUSCA=parallel" in r.stdout, r.stdout
print("ok")
FIM
)"
if [[ "$SOMBRA_OK" == "ok" ]]; then
  ok "sombra: foto sem o .env, variantes em fila com o ambiente de cada uma, verificador no Max, e nada roda sem a produção ok"
else
  bad "sombra: $SOMBRA_OK"
fi

# ---------------------------------------------------------- varredura dos feeds
# H2 (docs/plano-varredura-por-feeds.md): os feeds dizem o que saiu na janela
# sem modelo nenhum. Tudo aqui é local: arquivos file:// e um servidor HTTP na
# própria máquina que responde 403 ou goteja um byte a cada 0,25 s.
head_ "Varredura dos feeds"
VARR="$(python3 - <<'PYVARR' 2>&1
import gzip, json, os, pathlib, subprocess, sys, tempfile, time
d = pathlib.Path(tempfile.mkdtemp())
erros = []
def grava(nome, texto):
    p = d / nome
    (p.write_bytes(texto) if isinstance(texto, bytes) else p.write_text(texto, encoding="utf-8"))
    return "file://" + str(p)

rss = """<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel><title>t</title>
<item><title>Fala do secretário</title><link>https://exemplo.test/fala</link>
<pubDate>Wed, 11 Nov 2026 01:15:00 +0000</pubDate><description>discurso da noite</description></item>
<item><title><![CDATA[<b>Modelo</b> `novo` &amp; melhor]]></title><link>https://exemplo.test/modelo</link>
<pubDate>Wed, 11 Nov 2026 14:00:00 +0000</pubDate><description>""" + "palavra " * 60 + """</description></item>
<item><title>Repetido</title><link>https://exemplo.test/repetido/</link>
<pubDate>Wed, 11 Nov 2026 15:00:00 +0000</pubDate></item>
</channel></rss>"""
# Feed com os relatórios inteiros dentro, como o da METR em 23/12 (6,6 MB).
sys.path.insert(0, "scripts"); import varredura
g = varredura.processa({"nome": "grande", "url": grava("grande.xml", rss.replace("discurso da noite", "relato " * 1_000_000))}, 10)
if g["erro"] or len(g["itens"]) != 3:
    erros.append(f"feed de 7 MB ficou de fora: {g['erro']}")
atom = """<?xml version="1.0" encoding="utf-8"?><feed xmlns="http://www.w3.org/2005/Atom"><title>a</title>
<entry><title>Antes da meia-noite</title><link rel="replies" href="https://exemplo.test/comentarios"/>
<link rel="alternate" href="https://exemplo.test/atom-1"/><published>2026-11-11T02:30:00Z</published></entry>
<entry><title>De tarde</title><link href="https://exemplo.test/atom-2"/>
<updated>2026-11-11T10:00:00-08:00</updated><summary>resumo atom</summary></entry>
<entry><title>Repetido no atom</title><link href="https://exemplo.test/repetido"/><published>2026-11-11T16:00:00Z</published></entry>
</feed>"""
def sitemap(*urls):
    corpo = "".join(f"<url><loc>{u}</loc><lastmod>{m}</lastmod></url>" for u, m in urls)
    return f'<?xml version="1.0"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{corpo}</urlset>'
sm1 = sitemap(("https://exemplo.test/news/a", "2026-11-11T12:00:00Z"), ("https://exemplo.test/legal/x", "2026-11-11"),
              ("https://exemplo.test/news/b", "2026-11-11"))
sm2 = sitemap(("https://exemplo.test/news/a", "2026-11-11T12:00:00Z"), ("https://exemplo.test/news/b", "2026-11-11"),
              ("https://exemplo.test/news/c", "2026-11-11T18:00:00Z"))
muitos = '<rss version="2.0"><channel>' + "".join(
    f"<item><title>Item {i}</title><link>https://muitos.test/{i}</link><pubDate>Wed, 11 Nov 2026 1{i}:00:00 +0000</pubDate></item>"
    for i in range(8)) + "</channel></rss>"
hf = json.dumps([{"id": "org/modelo-x", "createdAt": "2026-11-11T09:00:00.000Z", "pipeline_tag": "text-generation"},
                 {"id": "org/velho", "createdAt": "2026-10-01T09:00:00.000Z"}])
entidade = '<?xml version="1.0"?><!DOCTYPE r [<!ENTITY a "aaaa">]><rss><channel><item><title>&a;</title></item></channel></rss>'

servidor = d / "servidor.py"
servidor.write_text('''
import http.server, socketserver, sys, time
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/fechado":
            self.send_response(403); self.end_headers(); return
        if self.path == "/gotejando":
            self.send_response(200); self.end_headers()
            for _ in range(60):
                try:
                    self.wfile.write(b" "); self.wfile.flush()
                except OSError:
                    return
                time.sleep(0.25)
            return
        self.send_response(404); self.end_headers()
    def log_message(self, *a): pass
class S(socketserver.ThreadingTCPServer):
    daemon_threads = True
srv = S(("127.0.0.1", 0), H)
open(sys.argv[1], "w").write(str(srv.server_address[1]))
srv.serve_forever()
''')
porta_arq = d / "porta"
srv = subprocess.Popen([sys.executable, str(servidor), str(porta_arq)])
for _ in range(50):
    if porta_arq.exists() and porta_arq.read_text():
        break
    time.sleep(0.1)
porta = porta_arq.read_text()

feeds = [
    {"nome": "RSS", "url": grava("rss.xml", rss)},
    {"nome": "Atom", "url": grava("atom.xml", atom)},
    {"nome": "Site", "tipo": "sitemap", "url": grava("sm.xml", sm1), "caminhos": "^/news/"},
    {"nome": "Muitos", "url": grava("muitos.xml", muitos)},
    {"nome": "HF", "tipo": "hf", "url": grava("hf.json", hf)},
    {"nome": "Comprimido", "url": grava("gz.xml", gzip.compress(rss.replace("exemplo.test", "gz.test").encode()))},
    {"nome": "Entidade", "url": grava("ent.xml", entidade)},
    {"nome": "Quebrado", "url": grava("q.xml", "<rss><channel><item>")},
    {"nome": "Ausente", "url": "file://" + str(d / "nao-existe.xml")},
    {"nome": "Fechado", "url": f"http://127.0.0.1:{porta}/fechado"},
    {"nome": "Gotejando", "url": f"http://127.0.0.1:{porta}/gotejando"},
    # Fonte de primeira mão sem teto: em 17/11 o teto de 6 cortou a manchete do dia.
    {"nome": "Primeira mão", "url": grava("mao.xml", muitos.replace("muitos.test", "mao.test")), "sem_teto": True},
]
cfg = d / "cfg.json"
cfg.write_text(json.dumps({"teto_por_fonte": 6, "prazo_por_feed_s": 2, "prazo_total_s": 3, "feeds": feeds}))
indice = d / "indice.json"
indice.write_text(json.dumps({"items": [{"episode": "2026-11-05", "source_url": "https://exemplo.test/news/a/"}]}))
# Ambiente do launchd: sem LANG, com o texto em português saindo em UTF-8.
amb = {"PATH": os.environ["PATH"], "HOME": os.environ.get("HOME", "/tmp")}
def roda(de, saida, *extra):
    t = time.monotonic()
    r = subprocess.run([sys.executable, "scripts/varredura.py", "--config", str(cfg), "--de", de, "--ate", de,
                        "--episodio", "2026-11-12", "--indice", str(indice), "--saida", str(d / saida), *extra],
                       capture_output=True, text=True, env=amb)
    return r, time.monotonic() - t
try:
    r, seg = roda("2026-11-11", "l11", "--estado", str(d / "vistos.json"))
    r10, _ = roda("2026-11-10", "l10")
finally:
    pass
if r.returncode != 0:
    erros.append(f"rc {r.returncode}: {r.stderr[-300:]}")
if seg > 6:
    erros.append(f"prazo total não segurou: {seg:.1f} s")
l = json.loads((d / "l11.json").read_text(encoding="utf-8"))
md = (d / "l11.md").read_text(encoding="utf-8")
f = {x["nome"]: x for x in l["fontes"]}
links = lambda nome, lista=l: [i["link"] for i in {x["nome"]: x for x in lista["fontes"]}[nome]["na_janela"]]
# Virada do dia: 01:15 UTC de 11/11 é 22:15 de 10/11 em Brasília (o caso Bessent).
l10 = json.loads((d / "l10.json").read_text(encoding="utf-8"))
if "https://exemplo.test/fala" in links("RSS") or "https://exemplo.test/fala" not in links("RSS", l10):
    erros.append("fuso: item de 22:15 de 10/11 caiu no dia errado")
if links("Atom") != ["https://exemplo.test/atom-2"] or "https://exemplo.test/atom-1" not in links("Atom", l10):
    erros.append(f"atom: {links('Atom')}")
if not any("15:00" in i["data"] for i in f["Atom"]["na_janela"]):
    erros.append("atom: -08:00 não virou 15:00 em Brasília")
titulo = [i for i in f["RSS"]["na_janela"] if i["link"].endswith("/modelo")][0]
if titulo["titulo"] != "Modelo novo & melhor" or len(titulo["resumo"]) > 160 or not titulo["resumo"].endswith("…"):
    erros.append(f"limpeza: {titulo['titulo']!r} / {len(titulo['resumo'])}")
if "https://exemplo.test/repetido" in links("Atom"):
    erros.append("endereço repetido entre feeds apareceu duas vezes")
site = f["Site"]["na_janela"]
if sorted(i["link"] for i in site) != ["https://exemplo.test/news/a", "https://exemplo.test/news/b"]:
    erros.append(f"sitemap: caminhos {[i['link'] for i in site]}")
if any(i.get("pagina") != "nova ou editada" for i in site):
    erros.append("sitemap sem estado deveria dizer 'nova ou editada'")
if "- 11/11 · b · https://exemplo.test/news/b" not in md:
    erros.append("sitemap só com data: não deveria inventar hora")
if "já foi ao ar em 05/11" not in md:
    erros.append("marca de já foi ao ar")
if "- +2 desta fonte na janela, fora da lista" not in md or md.count("muitos.test/") != 6:
    erros.append("teto por fonte")
if md.count("mao.test/") != 8:
    erros.append(f"fonte sem teto: {md.count('mao.test/')} itens na lista")
if links("HF") != ["https://huggingface.co/org/modelo-x"]:
    erros.append(f"hf: {links('HF')}")
if len(f["Comprimido"]["na_janela"]) != 2 or f["Comprimido"]["erro"]:
    erros.append(f"gzip: {f['Comprimido']['erro']}")
esperado = {"Entidade": "entidade", "Quebrado": "XML inválido", "Ausente": "rede", "Fechado": "HTTP 403",
            "Gotejando": "prazo total"}
for nome, trecho in esperado.items():
    if trecho not in (f[nome]["erro"] or ""):
        erros.append(f"{nome}: {f[nome]['erro']}")
if "### Falharam" not in md or "Varredura:" not in r.stdout:
    erros.append("falhas fora da lista ou sem linha de resumo")
# Sitemap mudado: vale quando a página foi vista pela primeira vez. A da linha
# de base (primeira leitura) não se sabe dizer; a que nunca foi vista é nova.
(d / "sm.xml").write_text(sm2, encoding="utf-8")
pag = lambda saida: {i["link"]: i["pagina"] for i in json.loads((d / f"{saida}.json").read_text())["fontes"][2]["na_janela"]}
roda("2026-11-11", "l11b", "--estado", str(d / "vistos.json"))
if pag("l11b") != {"https://exemplo.test/news/a": "nova ou editada", "https://exemplo.test/news/b": "nova ou editada",
                   "https://exemplo.test/news/c": "nova"}:
    erros.append(f"estado do sitemap, linha de base: {pag('l11b')}")
# Vista antes do começo da janela: editada. Vista depois da meia-noite, fora da
# linha de base: nova, mesmo já estando na leitura anterior (publicada de madrugada).
sm_url = feeds[2]["url"]
(d / "vistos2.json").write_text(json.dumps({"linha_de_base": {sm_url: "2026-11-01T05:00:00-03:00"},
    "vistas": {sm_url: {"exemplo.test/news/a": "2026-11-01T05:00:00-03:00",
                        "exemplo.test/news/b": "2026-11-11T05:15:00-03:00"}}}))
roda("2026-11-11", "l11c", "--estado", str(d / "vistos2.json"))
depois = json.loads((d / "vistos2.json").read_text())["vistas"][sm_url]
if pag("l11c") != {"https://exemplo.test/news/a": "editada", "https://exemplo.test/news/b": "nova",
                   "https://exemplo.test/news/c": "nova"} \
        or depois["exemplo.test/news/a"] != "2026-11-01T05:00:00-03:00" or "exemplo.test/news/c" not in depois:
    erros.append(f"estado do sitemap: {pag('l11c')} / {depois}")
# Página só editada fica no JSON, mas sai da lista: em 13 a 19/11, as da
# Anthropic foram 23 linhas e nenhuma pauta.
md_c = (d / "l11c.md").read_text(encoding="utf-8")
if "· https://exemplo.test/news/a" in md_c or "- +1 página só editada, fora da lista" not in md_c \
        or "· https://exemplo.test/news/c" not in md_c:
    erros.append("página editada deveria sair da lista, contada")
cfg.write_text("{ não é json")
if roda("2026-11-11", "l-ruim")[0].returncode != 2:
    erros.append("configuração ilegível não deu rc 2")
srv.kill()
print(";".join(erros) if erros else "ok")
PYVARR
)"
if [[ "$VARR" == "ok" ]]; then
  ok "varredura: fuso de Brasília, RSS, Atom, sitemap, Hugging Face e gzip; teto, fonte sem teto, editadas fora, repetidos e já ao ar; falha e prazo não param"
else
  bad "varredura: $VARR"
fi

# No orquestrador, em sombra: depois do agente, fora do prompt, sem bloquear.
FAKE_VAR="$(mktemp -d)"
printf '<rss version="2.0"><channel><item><title>Saiu ontem</title><link>https://exemplo.test/ontem</link><pubDate>Mon, 24 Aug 2026 15:00:00 +0000</pubDate></item></channel></rss>' > "$FAKE_VAR/feed.xml"
printf '{"feeds":[{"nome":"Local","url":"file://%s/feed.xml"}]}' "$FAKE_VAR" > "$FAKE_VAR/cfg.json"
cat > "$FAKE_VAR/claude" <<STUB
#!/bin/sh
printf '%s' "\$2" > "$FAKE_VAR/prompt.txt"
ls logs/varredura-2026-08-25.md > "$FAKE_VAR/durante.txt" 2>&1
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK","usage":{}}'
STUB
chmod +x "$FAKE_VAR/claude"
OUT_VAR="$(VARREDURA=1 VARREDURA_CONFIG="$FAKE_VAR/cfg.json" CLAUDE_BIN="$FAKE_VAR/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
LISTA_VAR="$(cat logs/varredura-2026-08-25.md 2>/dev/null)"
rm -f episodes/2026-08-25.md logs/varredura-2026-08-25.* logs/varredura-vistos.json
OUT_VAR_RUIM="$(VARREDURA=1 VARREDURA_CONFIG="/nao/existe.json" CLAUDE_BIN="$FAKE_VAR/claude" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
OUT_VAR_DESL="$(CLAUDE_BIN="$FAKE_VAR/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
PROMPT_VAR="$(cat "$FAKE_VAR/prompt.txt" 2>/dev/null)"; DURANTE_VAR="$(cat "$FAKE_VAR/durante.txt" 2>/dev/null)"
rm -rf "$FAKE_VAR"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json logs/varredura-*
if [[ "$OUT_VAR" == *"Varredura: 1 itens na janela"* && "$LISTA_VAR" == *"Saiu ontem"* \
      && "$OUT_VAR" == *"Concluído"* && "$DURANTE_VAR" == *"No such file"* \
      && "$PROMPT_VAR" != *"Publicado na janela"* \
      && "$OUT_VAR_RUIM" == *"AVISO: varredura dos feeds falhou"* && "$OUT_VAR_RUIM" == *"Concluído"* \
      && "$OUT_VAR_DESL" != *"Varredura:"* ]]; then
  ok "varredura em sombra: grava depois do agente, fica fora do prompt e não bloqueia"
else
  bad "varredura no orquestrador: $(printf '%s' "$OUT_VAR" | grep -i -m2 'varredura\|ERRO')"
fi

# ------------------------------------------------------------ limite do Max
# scripts/limites_max.py lê a utilização da janela de 5 horas e da semana no
# evento rate_limit_event do stream-json do CLI, antes e depois do agente.
head_ "Limite do Max"
FAKE_MAX="$(mktemp -d)"
# Stub do CLI: na chamada da leitura (stream-json) devolve o evento, com o uso
# subindo a cada chamada; na do agente, escreve o roteiro e devolve o JSON.
cat > "$FAKE_MAX/claude" <<STUB
#!/bin/sh
case "\$*" in
  *stream-json*)
    if [ -n "\$MAX_STUB_MODO" ]; then
      case "\$MAX_STUB_MODO" in
        sem-evento) printf '%s\n' '{"type":"result","subtype":"success","result":"ok"}' ;;
        lento) sleep 5 ;;
      esac
      exit 0
    fi
    n=\$(cat "$FAKE_MAX/n" 2>/dev/null || echo 0); n=\$((n+1)); echo \$n > "$FAKE_MAX/n"
    if [ \$n -eq 1 ]; then u5=0.09; us=0.18; else u5=0.12; us=0.2; fi
    printf '%s\n' '{"type":"system","subtype":"init"}'
    printf '{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":%s,"resetsAt":1794685200},"seven_day":{"utilization":%s,"resetsAt":1794708000}}}}\n' "\$u5" "\$us"
    printf '%s\n' '{"type":"result","subtype":"success","result":"ok"}'
    pwd > "$FAKE_MAX/cwd"
    ;;
  *)
    cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
    printf '%s' '{"type":"result","is_error":false,"result":"OK","usage":{}}'
    ;;
esac
STUB
chmod +x "$FAKE_MAX/claude"
MAXL="$(FAKE_MAX="$FAKE_MAX" python3 - <<'PYMAX' 2>&1
import json, os, subprocess, sys, time
sys.path.insert(0, "scripts")
import limites_max as lm
erros = []
d = os.environ["FAKE_MAX"]
roda = lambda **amb: subprocess.run([sys.executable, "scripts/limites_max.py", "--prazo", "2"], capture_output=True, text=True,
                                    env={**os.environ, "CLAUDE_BIN": d + "/claude", **amb})
r = roda(); j = json.loads(r.stdout)
if r.returncode != 0 or j.get("cinco_horas") != 0.09 or j.get("semana") != 0.18 or not j.get("reset_semana", "").startswith("2026-11-14T23:00"):
    erros.append(f"leitura: {r.stdout.strip()}")
if open(d + "/cwd").read().strip() == os.getcwd():
    erros.append("a leitura rodou na pasta do projeto")
r = roda(MAX_STUB_MODO="sem-evento"); j = json.loads(r.stdout)
if r.returncode != 0 or "erro" not in j:
    erros.append(f"sem evento: {r.stdout.strip()}")
r = roda(MAX_STUB_MODO="sem-evento", ANTHROPIC_API_KEY="x"); j = json.loads(r.stdout)
if "ANTHROPIC_API_KEY" not in j.get("erro", ""):
    erros.append(f"chave de API no ambiente não foi apontada: {j}")
t0 = time.monotonic(); r = roda(MAX_STUB_MODO="lento"); j = json.loads(r.stdout)
if r.returncode != 0 or "sem resposta" not in j.get("erro", "") or time.monotonic() - t0 > 4:
    erros.append(f"prazo: {r.stdout.strip()}")
r = subprocess.run([sys.executable, "scripts/limites_max.py"], capture_output=True, text=True,
                   env={**os.environ, "CLAUDE_BIN": "/nao/existe"})
if r.returncode != 0 or "não encontrado" not in json.loads(r.stdout).get("erro", ""):
    erros.append(f"CLI ausente: {r.stdout.strip()}")
a = {"cinco_horas": 0.09, "semana": 0.18, "reset_cinco_horas": "x", "reset_semana": "s"}
if lm.delta(a, {**a, "cinco_horas": 0.12, "semana": 0.2}) != {"cinco_horas": 3, "semana": 2}:
    erros.append("diferença em pontos")
if lm.delta(a, {**a, "cinco_horas": 0.02, "reset_cinco_horas": "y"})["cinco_horas"] != "reiniciou":
    erros.append("janela que reiniciou no meio")
if lm.delta(a, None) != {"cinco_horas": None, "semana": None} or "sem leitura" not in lm.resumo(a, {"erro": "e"}):
    erros.append("leitura faltando")
print(";".join(erros) if erros else "ok")
PYMAX
)"
if [[ "$MAXL" == "ok" ]]; then
  ok "limite do Max: lê as duas janelas fora da pasta do projeto; sem evento, sem CLI ou lento, sai com erro e rc 0"
else
  bad "limite do Max: $MAXL"
fi

# No orquestrador: lê antes e depois do agente, loga a diferença e grava no registro.
rm -f "$FAKE_MAX/n"
OUT_MAX="$(LIMITES_MAX=1 CLAUDE_BIN="$FAKE_MAX/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
REG_MAX="$(tail -1 "$METRICAS_ARQ" 2>/dev/null)"
rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
OUT_MAX_DESL="$(CLAUDE_BIN="$FAKE_MAX/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
N_DESL="$(cat "$FAKE_MAX/n" 2>/dev/null)"
rm -rf "$FAKE_MAX"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$OUT_MAX" == *"Max: 5 h 9% → 12% (+3) · semana 18% → 20% (+2)"* && "$OUT_MAX" == *"Concluído"* \
      && "$REG_MAX" == *'"gasto_pontos": {"cinco_horas": 3, "semana": 2}'* && "$N_DESL" == "2" \
      && "$OUT_MAX_DESL" != *"Max:"* ]]; then
  ok "limite do Max no orquestrador: antes e depois do agente, no log e no registro; LIMITES_MAX=0 não chama"
else
  bad "limite do Max no orquestrador: $(printf '%s' "$OUT_MAX" | grep -m2 'Max\|ERRO') / registro: ${REG_MAX:0:200}"
fi

# Chave de API no ambiente: o episódio tem de rodar no Max, nunca na API.
FAKE_KEY="$(mktemp -d)"
cat > "$FAKE_KEY/claude" <<STUB
#!/bin/sh
printf '%s' "\${ANTHROPIC_API_KEY:-ausente}" > "$FAKE_KEY/viu"
cat > episodes/2026-08-25.md <<'MD'
---
date: 2026-08-25
window_start: 2026-08-24
window_end: 2026-08-24
title: teste
words: 10
estimated_duration: 0:04
topics: []
from_backlog: []
---

Corpo de teste.
MD
printf '%s' '{"type":"result","is_error":false,"result":"OK","usage":{}}'
STUB
chmod +x "$FAKE_KEY/claude"
OUT_KEY="$(ANTHROPIC_API_KEY=sk-ant-teste CLAUDE_BIN="$FAKE_KEY/claude" bash scripts/run_episode.sh --date 2026-08-25 --only research 2>&1 || true)"
VIU_KEY="$(cat "$FAKE_KEY/viu" 2>/dev/null)"
rm -rf "$FAKE_KEY"; rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
if [[ "$VIU_KEY" == "ausente" && "$OUT_KEY" == *"AVISO: ANTHROPIC_API_KEY no ambiente"* && "$OUT_KEY" == *"Concluído"* ]]; then
  ok "chave de API no ambiente sai antes do agente: o episódio roda no Max"
else
  bad "chave de API no ambiente: o agente viu '${VIU_KEY}'"
fi

# Lembretes do autor no relatório: de 14 dias antes até a data.
LEMB="$(python3 - <<'PYLEMB' 2>&1
import json, os, subprocess, sys, tempfile
d = tempfile.mkdtemp(); arq = os.path.join(d, "l.json")
json.dump({"lembretes": [{"data": "2026-12-24", "texto": "renovar a chave"},
                         {"data": "2026-12-30", "texto": "vence amanhã"},
                         {"data": "data ruim", "texto": "x"}]}, open(arq, "w"))
rel = lambda dia: subprocess.run([sys.executable, "scripts/relatorio.py", "--data", dia], capture_output=True,
                                 text=True, env={**os.environ, "LEMBRETES_ARQ": arq}).stdout
erros = []
if "Lembrete" in rel("2026-12-04"):
    erros.append("apareceu cedo demais")
r = rel("2026-12-18")
if "**Lembrete para 24/12** — renovar a chave" not in r or "**Lembrete para 30/12** — vence amanhã" not in r or "Nada pendente" in r:
    erros.append("faltou na semana")
if "Lembrete para 24/12" in rel("2026-12-31"):
    erros.append("ficou depois da data")
os.remove(arq)
if "Traceback" in rel("2026-12-18"):
    erros.append("sem arquivo de lembretes, quebrou")
print(";".join(erros) if erros else "ok")
PYLEMB
)"
if [[ "$LEMB" == "ok" ]]; then
  ok "lembretes do autor no relatório: de 14 dias antes até a data"
else
  bad "lembretes: $LEMB"
fi

# ------------------------------------------------------------------ Divulgador
# A pauta do post da semana (scripts/divulga.py). O que travava a divulgação
# era o tempo do autor: um post pronto ficou cinco terças sem sair. O agente
# entrega matéria-prima conferida e não publica; o que os testes seguram é a
# conferência, que roda sem modelo, e que nada é enviado sem querer.
export DIV_DIR="$(mktemp -d)"
export DIVULGACAO_DIR="$DIV_DIR/pautas" DIVULGACAO_ARQ="$DIV_DIR/registro.jsonl" DIVULGA_AVISO=0
mkdir -p "$DIVULGACAO_DIR" logs
printf '%s\n' '# Fonte de teste' 'Foram 949 afirmações nos episódios 1 a 40.' \
  'O erro ficou em 7,9% no total.' > logs/divulga-fonte.md
printf '%s\n' 'title: Huang volta' > logs/divulga-fonte-2026-11-24.md

DIV_UNI="$(python3 - <<'FIM' 2>&1
import datetime as dt, pathlib, re, sys
sys.path.insert(0, "scripts")
import divulga as d
D = dt.date.fromisoformat
# Sábado e domingo ainda são a semana que acabou; de segunda a sexta, a anterior.
# 2026 tem 53 semanas ISO: a pauta de 02/01/2027 é da W53, e o post, de 05/01.
for dia, sem in [("2026-11-21", "2026-W47"), ("2026-11-22", "2026-W47"), ("2026-11-23", "2026-W47"),
                 ("2026-11-27", "2026-W47"), ("2026-11-28", "2026-W48"), ("2027-01-02", "2026-W53")]:
    assert d.semana_da_pauta(D(dia)) == sem, (dia, d.semana_da_pauta(D(dia)))
assert d.dia_do_post("2026-W47", 2) == D("2026-11-24") and d.dia_do_post("2026-W53", 2) == D("2027-01-05")
assert d.numeros("5.693 pessoas, 7,9% e o Opus 5.5 às 05h") == {"5693", "7.9", "5.5", "5"}, d.numeros("5.693 pessoas, 7,9% e o Opus 5.5 às 05h")
assert d.canonico("5-5") == "5.5" and d.canonico("08") == "8"
# Nome não é número: em 21/11 a pauta foi barrada pelo "1" de "Verificador V1"
# e pelo "1.2" de "Editor 1.2". Algarismo colado em letra é nome; agente com
# versão que existe na ficha também. Versão que a ficha não tem segue número.
assert d.numeros("o Verificador V1, o Editor 1.2 e o jornalista 1.1") == set(), d.numeros("o Verificador V1, o Editor 1.2 e o jornalista 1.1")
assert d.numeros("o Editor 1.7 e o Opus 5.5") == {"1.7", "5.5"}, d.numeros("o Editor 1.7 e o Opus 5.5")
# Os links do primeiro comentário são os do README (o do repositório, o de
# config/show.json), letra por letra: o do Spotify com "I" no lugar do "l" dá 404.
conf, sabidos = d.config(), pathlib.Path("README.md").read_text() + pathlib.Path("config/show.json").read_text()
for i in conf["primeiro_comentario"]:
    assert i["url"] in sabidos, i["url"]
assert 1 <= conf["dia_do_post"] <= 7 and re.fullmatch(r"\d\d:\d\d", conf["hora_do_post"])

def pauta(fatos, rascunho, semana="2026-W47", extra="## Outras histórias\n\n- outra\n"):
    return ("---\nsemana: %s\npost_para: 2026-11-24\nhistoria: \"teste\"\nestado: rascunho\n---\n\n"
            "## A história\n\nx\n\n## Por que agora\n\nx\n\n## Fatos\n\n"
            "| n | afirmação | tipo | fonte | trecho |\n|---|---|---|---|---|\n%s\n\n"
            "## Rascunho de partida\n\n%s\n\n%s") % (semana, "\n".join(fatos), rascunho, extra)
F1 = "| 1 | 949 afirmações conferidas | citado | logs/divulga-fonte.md:2 | Foram 949 afirmações |"
F2 = "| 2 | 7,9% de erro | citado | logs/divulga-fonte.md:3 | ficou em 7,9% no total |"
F3 = "| 3 | o programa tem 12 semanas | conta | logs/divulga-fonte.md | de 24/08 a 17/11 |"
R = "Conferi 949 afirmações em 12 semanas: 7,9% tinham erro. E você, mede?"
conf_ = lambda t, s="2026-W47": d.confere(t, s, 2200)
r = conf_(pauta([F1, F2, F3], R))
assert r["problemas"] == [] and r["fatos"] == 3 and len(r["contas"]) == 1, r
barra = lambda t, pedaco, s="2026-W47": any(pedaco in p for p in conf_(t, s)["problemas"]) or sys.exit(f"não barrou: {pedaco}: {conf_(t, s)['problemas']}")
barra(pauta([F1, F2, F3], R + " Foram 40 episódios."), "o número 40 está no rascunho")
barra(pauta([F1.replace("divulga-fonte", "nao-existe"), F2, F3], R), "não existe no repositório")
barra(pauta([F1.replace("logs/divulga-fonte.md:2", "../fora.md:1"), F2, F3], R), "não existe no repositório")
barra(pauta([F1.replace("Foram 949", "Foram 950"), F2, F3], R), "o trecho não está na linha 2")
barra(pauta([F1.replace("949 afirmações conferidas", "949 afirmações em 41 episódios"), F2, F3], R), "o número 41 da afirmação")
barra(pauta([F1.replace(".md:2", ".md"), F2, F3], R), "sem linha na fonte")
barra(pauta([F1.replace(".md:2", ".md:99"), F2, F3], R), "tem 3 linhas")
barra(pauta([F1 + " a mais |", F2, F3], R), "colunas")
barra(pauta([F1, F2, F3], R + " Veja em campscast.com.br."), "link ou endereço")
barra(pauta([F1, F2, F3], R, extra=""), "falta a seção 'Outras histórias'")
barra(pauta([F1, F2, F3], R), "a pauta é da 2026-W48", "2026-W48")
assert "não termina em pergunta" in " ".join(conf_(pauta([F1, F2, F3], R.replace("E você, mede?", "Fim.")))["avisos"])
# A data que o nome do arquivo já diz. Em 12/12 a pauta W50 foi barrada pelo
# 24 e pelo 11 de "Título do episódio de 24/11", citando a linha do título de
# episodes/2026-11-24.md: a linha não repete a data, o nome do arquivo é que
# diz. Vale a data do nome escrita como data (24/11, 24/11/2026, 2026-11-24);
# outra data, o mesmo número solto e outro ano seguem barrados.
F4 = "| 4 | Título do episódio de %s: Huang volta | citado | logs/divulga-fonte-2026-11-24.md:1 | title: Huang volta |"
for data in ("24/11", "24/11/2026", "2026-11-24"):
    r = conf_(pauta([F1, F2, F3, F4 % data], R))
    assert r["problemas"] == [], (data, r["problemas"])
barra(pauta([F1, F2, F3, F4 % "25/11"], R), "o número 25 da afirmação")
barra(pauta([F1, F2, F3, F4 % "24/11/2027"], R), "o número 2027 da afirmação")
barra(pauta([F1, F2, F3, F4.replace("Título do episódio de %s", "24 leituras")], R), "o número 24 da afirmação")
barra(pauta([F1, F2, F3, "| 4 | O episódio de 24/11 | citado | logs/divulga-fonte.md:1 | Fonte de teste |"], R), "o número 24 da afirmação")
# A seção trocada não duplica, e o cabeçalho sobrevive a aspas na história.
c = d.com_secao(d.com_secao("## A\n\nx\n", "Conferência", "um"), "Conferência", "dois")
assert c.count("## Conferência") == 1 and "dois" in c and "um" not in c, c
campos, corpo = d.cabecalho(d.monta({"semana": "2026-W47", "historia": 'a "b" c'}, "## A\n\nx\n"))
assert campos == {"semana": "2026-W47", "historia": "a 'b' c"} and corpo.lstrip().startswith("## A"), (campos, corpo)
print("ok")
FIM
)"
if [[ "$DIV_UNI" == "ok" ]]; then
  ok "Divulgador: a semana da pauta, o dia do post, e a conferência barra número sem fonte, trecho que não está na linha e link no corpo"
else
  bad "Divulgador, conferência: $DIV_UNI"
fi

# Ponta a ponta com um agente falso: a pauta, a conferência, a entrega, o
# lembrete e a marca do autor. A chave de API não chega ao agente.
cat > "$DIV_DIR/claude" <<'STUB'
#!/bin/sh
printf '%s\n' "${ANTHROPIC_API_KEY:-sem-chave}" > "$DIV_DIR/chave"
printf '%s\n' "${DISABLE_AUTOUPDATER:-ligado}" > "$DIV_DIR/atualiza"
printf '%s\n' "${CLAUDE_CODE_DISABLE_AUTO_MEMORY:-carrega}" > "$DIV_DIR/memoria"
printf '%s\n' "$@" > "$DIV_DIR/args"
SEM="$(printf '%s\n' "$@" | sed -n 's/^- SEMANA: //p')"
[ "$SEM" = "2026-W49" ] && { printf '%s' '{"type":"result","is_error":true,"result":"Failed to authenticate"}'; exit 0; }
NUM=""; [ "$SEM" = "2026-W48" ] && NUM=" Foram 40 episódios."
cat > "$DIVULGACAO_DIR/$SEM.md" <<MD
---
semana: $SEM
post_para: 2026-11-24
historia: "a conferência dos 40 primeiros"
estado: rascunho
---

## A história

x

## Por que agora

x

## Fatos

| n | afirmação | tipo | fonte | trecho |
|---|---|---|---|---|
| 1 | 949 afirmações conferidas | citado | logs/divulga-fonte.md:2 | Foram 949 afirmações |
| 2 | o programa tem 12 semanas | conta | logs/divulga-fonte.md | de 24/08 a 17/11 |

## Rascunho de partida

Conferi 949 afirmações em 12 semanas.$NUM E você, mede?

## Outras histórias

- outra
MD
printf '%s' "{\"type\":\"result\",\"is_error\":false,\"result\":\"OK $SEM.md\",\"num_turns\":7,\"total_cost_usd\":0.42,\"duration_ms\":61000}"
STUB
chmod +x "$DIV_DIR/claude"
DIV_E2E="$(
  set +e; erros=""
  falha() { erros="$erros; $1"; }
  estado() { sed -n 's/^estado: //p' "$DIVULGACAO_DIR/$1.md"; }
  O1="$(ANTHROPIC_API_KEY=sk-teste CLAUDE_BIN="$DIV_DIR/claude" python3 scripts/divulga.py --data 2026-11-21 --only pauta,confere 2>&1)"; RC=$?
  [[ $RC -eq 0 && "$(estado 2026-W47)" == "conferida" ]] || falha "pauta boa não saiu conferida (rc=$RC): $O1"
  [[ "$(cat "$DIV_DIR/chave")" == "sem-chave" ]] || falha "ANTHROPIC_API_KEY chegou ao agente"
  [[ "$(cat "$DIV_DIR/atualiza")" == "1" ]] || falha "o CLI do Divulgador pode se atualizar sozinho"
  [[ "$(cat "$DIV_DIR/memoria")" == "carrega" ]] || falha "memória de desenvolvimento cortada sem pedir no Divulgador"
  grep -q -- '- POST_PARA: 2026-11-24' "$DIV_DIR/args" && grep -qx 'Read,Write,Glob,Grep' "$DIV_DIR/args" \
    || falha "parâmetros ou ferramentas fora do comando"
  grep -q 'open.spotify.com/show/5toSeNQlZxjbCAFPA1gAuJ' "$DIVULGACAO_DIR/2026-W47.md" \
    && grep -q 'Conferir à mão' "$DIVULGACAO_DIR/2026-W47.md" || falha "primeiro comentário ou contas fora da pauta"
  grep -q '"evento": "pauta", "estado": "ok".*"custo_usd": 0.42' "$DIVULGACAO_ARQ" \
    && grep -q '"evento": "conferencia", "resultado": "ok"' "$DIVULGACAO_ARQ" || falha "registro sem a pauta ou a conferência"
  O2="$(python3 scripts/divulga.py --data 2026-11-21 --only entrega --dry-run 2>&1)"
  [[ "$O2" == *"pauta do post de terça, 24/11"* && "$O2" == *"nada foi enviado"* && "$(estado 2026-W47)" == "conferida" ]] \
    || falha "dry-run da entrega mexeu no estado ou não mostrou a pauta"
  # A rotina inteira: a pauta já existe, o agente não roda de novo; depois de entregue, nada a fazer.
  O3="$(CLAUDE_BIN=/usr/bin/false python3 scripts/divulga.py --data 2026-11-21 --rotina 2>&1)"; RC=$?
  [[ $RC -eq 0 && "$(estado 2026-W47)" == "entregue" ]] || falha "a rotina não entregou (rc=$RC): $O3"
  O4="$(CLAUDE_BIN=/usr/bin/false python3 scripts/divulga.py --data 2026-11-22 --rotina 2>&1)"
  [[ "$O4" == *"Nada a fazer"* ]] || falha "repescagem refez a semana entregue"
  # No dia do post, a rotina é o lembrete do primeiro comentário, e só para a
  # pauta que o autor agendou: desde 28/11 o post é mensal, e a pauta entregue
  # que não virou post não manda e-mail na terça.
  O5="$(python3 scripts/divulga.py --data 2026-11-24 --rotina 2>&1)"
  [[ "$O5" == *"Sem post agendado para hoje"* && "$O5" != *"o primeiro comentário"* ]] \
    && ! grep -q '"evento": "lembrete"' "$DIVULGACAO_ARQ" || falha "lembrete de pauta não agendada: $O5"
  python3 scripts/divulga.py --semana 2026-W47 --marca agendado --minutos 25 >/dev/null 2>&1
  O5="$(python3 scripts/divulga.py --data 2026-11-24 --rotina 2>&1)"
  [[ "$O5" == *"o primeiro comentário"* && "$O5" == *"github.com/campilho/CampsCast"* ]] \
    && grep -q '"evento": "lembrete"' "$DIVULGACAO_ARQ" || falha "lembrete: $O5"
  [[ "$(estado 2026-W47)" == "agendado" && "$(python3 scripts/divulga.py --mostra)" == *"1 de 1 semanas com post agendado"* ]] \
    || falha "marca do autor"
  # Pauta com número sem fonte: barrada, entregue com ressalvas, e a rotina sai com 1.
  O6="$(MEMORIA_DEV=0 CLAUDE_BIN="$DIV_DIR/claude" python3 scripts/divulga.py --data 2026-11-28 --rotina 2>&1)"; RC=$?
  [[ "$(cat "$DIV_DIR/memoria")" == "1" ]] || falha "MEMORIA_DEV=0 não chegou ao agente do Divulgador"
  [[ $RC -eq 1 && "$O6" == *"(com ressalvas)"* && "$(estado 2026-W48)" == "entregue" ]] \
    && grep -q '^conferencia: barrada' "$DIVULGACAO_DIR/2026-W48.md" || falha "pauta barrada (rc=$RC): $O6"
  python3 scripts/divulga.py --semana 2026-W48 --marca sem-post >/dev/null 2>&1
  [[ "$(python3 scripts/divulga.py --data 2026-12-01 --rotina 2>&1)" == *"Sem post para hoje"* ]] || falha "lembrete de semana sem post"
  # Login expirado sai com código 0 e só a mensagem denuncia, como no episódio.
  O7="$(CLAUDE_BIN="$DIV_DIR/claude" python3 scripts/divulga.py --data 2026-12-05 --rotina 2>&1)"; RC=$?
  [[ $RC -eq 3 && ! -f "$DIVULGACAO_DIR/2026-W49.md" ]] && grep -q '"semana": "2026-W49", "evento": "pauta", "estado": "falhou"' "$DIVULGACAO_ARQ" \
    || falha "falha do agente (rc=$RC): $O7"
  printf '%s' "${erros:-ok}"
)"
if [[ "$DIV_E2E" == "ok" ]]; then
  ok "Divulgador ponta a ponta: pauta, conferência, entrega, lembrete e marca; a chave de API não chega ao agente; pauta barrada sai com ressalvas"
else
  bad "Divulgador ponta a ponta: $DIV_E2E"
fi

# O agendamento à parte: sábado para a pauta, o dia e a hora do post para o lembrete.
if command -v plutil >/dev/null 2>&1; then
  PL_DIV="$(bash scripts/install_launchd_divulgador.sh --print 2>&1)"
  ESPERA="$(python3 -c "
import json; c = json.load(open('config/divulgacao.json')); h, m = c['hora_do_post'].split(':')
print(f\"<key>Weekday</key><integer>{c['dia_do_post'] % 7}</integer><key>Hour</key><integer>{int(h)}</integer><key>Minute</key><integer>{int(m)}</integer>\")")"
  if printf '%s' "$PL_DIV" | plutil -lint - >/dev/null 2>&1 && [[ "$PL_DIV" == *"--rotina"* && "$PL_DIV" == *"$ESPERA"* \
        && "$PL_DIV" == *"<key>Weekday</key><integer>6</integer><key>Hour</key><integer>8</integer>"* ]]; then
    ok "agendamento do Divulgador: plist válido, sábado às 08:00 e o lembrete na hora de config/divulgacao.json"
  else
    bad "agendamento do Divulgador: plist inválido ou sem os horários"
  fi
fi

# O Python da produção é uma cópia só do CampsCast, como o Claude Code: o da
# máquina muda com o instalador do python.org ou um `pip install` de outro
# projeto. PYTHON_BIN, do ambiente ou do .env, vai à frente no PATH dos três
# agendamentos; sem ele, vale o do PATH; apontando para o nada, o instalador
# para, em vez de agendar um Python que não existe.
if command -v plutil >/dev/null 2>&1; then
  PYB_DIR="$(mktemp -d)"; mkdir -p "$PYB_DIR/repo/config" "$PYB_DIR/py/bin"
  cp -R scripts "$PYB_DIR/repo/"; cp config/*.json "$PYB_DIR/repo/config/"
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$(command -v python3)" > "$PYB_DIR/py/bin/python3"; chmod +x "$PYB_DIR/py/bin/python3"
  # launchctl falso e pasta de usuário temporária: um instalador que ignorasse o
  # --print não chega ao agendamento de verdade.
  mkdir -p "$PYB_DIR/home"
  for c in claude launchctl; do printf '#!/bin/sh\nexit 0\n' > "$PYB_DIR/py/bin/$c"; chmod +x "$PYB_DIR/py/bin/$c"; done
  PYB_ERR=""
  for s in install_launchd install_launchd_divulgador install_launchd_sombra; do
    printf 'SEGREDO=nao-pode-vazar\nPYTHON_BIN=%s\n' "$PYB_DIR/py/bin/python3" > "$PYB_DIR/repo/.env"
    P="$(env -u PYTHON_BIN HOME="$PYB_DIR/home" PATH="$PYB_DIR/py/bin:$PATH" bash "$PYB_DIR/repo/scripts/$s.sh" --print 2>&1)"
    printf '%s' "$P" | plutil -lint - >/dev/null 2>&1 || PYB_ERR+="$s: plist inválido; "
    [[ "$P" == *"<key>PATH</key><string>$PYB_DIR/py/bin:"* ]] || PYB_ERR+="$s: PATH sem o Python na frente; "
    [[ "$P" == *"<key>PYTHONNOUSERSITE</key><string>1</string>"* ]] || PYB_ERR+="$s: lê os pacotes do usuário; "
    [[ "$P" != *"nao-pode-vazar"* ]] || PYB_ERR+="$s: segredo no plist; "
    if [[ "$s" != install_launchd ]]; then
      [[ "$P" == *"<string>$PYB_DIR/py/bin/python3</string>"* ]] || PYB_ERR+="$s: chama outro Python; "
    fi
    printf 'PYTHON_BIN=/nao/existe/python3\n' > "$PYB_DIR/repo/.env"
    if env -u PYTHON_BIN HOME="$PYB_DIR/home" PATH="$PYB_DIR/py/bin:$PATH" bash "$PYB_DIR/repo/scripts/$s.sh" --print >/dev/null 2>&1; then PYB_ERR+="$s: aceitou Python que não existe; "; fi
    : > "$PYB_DIR/repo/.env"
    P="$(env -u PYTHON_BIN HOME="$PYB_DIR/home" PATH="$PYB_DIR/py/bin:$PATH" bash "$PYB_DIR/repo/scripts/$s.sh" --print 2>&1)"
    [[ "$P" == *"<key>PATH</key><string>$PYB_DIR/py/bin:"* ]] || PYB_ERR+="$s: sem PYTHON_BIN não usou o do PATH; "
  done
  rm -rf "$PYB_DIR"
  if [[ -z "$PYB_ERR" ]]; then
    ok "Python da produção: PYTHON_BIN à frente no PATH dos três agendamentos, sem pacotes do usuário; caminho errado para"
  else
    bad "Python da produção: $PYB_ERR"
  fi
fi

# A sombra tem agendamento próprio: dias úteis às 04:57, antes da produção das
# 05:00, e nunca no fim de semana.
if command -v plutil >/dev/null 2>&1; then
  PL_SOM="$(bash scripts/install_launchd_sombra.sh --print 2>&1)"
  if printf '%s' "$PL_SOM" | plutil -lint - >/dev/null 2>&1 && [[ "$PL_SOM" == *"scripts/sombra.py"* && "$PL_SOM" == *"--rotina"* \
        && "$PL_SOM" == *"caffeinate"* && "$(printf '%s' "$PL_SOM" | grep -c '<key>Hour</key><integer>4</integer><key>Minute</key><integer>57</integer>')" == "5" \
        && "$PL_SOM" != *"<integer>6</integer><key>Hour"* && "$PL_SOM" != *"<key>Weekday</key><integer>0</integer>"* ]]; then
    ok "agendamento da sombra: plist válido, de segunda a sexta às 04:57"
  else
    bad "agendamento da sombra: plist inválido ou fora do horário"
  fi
fi
# O token da assinatura vem do .env, como no run_episode.sh: o launchd não o
# passa, e sem ele o CLI cai no login interativo do Mac, que pode estar
# desligado (15/11: "OAuth refresh token is no longer valid"). E o Max é lido
# antes e depois do agente, como no episódio.
cat > "$DIV_DIR/claude2" <<'STUB'
#!/bin/sh
case "$*" in
  *stream-json*)
    n=$(cat "$DIV_DIR/n" 2>/dev/null || echo 0); n=$((n+1)); echo $n > "$DIV_DIR/n"
    if [ $n -eq 1 ]; then u=0.30; else u=0.32; fi
    printf '{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":%s,"resetsAt":1794685200},"seven_day":{"utilization":0.13,"resetsAt":1794708000}}}}\n' "$u"
    exit 0 ;;
esac
printf '%s\n' "${CLAUDE_CODE_OAUTH_TOKEN:-sem-token}" > "$DIV_DIR/token"
SEM="$(printf '%s\n' "$@" | sed -n 's/^- SEMANA: //p')"
cat > "$DIVULGACAO_DIR/$SEM.md" <<MD
---
semana: $SEM
post_para: 2026-12-15
historia: "teste do token"
estado: rascunho
---

## A história

x

## Por que agora

x

## Fatos

| n | afirmação | tipo | fonte | trecho |
|---|---|---|---|---|
| 1 | 949 afirmações conferidas | citado | logs/divulga-fonte.md:2 | Foram 949 afirmações |

## Rascunho de partida

Conferi 949 afirmações. E você, mede?

## Outras histórias

- outra
MD
printf '%s' "{\"type\":\"result\",\"is_error\":false,\"result\":\"OK $SEM.md\",\"num_turns\":3,\"total_cost_usd\":0.1,\"duration_ms\":1000}"
STUB
chmod +x "$DIV_DIR/claude2"
printf 'CLAUDE_CODE_OAUTH_TOKEN=token-do-env\nSMTP_HOST=\n' > "$DIV_DIR/env"
DIV_TOK="$(
  set +e; erros=""
  env -u CLAUDE_CODE_OAUTH_TOKEN DIV_DIR="$DIV_DIR" DIVULGA_ENV_ARQ="$DIV_DIR/env" LIMITES_MAX=1 CLAUDE_BIN="$DIV_DIR/claude2" \
    python3 scripts/divulga.py --data 2026-12-12 --only pauta >/dev/null 2>&1
  [[ "$(cat "$DIV_DIR/token" 2>/dev/null)" == "token-do-env" ]] || erros="$erros; o token do .env não chegou ao agente ($(cat "$DIV_DIR/token" 2>/dev/null))"
  grep -q '"semana": "2026-W50", "evento": "pauta".*"gasto_pontos": {"cinco_horas": 2, "semana": 0}' "$DIVULGACAO_ARQ" \
    || erros="$erros; o Max antes e depois não foi para o registro"
  # Sem SMTP, a pauta não sai do Mac: a falta tem de aparecer, com os nomes que faltam.
  F="$(env -u NOTIFY_TO -u SMTP_HOST -u SMTP_USER -u SMTP_PASS DIVULGA_ENV_ARQ="$DIV_DIR/env" python3 -c '
import sys; sys.path.insert(0, "scripts"); import divulga; print(",".join(divulga.falta_smtp()))' 2>&1)"
  [[ "$F" == "NOTIFY_TO,SMTP_HOST,SMTP_USER,SMTP_PASS" ]] || erros="$erros; SMTP faltando não apareceu: $F"
  printf '%s' "${erros:-ok}"
)"
if [[ "$DIV_TOK" == "ok" ]]; then
  ok "Divulgador: token da assinatura vem do .env, o Max entra no registro, e a falta de SMTP aparece"
else
  bad "Divulgador, token e Max:$DIV_TOK"
fi
rm -rf "$DIV_DIR" logs/divulga-fonte.md logs/divulga-fonte-2026-11-24.md logs/divulga-*-agente.json
unset DIVULGACAO_DIR DIVULGACAO_ARQ DIVULGA_AVISO DIV_DIR

# ------------------------------------------------------------ verificador diário
# O Verificador da sombra na produção (scripts/verificador.py): a mesma régua
# (prompt, rubrica v1, Opus 5.5), no Max e não pela chave de API, num ambiente
# sem os segredos do .env (o agente lê páginas da web), fora do repositório, e
# só registra. No orquestrador, só com VERIFICADOR=1 e depois de tudo.
VER_DIR="$(mktemp -d)"
cat > "$VER_DIR/claude" <<STUB
#!/bin/sh
if [ ! -f ROTEIRO.md ]; then
  # o agente do episódio, no orquestrador
  dia=\${VER_DATA:-2026-08-25}
  printf -- '---\ndate: %s\nwindow_start: 2026-08-24\nwindow_end: 2026-08-24\ntitle: teste\nwords: 10\nestimated_duration: 0:04\ntopics: []\nfrom_backlog: []\n---\n\nCorpo.\n' "\$dia" > episodes/\$dia.md
  printf '%s' '{"type":"result","is_error":false,"result":"OK","usage":{}}'
  exit 0
fi
n=\$(cat "$VER_DIR/n" 2>/dev/null || echo 0); echo \$((n+1)) > "$VER_DIR/n"
env > "$VER_DIR/ambiente"
pwd > "$VER_DIR/onde"
printf '%s\n' "\$@" > "$VER_DIR/args"
ls > "$VER_DIR/arquivos"
ls episodes > "$VER_DIR/roteiros" 2>/dev/null
cat episodes/2026-12-10.md > "$VER_DIR/roteiro-copiado" 2>/dev/null
[ -f "$VER_DIR/mudo" ] && { printf '%s' '{"type":"result","is_error":false,"result":"nada"}'; exit 0; }
printf '%s\n' '{"situacao":"confirmado"}' '{"situacao":"impreciso","regra":8}' '{"situacao":"errado","regra":3,"gravidade":"grave"}' '{"situacao":"nao_verificavel"}' > afirmacoes.jsonl
printf '# Verificação\n' > VERIFICACAO.md
printf '%s' '{"type":"result","is_error":false,"result":"OK 3 2 1","num_turns":17,"total_cost_usd":1.234}'
STUB
chmod +x "$VER_DIR/claude"
printf 'AWS_SECRET_ACCESS_KEY=nao-pode-ir\nCLAUDE_CODE_OAUTH_TOKEN=token-de-teste\n' > "$VER_DIR/env"
printf '%s\n' '{"data": "2026-12-11", "estado": "ok", "agentes": {"editor": "1.3"}}' > "$VER_DIR/execucoes.jsonl"
mkdir -p "$VER_DIR/origem/episodes" "$VER_DIR/origem/research"
for dia in 2026-12-10 2026-12-11; do
  printf -- '---\ndate: %s\ntitle: t\n---\nx\n' "$dia" > "$VER_DIR/origem/episodes/$dia.md"
  printf '# log de %s\n' "$dia" > "$VER_DIR/origem/research/$dia.md"
done
# Um roteiro depois do dia conferido e um arquivo que não é roteiro: nenhum dos
# dois vai para a pasta do agente.
printf -- '---\ndate: 2026-12-14\n---\ndepois\n' > "$VER_DIR/origem/episodes/2026-12-14.md"
printf 'notas\n' > "$VER_DIR/origem/episodes/rascunho.md"
VER_UNI="$(VER_DIR="$VER_DIR" python3 - <<'PYVER' 2>&1
import json, os, pathlib, subprocess, sys
d = pathlib.Path(os.environ["VER_DIR"])
env = {**os.environ, "CLAUDE_BIN": str(d / "claude"), "VERIFICADOR_DIR": str(d / "trab"),
       "VERIFICADOR_ARQ": str(d / "reg.jsonl"), "VERIFICADOR_LOGS": str(d / "logs"),
       "VERIFICADOR_ENV_ARQ": str(d / "env"), "METRICAS_ARQ": str(d / "execucoes.jsonl"),
       "VERIFICADOR_ORIGEM": str(d / "origem"),
       "ANTHROPIC_API_KEY": "sk-teste", "ELEVENLABS_API_KEY": "nao-pode-ir", "CLAUDE_CODE_OAUTH_TOKEN": ""}
roda = lambda *a, **extra: subprocess.run([sys.executable, "scripts/verificador.py", *a],
                                          capture_output=True, text=True, env={**env, **extra})
r = roda("--data", "2026-12-11")
assert r.returncode == 0 and "3 verificáveis, 2 erros (66.7%), 1 errados, 1 da regra 8" in r.stdout, r.stdout + r.stderr
amb = dict(l.split("=", 1) for l in (d / "ambiente").read_text().splitlines() if "=" in l)
assert "ANTHROPIC_API_KEY" not in amb, "chave de API chegou ao Verificador: ele roda no Max"
assert "nao-pode-ir" not in amb.values(), "segredo do .env ou do ambiente chegou ao agente"
assert amb.get("CLAUDE_CODE_OAUTH_TOKEN") == "token-de-teste", "sem o token da assinatura"
assert (amb.get("DISABLE_AUTOUPDATER"), amb.get("CLAUDE_CODE_WEB_FETCH_AGENT"), amb.get("ANTHROPIC_DEFAULT_HAIKU_MODEL")) \
    == ("1", "0", "claude-haiku-5-5"), "leitura, modelo pequeno ou versão do CLI soltos"
args = (d / "args").read_text()
assert pathlib.Path("prompts/verificador-sombra.md").read_text().strip() in args, "o prompt não é o da sombra"
assert "--model\nclaude-opus-5-5\n" in args and "\nRead,Write,WebFetch,WebSearch\n" in args and "--max-budget-usd" in args, args[-300:]
onde = pathlib.Path((d / "onde").read_text().strip()).resolve()
assert not onde.is_relative_to(pathlib.Path.cwd().resolve()), "o agente rodou dentro do repositório"
assert set((d / "arquivos").read_text().split()) == {"ROTEIRO.md", "LOG.md", "verificador-rubrica.md", "resultado.json", "erro.txt", "episodes"}, \
    (d / "arquivos").read_text()
# A memória do programa se confere nos roteiros que já foram ao ar: até a
# véspera, nem o do dia (que é o ROTEIRO.md) nem os depois dele. Sem eles na
# pasta, o agente adivinhava o caminho do repositório e só às vezes acertava
# (04 e 11/12 sim; 08, 09, 10 e 14/12 não, com as afirmações de memória
# "inacessíveis").
assert (d / "roteiros").read_text().split() == ["2026-12-10.md"], (d / "roteiros").read_text()
assert (d / "roteiro-copiado").read_text() == (d / "origem" / "episodes" / "2026-12-10.md").read_text(), "cópia diferente do roteiro"
assert "`episodes/AAAA-MM-DD.md`" in pathlib.Path("prompts/verificador-sombra.md").read_text(), "o prompt não diz onde estão os roteiros"
reg = [json.loads(l) for l in (d / "reg.jsonl").read_text().splitlines()]
assert len(reg) == 1 and reg[0]["estado"] == "ok" and reg[0]["editor"] == "1.3" and reg[0]["custo_usd"] == 1.23 \
    and (reg[0]["verificaveis"], reg[0]["erros"], reg[0]["errados"], reg[0]["regra8"], reg[0]["graves"], reg[0]["turnos"]) \
    == (3, 2, 1, 1, 1, 17), reg
assert (d / "logs" / "verificador-2026-12-11.md").exists(), "sem a cópia legível"
# O mesmo dia de novo: já conferido, o agente não roda (a repescagem não paga duas vezes).
r = roda("--data", "2026-12-11")
assert r.returncode == 0 and "já conferido" in r.stdout and (d / "n").read_text().strip() == "1", r.stdout
# Dia sem roteiro: sai com 1 e não registra nada.
r = roda("--data", "2026-12-13")
assert r.returncode == 1 and len((d / "reg.jsonl").read_text().splitlines()) == 1, r.stdout
# Agente que não grava as afirmações: a falha fica no registro, e sai com 2.
# (O sinal é um arquivo: variável do teste não chega ao agente, cujo ambiente é mínimo.)
(d / "mudo").touch()
r = roda("--data", "2026-12-10")
(d / "mudo").unlink()
assert r.returncode == 2 and json.loads((d / "reg.jsonl").read_text().splitlines()[-1])["estado"] == "falhou", r.stdout
r = roda("--mostra")
assert "2026-12-11  1.3     ok" in r.stdout and "2 (66.7%)" in r.stdout, r.stdout
print("ok")
PYVER
)"
if [[ "$VER_UNI" == "ok" ]]; then
  ok "Verificador diário: régua da sombra, no Max, sem segredos, fora do repositório; registra, não repete o dia, e a falha fica no registro"
else
  bad "Verificador diário: $VER_UNI"
fi
# No orquestrador: desligado por padrão; com VERIFICADOR=1, roda depois de tudo
# num dia que terminou bem, e o que ele faz não muda o estado do dia.
rm -f "$VER_DIR/n"; rm -rf "$VER_DIR/trab"
ver_ep() { VERIFICADOR_DIR="$VER_DIR/trab" VERIFICADOR_ARQ="$VER_DIR/reg2.jsonl" VERIFICADOR_LOGS="$VER_DIR/logs" \
  VERIFICADOR_ENV_ARQ="$VER_DIR/env" CLAUDE_BIN="$VER_DIR/claude" "$@" \
  bash scripts/run_episode.sh --date 2026-08-25 --only research,verifica 2>&1 || true; }
OUT_VER_DESL="$(ver_ep env)"
N_DESL="$(cat "$VER_DIR/n" 2>/dev/null || echo 0)"
rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
OUT_VER="$(ver_ep env VERIFICADOR=1)"
LOG_VER="$(cat logs/2026-08-25.log 2>/dev/null)"
N_LIG="$(cat "$VER_DIR/n" 2>/dev/null || echo 0)"
rm -f episodes/2026-08-25.md logs/2026-08-25.log logs/2026-08-25-*.json
# Na sexta, o relatório sai antes da conferência do dia, que roda por último: o
# orquestrador o refaz depois dela, e a semana do relatório inclui a sexta.
VERIFICADOR_DIR="$VER_DIR/trab" VERIFICADOR_ARQ="$VER_DIR/reg3.jsonl" VERIFICADOR_LOGS="$VER_DIR/logs" \
  VERIFICADOR_ENV_ARQ="$VER_DIR/env" CLAUDE_BIN="$VER_DIR/claude" VER_DATA=2026-08-28 VERIFICADOR=1 \
  bash scripts/run_episode.sh --date 2026-08-28 --only research,relatorio,verifica >/dev/null 2>&1 || true
REL_VER="$(cat memoria/autor/2026-W35.md 2>/dev/null)"; LOG_VER_SEX="$(cat logs/2026-08-28.log 2>/dev/null)"
rm -f memoria/autor/2026-W35.md episodes/2026-08-28.md logs/2026-08-28.log logs/2026-08-28-*.json
rm -rf "$VER_DIR"
if [[ "$N_DESL" == "0" && "$N_LIG" == "1" && "$OUT_VER" == *"Concluído"* \
      && "$LOG_VER" == *"Verificador: 2026-08-25, 3 verificáveis, 2 erros"* ]]; then
  ok "Verificador no orquestrador: desligado por padrão; com VERIFICADOR=1, roda no fim de um dia que terminou bem"
else
  bad "Verificador no orquestrador: desligado chamou $N_DESL vez(es), ligado $N_LIG; $(printf '%s' "$LOG_VER" | grep -m2 'erificador\|ERRO')"
fi
if [[ "$REL_VER" == *"Na semana: 1 roteiro conferido, 3 afirmações verificáveis, 2 erros (66,7%): 1 errado, 1 grave, 1 da regra 8."* \
      && "$LOG_VER_SEX" == *"Relatório do autor refeito com a conferência do dia"* ]]; then
  ok "na sexta, o relatório é refeito depois do Verificador e conta a conferência do próprio dia"
else
  bad "relatório de sexta sem a conferência do dia: $(printf '%s' "$REL_VER" | grep -A2 '## Verificador' | tr '\n' ' ') / $(printf '%s' "$LOG_VER_SEX" | grep -m2 'elatório\|erificador')"
fi

# A contagem no relatório: a taxa da semana, a das quatro anteriores e a de cada
# versão do Editor, porque o mesmo roteiro conferido duas vezes deu 3 e 1 erros
# sem nenhum em comum (docs/aprendizados.md). Do dia refeito, vale a última
# conferência que terminou; a que falhou e a que ainda não rodou aparecem.
REL_VER_UNI="$(python3 - <<'PYREL' 2>&1
import json, os, pathlib, subprocess, sys, tempfile
d = pathlib.Path(tempfile.mkdtemp())
linhas = [
    {"data": "2026-12-04", "estado": "ok", "editor": "1.3", "verificaveis": 29, "erros": 1, "errados": 0, "regra8": 0, "graves": 0},
    {"data": "2026-12-07", "estado": "ok", "editor": "1.3", "verificaveis": 28, "erros": 3, "errados": 0, "regra8": 2, "graves": 1},
    {"data": "2026-12-11", "estado": "ok", "editor": "1.3", "verificaveis": 27, "erros": 1, "errados": 0, "regra8": 1},
    {"data": "2026-12-14", "estado": "ok", "editor": "1.5", "verificaveis": 25, "erros": 2, "errados": 0, "regra8": 1, "graves": 0},
    {"data": "2026-12-15", "estado": "ok", "editor": "1.5", "verificaveis": 30, "erros": 5, "errados": 2, "regra8": 0, "graves": 1},
    {"data": "2026-12-15", "estado": "ok", "editor": "1.5", "verificaveis": 30, "erros": 0, "errados": 0, "regra8": 0, "graves": 0},
    {"data": "2026-12-15", "estado": "prazo", "editor": "1.5", "verificaveis": 0, "erros": 0, "errados": 0, "regra8": 0, "graves": 0},
    {"data": "2026-12-16", "estado": "falhou", "editor": "1.5", "verificaveis": 0, "erros": 0, "errados": 0, "regra8": 0, "graves": 0},
    {"data": "2026-12-17", "estado": "ok", "editor": "1.5", "verificaveis": 20, "erros": 1, "errados": 1, "regra8": 0, "graves": 1},
]
(d / "ver.jsonl").write_text("".join(json.dumps(l) + "\n" for l in linhas))
(d / "exec.jsonl").write_text("".join(json.dumps({"data": f"2026-12-{x}", "estado": "ok", "agentes": {"editor": "1.5"}}) + "\n"
                                      for x in ("14", "15", "16", "17", "18")))
base = {**os.environ, "METRICAS_ARQ": str(d / "exec.jsonl"), "EPISODIOS_DIR": str(d), "FIOS_ARQ": str(d / "fios.md"),
        "TEMAS_ARQ": str(d / "temas.md"), "SUGESTOES_ARQ": str(d / "sug.md"), "LEMBRETES_ARQ": str(d / "lem.json"),
        "TRANSCRICOES_DIR": str(d)}
rel = lambda arq: subprocess.run([sys.executable, "scripts/relatorio.py", "--data", "2026-12-18"], capture_output=True,
                                 text=True, env={**base, "VERIFICADOR_ARQ": arq}).stdout
r = rel(str(d / "ver.jsonl"))
sec = r.split("## Verificador", 1)[1].split("\n## ", 1)[0] if "## Verificador" in r else r
for esperado in ("Na semana: 3 roteiros conferidos, 75 afirmações verificáveis, 3 erros (4,0%): 1 errado, 1 grave, 1 da regra 8.",
                 "Sem conferência: 16/12 (falhou). A de 18/12 ainda não tinha rodado quando este relatório saiu.",
                 "Nas 4 semanas anteriores: 3 roteiros, 84 verificáveis, 5 erros (6,0%).",
                 "Por versão do Editor, desde o começo: 1.3 em 3 roteiros, 5 erros em 84 (6,0%) · 1.5 em 3 roteiros, 3 erros em 75 (4,0%).",
                 "Vale a taxa, não o dia"):
    assert esperado in sec, f"falta: {esperado}\n---\n{sec}"
assert "Nenhuma conferência registrada." in rel(str(d / "nao-existe.jsonl")), "registro ausente"
print("ok")
PYREL
)"
if [[ "$REL_VER_UNI" == "ok" ]]; then
  ok "relatório conta o Verificador: taxa da semana, das 4 anteriores e por versão do Editor, com falhas e o dia que falta"
else
  bad "contagem do Verificador no relatório: $REL_VER_UNI"
fi

# ------------------------------------------------------------ tráfego do GitHub
# O GitHub só mostra 14 dias; o histórico junta por dia, sem perder os velhos,
# e uma falha do gh não apaga nada.
head_ "Tráfego do GitHub"
TRF_DIR="$(mktemp -d)"
cat > "$TRF_DIR/gh" <<'GHSTUB'
#!/bin/bash
[[ -f "$TRF_DIR/falha" ]] && { echo "HTTP 401: Bad credentials" >&2; exit 1; }
case "$2" in
  */traffic/views) cat "$TRF_DIR/views.json" ;;
  */traffic/clones) echo '{"count":3,"uniques":2,"clones":[{"timestamp":"2026-11-18T00:00:00Z","count":3,"uniques":2}]}' ;;
  */traffic/popular/referrers) echo '[{"referrer":"linkedin.com","count":5,"uniques":4}]' ;;
  */traffic/popular/paths) echo '[{"path":"/campilho/CampsCast","title":"t","count":22,"uniques":9}]' ;;
  *) echo '{"stargazers_count":1,"forks_count":0,"subscribers_count":0}' ;;
esac
GHSTUB
chmod +x "$TRF_DIR/gh"
TRF="$(
  set +e; erros=""
  export TRF_DIR GH_BIN="$TRF_DIR/gh" TRAFEGO_ARQ="$TRF_DIR/hist.json" TRAFEGO_REPO="campilho/CampsCast"
  echo '{"count":7,"uniques":3,"views":[{"timestamp":"2026-11-06T00:00:00Z","count":1,"uniques":1},{"timestamp":"2026-11-18T00:00:00Z","count":6,"uniques":2}]}' > "$TRF_DIR/views.json"
  python3 scripts/trafego_github.py >/dev/null || erros="$erros; primeira leitura falhou"
  # Uma semana depois: o 06/11 saiu da janela, o 18/11 cresceu.
  echo '{"count":30,"uniques":6,"views":[{"timestamp":"2026-11-18T00:00:00Z","count":25,"uniques":5},{"timestamp":"2026-11-25T00:00:00Z","count":5,"uniques":1}]}' > "$TRF_DIR/views.json"
  python3 scripts/trafego_github.py >/dev/null || erros="$erros; segunda leitura falhou"
  python3 - "$TRF_DIR/hist.json" <<'PYTRF' || erros="$erros; histórico errado"
import json, sys
h = json.load(open(sys.argv[1]))
d = h["dias"]
assert d["2026-11-06"]["visualizacoes"] == 1, d          # velho fica
assert d["2026-11-18"]["visualizacoes"] == 25, d         # o maior lido vale
assert d["2026-11-18"]["clones"] == 3, d
assert len(h["leituras"]) == 1, h["leituras"]            # uma por data
l = h["leituras"][0]
assert l["estrelas"] == 1 and l["origens"] == [["linkedin.com", 5, 4]], l
PYTRF
  antes="$(cat "$TRF_DIR/hist.json")"; touch "$TRF_DIR/falha"
  python3 scripts/trafego_github.py >/dev/null 2>"$TRF_DIR/err"; rc=$?
  [[ $rc -eq 1 ]] || erros="$erros; falha do gh devia dar rc 1 ($rc)"
  grep -q "Bad credentials" "$TRF_DIR/err" || erros="$erros; o motivo da falha não aparece"
  [[ "$(cat "$TRF_DIR/hist.json")" == "$antes" ]] || erros="$erros; a falha mexeu no histórico"
  printf '%s' "${erros:-ok}"
)"
if [[ "$TRF" == "ok" ]] \
   && grep -q 'TRAFEGO_GITHUB:-1' scripts/run_episode.sh && grep -q 'scripts/trafego_github.py' scripts/run_episode.sh; then
  ok "tráfego do GitHub: junta por dia sem perder os velhos, uma leitura por data; falha do gh não apaga; sexta do relatório"
else
  bad "tráfego do GitHub:$TRF"
fi
rm -rf "$TRF_DIR"; unset TRF_DIR

# ------------------------------------------------------------- acessos ao site
# Registros do CloudFront viram contagens por dia; nenhum IP nem navegador
# sai do script (é o que a página de privacidade promete). JSON e W3C,
# comprimidos ou não; dia no horário de Brasília; um dia só cresce.
head_ "Acessos ao site"
ACS="$(python3 - <<'PYACS' 2>&1
import gzip, json, os, pathlib, subprocess, sys, tempfile
d = pathlib.Path(tempfile.mkdtemp()); (d / "logs").mkdir()
erros = []
CEL = "Mozilla/5.0 (Linux; Android 14) Mobile Safari"
PC = "Mozilla/5.0 (Macintosh; Intel Mac OS X) Chrome/130"
def j(data, hora, ip, uri, status, ua, ref="-", pais="BR", q="-"):
    return json.dumps({"date": data, "time": hora, "c-ip": ip, "cs-uri-stem": uri, "sc-status": status,
                       "cs(User-Agent)": ua, "cs(Referer)": ref, "c-country": pais, "x-edge-location": "GRU3-P1",
                       "cs-uri-query": q})
linhas = [
    j("2026-11-21", "12:00:00", "200.1.1.1", "/", "200", CEL, "https://www.linkedin.com/feed/"),
    j("2026-11-21", "12:00:05", "200.1.1.1", "/estudio/", "200", CEL, "https://campscast.com.br/"),
    j("2026-11-21", "12:00:06", "200.1.1.1", "/capa/capa.css", "200", CEL),
    j("2026-11-21", "13:00:00", "189.2.2.2", "/", "200", PC, "-", "PT"),
    j("2026-11-21", "13:00:01", "66.249.1.1", "/", "200", "Googlebot/2.1", "-", "US"),
    j("2026-11-21", "14:00:00", "3.3.3.3", "/feed.xml", "200", "Spotify/1.0", "-", "US"),
    j("2026-11-21", "14:05:00", "3.3.3.3", "/feed.xml", "304", "Spotify/1.0", "-", "US"),
    j("2026-11-21", "15:00:00", "200.1.1.1", "/audio/2026-11-23.mp3", "206", "AppleCoreMedia/1.0"),
    j("2026-11-21", "15:00:09", "200.1.1.1", "/audio/2026-11-23.mp3", "206", "AppleCoreMedia/1.0"),
    j("2026-11-21", "15:00:10", "9.9.9.9", "/wp-login.php", "404", "zgrab/0.x", "-", "NL"),
    # 01:30 UTC de 22/11 ainda é 21/11 em Brasília
    j("2026-11-22", "01:30:00", "177.4.4.4", "/", "200", CEL, "https://l.instagram.com/"),
]
# O ?de= dos links de divulgação (Divulgador 2.0, Fase 0): só o canal da lista
# do config/divulgacao.json vira contagem; o resto é "(outro)", para que nada
# escrito na barra de endereço, como um e-mail, chegue ao arquivo guardado.
(d / "logs" / "c.json").write_text("\n".join([
    j("2026-11-21", "16:00:00", "201.5.5.5", "/", "200", CEL, q="de=whatsapp"),
    j("2026-11-21", "16:00:30", "201.5.5.5", "/estudio/", "200", CEL, q="utm_source=x&de=LinkedIn"),
    j("2026-11-21", "16:01:00", "201.6.6.6", "/", "200", CEL, q="de=joao%40exemplo.com"),
    j("2026-11-21", "16:02:00", "66.249.1.1", "/", "200", "Googlebot/2.1", "-", "US", q="de=whatsapp"),
    j("2026-11-21", "16:03:00", "201.7.7.7", "/capa/capa.css", "200", CEL, q="de=whatsapp"),
]))
(d / "logs" / "a.json.gz").write_bytes(gzip.compress("\n".join(linhas[:6]).encode()))
w3c = ("#Version: 1.0\n#Fields: date time c-ip cs-uri-stem sc-status cs(User-Agent) cs(Referer) c-country\n"
       + "\n".join("\t".join(json.loads(l)[k] for k in ["date", "time", "c-ip", "cs-uri-stem", "sc-status",
                                                        "cs(User-Agent)", "cs(Referer)", "c-country"]).replace(" ", "%20")
                   for l in linhas[6:]))
(d / "logs" / "b.log").write_text(w3c)
amb = {**os.environ, "ACESSOS_ARQ": str(d / "acessos.json")}
r = subprocess.run([sys.executable, "scripts/acessos_site.py", "--dir", str(d / "logs")], capture_output=True, text=True, env=amb)
if r.returncode != 0:
    erros.append(f"rc {r.returncode}: {r.stderr[-200:]}")
saida = (d / "acessos.json").read_text()
h = json.loads(saida)["dias"]
x = h.get("2026-11-21", {})
esperado = {"pedidos": 16, "paginas_gente": 7, "paginas_robo": 2, "visitantes": 5, "feed_leituras": 2, "feed_leitores": 1}
for k, v in esperado.items():
    if x.get(k) != v:
        erros.append(f"{k}: {x.get(k)} (esperado {v})")
if x.get("audio_downloads") != {"2026-11-23.mp3": 1}:
    erros.append(f"áudio: {x.get('audio_downloads')}")
if x.get("origens") != {"(direto)": 4, "linkedin.com": 1, "l.instagram.com": 1}:
    erros.append(f"origens: {x.get('origens')}")
if x.get("de") != {"whatsapp": 1, "linkedin": 1, "(outro)": 1}:
    erros.append(f"de: {x.get('de')}")
if x.get("dispositivo") != {"celular": 6, "computador": 1} or x.get("paises", {}).get("BR") != 6 \
        or x.get("bordas", {}).get("GRU") != 6:
    erros.append(f"dispositivo/país: {x.get('dispositivo')} {x.get('paises')}")
if "2026-11-22" in h:
    erros.append("01:30 UTC de 22/11 devia contar em 21/11 (Brasília)")
for vazado in ("200.1.1.1", "189.2.2.2", "Mozilla", "AppleCoreMedia", "Googlebot", "joao", "utm_source"):
    if vazado in saida:
        erros.append(f"vazou {vazado} no arquivo guardado")
# Releitura com só metade da janela (o dia saindo dos 7 dias): não diminui.
(d / "logs" / "a.json.gz").unlink()
subprocess.run([sys.executable, "scripts/acessos_site.py", "--dir", str(d / "logs")], capture_output=True, env=amb)
if json.loads((d / "acessos.json").read_text())["dias"]["2026-11-21"]["pedidos"] != 16:
    erros.append("dia pela metade apagou a contagem maior")
print("; ".join(erros) or "ok")
PYACS
)"
if [[ "$ACS" == "ok" ]] && grep -q 'ACESSOS_SITE:-1' scripts/run_episode.sh; then
  ok "acessos ao site: contagens por dia em Brasília, gente e robô à parte, sem IP nem navegador guardados; dia só cresce; ?de= só da lista de canais"
else
  bad "acessos ao site: $ACS"
fi

# Um arquivo que falha não derruba a leitura inteira. Em 21, 24 e 25/12 um 503,
# conexões cortadas e um relógio 15 minutos atrasado (o Mac dormiu entre assinar
# e enviar) jogaram fora seis leituras de uns 2 mil arquivos, baixados um a um
# em 19 minutos, de um bucket que apaga tudo em 7 dias. A rede é de mentira.
ACR="$(python3 - <<'PYACR' 2>&1
import contextlib, io, json, os, pathlib, sys, tempfile, threading, time, urllib.error, urllib.parse
d = pathlib.Path(tempfile.mkdtemp()); arq = d / "acessos.json"; erros = []
os.environ.update(ACESSOS_ARQ=str(arq), S3_BUCKET="campscast", AWS_REGION="us-east-1",
                  AWS_ACCESS_KEY_ID="AKIAFALSA", AWS_SECRET_ACCESS_KEY="falsa")
sys.path.insert(0, "scripts")
import acessos_site, s3
dorme = time.sleep
time.sleep = lambda s: None
N = 60
def linha(i):
    return json.dumps({"date": "2026-12-24", "time": "12:00:00", "c-ip": f"200.1.1.{i}", "cs-uri-stem": "/",
                       "sc-status": "200", "cs(User-Agent)": "Mozilla/5.0 Chrome/130", "cs(Referer)": "-"}).encode()
trava, vezes, abertos, pico = threading.Lock(), {}, [0], [0]
def http(url, codigo, corpo):
    return urllib.error.HTTPError(url, codigo, "x", {}, io.BytesIO(corpo))
def rede(morta=(), tudo=False):
    vezes.clear(); pico[0] = 0
    def urlopen(req, timeout=None):
        url = req.full_url
        if "list-type" in url:
            return contextlib.closing(io.BytesIO(("<R>" + "".join(
                f"<Contents><Key>log-{i}</Key><Size>9</Size></Contents>" for i in range(N)) + "</R>").encode()))
        i = int(urllib.parse.urlparse(url).path.rsplit("-", 1)[1])
        with trava:
            vezes[i] = n = vezes.get(i, 0) + 1
            abertos[0] += 1; pico[0] = max(pico[0], abertos[0])
        dorme(0.005)
        with trava:
            abertos[0] -= 1
        if tudo or i in morta:
            raise ConnectionResetError(54, "Connection reset by peer")
        if i == 3 and n < 3: raise ConnectionResetError(54, "Connection reset by peer")
        if i == 4 and n < 2: raise http(url, 503, b"SlowDown")
        if i == 5 and n < 2: raise http(url, 403, b"<Code>RequestTimeTooSkewed</Code>")
        if i == 6: raise http(url, 404, b"<Code>NoSuchKey</Code>")     # venceu entre a lista e a leitura
        return contextlib.closing(io.BytesIO(linha(i)))
    s3.urllib.request.urlopen = urlopen
def roda():
    err = io.StringIO()
    with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
        rc = acessos_site.main([])
    return rc, err.getvalue(), (json.loads(arq.read_text())["dias"].get("2026-12-24", {}) if arq.exists() else {})
rede(); rc, err, x = roda()
if rc != 0 or x.get("pedidos") != N - 1: erros.append(f"falha passageira: rc {rc}, {x.get('pedidos')} pedidos, {err[-160:]}")
if pico[0] < 4: erros.append(f"baixou {pico[0]} por vez")
arq.unlink(missing_ok=True)
rede(morta={9}); rc, err, x = roda()
if rc != 1 or x.get("pedidos") != N - 2 or "1 de 60" not in err: erros.append(f"um arquivo perdido: rc {rc}, {x.get('pedidos')}, {err[-160:]}")
antes = arq.read_text()
rede(tudo=True); rc, err, x = roda()
if rc != 1 or arq.read_text() != antes: erros.append(f"sem rede: rc {rc}, ou mexeu no guardado")
if len(vezes) > 45: erros.append(f"sem rede, insistiu em {len(vezes)} dos {N} arquivos")
print("; ".join(erros) or "ok")
PYACR
)"
if [[ "$ACR" == "ok" ]]; then
  ok "acessos ao site: baixa vários por vez, insiste no que é passageiro, e um arquivo perdido não joga fora os outros"
else
  bad "leitura dos acessos: $ACR"
fi

# ------------------------------------------------------- termômetro da semana
# Fase 0 do Divulgador 2.0 (docs/plano-divulgador-2.md): o que esquentou fora do
# programa, sem modelo e em sombra. Tudo local: arquivos file:// no lugar das
# paradas, do Hacker News e do Hugging Face, e um servidor na própria máquina
# no lugar do token e da busca do Spotify. A chave não pode aparecer em nada.
head_ "Termômetro da semana"
TRM="$(python3 - <<'PYTRM' 2>&1
import base64, http.server, json, os, pathlib, subprocess, sys, tempfile, threading
d = pathlib.Path(tempfile.mkdtemp()); erros = []
def grava(nome, texto):
    (d / nome).write_text(texto if isinstance(texto, str) else json.dumps(texto), encoding="utf-8")
    return "file://" + str(d / nome)
apple = {"feed": {"entry": [
    {"im:name": {"label": "Papo de IA Semanal"}, "im:artist": {"label": "Fulano"},
     "summary": {"label": "Inteligência artificial toda semana"}, "id": {"attributes": {"im:id": "111"}}},
    {"im:name": {"label": "Games e Mais"}, "im:artist": {"label": "Beltrano"},
     "summary": {"label": "eu ia falar de jogos"}, "id": {"attributes": {"im:id": "222"}}},
    {"im:name": {"label": "CampsCast"}, "im:artist": {"label": "nós"},
     "summary": {"label": "IA todo dia"}, "id": {"attributes": {"im:id": "6809631318"}}}]}}
spotify = [
    {"showName": "Só no Spotify: IA", "showPublisher": "X", "showDescription": "", "showUri": "spotify:show:aaa", "chartRankMove": "UP"},
    {"showName": "Papo de IA Semanal", "showPublisher": "Fulano", "showDescription": "", "showUri": "spotify:show:bbb", "chartRankMove": "DOWN"},
    {"showName": "CampsCast", "showPublisher": "nós", "showDescription": "", "showUri": "spotify:show:5toSeNQlZxjbCAFPA1gAuJ"}]
em_alta = [
    {"showName": "Economia Já", "episodeName": "Pânico na IA? O que muda", "episodeDescription": ""},
    {"showName": "Economia Já", "episodeName": "O dólar e os juros", "episodeDescription": "a IA aparece de passagem"},
    {"showName": "Contos", "episodeName": "Eu ia sair, mas fiquei", "episodeDescription": ""}]
# RSS cortado no meio do terceiro item: os dois completos têm de sair.
rss = ("<?xml version='1.0'?><rss version='2.0'><channel><title>p</title>"
       "<item><title>A volta de Jensen Huang à NVIDIA</title><pubDate>Thu, 26 Nov 2026 10:00:00 -0300</pubDate></item>"
       "<item><title>Episódio velho sobre o Claude</title><pubDate>Mon, 02 Nov 2026 10:00:00 -0300</pubDate></item>"
       "<item><title>Cortado no mei")
entidade = "<?xml version='1.0'?><!DOCTYPE r [<!ENTITY x 'y'>]><rss><channel><item><title>&x;</title></item></channel></rss>"
hn = {"hits": [
    {"title": "Nvidia Reinstates Jensen Huang as CEO", "points": 2800, "num_comments": 3800, "objectID": "1", "created_at_i": 1795694400},
    {"title": "Claude sabotaging ML research tasks?", "points": 700, "num_comments": 300, "objectID": "2", "created_at_i": 1795694400},
    {"title": "Google shuts down a photo app", "points": 900, "num_comments": 10, "objectID": "3", "created_at_i": 1795694400},
    {"title": "Old AI story from last month", "points": 5000, "num_comments": 1, "objectID": "4", "created_at_i": 1792497600},
    {"title": "GPT 6.2 Astra Solves a Historical Mystery", "points": 500, "num_comments": 50, "objectID": "5", "created_at_i": 1795694400},
    {"title": "Astra and the AI benchmark wars", "points": 300, "num_comments": 5, "objectID": "6", "created_at_i": 1795694400}]}
hf = [{"id": "thinkingmachines/Inkling-2-Mini", "trendingScore": 900, "likes": 6000, "downloads": 1, "pipeline_tag": "image-text-to-text", "createdAt": "2026-11-17T00:00:00Z"},
      {"id": "unsloth/Inkling-2-Mini-GGUF", "trendingScore": 800, "likes": 1600, "downloads": 1, "createdAt": "2026-11-20T00:00:00Z"}]
grava("lookup-111.json", {"results": [{"collectionName": "Papo de IA Semanal", "feedUrl": grava("feed1.xml", rss)}]})
grava("busca.json", {"results": [{"collectionName": "Só no Spotify: IA", "feedUrl": grava("feed2.xml", entidade)},
                                 {"collectionName": "Outro", "feedUrl": "file:///nao/existe"}]})
# O Spotify falso: só dá token para a chave certa, e a busca só com o token.
ID, SEG = "id-teste", "segredo-teste-123"
class Falso(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def responde(self, codigo, corpo):
        self.send_response(codigo); self.send_header("Content-Type", "application/json"); self.end_headers()
        self.wfile.write(json.dumps(corpo).encode())
    def do_POST(self):
        certo = "Basic " + base64.b64encode(f"{ID}:{SEG}".encode()).decode()
        self.rfile.read(int(self.headers.get("Content-Length") or 0))
        self.responde(200, {"access_token": "tok-1"}) if self.headers.get("Authorization") == certo else self.responde(401, {})
    def do_GET(self):
        if self.headers.get("Authorization") != "Bearer tok-1":
            return self.responde(401, {})
        self.responde(200, {"episodes": {"items": [
            {"name": "Outro programa fala de NVIDIA", "release_date": "2026-11-25", "languages": ["pt-BR"]},
            None,
            {"name": "Um Claude interno diz ter provado VP ≠ VNP, e Huang volta à NVIDIA", "release_date": "2026-11-24", "languages": ["pt"]},
            {"name": "Nvidia earnings", "release_date": "2026-11-20", "languages": ["en"]}]}})
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Falso); porta = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()
conf = json.loads(pathlib.Path("config/termometro.json").read_text(encoding="utf-8"))
f = conf["fontes"]
f["apple_tecnologia"]["url"] = grava("apple.json", apple)
f["apple_lookup"]["url"] = "file://" + str(d / "lookup-{id}.json")
f["apple_busca"]["url"] = "file://" + str(d / "busca.json")
f["spotify_tecnologia"]["url"] = grava("spotify.json", spotify)
f["spotify_episodios"]["url"] = grava("em_alta.json", em_alta)
f["hacker_news"]["url"] = grava("hn.json", hn)
f["hugging_face"]["url"] = "file://" + str(d / "hf-nao-existe.json")
f["spotify_token"]["url"] = f"http://127.0.0.1:{porta}/token"
f["spotify_busca"]["url"] = f"http://127.0.0.1:{porta}/search?q={{termo}}&market={{mercado}}"
cfg = d / "cfg.json"; cfg.write_text(json.dumps(conf))
eps = d / "episodes"; eps.mkdir()
(eps / "2026-11-24.md").write_text("---\ndate: 2026-11-24\nepisode: 60\ntitle: Um Claude interno diz ter provado VP ≠ VNP, e Huang volta à NVIDIA\n"
                                   "topics:\n  - title: A Anthropic e a prova\n    source_url: https://x.test\n---\ntexto\n", encoding="utf-8")
(eps / "2026-11-10.md").write_text("---\ndate: 2026-11-10\nepisode: 50\ntitle: Fora da semana, sobre a Meta\n---\n", encoding="utf-8")
(d / "saida").mkdir()
(d / "saida" / "termometro-2026-11-20.json").write_text(json.dumps(
    {"ate": "2026-11-20", "nomes": [{"nome": "NVIDIA", "hn_historias": 1, "hn_pontos": 100}]}))
amb = {"PATH": os.environ["PATH"], "HOME": os.environ.get("HOME", "/tmp")}
def roda(env_extra, saida):
    return subprocess.run([sys.executable, "scripts/termometro.py", "--data", "2026-11-27", "--config", str(cfg),
                           "--episodios", str(eps), "--env", str(d / "sem.env"), "--saida", str(d / "saida" / saida)],
                          capture_output=True, text=True, env={**amb, **env_extra})
r1 = roda({}, "sem-chave")
(d / "chave.env").write_text(f"SPOTIFY_CLIENT_ID={ID}\nSPOTIFY_CLIENT_SECRET='{SEG}'\nOUTRA=nao-carrega\n")
r2 = subprocess.run([sys.executable, "scripts/termometro.py", "--data", "2026-11-27", "--config", str(cfg),
                     "--episodios", str(eps), "--env", str(d / "chave.env"), "--saida", str(d / "saida" / "termometro-2026-11-27")],
                    capture_output=True, text=True, env=amb)
r3 = roda({"SPOTIFY_CLIENT_ID": ID, "SPOTIFY_CLIENT_SECRET": "errado"}, "chave-errada")
srv.shutdown()
for nome, r in (("sem chave", r1), ("com chave", r2), ("chave errada", r3)):
    if r.returncode != 0:
        erros.append(f"{nome}: rc {r.returncode} {r.stderr[-300:]}")
md1 = (d / "saida" / "sem-chave.md").read_text()
md = (d / "saida" / "termometro-2026-11-27.md").read_text()
js = json.loads((d / "saida" / "termometro-2026-11-27.json").read_text())
md3 = (d / "saida" / "chave-errada.md").read_text()
nv = next(n for n in js["nomes"] if n["nome"] == "NVIDIA")
go = next(n for n in js["nomes"] if n["nome"] == "Google")
op = next(n for n in js["nomes"] if n["nome"] == "OpenAI")
if (nv["hn_historias"], nv["podcasts_br"], nv["nossos"], nv["nosso_titulo"]) != (1, 1, ["2026-11-24"], ["2026-11-24"]):
    erros.append(f"NVIDIA: {nv}")
if go["hn_historias"] or any("Google shuts" in h["titulo"] for h in js["hacker_news"]):
    erros.append("big tech sem IA no título entrou no Hacker News")
if any("Old AI story" in h["titulo"] for h in js["hacker_news"]):
    erros.append("história fora da semana entrou")
if op["hn_historias"] != 1:
    erros.append(f"GPT 6.2 (com espaço) não contou para a OpenAI: {op}")
if [e["episodio"] for e in js["episodios_em_alta"]] != ["Pânico na IA? O que muda"]:
    erros.append(f"episódios em alta: {[e['episodio'] for e in js['episodios_em_alta']]}")
progs = {p["nome"]: p for p in js["programas_de_ia"]}
if set(progs) != {"Papo de IA Semanal", "Só no Spotify: IA"}:
    erros.append(f"programas de IA: {sorted(progs)}")
elif progs["Papo de IA Semanal"]["posicoes"] != {"Apple": 1, "Spotify": 2} \
        or progs["Papo de IA Semanal"]["episodios"] != [{"titulo": "A volta de Jensen Huang à NVIDIA", "data": "2026-11-26"}] \
        or progs["Só no Spotify: IA"]["episodios"] is not None:
    erros.append(f"programa de IA: {progs}")
if js["nosso_nas_paradas"] != {"apple": 3, "spotify": 3}:
    erros.append(f"nosso nas paradas: {js['nosso_nas_paradas']}")
if "| NVIDIA | 1 (2800 pts) | 1 | — | 24/11 (título) | 100 pts |" not in md or "HN na semana até 20/11" not in md:
    erros.append("tabela dos nomes com a semana anterior")
if "- Astra (2 vezes)" not in md:
    erros.append("termo fora da lista")
if "Hugging Face:" not in md or "entidade" not in md:
    erros.append("falhas não listadas")
if "Sem chave" not in md1:
    erros.append("sem chave não disse")
busca = js.get("busca") or []
if not busca or busca[0]["termo"] != "NVIDIA" or busca[0]["nosso"] != {"pos": 2, "data": "2026-11-24"} \
        or [x["portugues"] for x in busca[0]["resultados"]] != [True, True, False]:
    erros.append(f"busca: {busca[:1]}")
if "CampsCast em 2º (ep. de 24/11)" not in md:
    erros.append("posição na busca no texto")
if "token do Spotify: HTTP 401" not in md3:
    erros.append("chave errada não virou falha")
for nome, texto in (("md", md), ("json", json.dumps(js)), ("saída", r2.stdout + r2.stderr), ("md3", md3 + r3.stdout + r3.stderr)):
    if SEG in texto or "tok-1" in texto or "errado" in texto:
        erros.append(f"chave do Spotify vazou em {nome}")
r = subprocess.run([sys.executable, "scripts/termometro.py", "--config", str(d / "nao.json")], capture_output=True, text=True, env=amb)
if r.returncode != 2:
    erros.append(f"configuração ausente devia dar 2: {r.returncode}")
print("; ".join(erros) or "ok")
PYTRM
)"
if [[ "$TRM" == "ok" ]] && grep -q 'TERMOMETRO:-1' scripts/run_episode.sh && grep -q 'scripts/termometro.py' scripts/run_episode.sh; then
  ok "termômetro: paradas, programas de IA e o RSS cortado, Hacker News, nomes e semana anterior, busca do Spotify; falha não para; chave não vaza; sexta do relatório"
else
  bad "termômetro: $TRM"
fi

# ------------------------------------------------------------- prints do site
# O print em si precisa do Chrome; aqui, sem ele, a tabela de aparelhos e o
# veredito que vai embaixo de cada print.
PRS="$(python3 - <<'PYPRS' 2>&1
import sys; sys.path.insert(0, "scripts"); import prints_site as p
e = []
chaves = [l[0] for l in p.APARELHOS]
for k in ("mac", "s24", "iphone16", "ipadpro", "fullhd"):
    if k not in chaves: e.append(f"falta {k}")
if len(set(chaves)) != len(chaves): e.append("chave repetida")
if p.veredito({"altura": 659, "img_fim": 423, "botoes_fim": 691, "lateral": False}) != "ilustração inteira; botões abaixo da dobra":
    e.append("veredito do iPhone")
if p.veredito({"altura": 820, "img_fim": 828, "botoes_fim": 900, "lateral": True}) != "ilustração: faltam 8 px; botões abaixo da dobra; ROLAGEM LATERAL":
    e.append("veredito com falta e rolagem")
print("; ".join(e) or "ok")
PYPRS
)"
if [[ "$PRS" == "ok" ]] && python3 scripts/prints_site.py --listar | grep -q "^s24 "; then
  ok "prints do site: aparelhos do autor na tabela e o veredito de cada print"
else
  bad "prints do site: $PRS"
fi

# ------------------------------------------------------------------- resultado
printf '\n\033[1m%s\033[0m\n' "Resultado: $PASS ok, $FAIL falha(s)"
[[ $FAIL -eq 0 ]] || exit 1
