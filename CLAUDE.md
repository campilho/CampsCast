# CampsCast — orientação para agentes

Podcast diário de IA em português, escrito e narrado por agentes, publicado em
dias úteis. Rodando em produção desde 24/08/2026.

> **Antes de mexer em qualquer coisa:** `bash tests/smoke_test.sh`
> São 226 testes, offline, sem custo. Rode antes e depois de alterar.

## Regra número um

**Meça, não suponha.** Quase todo bug sério deste projeto veio de uma suposição
que parecia óbvia. Estão catalogados em [docs/aprendizados.md](docs/aprendizados.md) —
vale ler antes de propor mudanças, porque várias ideias intuitivas já foram
testadas e caíram.

## Pipeline

```
launchd (seg-sex 05:00, repescagem 06:00 e 07:00)
  └─ scripts/run_episode.sh
       ├─ [1] claude -p prompts/master.md  → episodes/AAAA-MM-DD.md
       │                                   → research/AAAA-MM-DD.md
       │    └─ scripts/varredura.py        → logs/varredura-AAAA-MM-DD.md (sombra, fora do prompt)
       ├─ [2] scripts/tts.py               → audio/AAAA-MM-DD.mp3
       ├─ [3] scripts/capa.py              → assets/capas/AAAA-MM-DD.png
       │    scripts/publish.py           → feed.xml → S3 → CloudFront
       └─ [4] scripts/notify.py
```

Publicado em `https://campscast.com.br/feed.xml`.

## Invariantes que não podem quebrar

**Janela de notícias.** O episódio do dia D cobre do dia seguinte ao último dia
já coberto até D−1. Hoje nunca entra. Sobrevive a execução manual, feriado e
pausa de dias. Vive em `scripts/window.py`; cada roteiro grava `window_start` e
`window_end` no front-matter, e é de lá que a execução seguinte parte. Parada
longa é truncada em 7 dias; folga marcada em `skip_dates` não conta no teto, nem
nos 30 dias sem marco dos fios.

**Faixa de palavras.** Derivada do ritmo medido da voz (`words_per_minute` em
`config/tts.json`), não fixa no prompt. Trocar de voz, de modelo **ou de velocidade**
(`speed` em `voice_settings`) exige remedir com
`scripts/calibrate_pace.py --apply`.

**Leitura de páginas fixada.** O agente lê com o WebFetch dele mesmo:
`CLAUDE_CODE_WEB_FETCH_AGENT=0` no `run_episode.sh`. De 05 a 08/11/2026 um
experimento da Anthropic trocou isso por um subagente sem aviso nem versão nova
([ADR 0013](docs/decisions/0013-leitura-de-paginas.md)); o `confere_claude.py`
avisa se voltar.

**Claude Code próprio.** A produção roda o CLI de `~/CampsCast-cli/claude`
(`CLAUDE_BIN` no `.env`): um link para uma cópia só leitura da versão em uso,
e não o `/usr/local/bin/claude`, que um `npm i -g` de outro projeto da máquina
troca sem aviso. Versão nova é pasta nova, sombra, e o link apontando para
ela ([como](docs/setup-macos.md#um-claude-code-só-do-campscast)). O Python dos
agendamentos também é uma cópia, `~/CampsCast-cli/python` (`PYTHON_BIN` no
`.env`, lido pelos instaladores; [como](docs/setup-macos.md#um-python-só-do-campscast)).

**Sem dependências.** Nada de `pip install`. Duração de MP3 lendo frames MPEG,
upload ao S3 assinando SigV4, tudo em biblioteca padrão. Quem clona precisa de
Python e do Claude CLI.

**Fonte primária.** Notícia só entra com post oficial, paper ou release.
Agregador serve para descobrir, nunca para citar. Publicação oficial que
ficou fechada por todas as portas pode entrar pela cobertura de pelo menos
três veículos, dito no ar; reportagem não é publicação oficial (Editor 1.1).
Fato tirado de cobertura, em qualquer pauta, só de veículo com texto próprio,
dito no ar pelo nome; newsletter e agregador nunca dão fato (Editor 1.3).

## Ferramentas

### Pipeline
| Script | O que faz |
|---|---|
| `run_episode.sh` | orquestrador; `--only`, `--skip`, `--dry-run`, `--force`, `--overwrite` |
| `window.py` | calcula a janela de notícias |
| `retomada.py` | o dia que parou no meio recomeça de onde parou: etapas marcadas em `logs/AAAA-MM-DD-etapas.json` e foto da memória antes do agente; pesquisa que falha guarda o que o agente deixou em `logs/` e devolve a memória, e a repescagem refaz a pesquisa ou retoma da narração, publicação ou aviso |
| `schedule.py` | decide se o dia tem episódio (dias úteis, feriados) |
| `tts.py` | narra; `--check`, `--budget`, `--voice`, `--model`, `--speed`, `--list-voices`, `--voice-status` |
| `capa.py` | capa do episódio: o ">CC▮" verde da capa do programa com "ep. N · DD/MM", em PNG sem dependência; não refaz a que existe sem `--refaz` |
| `publish.py` | gera o feed e sobe; põe `<itunes:image>` no episódio que tem capa própria |
| `s3.py` | upload SigV4; `--print-policy`, `--print-iam-policy` |
| `notify.py` | avisa que saiu |
| `nomes.py` | nomes falados na ficha técnica e número do episódio |
| `novidades.py` | mudanças no podcast a anunciar na abertura, por janela de datas |
| `chamada.py` | decide se o episódio convida a seguir o podcast (dias em `config/show.json`) |
| `pautas.py` | lista compacta do que já foi ao ar, uma linha por pauta, escrita no prompt |
| `confere_backlog.py` | confere se o backlog guarda só pauta ativa; registra, não bloqueia |
| `confere_fios.py` | confere fios (teto de 40 e de 50 KB, marcos, datas) e temas (teto de 15, estado até 1.200 bytes); registra |
| `expira_fios.py` | move fio sem marco há 30 dias para `memoria/fios-expirados/`; roda antes do agente |
| `confere_autoria.py` | quem escreveu o texto que vai ao ar: outro modelo que não o pedido só no cabeçalho do roteiro vira aviso; no corpo, o orquestrador reescreve na ficha técnica quem escreveu ("e terminado pelo Claude Opus quatro ponto oito, depois que o filtro de segurança interrompeu a sessão") e o episódio sai com a pauta escolhida; sem a frase da ficha para corrigir, não sai e a repescagem refaz (em 25/11 o filtro passou ao Opus 4.8 as seis execuções com a pauta das proteínas) |
| `prazo.py` | roda o agente com prazo em tempo de Mac acordado (45 min, `PRAZO_AGENTE_S`); passado, encerra o grupo de processos inteiro e sai com 124 |
| `confere_claude.py` | vigia do Claude Code: experimento da Anthropic ligado na conta, interruptores que mudaram, subagente ou modelo inesperado na sessão ([ADR 0013](docs/decisions/0013-leitura-de-paginas.md)); registra |
| `agentes.py` | a ficha dos agentes: que versão roda (vai ao log, ao registro e ao estúdio) e se os prompts batem com ela; `ativos`, `confere`, `mostra` |
| `jornalista.py` | o Jornalista: subagente que lê as páginas, e o hook que barra o WebFetch fora dele; só com `JORNALISTA=1` (e `JORNALISTA_MODELO`), desligado na produção ([plano](docs/plano-leitura-por-subagente.md)) |
| `varredura.py` | o que as fontes publicaram na janela, pelos feeds e sitemaps, sem modelo; em sombra, depois do agente e fora do prompt, em `logs/varredura-AAAA-MM-DD.md`; `VARREDURA=0` desliga ([plano](docs/plano-varredura-por-feeds.md)) |
| `limites_max.py` | quanto do limite do Max (5 horas e semana) está usado; o orquestrador lê antes e depois do agente, e a diferença vai ao log e ao registro ([custos](docs/custos.md)); `LIMITES_MAX=0` desliga |
| `confere_repeticao.py` | avisa pauta do dia com link já usado antes (ignora páginas de listagem) e fio que volta do episódio anterior, dizendo se a pauta abriu os dois; registra |
| `relatorio.py` | relatório semanal do autor: decisões pendentes, temas, fios, fontes que falharam, avisos, a taxa do Verificador (da semana, das 4 anteriores e por versão do Editor); na sexta, refeito depois do Verificador; `--semana`, `--fecha-semana` |
| `confere_roteiro.py` | confere o que a abertura e a ficha não podem deixar de dizer; registra, não bloqueia |
| `estudio.py` | dados do site: a execução evento a evento, por personagem, e as instruções de cada um; `--orfaos`, `--refaz-paginas` |
| `paginas.py` | cópia do roteiro e do log de pesquisa do dia em HTML, para o site, cada roteiro ligado ao anterior e ao próximo, a lista de todos os episódios (`/estudio/roteiros/`) e o mapa do site para os buscadores (`sitemap.xml` com todos os roteiros, `robots.txt`); toda página diz o endereço oficial (`canonical`); chamado pelo `estudio.py` |
| `prints_site.py` | fotografa a abertura do site em 8 aparelhos (os do autor primeiro) pelo Chrome sem janela e mede se a ilustração e os botões cabem sem rolar; `logs/prints-site/`; `--url`, `--so`, `--listar` |
| `publica_site.py` | sobe o site (capa, estúdio, sugestão, privacidade) para o bucket, sem tocar no podcast; das páginas de roteiro, sobem a do dia e a do anterior (que ganhou o "próximo"); o orquestrador chama no fim de cada episódio publicado; `--dry-run`, `--todas-as-paginas` |
| `verificador.py` | o Verificador diário: confere o roteiro publicado contra as fontes com a régua da sombra (rubrica v1, Opus 5.5), no Max, numa pasta fora do repositório, com os roteiros já publicados (para conferir a memória do programa) e sem os segredos do `.env`; registra em `metricas/verificador.jsonl`, não bloqueia; no orquestrador só com `VERIFICADOR=1`, ligado na produção desde 14/12; `--data`, `--refaz`, `--mostra` |

### Diagnóstico e manutenção
| Script | O que faz |
|---|---|
| `watch_agent.py` | mostra ao vivo o que o agente está pesquisando |
| `research_trail.py` | reconstrói o rastro de pesquisa de um episódio |
| `ensaio.sh` | roda o agente num dia passado, numa cópia fora do repositório, no ambiente do launchd e sem S3; `--de`, `--codigo`, `--cli`, `--estado`, `--dry-run` |
| `sombra.py` | a sombra do dia: foto do projeto às 04:57, espera a produção terminar bem, roda as variantes de `config/sombra.json` uma depois da outra, passa o verificador e compara em `logs/sombra-AAAA-MM-DD.md`; nada vai ao ar; `--rotina`, `--dry-run`, `--compara`, `--semana` |
| `install_launchd_sombra.sh` | o agendamento da sombra, à parte da produção; `--print`, `--uninstall` |
| `calibrate_pace.py` | mede o ritmo real de fala e corrige a faixa de palavras |
| `set_base_url.py` | troca o endereço do feed, verificando antes; `--resolve` |
| `install_launchd.sh` | instala o agendamento com os caminhos reais da máquina; `--print`, `--uninstall` |
| `python_bin.sh` | qual Python os três agendamentos usam: `PYTHON_BIN`, do ambiente ou do `.env`, ou o do PATH |
| `registro.py` | registro diário de execução e custo em `metricas/execucoes.jsonl`; `mostra`, `reconstroi` |
| `precos.py` | preço dos modelos; o registro refaz por ele o custo de modelo que o CLI não conhece e cobraria como Opus |
| `memoria_custo.py` | reparte o cache lido de cada execução entre prompt, índice, backlog, roteiros e web; o dos subagentes, à parte |
| `transcricoes.py` | a transcrição de uma sessão com as dos subagentes dela; desde 05/11 as leituras de página moram lá |
| `acessos_site.py` | conta as visitas ao site pelos registros do CloudFront (bucket privado `campscast-registros`, apagados em 7 dias) e guarda só contagens por dia em `privado/dados/`, com o `?de=` dos links de divulgação (só os canais de `config/divulgacao.json`); roda no fim de toda execução; `--dir`, `--mostra`; `ACESSOS_SITE=0` desliga |
| `trafego_github.py` | guarda o tráfego do repositório no GitHub (que só mostra 14 dias) em `privado/dados/`, pelo `gh`; roda na sexta do relatório; `--mostra`; `TRAFEGO_GITHUB=0` desliga |
| `estado.py` | publica `estado.json` no S3 dizendo como a execução terminou; é o que o vigia externo lê |

### Divulgação
| Script | O que faz |
|---|---|
| `divulga.py` | o Divulgador: no sábado, a pauta do post da semana em `privado/divulgacao/` (o agente escolhe a história e ancora cada fato em arquivo e linha), a conferência sem modelo e a entrega ao autor, que escreve e agenda; `--only pauta,confere,entrega`, `--dry-run`, `--lembrete`, `--marca agendado\|sem-post`, `--mostra` ([ADR 0014](docs/decisions/0014-o-divulgador.md), [plano](docs/plano-divulgador.md)) |
| `install_launchd_divulgador.sh` | o agendamento do Divulgador, à parte do episódio; `--print`, `--uninstall` |
| `termometro.py` | o que esquentou na semana fora do programa, sem modelo: paradas de podcast de Tecnologia do Brasil (Apple e Spotify) e o que os programas de IA delas publicaram, Hacker News, Hugging Face, busca do Spotify (com chave) e os nomes da semana; em sombra, na sexta do relatório, em `logs/termometro-AAAA-MM-DD.md`; `--data`; `TERMOMETRO=0` desliga ([plano](docs/plano-divulgador-2.md)) |

### Clonagem de voz
| Script | O que faz |
|---|---|
| `check_recording.py` | avalia gravação; `--sala`, `--detalhe`, `--markdown` |
| `audio_metrics.py` | métricas reutilizáveis: espectro, reverberação, dinâmica |
| `prep_voice_samples.py` | converte para WAV e valida antes do upload |
| `monitor.py` | medidor ao vivo; separa voz de ruído por banda, não por nível |

## Configuração

| Arquivo | Governa |
|---|---|
| `config/briefing.md` | contrato editorial da semana |
| `config/sources.yaml` | fontes, por camada |
| `config/show.json` | metadados do podcast e do feed |
| `config/tts.json` | voz, modelo, ritmo medido, silêncio no começo e no fim |
| `config/pronuncia.json` | como o sintetizador deve ler nomes que ele erra; só muda o áudio |
| `config/novidades.json` | mudanças a anunciar na abertura, cada uma com data de início e de fim |
| `config/schedule.json` | dias de publicação, feriados, exceções |
| `config/lembretes.json` | lembretes do autor (vencimento de chave, por exemplo) que entram no relatório semanal a partir de 14 dias antes |
| `memoria/temas.md` | temas: questões de fundo que não fecham; criados pelo autor |
| `memoria/temas-historico/` | os estados antigos dos temas, por data, fora da leitura diária |
| `memoria/temas-sugeridos.md` | sugestões de tema (do agente; no futuro, de ouvintes) que o autor aprova ou recusa |
| `memoria/fios.md` | fios em aberto: promessas, previsões e preocupações à espera de desfecho ([ADR 0008](docs/decisions/0008-memoria-em-camadas.md)) |
| `prompts/master.md` | o agente |
| `config/agentes.json` | ficha dos agentes: versão de cada um, prompts, modelo, ferramentas, o que mudou e o que se mediu; a história do Editor, versão a versão, em `docs/editor.md` |
| `prompts/jornalista.md` | o Jornalista, e `prompts/leitura-pelo-jornalista.md`, o que o agente principal ganha no prompt quando ele está ligado |
| `config/varredura.json` | feeds, sitemaps e APIs que o `varredura.py` lê, com teto por fonte e prazos; fora do `sources.yaml` porque o agente lê aquele |
| `config/rubrica-pautas.md` | régua das pautas: porteira da fonte e quatro notas ([ADR 0012](docs/decisions/0012-nota-das-pautas.md)); ainda fora da produção |
| `prompts/divulgador.md` | o Divulgador; as regras do texto ficam em `config/divulgacao.md`, e as duas entram na ficha dele |
| `config/divulgacao.json` | dia e hora do post, teto do rascunho, os links do primeiro comentário e os canais do `?de=` |
| `config/termometro.json` | fontes do termômetro da semana e a lista de nomes que ele conta |
| `config/sombra.json` | variantes da sombra do dia, na ordem em que rodam, e a data em que ela se encerra sozinha |
| `prompts/busca-pelo-parallel.md` | o que o agente ganha no prompt com `BUSCA=parallel` (só ensaio e sombra): a busca do Parallel no lugar do WebSearch e a leitura dele na página que o WebFetch não abre |
| `prompts/verificador-sombra.md` | o Verificador V1 aplicado a um roteiro da produção ou da sombra, com a rubrica de `prompts/verificador-rubrica.md` |
| `config/cloudfront-site.js` | função do CloudFront que abre o `index.html` das pastas do site e leva `/studio` ao estúdio; colada à mão no console |

Relatório da semana: comando `/relatorio` (`.claude/commands/relatorio.md`).

Segredos em `.env` (gitignored). Anotações pessoais em `privado/` (gitignored).

## Convenções

- Comentários e documentação em **português**, como o resto do projeto.
- Todo achado não óbvio vira ADR em `docs/decisions/` ou entra em
  `docs/aprendizados.md`. Mensagem de commit explica **por quê**, não o quê.
- Bug encontrado ganha teste no `smoke_test.sh` antes de ser corrigido.
- Mudou prompt, modelo ou ferramentas de um agente: versão nova em
  `config/agentes.json`, no mesmo commit, com o que mudou; a suíte falha se o
  prompt mudar sem ela. Versão nova de agente da produção vai ao ar depois de
  ensaio contra a anterior.
- Nunca commitar `.env`, áudio, ou conteúdo de `privado/`.

## Estado

Fases 1 e 2 concluídas (05/09 e 03/10/2026). Fase 3 a partir de 05/10 — ver `TODO.md` e `PROJETO.md`.
