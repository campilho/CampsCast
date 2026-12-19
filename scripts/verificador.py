#!/usr/bin/env python3
"""
CampsCast — o Verificador diário: confere o roteiro do dia contra as fontes
primárias, depois de publicado. Registra, não bloqueia: o episódio já está no ar.

É o Verificador da sombra (scripts/sombra.py) na produção, com a mesma régua: o
prompt `prompts/verificador-sombra.md`, a rubrica v1
(`prompts/verificador-rubrica.md`) e o Opus 5.5. O ensaio de 14/11 decidiu o
modelo: o Sonnet concordava com o roteiro (pegou 1 de 7 erros na calibração), o
Opus pegou 5 (docs/aprendizados.md). Na sombra de 01 a 04/12 levou de 5 a 6
minutos e de US$ 1,10 a 1,60 por roteiro, a preço de API.

O que muda em relação à sombra:
- roda no Max, pelo token da assinatura, como o episódio, e não pela chave de
  API do verificador (que vence em 31/12/2026). O episódio gasta de 4 a 8
  pontos da janela de 5 horas e 0 a 1 da semana (registro, 23/11 a 11/12);
- o agente recebe um ambiente mínimo: lê páginas da web, e nenhum segredo do
  .env (AWS, ElevenLabs) chega a ele, só o token da assinatura;
- o Claude Code é o da produção (CLAUDE_BIN), com o modo de leitura e o modelo
  pequeno fixados como no run_episode.sh;
- prazo em tempo de Mac acordado (scripts/prazo.py), e o limite do Max lido
  antes e depois (scripts/limites_max.py; LIMITES_MAX=0 desliga).

A pasta de trabalho fica fora do repositório, como a da sombra: o agente só vê
o roteiro, o log de pesquisa, a rubrica e, desde 14/12, os roteiros que já
foram ao ar até a véspera (em episodes/, para conferir a memória do programa),
e o CLI não carrega a memória das sessões de desenvolvimento, que é por pasta.
O resultado fica nela (VERIFICACAO.md e afirmacoes.jsonl), com cópia legível em
logs/verificador-AAAA-MM-DD.md, e uma linha com as contagens em
metricas/verificador.jsonl.

No orquestrador, só com VERIFICADOR=1 (desligado por padrão até a decisão do
autor), no fim de uma execução que terminou bem.

Uso:
    verificador.py --data AAAA-MM-DD       # confere o roteiro do dia
    verificador.py --data AAAA-MM-DD --refaz
    verificador.py --data AAAA-MM-DD --dry-run
    verificador.py --mostra                # o registro, um dia por linha

Trocáveis (a suíte): VERIFICADOR_DIR (pastas de trabalho, padrão
~/CampsCast-ensaios/verificador), VERIFICADOR_ARQ (o registro),
VERIFICADOR_LOGS (onde vai a cópia legível, padrão logs/), VERIFICADOR_PRAZO_S
(padrão 1800), VERIFICADOR_ENV_ARQ (o .env), VERIFICADOR_ORIGEM (de onde vêm
o roteiro e o log, padrão o repositório) e METRICAS_ARQ (o registro dos
episódios, de onde sai a versão do Editor).

Saída: 0 conferido (ou já estava), 1 sem roteiro do dia, 2 o agente não
gravou as afirmações, 124 prazo estourado.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROMPT = ROOT / "prompts" / "verificador-sombra.md"
RUBRICA = ROOT / "prompts" / "verificador-rubrica.md"
MODELO = "claude-opus-5-5"
FERRAMENTAS = "Read,Write,WebFetch,WebSearch"
TETO_USD = 5
RUBRICA_VERSAO = "v1"
# As variáveis que passam ao agente, além das do sistema. Nenhum segredo além
# do token da assinatura.
DO_SISTEMA = ("HOME", "USER", "LOGNAME", "SHELL", "TMPDIR", "PATH", "LANG", "LC_ALL")
FIXADAS = {"DISABLE_AUTOUPDATER": "1", "CLAUDE_CODE_WEB_FETCH_AGENT": "0",
           "ANTHROPIC_DEFAULT_HAIKU_MODEL": "claude-haiku-5-5"}


def base() -> pathlib.Path:
    return pathlib.Path(os.environ.get("VERIFICADOR_DIR")
                        or pathlib.Path.home() / "CampsCast-ensaios" / "verificador")


def registro() -> pathlib.Path:
    return pathlib.Path(os.environ.get("VERIFICADOR_ARQ") or ROOT / "metricas" / "verificador.jsonl")


def do_ponto_env(chave: str) -> str:
    """Um valor do .env, sem carregar o resto."""
    arq = pathlib.Path(os.environ.get("VERIFICADOR_ENV_ARQ") or ROOT / ".env")
    try:
        for l in arq.read_text(encoding="utf-8").splitlines():
            k, sep, v = l.strip().partition("=")
            if sep and k.strip() == chave:
                return v.strip().strip('"').strip("'")
    except OSError:
        pass
    return ""


def ambiente() -> dict:
    """O ambiente do agente: o do sistema, o token da assinatura e o que o
    run_episode.sh fixa. Sem ANTHROPIC_API_KEY: roda no Max (docs/custos.md)."""
    if os.environ.get("ANTHROPIC_API_KEY"):
        print("AVISO: ANTHROPIC_API_KEY no ambiente; fica fora do Verificador, que roda no Max")
    env = {k: os.environ[k] for k in DO_SISTEMA if os.environ.get(k)}
    if tok := os.environ.get("CLAUDE_CODE_OAUTH_TOKEN") or do_ponto_env("CLAUDE_CODE_OAUTH_TOKEN"):
        env["CLAUDE_CODE_OAUTH_TOKEN"] = tok
    for k, padrao in FIXADAS.items():
        env[k] = os.environ.get(k) or padrao
    # A memória das sessões de desenvolvimento, se o orquestrador a cortou.
    if os.environ.get("CLAUDE_CODE_DISABLE_AUTO_MEMORY"):
        env["CLAUDE_CODE_DISABLE_AUTO_MEMORY"] = os.environ["CLAUDE_CODE_DISABLE_AUTO_MEMORY"]
    return env


def claude_bin() -> str:
    return os.environ.get("CLAUDE_BIN") or do_ponto_env("CLAUDE_BIN") or shutil.which("claude") or "claude"


def comando(claude: str, prazo_s: int) -> list[str]:
    return [sys.executable, str(ROOT / "scripts" / "prazo.py"), str(prazo_s),
            claude, "-p", PROMPT.read_text(encoding="utf-8"),
            "--model", MODELO, "--output-format", "json",
            "--permission-mode", "acceptEdits", "--allowedTools", FERRAMENTAS,
            "--strict-mcp-config", "--disable-slash-commands",
            "--max-budget-usd", str(TETO_USD)]


def placar(w: pathlib.Path) -> dict:
    """Contagens de afirmacoes.jsonl: verificáveis são as confirmadas, imprecisas
    e erradas; erro é impreciso ou errado. A mesma conta da sombra. Grave é o
    erro que a rubrica marca assim (em 07/12, o palpite de "online sleuths"
    que o roteiro deu como de Aaronson): o que o autor pode querer corrigir."""
    p = {"verificaveis": 0, "erros": 0, "errados": 0, "regra8": 0, "graves": 0}
    try:
        for l in (w / "afirmacoes.jsonl").read_text(encoding="utf-8").splitlines():
            try:
                a = json.loads(l)
            except ValueError:
                continue
            s = a.get("situacao")
            if s in ("confirmado", "impreciso", "errado"):
                p["verificaveis"] += 1
            if s in ("impreciso", "errado"):
                p["erros"] += 1
                p["errados"] += s == "errado"
                p["regra8"] += str(a.get("regra")) == "8"
                p["graves"] += a.get("gravidade") == "grave"
    except OSError:
        p["erro"] = "sem afirmações"
    try:
        p["custo_usd"] = round(json.loads((w / "resultado.json").read_text()).get("total_cost_usd", 0), 2)
    except (OSError, ValueError):
        pass
    return p


def le_max(env: dict) -> dict | None:
    if os.environ.get("LIMITES_MAX", "1") != "1":
        return None
    try:
        r = subprocess.run([sys.executable, str(ROOT / "scripts" / "limites_max.py")],
                           env={**env, "CLAUDE_BIN": claude_bin()}, capture_output=True, text=True, timeout=90)
        return json.loads(r.stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return None


def versao_do_editor(data: str) -> str | None:
    """A versão do Editor que escreveu o roteiro, do registro do episódio."""
    try:
        arq = pathlib.Path(os.environ.get("METRICAS_ARQ") or ROOT / "metricas" / "execucoes.jsonl")
        linhas = arq.read_text(encoding="utf-8").splitlines()
    except OSError:
        return None
    for l in reversed(linhas):
        try:
            d = json.loads(l)
        except ValueError:
            continue
        if d.get("data") == data and d.get("estado") == "ok":
            return (d.get("agentes") or {}).get("editor")
    return None


ROTEIRO_NOME = re.compile(r"\d{4}-\d{2}-\d{2}\.md")


def copia_roteiros_anteriores(roteiro: pathlib.Path, w: pathlib.Path) -> int:
    """Os roteiros que já foram ao ar antes do conferido, em w/episodes/: é lá
    que a rubrica manda conferir a memória do programa ("no próprio
    repositório"). Até 14/12 o agente não os tinha e adivinhava o caminho do
    repositório, sem poder listar pastas: acertou em 04 e 11/12, errou em 08,
    09, 10 e 14/12, e as afirmações de memória ficaram "inacessíveis". Só os
    anteriores ao dia (o do dia é o ROTEIRO.md), para que conferir um dia
    passado não veja o que veio depois. São públicos: estão no site."""
    destino = w / "episodes"
    destino.mkdir(exist_ok=True)
    n = 0
    for f in sorted(roteiro.parent.glob("*.md")):
        if ROTEIRO_NOME.fullmatch(f.name) and f.name < roteiro.name:
            shutil.copy2(f, destino / f.name)
            n += 1
    return n


def grava(linha: dict) -> None:
    arq = registro()
    arq.parent.mkdir(parents=True, exist_ok=True)
    with open(arq, "a", encoding="utf-8") as f:
        f.write(json.dumps(linha, ensure_ascii=False) + "\n")


def confere(data: str, refaz: bool, dry_run: bool) -> int:
    origem = pathlib.Path(os.environ.get("VERIFICADOR_ORIGEM") or ROOT)
    roteiro = origem / "episodes" / f"{data}.md"
    log = origem / "research" / f"{data}.md"
    w = base() / data
    if not roteiro.exists():
        print(f"Verificador: sem roteiro de {data}; nada a conferir")
        return 1
    if (w / "afirmacoes.jsonl").exists() and not refaz:
        p = placar(w)
        print(f"Verificador: {data} já conferido ({p['verificaveis']} verificáveis, {p['erros']} erros); "
              "--refaz para conferir de novo")
        return 0
    prazo_s = int(os.environ.get("VERIFICADOR_PRAZO_S", "1800"))
    claude = claude_bin()
    if dry_run:
        print(f"Verificador (dry-run): {data}, {MODELO}, {claude}, prazo {prazo_s} s, pasta {w}")
        return 0
    if w.exists():
        shutil.rmtree(w)
    w.mkdir(parents=True)
    shutil.copy2(RUBRICA, w / "verificador-rubrica.md")
    shutil.copy2(roteiro, w / "ROTEIRO.md")
    if log.exists():
        shutil.copy2(log, w / "LOG.md")
    copia_roteiros_anteriores(roteiro, w)
    env = ambiente()
    antes = le_max(env)
    inicio = dt.datetime.now().astimezone()
    with open(w / "resultado.json", "w") as out, open(w / "erro.txt", "w") as err:
        rc = subprocess.run(comando(claude, prazo_s), stdout=out, stderr=err, env=env, cwd=w,
                            stdin=subprocess.DEVNULL).returncode
    depois = le_max(env) if antes is not None else None
    p = placar(w)
    try:
        res = json.loads((w / "resultado.json").read_text())
    except (OSError, ValueError):
        res = {}
    estado = "prazo" if rc == 124 else ("falhou" if "erro" in p else "ok")
    linha = {"data": data, "quando": inicio.isoformat(timespec="seconds"), "estado": estado,
             "editor": versao_do_editor(data), "modelo": MODELO, "rubrica": RUBRICA_VERSAO,
             **{k: p.get(k) for k in ("verificaveis", "erros", "errados", "regra8", "graves")},
             "custo_usd": p.get("custo_usd"), "turnos": res.get("num_turns"),
             "duracao_s": round((dt.datetime.now().astimezone() - inicio).total_seconds())}
    if antes is not None:
        linha["max"] = {"antes": antes, "depois": depois}
    grava(linha)
    if (w / "VERIFICACAO.md").exists():
        logs = pathlib.Path(os.environ.get("VERIFICADOR_LOGS") or ROOT / "logs")
        logs.mkdir(parents=True, exist_ok=True)
        shutil.copy2(w / "VERIFICACAO.md", logs / f"verificador-{data}.md")
    if estado != "ok":
        print(f"Verificador: {data} {estado} (rc={rc}); detalhes em {w}")
        return 124 if rc == 124 else 2
    taxa = f" ({100 * p['erros'] / p['verificaveis']:.1f}%)" if p["verificaveis"] else ""
    print(f"Verificador: {data}, {p['verificaveis']} verificáveis, {p['erros']} erros{taxa}, "
          f"{p['errados']} errados, {p['regra8']} da regra 8, {p['graves']} graves; "
          f"US$ {p.get('custo_usd')} a preço de API")
    return 0


def mostra() -> int:
    try:
        linhas = [json.loads(l) for l in registro().read_text(encoding="utf-8").splitlines() if l.strip()]
    except OSError:
        print("Verificador: registro vazio")
        return 0
    print("data        editor  estado  verificáveis  erros  errados  regra 8  graves  US$")
    for d in linhas:
        taxa = f"{100 * d['erros'] / d['verificaveis']:.1f}%" if d.get("verificaveis") else "—"
        print(f"{d['data']}  {d.get('editor') or '—':6}  {d['estado']:6}  {d.get('verificaveis') or 0:12}  "
              f"{d.get('erros') or 0:5} ({taxa})  {d.get('errados') or 0:7}  {d.get('regra8') or 0:7}  "
              f"{d.get('graves', '—'):>6}  {d.get('custo_usd') or '—'}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Verificador diário do roteiro publicado.")
    ap.add_argument("--data")
    ap.add_argument("--refaz", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--mostra", action="store_true")
    a = ap.parse_args()
    if a.mostra:
        return mostra()
    if not a.data:
        ap.error("--data AAAA-MM-DD ou --mostra")
    return confere(a.data, a.refaz, a.dry_run)


if __name__ == "__main__":
    sys.exit(main())
