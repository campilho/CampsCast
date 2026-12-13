#!/usr/bin/env python3
"""
CampsCast — relatório semanal do autor.

Junta num lugar só o que pede decisão do autor e o que deu errado na semana —
coisas que, sem isto, só aparecem para quem vai procurar no log de pesquisa,
no registro ou nas transcrições:

- episódios da semana, com duração, palavras, custo estimado e avisos;
- **para decidir:** sugestões de tema pendentes; fios que passaram do
  "rever até" ou vencem nos próximos 14 dias;
- temas cujo estado mudou na semana;
- fios: abertos, marcos da semana, e a velocidade: abertos, fechados e
  expirados na semana;
- fontes que falharam na leitura, na semana e nas quatro anteriores — lidas
  das transcrições do agente, não do relato dele;
- avisos das conferências (roteiro, backlog, fios, repetição);
- o Verificador: a taxa de erros da semana, a das quatro anteriores e a de
  cada versão do Editor, e os dias sem conferência — a taxa, e não o dia,
  porque o mesmo roteiro conferido duas vezes dá erros diferentes;
- tamanho da memória que o agente lê.

Dois gatilhos, o mesmo script: o comando /relatorio, a pedido, e o passo do
orquestrador às sextas, depois da publicação, que grava
memoria/autor/AAAA-Wnn.md e um resumo só com contagens para o estado.json —
é por ele que o vigia na nuvem avisa no celular. O relatório vai para o
repositório público: nada de audiência aqui; isso fica em privado/.

Variáveis que trocam os arquivos (o smoke test usa): METRICAS_ARQ, FIOS_ARQ,
TEMAS_ARQ, SUGESTOES_ARQ, EPISODIOS_DIR, VERIFICADOR_ARQ.

Uso:
    python3 scripts/relatorio.py                       # semana de hoje
    python3 scripts/relatorio.py --semana 2026-W40
    python3 scripts/relatorio.py --data 2026-10-02 --saida memoria/autor/2026-W40.md \\
        --resumo logs/relatorio.json
"""
from __future__ import annotations

import argparse
import collections
import datetime as dt
import json
import os
import pathlib
import re
import sys
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

from confere_fios import MAX_FIOS, _depois_do_cabecalho, _fios, sugestoes  # noqa: E402

DATA = re.compile(r"\d{4}-\d{2}-\d{2}")


def arq(var: str, padrao: str) -> pathlib.Path:
    return pathlib.Path(os.environ.get(var) or ROOT / padrao)


def semana_de(d: dt.date) -> tuple[str, dt.date, dt.date]:
    ano, sem, _ = d.isocalendar()
    inicio = dt.date.fromisocalendar(ano, sem, 1)
    return f"{ano}-W{sem:02d}", inicio, inicio + dt.timedelta(days=6)


def ler(p: pathlib.Path) -> str:
    try:
        return p.read_text(encoding="utf-8")
    except OSError:
        return ""


# A cada quantos dias na mesma versão o relatório lembra de olhar o Claude Code.
CLI_DIAS = 30


def cli_da_producao(hoje: str) -> tuple[str, str, int] | None:
    """A versão do Claude Code que rodou por último, desde quando e há quantos dias.

    Pelo registro (`claude_cli` de cada execução), então a contagem recomeça
    sozinha quando a versão muda. O CLI troca de versão quase todo dia, e
    trocas já mudaram coisas sem aviso (o leitor de páginas em 21/11): atualizar
    é decisão do autor, passando pela sombra. O relatório só lembra de olhar."""
    por_dia = {}
    for linha in ler(arq("METRICAS_ARQ", "metricas/execucoes.jsonl")).splitlines():
        try:
            r = json.loads(linha)
        except ValueError:
            continue
        data, versao = str(r.get("data", "")), r.get("claude_cli")
        if versao and DATA.fullmatch(data) and data <= hoje:
            por_dia[data] = str(versao)          # a última execução do dia vale
    versao = desde = None
    for data in sorted(por_dia):
        if por_dia[data] != versao:
            versao, desde = por_dia[data], data
    if not versao:
        return None
    return versao, desde, (dt.date.fromisoformat(hoje) - dt.date.fromisoformat(desde)).days


def registros(ini: str, fim: str) -> list[dict]:
    saida = {}
    for linha in ler(arq("METRICAS_ARQ", "metricas/execucoes.jsonl")).splitlines():
        try:
            r = json.loads(linha)
        except ValueError:
            continue
        if ini <= r.get("data", "") <= fim:
            saida[r["data"]] = r          # a última execução do dia vale
    return [saida[d] for d in sorted(saida)]


def conferencias(ini: str, fim: str) -> dict[str, dict]:
    """Uma linha do Verificador (metricas/verificador.jsonl) por dia: a última
    conferência que terminou, ou, sem nenhuma, a última tentativa."""
    por_dia: dict[str, dict] = {}
    for linha in ler(arq("VERIFICADOR_ARQ", "metricas/verificador.jsonl")).splitlines():
        try:
            r = json.loads(linha)
        except ValueError:
            continue
        dia = r.get("data", "")
        if ini <= dia <= fim and (r.get("estado") == "ok" or por_dia.get(dia, {}).get("estado") != "ok"):
            por_dia[dia] = r
    return dict(sorted(por_dia.items()))


def soma_conferencias(linhas) -> dict:
    s = {"roteiros": 0, "verificaveis": 0, "erros": 0, "errados": 0, "graves": 0, "regra8": 0}
    for r in linhas:
        s["roteiros"] += 1
        for k in ("verificaveis", "erros", "errados", "graves", "regra8"):
            s[k] += r.get(k) or 0
    return s


def taxa_de_erro(s: dict) -> str:
    return f"{100 * s['erros'] / s['verificaveis']:.1f}%".replace(".", ",") if s["verificaveis"] else "—"


def plural(n: int, um: str, varios: str) -> str:
    return f"{n} {um if n == 1 else varios}"


def secao_verificador(ini: str, fim: str, hoje: str, regs: list[dict]) -> list[str]:
    """A contagem do Verificador diário. Vale a taxa da semana, não a nota do
    dia: o roteiro de 04/12, conferido duas vezes, deu 3 e 1 erros, sem nenhum
    em comum (docs/aprendizados.md)."""
    todas = conferencias("", fim)
    if not todas:
        return ["Nenhuma conferência registrada."]
    ok = lambda r: r.get("estado") == "ok"
    semana = {d: r for d, r in todas.items() if ini <= d}
    s = soma_conferencias(r for r in semana.values() if ok(r))
    L = [f"Na semana: {plural(s['roteiros'], 'roteiro conferido', 'roteiros conferidos')}, "
         f"{s['verificaveis']} afirmações verificáveis, {plural(s['erros'], 'erro', 'erros')} "
         f"({taxa_de_erro(s)}): {plural(s['errados'], 'errado', 'errados')}, "
         f"{plural(s['graves'], 'grave', 'graves')}, {s['regra8']} da regra 8."
         if s["roteiros"] else "Na semana: nenhum roteiro conferido."]
    # Dia com episódio e sem conferência: a que falhou, a que não rodou, e a de
    # hoje, que no passo de sexta roda depois do relatório (e o refaz).
    primeiro = next(iter(todas))
    faltas = {d: f"{d[8:]}/{d[5:7]} ({r.get('estado')})" for d, r in semana.items() if not ok(r)}
    faltas.update({r["data"]: f"{r['data'][8:]}/{r['data'][5:7]} (não rodou)" for r in regs
                   if r.get("estado") == "ok" and r["data"] not in semana
                   and primeiro <= r["data"] < hoje})
    frase = ["Sem conferência: " + ", ".join(faltas[d] for d in sorted(faltas)) + "."] if faltas else []
    if any(r["data"] == hoje and r.get("estado") == "ok" for r in regs) and hoje not in semana:
        frase.append(f"A de {hoje[8:]}/{hoje[5:7]} ainda não tinha rodado quando este relatório saiu.")
    if frase:
        L.append(" ".join(frase))
    quatro = (dt.date.fromisoformat(ini) - dt.timedelta(days=28)).isoformat()
    a = soma_conferencias(r for d, r in todas.items() if quatro <= d < ini and ok(r))
    if a["roteiros"]:
        L.append(f"Nas 4 semanas anteriores: {plural(a['roteiros'], 'roteiro', 'roteiros')}, "
                 f"{a['verificaveis']} verificáveis, {plural(a['erros'], 'erro', 'erros')} ({taxa_de_erro(a)}).")
    por_versao = collections.defaultdict(list)
    for r in todas.values():
        if ok(r):
            por_versao[r.get("editor") or "?"].append(r)
    chave = lambda v: tuple(int(x) if x.isdigit() else 0 for x in v.split("."))
    partes = []
    for v in sorted(por_versao, key=chave):
        sv = soma_conferencias(por_versao[v])
        partes.append(f"{v} em {plural(sv['roteiros'], 'roteiro', 'roteiros')}, "
                      f"{plural(sv['erros'], 'erro', 'erros')} em {sv['verificaveis']} ({taxa_de_erro(sv)})")
    if partes:
        L.append("Por versão do Editor, desde o começo: " + " · ".join(partes) + ".")
    L += ["", "Vale a taxa, não o dia: o mesmo roteiro conferido duas vezes deu 3 e 1 erros, "
              "sem nenhum em comum (`docs/aprendizados.md`). E é um piso: o erro que o "
              "Verificador não extrai não aparece."]
    return L


def titulo_episodio(data: str) -> str:
    m = re.search(r"(?m)^title:\s*(.+)$", ler(arq("EPISODIOS_DIR", "episodes") / f"{data}.md"))
    return m[1].strip() if m else "—"


def falhas_de_leitura(ini: str, fim: str) -> tuple[collections.Counter, collections.Counter]:
    """Leituras de página por domínio, nas transcrições do agente e dos
    subagentes dele (desde 05/11 as leituras moram lá): as que falharam e
    todas as tentativas. Sem as tentativas, fonte que falha sempre não se
    distingue de fonte que falha às vezes."""
    from memoria_custo import transcricoes_dir
    from transcricoes import entradas
    pasta, conta, tentou = transcricoes_dir(), collections.Counter(), collections.Counter()
    for ag in sorted((ROOT / "logs").glob("*-agente.json")):
        if not ini <= ag.name[:10] <= fim:
            continue
        try:
            sid = json.loads(ag.read_text(encoding="utf-8")).get("session_id")
        except (OSError, ValueError):
            continue
        t = pasta / f"{sid}.jsonl"
        if not sid or not t.exists():
            continue
        urls = {}
        for r, _ in entradas(t):
            conteudo = r.get("message", {}).get("content")
            if r.get("type") == "assistant":
                for c in conteudo or []:
                    if c.get("type") == "tool_use" and c.get("name") == "WebFetch":
                        urls[c["id"]] = (c.get("input") or {}).get("url", "")
            elif r.get("type") == "user" and isinstance(conteudo, list):
                for c in conteudo:
                    if c.get("type") != "tool_result" or c.get("tool_use_id") not in urls:
                        continue
                    texto = c.get("content")
                    if isinstance(texto, list):
                        texto = " ".join(x.get("text", "") for x in texto if isinstance(x, dict))
                    texto = texto or ""
                    erro = c.get("is_error") or re.search(r"HTTP [45]\d\d", texto[:300])
                    host = urllib.parse.urlparse(urls[c["tool_use_id"]]).netloc.removeprefix("www.")
                    tentou[host] += 1
                    if erro:
                        conta[host] += 1
    return conta, tentou


def fecha_semana(d: dt.date) -> bool:
    """O episódio deste dia é o último da semana? Sexta, ou a quinta se a sexta
    for feriado — quem decide é o calendário de publicação, não o dia da semana."""
    from schedule import avaliar
    _, _, fim = semana_de(d)
    dia = d + dt.timedelta(days=1)
    while dia <= fim:
        if avaliar(dia)[0]:
            return False
        dia += dt.timedelta(days=1)
    return True


def monta(d: dt.date) -> tuple[str, dict]:
    semana, ini_d, fim_d = semana_de(d)
    ini, fim, hoje = ini_d.isoformat(), fim_d.isoformat(), d.isoformat()
    regs = registros(ini, fim)
    fios_txt = ler(arq("FIOS_ARQ", "memoria/fios.md"))
    fios = _fios(_depois_do_cabecalho(fios_txt))[0]
    pendentes = [s for s in sugestoes(ler(arq("SUGESTOES_ARQ", "memoria/temas-sugeridos.md")))
                 if s["campos"].get("situação") == "pendente"]
    limite = (d + dt.timedelta(days=14)).isoformat()
    vencidos, vencendo = [], []
    for f in fios:
        r = DATA.search(f["campos"].get("rever até", ""))
        if r and r[0] < hoje:
            vencidos.append((f, r[0]))
        elif r and r[0] <= limite:
            vencendo.append((f, r[0]))
    fechados_txt = ler(arq("FIOS_ARQ", "memoria/fios.md").parent / "fios-fechados" / f"{d.year}.md")
    fechados = [(m[1], m[2]) for m in re.finditer(
        r"(?ms)^## (F-\d{3}[^\n]*).*?^- fechado:\s*(\d{4}-\d{2}-\d{2}[^\n]*)", fechados_txt)
        if ini <= m[2][:10] <= fim]
    expirados_txt = ler(arq("FIOS_ARQ", "memoria/fios.md").parent / "fios-expirados" / f"{d.year}.md")
    expirados = [m[1] for m in re.finditer(r"(?m)^- expirado:\s*(\d{4}-\d{2}-\d{2})", expirados_txt)
                 if ini <= m[1] <= fim]
    # Velocidade: quantos fios nasceram na semana, onde quer que estejam hoje.
    abertos_semana = sum(1 for txt in (fios_txt, fechados_txt, expirados_txt)
                         for m in re.finditer(r"(?m)^- aberto:\s*(\d{4}-\d{2}-\d{2})", txt)
                         if ini <= m[1] <= fim)
    avisos = [(r["data"], a) for r in regs for a in (r.get("avisos_roteiro") or [])]
    # Lembretes do autor (config/lembretes.json): da data menos 14 dias até ela.
    try:
        todos = json.loads(ler(arq("LEMBRETES_ARQ", "config/lembretes.json")) or "{}").get("lembretes") or []
    except (ValueError, AttributeError):
        todos = []
    lembretes = sorted((l["data"], l["texto"]) for l in todos
                       if isinstance(l, dict) and DATA.fullmatch(str(l.get("data", "")))
                       and l.get("texto") and hoje <= l["data"] <= limite)

    cli = cli_da_producao(hoje)
    cli_parado = cli if cli and cli[2] >= CLI_DIAS else None

    L = [f"# Relatório do autor — semana {semana} ({ini_d:%d/%m} a {fim_d:%d/%m})", ""]
    L += ["## Episódios", ""]
    if regs:
        L += ["| Data | Ep. | Título | Duração | Palavras | US$ est. | Avisos |",
              "|---|---|---|---|---|---|---|"]
        for r in regs:
            ep, cl = r.get("episodio") or {}, r.get("claude") or {}
            s = ep.get("audio_s")
            dur = f"{s // 60}:{s % 60:02d}" if isinstance(s, int) else "—"
            usd = cl.get("custo_estimado_usd")
            L.append(f"| {r['data'][8:]}/{r['data'][5:7]} | {ep.get('numero', '—')} | "
                     f"{titulo_episodio(r['data'])} | {dur} | {ep.get('palavras') or '—'} | "
                     f"{f'{usd:.2f}'.replace('.', ',') if isinstance(usd, (int, float)) else '—'} | "
                     f"{len(r.get('avisos_roteiro') or [])} |")
        custos = [r["claude"]["custo_estimado_usd"] for r in regs
                  if isinstance((r.get("claude") or {}).get("custo_estimado_usd"), (int, float))]
        if custos:
            total = f"{sum(custos):.2f}".replace(".", ",")
            L += ["", f"Custo do agente a preço de API: US$ {total} na semana "
                      "(não cobrado; roda na assinatura)."]
        # Que versão de cada agente rodou (config/agentes.json): a semana em que
        # uma versão nova entra é a semana de comparar custo e avisos.
        versoes = collections.Counter(f"{k} {v}" for r in regs for k, v in (r.get("agentes") or {}).items())
        if versoes:
            L += ["", "Agentes: " + " · ".join(f"{nv} em {n} execuç{'ões' if n > 1 else 'ão'}"
                                               for nv, n in sorted(versoes.items())) + "."]
    else:
        L.append("Nenhuma execução registrada na semana.")

    L += ["", "## Para decidir", ""]
    if not (pendentes or vencidos or vencendo or lembretes or cli_parado):
        L.append("Nada pendente.")
    for data, texto in lembretes:
        L.append(f"- **Lembrete para {data[8:]}/{data[5:7]}** — {texto}")
    if cli_parado:
        versao, desde, dias = cli_parado
        L.append(f"- **Claude Code da produção:** a {versao} roda desde {desde[8:]}/{desde[5:7]}, "
                 f"há {dias} dias. A cada {CLI_DIAS} dias, ver a versão estável "
                 "(`curl -s https://registry.npmjs.org/-/package/@anthropic-ai/claude-code/dist-tags`) "
                 "e decidir se atualiza, passando pela sombra.")
    for s in pendentes:
        c = s["campos"]
        L.append(f"- **Sugestão de tema {s['id']}** — {c.get('pergunta de fundo', '')} "
                 f"(sugerido {c.get('sugerido', '')}; {c.get('por quê', '')})")
    for f, r in vencidos:
        L.append(f"- **{f['id']} passou do rever até {r}** — estender ou arquivar: "
                 f"{f['campos'].get('pergunta', '')}")
    for f, r in vencendo:
        L.append(f"- {f['id']} vence em {r}: {f['campos'].get('pergunta', '')}")

    L += ["", "## Temas que mudaram", ""]
    estados = {}
    for linha in _depois_do_cabecalho(ler(arq("TEMAS_ARQ", "memoria/temas.md"))):
        m = re.match(r"^## (T-\d{2}) · (.*)$", linha)
        if m:
            atual = m[1]; estados[atual] = {"titulo": m[2]}
        m = re.match(r"^- estado \((\d{4}-\d{2}-\d{2})\):\s*(.*)$", linha)
        if m and estados:
            estados[atual].update(data=m[1], texto=m[2])
    mudaram = [(i, e) for i, e in estados.items() if ini <= e.get("data", "") <= fim]
    L += [f"- **{i} · {e['titulo']}** ({e['data']}): {e['texto']}" for i, e in mudaram] \
        or ["Nenhum tema mudou de estado."]

    L += ["", "## Fios", "", f"{sum(1 for f in fios if f['campos'].get('situação') == 'aberto')} "
          f"abertos (teto de {MAX_FIOS}). Na semana: {abertos_semana} aberto(s), "
          f"{len(fechados)} fechado(s), {len(expirados)} expirado(s)."]
    marcos = []
    for linha in _depois_do_cabecalho(fios_txt):
        m = re.match(r"^## (F-\d{3})", linha)
        if m:
            atual = m[1]
        m = re.match(r"^\s+- (\d{4}-\d{2}-\d{2})(.*)$", linha)
        if m and ini <= m[1] <= fim:
            marcos.append(f"- {atual}: {m[1]}{m[2]}")
    if marcos:
        L += ["", "Marcos da semana:"] + marcos
    if fechados:
        L += ["", "Fechados na semana:"] + [f"- {t} — {q}" for t, q in fechados]

    L += ["", "## Fontes que falharam na leitura", ""]
    semana_f, semana_t = falhas_de_leitura(ini, fim)
    antes_f, antes_t = falhas_de_leitura((ini_d - dt.timedelta(days=28)).isoformat(),
                                         (ini_d - dt.timedelta(days=1)).isoformat())
    de = lambda f, t, h: f"{f.get(h, 0)} de {t[h]}" if t.get(h) else "—"
    if semana_f:
        L += ["| Domínio | Na semana (falhas de leituras) | Nas 4 anteriores |", "|---|---|---|"]
        L += [f"| {h} | {de(semana_f, semana_t, h)} | {de(antes_f, antes_t, h)} |"
              for h, _ in semana_f.most_common(10)]
    else:
        L.append("Nenhuma falha encontrada nas transcrições da semana.")

    L += ["", "## Avisos das conferências", ""]
    L += [f"- {d[8:]}/{d[5:7]}: {a}" for d, a in avisos] or ["Nenhum aviso."]

    L += ["", "## Verificador", ""] + secao_verificador(ini, fim, hoje, regs)

    ind = (regs[-1].get("indicadores") or {}) if regs else {}
    if ind:
        kb = lambda k: f"{round(ind[k] / 1024)} KB" if ind.get(k) else "—"
        L += ["", "## Memória que o agente lê", "",
              f"Índice {kb('indice_pautas_bytes')} · backlog {kb('backlog_bytes')} · "
              f"fios {kb('fios_bytes')} · temas {kb('temas_bytes')} · "
              f"roteiros recentes {kb('roteiros_lidos_bytes')}"]

    resumo = {"semana": semana, "episodios": len(regs), "sugestoes_pendentes": len(pendentes),
              "fios_vencidos": len(vencidos), "fios_fechados": len(fechados),
              "fios_abertos_semana": abertos_semana, "fios_expirados": len(expirados),
              "avisos": len(avisos), "lembretes": len(lembretes) + bool(cli_parado)}
    return "\n".join(L) + "\n", resumo


def main() -> int:
    ap = argparse.ArgumentParser(description="Relatório semanal do autor.")
    ap.add_argument("--data", help="um dia da semana desejada (AAAA-MM-DD); padrão: hoje")
    ap.add_argument("--semana", help="semana ISO, como 2026-W40")
    ap.add_argument("--saida", help="grava o relatório neste arquivo")
    ap.add_argument("--resumo", help="grava as contagens em JSON (para o estado.json)")
    ap.add_argument("--fecha-semana", metavar="DATA",
                    help="só responde, pelo código de saída, se DATA é o último "
                         "episódio da semana (0 = sim)")
    a = ap.parse_args()
    if a.fecha_semana:
        return 0 if fecha_semana(dt.date.fromisoformat(a.fecha_semana)) else 1
    if a.semana:
        ano, sem = a.semana.split("-W")
        d = dt.date.fromisocalendar(int(ano), int(sem), 5)
    else:
        d = dt.date.fromisoformat(a.data) if a.data else dt.date.today()
    texto, resumo = monta(d)
    if a.saida:
        pathlib.Path(a.saida).parent.mkdir(parents=True, exist_ok=True)
        pathlib.Path(a.saida).write_text(texto, encoding="utf-8")
    if a.resumo:
        pathlib.Path(a.resumo).write_text(json.dumps(resumo, ensure_ascii=False) + "\n",
                                          encoding="utf-8")
    print(texto)
    return 0


if __name__ == "__main__":
    sys.exit(main())
