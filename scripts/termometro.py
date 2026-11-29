#!/usr/bin/env python3
"""
CampsCast — termômetro: o que esquentou na semana fora do programa, sem modelo.

Fase 0 do Divulgador 2.0 (docs/plano-divulgador-2.md). Uma vez por semana, na
sexta do relatório, lê fontes públicas e gratuitas e grava em
logs/termometro-AAAA-MM-DD.md (e .json, para comparar semanas):

- as paradas de podcast de Tecnologia do Brasil na Apple e no Spotify, os
  programas de IA que estão nelas e o que eles publicaram na semana (pelo RSS);
- os episódios em alta no Spotify Brasil que falam de IA;
- as histórias de IA com mais pontos no Hacker News;
- os modelos em alta no Hugging Face;
- a busca de episódios do Spotify no Brasil pelos nomes da semana, se houver
  chave (SPOTIFY_CLIENT_ID e SPOTIFY_CLIENT_SECRET, no ambiente ou no .env);
- e, cruzando tudo, os nomes da semana: quantas vezes cada empresa da lista do
  config/termometro.json apareceu em cada fonte, e nos nossos episódios.

Sombra, como a varredura: nada daqui entra em prompt. Depois de duas semanas, a
pergunta é se o que o termômetro apontou bateu com o que funcionou no painel do
Spotify; fonte que não ajudar sai. Nunca derruba nada: fonte que falha vira
linha em "Falharam", cada pedido tem prazo e o conjunto também. Sai com 0
sempre que gravou; 2 só para erro de uso ou de configuração.

O que vem das fontes é dado de terceiros: sai sem marcação e com tamanho
limitado, e XML com declaração de entidade é recusado (as funções da
varredura). A chave do Spotify não aparece em argumento, log nem arquivo.
Sem dependências: urllib, json, xml.etree, concurrent.futures.

Uso:
    python3 scripts/termometro.py                     # os 7 dias até hoje
    python3 scripts/termometro.py --data 2026-11-27   # os 7 dias até esse dia
    python3 scripts/termometro.py --config X --episodios DIR --saida logs/termometro-teste
"""
from __future__ import annotations

import argparse
import base64
import json
import os
import pathlib
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import varredura as v  # noqa: E402 — limpa, data_de, xml_seguro, UA, Recusado
from publish import parse_front_matter  # noqa: E402

SP = v.SP
LIMITE_JSON = 3_000_000
LIMITE_FEED = 2_000_000   # o começo do RSS basta: os episódios novos vêm primeiro
TITULO = 120

# Palavras com maiúscula que não são nome de nada (para "Termos fora da lista").
COMUNS = set("""
the a an and or of for to in on at by with from into over after before about against as is are was
be how why what when who which this that these those it its i we you my our your their new show hn
ask launch tell now just all not no can will one two first last more most best top free open source
pdf video vs via using use your yes ai ia llm llms gpt api apis us u.s uk eu ceo cto ipo inc labs lab
security mini nano lite pro max ultra plus flash preview instruct base chat image text model models gguf
beta alpha uncensored research paper hacker news agents agent tool tools data code open-source
o os as um uma uns umas e é do da dos das de no na nos nas em por para com sem como que qual quem
onde quando porque se ao aos à às ep episódio episódios podcast parte entrevista especial hoje
semana ano dia brasil
""".split())


# ---------------------------------------------------------------- utilidades
def sem_acento(t: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFKD", t or "") if not unicodedata.combining(c)).lower()


def chave_nome(t: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", sem_acento(t)).strip()


class Prazo:
    """O prazo do conjunto: cada pedido ganha o menor entre o seu e o que resta."""

    def __init__(self, por_pedido: float, total: float):
        self.por_pedido, self.fim = por_pedido, time.monotonic() + total

    def agora(self) -> float:
        resta = self.fim - time.monotonic()
        if resta <= 0.5:
            raise v.Recusado("prazo total esgotado")
        return min(self.por_pedido, resta)


def pede(url: str, prazo: Prazo, limite: int = LIMITE_JSON, dados: bytes | None = None,
         cabecalhos: dict | None = None, cortar: bool = False) -> bytes:
    """GET (ou POST, com dados). Com cortar, devolve só os primeiros `limite` bytes."""
    req = urllib.request.Request(url, data=dados, headers={"User-Agent": v.UA, "Accept": "*/*",
                                                           **(cabecalhos or {})})
    with urllib.request.urlopen(req, timeout=prazo.agora()) as r:
        status = getattr(r, "status", None)
        if status not in (None, 200):
            raise v.Recusado(f"HTTP {status}")
        corpo = r.read(limite + 1)
        compressao = (r.headers.get("Content-Encoding") or "").lower() if r.headers else ""
    if len(corpo) > limite:
        if not cortar:
            raise v.Recusado(f"maior que {limite // 1_000_000} MB")
        corpo = corpo[:limite]
    return v.descomprime(corpo, compressao)


def motivo(e: Exception) -> str:
    if isinstance(e, v.Recusado):
        return str(e)
    if isinstance(e, urllib.error.HTTPError):
        return f"HTTP {e.code}"
    if isinstance(e, urllib.error.URLError):
        return f"sem conexão ({v.limpa(str(e.reason), 80)})"
    if isinstance(e, TimeoutError):
        return "prazo do pedido esgotado"
    return v.limpa(f"{type(e).__name__}: {e}", 120)


def troca(url: str, **campos) -> str:
    for k, val in campos.items():
        url = url.replace("{" + k + "}", urllib.parse.quote(str(val), safe=""))
    return url


def itens_do_rss(corpo: bytes) -> list[dict]:
    """Episódios de um RSS de podcast, mesmo cortado no meio: fica o que deu."""
    if re.search(rb"<!ENTITY", corpo, re.I) or re.search(rb"<!DOCTYPE[^>]*\[", corpo, re.I):
        raise v.Recusado("XML com declaração de entidade; recusado")
    leitor = ET.XMLPullParser(events=("end",))
    itens = []
    for i in range(0, len(corpo), 65_536):
        try:
            leitor.feed(corpo[i:i + 65_536])
        except ET.ParseError:
            break  # o corte no fim do arquivo: os itens completos já foram lidos
        finally:
            for _, el in leitor.read_events():
                if v.local(el.tag) != "item":
                    continue
                campos = {v.local(f.tag): (f.text or "").strip() for f in el}
                itens.append({"titulo": v.limpa(campos.get("title"), TITULO),
                              "data": v.data_de(campos.get("pubdate"))})
                el.clear()
    return itens


# ------------------------------------------------------------------ as fontes
def parada_apple(conf: dict, prazo: Prazo) -> list[dict]:
    d = json.loads(pede(conf["fontes"]["apple_tecnologia"]["url"], prazo))
    saida = []
    for i, e in enumerate(d.get("feed", {}).get("entry", []), 1):
        saida.append({"pos": i, "nome": v.limpa(e.get("im:name", {}).get("label"), TITULO),
                      "autor": v.limpa(e.get("im:artist", {}).get("label"), 80),
                      "descricao": v.limpa(e.get("summary", {}).get("label"), 400),
                      "apple_id": str(e.get("id", {}).get("attributes", {}).get("im:id", ""))})
    return saida


def parada_spotify(conf: dict, prazo: Prazo, fonte: str) -> list[dict]:
    d = json.loads(pede(conf["fontes"][fonte]["url"], prazo))
    saida = []
    for i, e in enumerate(d if isinstance(d, list) else [], 1):
        saida.append({"pos": i, "nome": v.limpa(e.get("showName"), TITULO),
                      "autor": v.limpa(e.get("showPublisher"), 80),
                      "descricao": v.limpa(e.get("showDescription"), 400),
                      "uri": str(e.get("showUri", "")),
                      "movimento": str(e.get("chartRankMove", "")),
                      "episodio": v.limpa(e.get("episodeName"), TITULO),
                      "episodio_descricao": v.limpa(e.get("episodeDescription"), 300)})
    return saida


def programas_de_ia(conf: dict, prazo: Prazo, apple: list, spotify: list, de: date, ate: date,
                    falhas: list) -> list[dict]:
    """Os programas de IA das duas paradas e os episódios deles na semana."""
    padrao = re.compile(conf["programas_de_ia"]["padrao"], re.I)
    nosso = conf["nosso_programa"]
    vistos: dict[str, dict] = {}
    for origem, lista in (("Apple", apple), ("Spotify", spotify)):
        for p in lista:
            if p.get("apple_id") == nosso["apple_id"] or p.get("uri") == nosso["spotify_uri"]:
                continue
            if not padrao.search(f"{p['nome']} {p['descricao']}"):
                continue
            k = chave_nome(p["nome"])
            atual = vistos.setdefault(k, {"nome": p["nome"], "autor": p["autor"], "posicoes": {},
                                          "apple_id": ""})
            atual["posicoes"][origem] = p["pos"]
            atual["apple_id"] = atual["apple_id"] or p.get("apple_id", "")
    programas = sorted(vistos.values(), key=lambda p: min(p["posicoes"].values()))
    programas = programas[: int(conf["programas_de_ia"].get("teto", 10))]

    def episodios(p: dict) -> dict:
        try:
            if p["apple_id"]:
                url = troca(conf["fontes"]["apple_lookup"]["url"], id=p["apple_id"])
                achados = json.loads(pede(url, prazo)).get("results", [])
            else:
                url = troca(conf["fontes"]["apple_busca"]["url"], termo=p["nome"])
                achados = [r for r in json.loads(pede(url, prazo)).get("results", [])
                           if chave_nome(r.get("collectionName", "")) == chave_nome(p["nome"])]
            feed = next((r.get("feedUrl") for r in achados if r.get("feedUrl")), None)
            if not feed:
                raise v.Recusado("sem RSS na Apple")
            itens = itens_do_rss(pede(feed, prazo, limite=LIMITE_FEED, cortar=True))
            p["episodios"] = [{"titulo": i["titulo"], "data": i["data"].date().isoformat()}
                              for i in itens if i["data"] and de <= i["data"].date() <= ate]
        except Exception as e:  # noqa: BLE001 — falha de um programa não para os outros
            p["episodios"] = None
            falhas.append(f"RSS de {p['nome']}: {motivo(e)}")
        return p

    with ThreadPoolExecutor(max_workers=6) as ex:
        return list(ex.map(episodios, programas))


def hacker_news(conf: dict, prazo: Prazo, de: date, ate: date) -> list[dict]:
    f = conf["fontes"]["hacker_news"]
    inicio = int(datetime.combine(de, datetime.min.time(), SP).timestamp())
    fim = int(datetime.combine(ate + timedelta(days=1), datetime.min.time(), SP).timestamp())
    url = troca(f["url"], pontos=f.get("pontos_min", 100), de=inicio, ate=fim)
    d = json.loads(pede(url, prazo))
    assunto = re.compile(conf["assunto_ia"], re.I)
    # Nome de big tech só traz a história se o título também falar de IA: "Google
    # encerra o produto X" não é pauta nossa; "a NVIDIA troca de CEO" é.
    so_nome = [re.compile(n["padrao"], re.I) for n in conf["nomes"] if not n.get("exige_assunto")]
    saida = []
    for h in d.get("hits", []):
        titulo = v.limpa(h.get("title"), 160)
        criado = h.get("created_at_i") or 0
        if not titulo or not (inicio <= int(criado) < fim):
            continue
        ia = bool(assunto.search(titulo))
        if not (ia or any(p.search(titulo) for p in so_nome)):
            continue
        saida.append({"titulo": titulo, "ia": ia, "pontos": int(h.get("points") or 0),
                      "comentarios": int(h.get("num_comments") or 0),
                      "link": f"https://news.ycombinator.com/item?id={h.get('objectID', '')}"})
    return sorted(saida, key=lambda h: -h["pontos"])


def hugging_face(conf: dict, prazo: Prazo) -> list[dict]:
    d = json.loads(pede(conf["fontes"]["hugging_face"]["url"], prazo))
    saida = []
    for m in d if isinstance(d, list) else []:
        saida.append({"id": v.limpa(str(m.get("id", "")), 100),
                      "tendencia": m.get("trendingScore"), "curtidas": m.get("likes"),
                      "downloads": m.get("downloads"), "tipo": v.limpa(m.get("pipeline_tag") or "", 40),
                      "criado": str(m.get("createdAt") or "")[:10]})
    return saida[: int(conf["fontes"]["hugging_face"].get("teto", 15))]


def token_spotify(conf: dict, prazo: Prazo) -> str | None:
    cid, seg = os.environ.get("SPOTIFY_CLIENT_ID", ""), os.environ.get("SPOTIFY_CLIENT_SECRET", "")
    if not cid or not seg:
        return None
    basico = base64.b64encode(f"{cid}:{seg}".encode()).decode()
    corpo = pede(conf["fontes"]["spotify_token"]["url"], prazo, dados=b"grant_type=client_credentials",
                 cabecalhos={"Authorization": f"Basic {basico}",
                             "Content-Type": "application/x-www-form-urlencoded"})
    tok = json.loads(corpo).get("access_token")
    if not tok:
        raise v.Recusado("o Spotify não devolveu token")
    return tok


def busca_spotify(conf: dict, prazo: Prazo, token: str, termo: str, nossos_titulos: dict) -> dict:
    f = conf["fontes"]["spotify_busca"]
    url = troca(f["url"], termo=termo, mercado=f.get("mercado", "BR"))
    d = json.loads(pede(url, prazo, cabecalhos={"Authorization": f"Bearer {token}"}))
    itens = [i for i in (d.get("episodes") or {}).get("items") or [] if i]
    resultados, nosso = [], None
    for pos, i in enumerate(itens, 1):
        linguas = i.get("languages") or [i.get("language") or ""]
        titulo = v.limpa(i.get("name"), TITULO)
        resultados.append({"pos": pos, "titulo": titulo, "data": str(i.get("release_date") or ""),
                           "portugues": any(str(l).lower().startswith("pt") for l in linguas)})
        if nosso is None and chave_nome(titulo) in nossos_titulos:
            nosso = {"pos": pos, "data": nossos_titulos[chave_nome(titulo)]}
    return {"termo": termo, "resultados": resultados, "nosso": nosso}


# ------------------------------------------------------------- os nossos e os nomes
def nossos_episodios(pasta: pathlib.Path, de: date, ate: date) -> tuple[list[dict], dict]:
    """Os episódios da semana e o título de todos, para achar o nosso na busca."""
    semana, titulos = [], {}
    for p in sorted(pasta.glob("20??-??-??.md")):
        try:
            dia = date.fromisoformat(p.stem)
        except ValueError:
            continue
        fm = parse_front_matter(p.read_text(encoding="utf-8"))
        titulo = str(fm.get("title") or "")
        if titulo:
            titulos[chave_nome(titulo)] = p.stem
        if de <= dia <= ate:
            pautas = [t.get("title", "") for t in fm.get("topics", []) if isinstance(t, dict)]
            semana.append({"data": p.stem, "numero": fm.get("episode", ""), "titulo": titulo,
                           "pautas": " ".join(pautas)})
    return semana, titulos


def conta_nomes(conf: dict, r: dict) -> list[dict]:
    ep_br = [e["titulo"] for p in r["programas_de_ia"] for e in (p.get("episodios") or [])]
    ep_br += [e["episodio"] for e in r["episodios_em_alta"]]
    saida = []
    for n in conf["nomes"]:
        p = re.compile(n["padrao"], re.I)
        hn = [h for h in r["hacker_news"]
              if p.search(h["titulo"]) and (h["ia"] or not n.get("exige_assunto"))]
        linha = {
            "nome": n["nome"], "busca": n.get("busca", n["nome"]),
            "hn_historias": len(hn), "hn_pontos": sum(h["pontos"] for h in hn),
            "podcasts_br": sum(1 for t in ep_br if p.search(t)),
            "hugging_face": sum(1 for m in r["hugging_face"] if p.search(m["id"])),
            "nossos": [e["data"] for e in r["nossos"] if p.search(f"{e['titulo']} {e['pautas']}")],
            "nosso_titulo": [e["data"] for e in r["nossos"] if p.search(e["titulo"])],
        }
        linha["fontes"] = sum(1 for k in ("hn_historias", "podcasts_br", "hugging_face") if linha[k])
        saida.append(linha)
    return sorted(saida, key=lambda x: (-x["fontes"], -x["hn_pontos"], -x["podcasts_br"], x["nome"]))


def termos_fora_da_lista(conf: dict, r: dict, teto: int = 12) -> list[tuple[str, int]]:
    """Nomes próprios que se repetem nas fontes e não estão na lista: o que é novo."""
    nomes = [re.compile(n["padrao"], re.I) for n in conf["nomes"]]
    textos = [h["titulo"] for h in r["hacker_news"]]
    textos += [e["titulo"] for p in r["programas_de_ia"] for e in (p.get("episodios") or [])]
    textos += [e["episodio"] for e in r["episodios_em_alta"]]
    # Do Hugging Face, só a família (Inkling, Nemotron): as variantes (GGUF, Mini)
    # se repetem entre si e enchem a lista de ruído.
    textos += sorted({m["id"].split("/", 1)[-1].split("-", 1)[0] for m in r["hugging_face"]})
    conta: Counter = Counter()
    for t in textos:
        vistos = set()
        for palavra in re.findall(r"\b[A-ZÀ-Ý][\w.+]*[\w+]", t):
            k = palavra.lower().rstrip(".")
            if len(k) < 3 or k in COMUNS or k in vistos or any(p.search(palavra) for p in nomes) \
                    or re.fullmatch(r"[a-z]?\d+[a-z]?\d*[a-z]?", k):  # A3B, 27B, 5.4
                continue
            vistos.add(k)
            conta[palavra] += 1
    return [(t, n) for t, n in conta.most_common(teto) if n >= 2]


def semana_anterior(pasta: pathlib.Path, base: str, ate: date) -> dict:
    """Os nomes do último termômetro antes deste, para dizer o que subiu."""
    antes = []
    for p in pasta.glob(f"{base}-20??-??-??.json"):
        m = re.fullmatch(rf"{re.escape(base)}-(\d{{4}}-\d{{2}}-\d{{2}})", p.stem)
        try:
            dia = date.fromisoformat(m.group(1)) if m else None
        except ValueError:
            dia = None
        if dia and dia < ate:
            antes.append((dia, p))
    if not antes:
        return {}
    try:
        dados = json.loads(max(antes)[1].read_text(encoding="utf-8"))
        return {"data": dados.get("ate"), "nomes": {n["nome"]: n for n in dados.get("nomes", [])}}
    except (OSError, ValueError):
        return {}


# ------------------------------------------------------------------ o arquivo
def dm(iso: str) -> str:
    return f"{iso[8:10]}/{iso[5:7]}" if len(iso) >= 10 else iso


def markdown(r: dict) -> str:
    de, ate = r["de"], r["ate"]
    L = [f"# Termômetro: semana de {dm(de)} a {dm(ate)}/{ate[:4]}", "",
         f"Gerado em {r['gerado']} por `scripts/termometro.py`, em {r['segundos']:.0f} s. Sombra: "
         "nada daqui entra em prompt ([plano](../docs/plano-divulgador-2.md)). Dados de terceiros, "
         "lidos como estavam na hora.", ""]

    ant = r.get("anterior", {}).get("nomes", {})
    L += ["## Nomes da semana", "",
          "Quantas vezes cada nome da lista (`config/termometro.json`) aparece em cada fonte. "
          "Hacker News: histórias de IA da semana com 100 pontos ou mais. Podcasts BR: episódios "
          "da semana dos programas de IA das paradas e os de IA entre os mais ouvidos do Spotify Brasil.", ""]
    presentes = [n for n in r["nomes"] if n["fontes"] or n["nossos"]]
    if presentes:
        cab = "| Nome | Hacker News | Podcasts BR | Hugging Face | Nossos episódios |"
        sep = "|---|---|---|---|---|"
        if ant:
            cab += f" HN na semana até {dm(r['anterior'].get('data') or '')} |"
            sep += "---|"
        L += [cab, sep]
        for n in presentes:
            hn = f"{n['hn_historias']} ({n['hn_pontos']} pts)" if n["hn_historias"] else "—"
            nossos = ", ".join(dm(d) + (" (título)" if d in n["nosso_titulo"] else "") for d in n["nossos"]) or "—"
            linha = f"| {n['nome']} | {hn} | {n['podcasts_br'] or '—'} | {n['hugging_face'] or '—'} | {nossos} |"
            if ant:
                a = ant.get(n["nome"])
                linha += f" {a['hn_pontos']} pts |" if a and a.get("hn_historias") else " — |"
            L.append(linha)
        ausentes = [n["nome"] for n in r["nomes"] if n not in presentes]
        if ausentes:
            L += ["", "Sem aparição: " + ", ".join(ausentes) + "."]
    else:
        L.append("Nenhum nome da lista apareceu.")
    L.append("")

    L += ["## Termos que se repetem fora da lista", ""]
    L += ([f"- {t} ({n} vezes)" for t, n in r["termos_novos"]] or ["Nenhum."]) + [""]

    L += ["## Programas de IA nas paradas de Tecnologia do Brasil", ""]
    for nome, chave in (("Apple", "apple"), ("Spotify", "spotify")):
        lista = r["paradas"].get(chave)
        if lista is None:
            L.append(f"- {nome}: não lida (ver Falharam).")
            continue
        nosso = r["nosso_nas_paradas"].get(chave)
        L.append(f"- {nome}, top {len(lista)}: CampsCast " + (f"em {nosso}º." if nosso else "fora."))
    L.append("")
    if r["programas_de_ia"]:
        for p in r["programas_de_ia"]:
            pos = ", ".join(f"{k} {v_}º" for k, v_ in sorted(p["posicoes"].items()))
            L.append(f"### {p['nome']} ({p['autor']}; {pos})")
            if p.get("episodios") is None:
                L.append("RSS não lido.")
            elif not p["episodios"]:
                L.append("Nada publicado na semana.")
            else:
                L += [f"- {dm(e['data'])}: {e['titulo']}" for e in p["episodios"]]
            L.append("")
    else:
        L += ["Nenhum programa de IA nas paradas.", ""]

    L += ["## Episódios de IA entre os mais ouvidos do Spotify Brasil", ""]
    L += ([f"- {e['pos']}º: {e['episodio']} ({e['nome']})" for e in r["episodios_em_alta"]]
          or ["Nenhum."]) + [""]

    L += ["## Hacker News: as histórias de IA com mais pontos", ""]
    teto = int(r.get("teto_hn", 15))
    L += ([f"- {h['pontos']} pts, {h['comentarios']} coment.: {h['titulo']} ({h['link']})"
           for h in r["hacker_news"][:teto]] or ["Nenhuma."])
    if len(r["hacker_news"]) > teto:
        L.append(f"- e mais {len(r['hacker_news']) - teto}.")
    L.append("")

    L += ["## Hugging Face: os modelos em alta", ""]
    L += ([f"- {m['id']} ({m['tipo'] or 'sem tipo'}; tendência {m['tendencia']}, {m['curtidas']} curtidas, "
           f"criado em {dm(m['criado'])})" for m in r["hugging_face"]] or ["Nenhum."]) + [""]

    L += ["## Busca de episódios no Spotify (mercado Brasil, 10 primeiros)", ""]
    if r["busca"] is None:
        L.append(r.get("busca_motivo", "Não lida."))
    else:
        for b in r["busca"]:
            pt = sum(1 for x in b["resultados"] if x["portugues"])
            nosso = (f"CampsCast em {b['nosso']['pos']}º (ep. de {dm(b['nosso']['data'])})"
                     if b["nosso"] else "CampsCast fora")
            L.append(f"- \"{b['termo']}\": {len(b['resultados'])} resultados, {pt} em português; {nosso}.")
            for x in b["resultados"][:3]:
                L.append(f"  - {x['pos']}º {x['titulo']} ({x['data']}{', pt' if x['portugues'] else ''})")
    L.append("")

    L += ["## Nossos episódios da semana", ""]
    L += ([f"- {dm(e['data'])}, nº {e['numero']}: {e['titulo']}" for e in r["nossos"]] or ["Nenhum."]) + [""]

    L += ["## Falharam", ""]
    L += ([f"- {f}" for f in r["falhas"]] or ["Nenhuma fonte."]) + [""]
    return "\n".join(L)


def grava(base: pathlib.Path, r: dict) -> None:
    base.parent.mkdir(parents=True, exist_ok=True)
    v.grava_atomico(pathlib.Path(f"{base}.md"), markdown(r))
    # A semana anterior fica só pela data, para o arquivo não carregar a cadeia inteira.
    dados = {**r, "anterior": {"data": r.get("anterior", {}).get("data")}}
    v.grava_atomico(pathlib.Path(f"{base}.json"), json.dumps(dados, ensure_ascii=False, indent=1) + "\n")


# --------------------------------------------------------------------- main
def mede(conf: dict, de: date, ate: date, episodios: pathlib.Path, anterior: dict) -> dict:
    inicio = time.monotonic()
    prazo = Prazo(float(conf.get("prazo_por_pedido_s", 15)), float(conf.get("prazo_total_s", 120)))
    falhas: list[str] = []

    def tenta(rotulo: str, f, *args, padrao=None):
        try:
            return f(*args)
        except Exception as e:  # noqa: BLE001 — fonte que falha vira linha, não erro
            falhas.append(f"{rotulo}: {motivo(e)}")
            return padrao

    apple = tenta("parada da Apple", parada_apple, conf, prazo)
    spotify = tenta("parada do Spotify", parada_spotify, conf, prazo, "spotify_tecnologia")
    em_alta = tenta("episódios em alta do Spotify", parada_spotify, conf, prazo, "spotify_episodios", padrao=[])
    assunto = re.compile(conf["assunto_ia"], re.I)
    # Só o título: a descrição de episódio de economia ou política fala de IA de passagem.
    em_alta = [e for e in em_alta if assunto.search(e["episodio"])]
    nosso = conf["nosso_programa"]
    r = {
        "de": de.isoformat(), "ate": ate.isoformat(),
        "paradas": {"apple": apple, "spotify": spotify},
        "nosso_nas_paradas": {
            "apple": next((p["pos"] for p in apple or [] if p["apple_id"] == nosso["apple_id"]), None),
            "spotify": next((p["pos"] for p in spotify or [] if p["uri"] == nosso["spotify_uri"]), None)},
        "programas_de_ia": programas_de_ia(conf, prazo, apple or [], spotify or [], de, ate, falhas),
        "episodios_em_alta": em_alta,
        "hacker_news": tenta("Hacker News", hacker_news, conf, prazo, de, ate, padrao=[]),
        "teto_hn": conf["fontes"]["hacker_news"].get("teto", 15),
        "hugging_face": tenta("Hugging Face", hugging_face, conf, prazo, padrao=[]),
        "falhas": falhas, "anterior": anterior,
    }
    r["nossos"], titulos = nossos_episodios(episodios, de, ate)
    r["nomes"] = conta_nomes(conf, r)
    r["termos_novos"] = termos_fora_da_lista(conf, r)

    r["busca"], r["busca_motivo"] = None, ""
    try:
        token = token_spotify(conf, prazo)
    except Exception as e:  # noqa: BLE001
        token = None
        r["busca_motivo"] = f"Não lida: o token do Spotify falhou ({motivo(e)})."
        falhas.append(f"token do Spotify: {motivo(e)}")
    if token:
        termos = [n["busca"] for n in r["nomes"] if n["fontes"]][: int(conf["fontes"]["spotify_busca"].get("termos", 5))]
        r["busca"] = [b for b in (tenta(f"busca do Spotify por {t}", busca_spotify, conf, prazo, token, t, titulos)
                                  for t in termos) if b]
    elif not r["busca_motivo"]:
        r["busca_motivo"] = ("Sem chave: falta SPOTIFY_CLIENT_ID e SPOTIFY_CLIENT_SECRET no .env "
                             "(app no Spotify for Developers, docs/plano-divulgador-2.md).")
    r["segundos"] = time.monotonic() - inicio
    r["gerado"] = datetime.now(SP).strftime("%d/%m/%Y %H:%M")
    return r


def carrega_chave(arq: pathlib.Path) -> None:
    """Só as duas variáveis do Spotify, do .env, sem passar por cima do ambiente."""
    try:
        linhas = arq.read_text(encoding="utf-8").splitlines()
    except OSError:
        return
    for linha in linhas:
        k, _, val = linha.strip().partition("=")
        k = k.strip()
        if k in ("SPOTIFY_CLIENT_ID", "SPOTIFY_CLIENT_SECRET") and not os.environ.get(k):
            os.environ[k] = val.strip().strip('"').strip("'")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="O que esquentou na semana, fora do programa.")
    ap.add_argument("--data", help="último dia da semana (AAAA-MM-DD); padrão: hoje")
    ap.add_argument("--config", type=pathlib.Path, default=ROOT / "config" / "termometro.json")
    ap.add_argument("--episodios", type=pathlib.Path, default=ROOT / "episodes")
    ap.add_argument("--saida", type=pathlib.Path, help="caminho sem extensão; padrão logs/termometro-DATA")
    ap.add_argument("--env", type=pathlib.Path, default=ROOT / ".env", help="de onde vem a chave do Spotify")
    a = ap.parse_args(argv)
    try:
        ate = date.fromisoformat(a.data) if a.data else datetime.now(SP).date()
        conf = json.loads(a.config.read_text(encoding="utf-8"))
        for n in conf["nomes"]:
            re.compile(n["padrao"])
        re.compile(conf["assunto_ia"])
        re.compile(conf["programas_de_ia"]["padrao"])
    except (ValueError, OSError, KeyError, re.error) as e:
        print(f"termometro: configuração ou data inválida: {e}", file=sys.stderr)
        return 2
    carrega_chave(a.env)
    de = ate - timedelta(days=6)
    base = a.saida or ROOT / "logs" / f"termometro-{ate.isoformat()}"
    r = mede(conf, de, ate, a.episodios, semana_anterior(base.parent, "termometro", ate))
    grava(base, r)
    presentes = [n["nome"] for n in r["nomes"] if n["fontes"]][:5]
    md = pathlib.Path(f"{base}.md")
    print(f"Termômetro {dm(r['de'])}–{dm(r['ate'])}: {len(r['hacker_news'])} histórias de IA no HN, "
          f"{len(r['programas_de_ia'])} programas de IA nas paradas, "
          f"nomes: {', '.join(presentes) or 'nenhum'}; {len(r['falhas'])} falha(s); "
          f"{md.relative_to(ROOT) if md.is_absolute() and md.is_relative_to(ROOT) else md}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
