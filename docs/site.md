# Site do CampsCast — o estúdio (beta 1)

- **Status:** requisitos v3 (01/11/2026): o estúdio de 31/10 continua sendo
  o coração, agora atrás de uma capa (abaixo, em "As páginas"). O que valia
  da página de seções de 04/10 (formulário, hospedagem, privacidade) continua
  abaixo.
- **Protótipo:** a capa em `site/index.html` e o estúdio em
  `site/estudio/index.html` (visual do Claude Design, aprovado em 01/11), com
  os dados reais de uma gravação gerados por `scripts/estudio.py`. Para ver:
  `python3 scripts/estudio.py` e depois
  `python3 -m http.server 8765 --directory site`.
- **Endereço:** `campscast.com.br`, no ar desde 02/11/2026 (capa, estúdio,
  sugestão e privacidade; `/studio` leva ao estúdio). Desde 04/11 o
  `run_episode.sh` atualiza os dados e sobe o site no fim de cada episódio
  publicado (`estudio.py` e `publica_site.py`); se falhar, fica um AVISO no
  log e o episódio segue.

## A ideia

O site é o estúdio. A tela é uma representação do estúdio, e toda interação
de quem visita é uma interação com o estúdio e com os personagens que
trabalham nele. O que aparece depende do relógio de São Paulo: de noite, só o
vigia; de dia, a equipe no café; na hora da gravação, cada um no seu posto,
trabalhando. A qualquer hora, o botão **Replay da gravação** mostra a última
gravação inteira, com o horário em que cada coisa aconteceu.

O que separa este estúdio de uma animação é a regra de fidelidade (abaixo):
o que os personagens dizem saiu do registro da gravação, não da imaginação.

## As páginas

Decidido em 01/11: quem chega por um link compartilhado precisa entender o
que é o CampsCast antes de entrar numa cena em pixel art, e é a capa que
aparece na prévia do LinkedIn e do WhatsApp. Então a raiz é uma capa, e o
estúdio fica a um clique.

| Endereço | Página | Arquivo |
|---|---|---|
| `/` | Capa: imagem, sugerir um tema, como ouvir, último episódio, como funciona com os números da última gravação, GitHub e CampsVerso | `site/index.html`, `site/capa/` |
| `/estudio/` | O estúdio, com replay e fichas | `site/estudio/` |
| `/studio` | Redireciona para `/estudio/` | função do CloudFront |
| `/sugestao/` | Sugira um tema; por e-mail até o formulário (S4) | `site/sugestao/index.html` |
| `/privacidade/` | Privacidade | `site/privacidade/index.html` |
| `/estudio/roteiros/AAAA-MM-DD.html`, `/estudio/pesquisa/AAAA-MM-DD.html` | Cópia do roteiro (com as fontes) e do log de pesquisa de cada dia | `scripts/paginas.py`, chamado pelo `estudio.py` |
| `/feed.xml`, `/cover.jpg`, `/audio/` | O podcast, como hoje; a publicação do site não toca neles | `publish.py` |

As páginas usam caminhos absolutos, e as fontes vêm de `/fontes/`. A capa e
as páginas de texto são escuras, com o verde do `>CC`; o estúdio segue o tema
de quem visita. A imagem da capa foi gerada no GPT Image a partir da cena do estúdio
(escolhida em 01/11 entre sete, refeita com um narrador só, porque o
programa tem uma voz, e com uma copa de equipe no lugar de uma cafeteria
de balcão, que parecia comércio). O original fica em `privado/capa/`; o site serve
JPEG em 1672 e 960 px, mais a prévia de 1200×630, e o README usa a de 1672.

A ordem da capa, revista em 01/11: abertura com a ilustração; **Fale com o
estúdio** logo abaixo, em destaque, com o campo do tema na própria capa (até
o S4, o botão abre o e-mail de quem visita com o texto pronto); ouvir e
último episódio; como funciona, com os números da última gravação; e o
GitHub, com o CampsCast e o CampsVerso lado a lado.

## Os personagens

Elenco aprovado pelo autor em 31/10.

| Personagem | Situação | O que faz | Por trás, hoje | Instruções vêm de |
|---|---|---|---|---|
| **Produtor** | ativo | abre o estúdio às 05:00, confere se o dia tem episódio e qual é a janela, chama cada um na ordem, publica e avisa; volta às 06:00 e 07:00 se a gravação falhou. É a ponte com quem visita: a sugestão do site passa por ele antes de chegar ao Editor | `run_episode.sh`, um programa sem IA | cabeçalho do `run_episode.sh`, `schedule.py`, `publish.py`, `notify.py` |
| **Jornalista** | ativo | percorre as fontes, lê as páginas, faz as buscas, escreve o log de pesquisa — os "N sites" da ficha técnica | Claude (o mesmo agente dos dois seguintes) | passos 4 e 8 do `prompts/master.md` |
| **Editor** | ativo | lê a memória (temas, fios, backlog, episódios recentes), escolhe o que vai ao ar, atualiza a memória, avalia as sugestões | Claude | passos 1, 2, 3, 5 e 7 |
| **Roteirista** | ativo | escreve o roteiro na faixa de palavras que cabe na voz | Claude | passos 6 e 9 e "Formato do roteiro" |
| **Locutor** | ativo | narra o roteiro com a cópia sintética da voz do autor | ElevenLabs v4, por `tts.py` | `tts.py` e `config/tts.json` |
| **Vigia** | ativo | depois do roteiro, confere o que não pode faltar; no fim, publica o estado; às 07:30, confere da nuvem se o episódio está no ar | `confere_roteiro.py`, `estado.py` e a rotina na nuvem | as docstrings desses scripts |
| **Arquivista** | em parte | tira da leitura diária o que já passou: fio parado há 30 dias, pauta usada ou vencida, fio fechado. Nada se apaga, tudo se arquiva. Em breve: os resumos da memória por semana, mês e trimestre | `expira_fios.py`, sem IA, e o próprio agente quando move pauta e fio para o arquivo | `expira_fios.py` e `confere_backlog.py` |
| **Checador** | em breve | confere os fatos de cada episódio contra as fontes primárias, com régua fixa. Fica numa sala de vidro fora da redação, "Checagem e Compliance": quem confere não é quem escreve | hoje, o ensaio V1, fora da gravação (14/11, pela API, `verificacao/v1/`) | `prompts/verificador-rubrica.md` |
| **Artista** | em breve | capa de cada episódio e imagens para posts e vídeos | ainda não existe; a capa é fixa | — |
| **Marketing** | em breve | rascunha os posts (LinkedIn, Instagram, vídeos curtos do YouTube) e o plano de expansão; nada sai em nome do autor sem a aprovação dele | ainda não existe; o autor escreve os posts | — |

"Contexto de execução" e "Guardrails", do prompt, valem para os três papéis
do agente e aparecem nos três.

**Em breve, na ala em obras.** Quem ainda não trabalha fica congelado (em
cinza) numa ala com faixa de obra, com a placa "em breve" e uma ficha dizendo
o que vai fazer. Ninguém de lá aparece trabalhando no replay.

**Candidatos a "em breve" que já estão no `PROJETO.md`,** a decidir:
editor de vídeo (shorts do Instagram e do YouTube), apresentadora (a segunda
voz do formato entrevista), analista de FinOps (custo por episódio; o
registro já calcula, então seria "em parte") e o "Fernando Campilho virtual".

**O autor não é personagem** por enquanto: aparece como destinatário do
relatório da sexta e das sugestões que viram tema.

## O estúdio ao longo do dia

| Quando (São Paulo) | O estúdio | O que se diz |
|---|---|---|
| dia útil, 19:00 às 04:59 | **noite:** salas apagadas, só o vigia na portaria | "tudo quieto", a próxima gravação, o último episódio no ar |
| 05:00 até o episódio sair | **gravando:** cada um no seu posto; quem está trabalhando tem balão; o ON AIR acende quando o Locutor narra | o que está acontecendo (ver "Ao vivo") |
| do fim da gravação às 18:59 | **dia:** a equipe no café, o vigia na portaria; às 07:30 o vigia confere | a conversa do café, montada com os números da gravação |
| sábado, domingo e feriado | **folga:** só o vigia | "hoje é feriado de Finados; a equipe volta terça, 03/11" |
| folga planejada de 7 dias ou mais | **férias:** só o vigia, e a capa do site com uma faixa de aviso | "a equipe está de “férias” e volta segunda, 04/01" |
| dia útil, depois das 08:00, sem episódio | **atrasado:** o vigia avisa | o motivo, do `estado.json` |

Se a gravação das 05:00 falhar, a repescagem das 06:00 ou das 07:00 volta o
estúdio para "gravando".

As férias saem de `skip_dates`, em `config/schedule.json`: o `estudio.py` põe em
`agenda.ferias` o primeiro dia, o último e o da volta, até 14 dias antes, e as
páginas comparam com a data de hoje em São Paulo. O aviso entra e sai sozinho,
sem publicar nada no dia. Para ver antes da hora: `/?sim=ferias` e
`/estudio/?sim=ferias`.

## Replay da gravação

- **Botão no topo, sempre disponível.** Ao clicar, o site passa para "não ao
  vivo": faixa vermelha REPLAY, e a data e o horário reais ("gravado em
  sexta-feira, 30/10, das 05:00 às 05:16").
- **Três velocidades**, medidas na gravação de 30/10 (161 eventos):

  | Velocidade | Como anda | Duração |
  |---|---|---|
  | Tempo real | um segundo por segundo | 16 min 40 s |
  | Acelerado (padrão) | cada balão fica de 1,4 a 4 s; as esperas encolhem | 3 min 53 s |
  | Rápido | de 0,55 a 1,5 s por balão | 1 min 31 s |

  O relógio do replay mostra sempre o horário real de cada evento, e a ordem
  nunca muda. O acelerado encurta as esperas, não os fatos.
- **Linha do tempo** arrastável e **capítulos** para pular: o Produtor abre o
  estúdio, o Editor lê a memória, o Jornalista pesquisa, o Roteirista
  escreve, o Editor atualiza a memória, o Locutor narra, o Produtor publica.

## Balões: a regra de fidelidade

Cada balão diz de onde veio, e o site mostra a diferença:

| Origem | O que é | Como aparece | Exemplo de 30/10 |
|---|---|---|---|
| `agente` | frase escrita pelo próprio agente entre uma ferramenta e outra, literal | itálico, entre aspas | "Terceira pauta definida (Cathedral, do backlog)." |
| `ferramenta` | o que ele fez, lido da transcrição | texto normal | "Lendo mistral.ai/news", "openai.com/news não abriu (403)" |
| `log` | linha do orquestrador | texto normal | "Narrando: 8.058 caracteres em 4 trechos" |
| `sistema` | aviso do próprio Claude Code | texto normal | "O filtro de segurança do modelo interrompeu uma resposta; o agente retomou." |
| `numeros` | conversa do café, montada com os números do dia | com a nota "conversa montada com os números" | "Abri 41 páginas em 31 sites e fiz 31 buscas." |
| `agenda` | o vigia lendo a agenda | texto normal | "A equipe volta terça-feira, 03/11, às 05:00." |
| nota do log | o que o Jornalista anotou sobre a página, no log de pesquisa, ao fim da gravação | sob o balão da leitura, com "no log" | (a partir de 03/11) |

**Não existe balão de pensamento.** O raciocínio interno do modelo não fica
na transcrição: os blocos de pensamento vêm vazios (medido em 30/10, todos).
O mais perto disso são as frases que o agente escreve para si entre uma
ferramenta e outra, e são essas que aparecem em itálico.

Medido em 30/10: dos 165 eventos, 135 vêm de ferramenta, 16 do log, 13 são
frases do agente e 1 do sistema.

## O log de pesquisa mais rico (a partir de 03/11)

Para o replay mostrar o que o agente achou em cada página e por que escolheu
uma pauta e não outra, o passo 8 do prompt pede duas seções novas no
`research/AAAA-MM-DD.md`:

- **Páginas lidas, na ordem:** toda página aberta, com uma frase sobre o que
  ela trouxe para a decisão, ou "nada na janela", ou "não abriu (403)".
- **Escolhas:** cada vez que uma candidata perdeu a vaga para outra, qual
  ficou, qual perdeu e por quê. Sem disputa, "nenhuma disputa".

As duas são **relato do agente**, escrito no fim da gravação, não registro de
máquina. O site mostra a nota junto da leitura, marcada "no log", sem horário
próprio, e o Checador pode conferi-la contra a transcrição. A "Contagem para
a ficha técnica", que o agente já escrevia por conta própria, passou a estar
no modelo do prompt.

O que já estava gravado e não muda: a transcrição guarda o que cada leitura
devolveu (42 leituras e 48 mil caracteres em 30/10). É conteúdo de terceiros
resumido, então o site público não mostra; serve para auditoria.

Medir em 03/11: tamanho do log, custo de saída e se toda página ganhou nota.

## Clicar num personagem

Abre a ficha dele, com três abas:

1. **Hoje:** onde ele está e o que está fazendo agora, e tudo o que fez na
   gravação, com horário. Nos três papéis do agente, a ficha avisa que hoje
   são o mesmo agente, separado pelo que ele estava fazendo.
2. **A aba própria** (quem está em obras tem só "Em breve" e, se houver, "Instruções"):

   | Personagem | Aba | O que mostra |
   |---|---|---|
   | Jornalista | Leituras | os números da ficha técnica (do log de pesquisa) e as páginas na ordem em que abriu (da transcrição), com as que não abriram em vermelho e a nota "no log" de cada uma; as buscas |
   | Editor | Pautas e memória | as pautas que entraram, com a fonte; as escolhas ("por que esta e não aquela"); as descartadas com o motivo (42 em 30/10); temas com o estado de cada um; fios em aberto; backlog; o botão "sugerir um tema" |
   | Roteirista | Roteiro | o roteiro inteiro, com link para a cópia no site, com as fontes |
   | Locutor | Episódio | o player, a duração, os créditos gastos |
   | Produtor | Etapas | a duração de cada etapa, o custo de modelo, a repescagem |
   | Vigia | Plantão | o estado da última gravação, a conferência do roteiro, as próximas gravações e os dias sem episódio |

3. **Instruções:** o que ele recebe como instrução, tirado dos arquivos do
   projeto (abaixo).

**Integração com o GitHub:** o site não lê o GitHub na hora. O `estudio.py`
copia para o arquivo de dados o que a ficha mostra (lista de leituras,
roteiro, temas, fios) e a ficha leva o link para o arquivo no GitHub. Assim a
página não depende de outro site responder, e o arquivo de dados é o
contrato. O roteiro e o log de pesquisa são exceção: o link vai para uma
cópia no próprio site (`/estudio/roteiros/` e `/estudio/pesquisa/`), porque no
GitHub eles só existem depois do commit da noite e, em 03/11, deram 404 das
05:15 até lá. As cópias ficam em `estudio/`, que a bucket policy já abre; o
`publica_site.py` sobe só as do dia que o `ultimo.json` mostra, e as antigas
continuam no bucket.

## Instruções por personagem

Hoje é um agente só com um prompt só. O `estudio.py` separa o
`prompts/master.md` por passo e entrega a cada personagem os seus (tabela dos
personagens, acima). Dois cuidados:

- **Passo novo sem dono quebra o teste.** `python3 scripts/estudio.py
  --orfaos` lista passo ou seção do prompt que nenhum personagem mostra, e a
  suíte falha se houver algum. Assim nada some da página em silêncio.
- **A ficha não esconde a costura.** A aba "Quem eu sou" mostra o texto real,
  "Você é o produtor e roteirista do CampsCast", e o "Por trás" diz que os três
  são o mesmo agente.

Quando a redação virar vários agentes (ADR 0010), cada um terá o seu prompt,
e a separação vira leitura direta, sem que o site mude.

## Sugira um tema (formulário v1)

- **Texto:** "Que assunto de IA você gostaria de ouvir mais vezes no
  CampsCast? O Produtor recebe sua mensagem e leva ao Editor, que avalia."
- **Campos:** tema (obrigatório, até 1.000 caracteres), e-mail (opcional, só
  para resposta), concordância com a página de privacidade e um campo isca,
  invisível, contra robôs.
- **O estúdio reage:** no café, o Produtor diz que chegou uma sugestão e leva
  ao Editor, que responde que vai avaliar; fora do horário, o vigia guarda
  para o Produtor.
- **O que "avalia" quer dizer:** o agente recebe só o texto, sem nome nem
  e-mail. A sugestão pode orientar a pesquisa do dia; se for tema novo, entra
  em `memoria/temas-sugeridos.md` com "por ouvinte", e o autor decide, como já
  decide as sugestões do agente. Temas são do autor.
- **Por trás**, porque site estático não recebe envio sozinho:

  ```
  formulário ──► API Gateway (HTTP API) ──► Lambda em Python
                                              ├─ grava a mensagem no S3, num
                                              │  prefixo privado, fora do site
                                              └─ avisa o autor por e-mail
  ```

- **Dados pessoais nunca vão para o git.** O repositório é público; as
  mensagens ficam no S3 privado. Página `/privacidade` por causa da LGPD.

## Celular e computador

- **O estúdio é a página.** No computador: redação larga e cabine em cima;
  café, técnica e portaria embaixo; ao lado, "no estúdio agora" com os
  últimos eventos. No celular: duas colunas, a faixa do replay compacta e
  presa no topo, e a ficha subindo de baixo.
- Nenhuma rolagem para o lado; balão nunca sai da sala.
- Relógio sempre de São Paulo, também para quem visita de fora.
- Sem movimento para quem pede menos movimento no sistema; tema claro e
  escuro.

## Os dados: o contrato `campscast.estudio/1`

`scripts/estudio.py` gera, a cada gravação:

| Arquivo | O que tem | Tamanho em 30/10 |
|---|---|---|
| `estudio/elenco.json` | os personagens, o que faz cada um, o que está por trás e as instruções | 34 KB |
| `estudio/AAAA-MM-DD.json` | a gravação: eventos (`t`, `quem`, `origem`, `texto`, e `url`/`ok` nas leituras), capítulos, episódio com roteiro e pautas, pesquisa (números, leituras, buscas, descartadas), memória do dia, conversa do café, agenda | 76 KB |
| `estudio/ultimo.json` | cópia da gravação mais recente | 76 KB |

- **De onde vem:** a transcrição do agente (a mesma que o
  `research_trail.py` lê), `logs/AAAA-MM-DD.log`, o registro em
  `metricas/execucoes.jsonl`, o roteiro, o log de pesquisa, `memoria/`, o
  backlog e `config/schedule.json`.
- **O que não sai:** caminho da máquina (o script corta, e um teste
  confere), comando de terminal, o pedido que o agente fez a cada leitura,
  nada de `privado/`.
- **O que sai e ainda não era público:** o texto das buscas. As leituras já
  estão no log de pesquisa; as buscas só aparecem lá como contagem.
- **O CampsVerso lê o mesmo contrato.** Quando o estúdio 3D ficar pronto, ele
  troca o desenho e não os dados. Se lá os eventos seguirem outro envelope, o
  adaptador fica do lado de lá.

## Ao vivo

- **No beta,** na hora da gravação o site só sabe que está gravando: põe a
  equipe nos postos, sem balão de evento, e o replay sai junto com o
  episódio.
- **Depois (S6),** durante a gravação um `estudio/ao-vivo.json` sobe a cada
  30 segundos com os eventos até ali; o `watch_agent.py` já acompanha a
  transcrição enquanto ela é escrita. São uns 35 envios por gravação, e o
  envio nunca derruba o pipeline, como o `estado.py`.
- O ao vivo de verdade dura uns 15 minutos por dia, às 05:00 (13 e 17 nas
  gravações de 29 e 30/10). Quase todo mundo vai ver o replay, e por isso ele
  vem primeiro.

## O resto da página

Abaixo do estúdio, enxuto, o que vinha da estrutura de 04/10: último
episódio com player e Spotify; números da semana; últimos episódios; para
quem é técnico (GitHub, ADRs, aprendizados); rodapé com contato e licenças. O
"como funciona" passa a ser contado pelo próprio estúdio. A linha do tempo da
história pode virar quadro na parede.

- **Hospedagem:** o S3 e o CloudFront de hoje; falta o `index.html` como
  objeto padrão da raiz, que é o motivo do 403. Como a origem é o endereço
  REST do S3, `/estudio/` só abre o `index.html` da pasta com uma função do
  CloudFront, que também redireciona `/studio`.
- **Atualização sem trabalho:** o `publish.py` passa a rodar o `estudio.py`
  e a subir os dados junto com o feed, numa etapa que não derruba o
  episódio se falhar. As páginas sobem por um script próprio, só quando
  mudam.
- **Sem dependências, sem cookies, sem rastreamento.** Nem as fontes vêm de
  fora. A audiência continua medida nos aplicativos de podcast.

### Publicar o site

Uma vez, no console da AWS (depois de um episódio, para sobrar o dia para
corrigir qualquer coisa antes do seguinte):

1. **Bucket policy:** S3 → bucket → Permissions → Bucket policy, colar a
   saída de `python3 scripts/s3.py --print-policy`. Ela mantém o que o
   podcast já abria e acrescenta as pastas do site; sem isso, tudo o que o
   site sobe dá 403. Conferir depois que ficou a nossa: o CloudFront já
   reescreveu essa policy uma vez (ver `docs/aprendizados.md`).
2. **Função:** CloudFront → Functions → criar `campscast-site`, colar
   `config/cloudfront-site.js`, publicar e associar à distribuição, no
   comportamento padrão, em *Viewer request*. Ela abre o `index.html` das
   pastas e leva `/studio` ao estúdio; endereço com extensão passa intacto.

A cada mudança no site (os dados de cada episódio o orquestrador já sobe):

```
python3 scripts/estudio.py
python3 scripts/publica_site.py --dry-run
python3 scripts/publica_site.py
```

O `publica_site.py` sobe páginas, estilos, scripts e dados com cache de 5
minutos e imagens e fontes com um dia, o HTML por último. Ele para antes de
subir qualquer coisa se faltar o `ultimo.json` ou se algum arquivo do site
tiver nome de coisa do podcast (`feed.xml`, `cover.jpg`, `estado.json`,
`audio/`, `referencias/`).

Conferir no ar: `/`, `/estudio/`, `/estudio` (redireciona), `/studio`,
`/sugestao/`, `/privacidade/`, e que o `feed.xml` e um MP3 continuam
respondendo como antes. A prévia do link: o Post Inspector do LinkedIn.

**Para os buscadores (29/11):** o `estudio.py` grava na raiz do site o
`sitemap.xml`, com as páginas fixas e todo roteiro que tem cópia em
`site/estudio/roteiros/`, e o `robots.txt`, que não fecha nada e aponta o
mapa. O log de pesquisa fica fora do mapa: a página que deve aparecer na busca
é a do roteiro. Os dois são chaves novas na raiz do bucket, e a bucket policy
lista caminho a caminho: sem colar a policy nova (`--print-policy`), sobem e
dão 403, como as capas deram. O mapa é entregue ao Google pelo Search Console
(domínio verificado em 29/11), em Sitemaps; na propriedade de domínio vai a URL
inteira.

As páginas de roteiro só existiam desde 03/11. Em 29/11 os 45 episódios
anteriores ganharam página (e 42 deles, a do log de pesquisa, que começou em
01/09):
`estudio.py --paginas-antigas` gerou as que faltavam e
`publica_site.py --todas-as-paginas` subiu todas.

**Endereço oficial e links entre os roteiros (03/12):** o primeiro relatório
de Páginas do Search Console (dados de 29/11) trouxe 4 indexadas e 24 não: 15
"Detectada, mas não indexada", 8 "Rastreada, mas não indexada" e 1 "Página com
redirecionamento". O redirecionamento é de propósito (o `http://` vai para o
`https://`, e `/estudio` sem barra, `/studio`, `/sugestao` e `/privacidade`
ganham a barra), e o Google indexa o destino. Os roteiros, porém, estavam
órfãos: nenhuma página do site apontava para eles, só o sitemap, e página que
só o mapa aponta fica para depois. Desde 03/12:
- a lista de todos os episódios em `/estudio/roteiros/`, por mês, do mais novo
  ao mais antigo, com link na capa (seção Ouvir e rodapé), no rodapé do
  estúdio e no menu das páginas de texto, e no mapa;
- cada roteiro aponta o anterior e o próximo, com o título. O próximo só existe
  no dia seguinte: o `estudio.py` refaz o roteiro anterior junto com o do dia,
  e o `publica_site.py` sobe os dois;
- toda página traz `<link rel="canonical">` com o endereço oficial, porque o
  `www.campscast.com.br` entrega o site inteiro sem redirecionar (o certificado
  e o DNS cobrem o www), e o `/index.html`, o `/estudio/?replay=1` e os links
  com `?de=` são endereços diferentes da mesma página. Nas páginas fixas a tag
  é escrita à mão, e a suíte confere que bate com o `base_url`.

**Título e descrição (26/12):** toda página de roteiro se chamava "Roteiro do
episódio N", sem a notícia, e a capa não dizia "inteligência artificial"
nenhuma vez, só "IA". Quem procura um podcast assim, no buscador ou perguntando
a um assistente de IA, não tinha palavra em que esbarrar. Agora o título da
página de roteiro é a manchete do dia, a descrição diz o que é o programa, o
número e a data, o rodapé dessas páginas diz por extenso o que ele é, e o
título e a primeira frase da capa abrem com "podcast diário de notícias de
inteligência artificial em português". As pautas ficam fora da descrição: o
título delas é anotação do agente, longa demais. A frase da capa tem o tamanho
da anterior de propósito: a primeira versão, mais longa, empurrava os botões
para fora da tela em dois celulares (`prints_site.py`).

**A data da última mudança no mapa (26/12):** o mapa dizia que cada roteiro
tinha mudado no dia do episódio, mesmo depois de todas as páginas ganharem
título novo. O Google só relê pela data se ela for verdadeira, então não tinha
sinal para voltar, e não relia roteiro desde 06/12. Agora página que sairia
igual não é regravada, e o mapa diz a data do arquivo: quando ela mudou de
verdade, sem ninguém precisar lembrar. Numa máquina nova as páginas nascem
todas com a data do dia, uma vez só.

Mudou o modelo das páginas: `python3 scripts/estudio.py --refaz-paginas` refaz
a de todo episódio, a lista e o mapa, sem mexer no `ultimo.json`, e
`python3 scripts/publica_site.py --todas-as-paginas` sobe todas. O mesmo par
serve se um dia o site não subir depois do episódio: a página daquele dia fica
na pasta e no mapa, mas não no bucket. O `www` redirecionar para o domínio sem
`www` fica para depois: pede a função nova colada no console do CloudFront, e
o `canonical` já diz ao Google qual endereço vale.

## Etapas

| Etapa | O quê |
|---|---|
| S1 | Requisitos e protótipo com dados reais — feito em 31/10 |
| S2 | Visual do estúdio, em celular e computador — feito em 01/11 (Claude Design) |
| S3 | Capa e páginas (01/11), imagem da capa; script que sobe as páginas; função do CloudFront; `publish.py` sobe os dados; site no ar |
| S4 | Formulário: API Gateway, Lambda, S3 privado, aviso ao autor; página de privacidade |
| S5 | Sugestões chegando ao Editor, sem dados pessoais |
| S6 | Ao vivo por evento, com `ao-vivo.json` durante a gravação |

S1 a S3 são o beta 1. S4 e S5 completam o critério de saída da Fase 3:
"formulário no ar, com as sugestões chegando ao agente".

## Para decidir

1. ~~Elenco~~ — decidido em 31/10: Produtor, Vigia e Arquivista separados;
   Checador, Artista e Marketing em breve.
2. **Outros "em breve":** editor de vídeo, apresentadora, analista de FinOps,
   "Fernando Campilho virtual".
3. **Buscas à vista:** mostrar o texto das buscas, hoje inédito?
4. **Custo:** mostrar o custo de modelo da gravação (US$ 6,37 em 30/10) na
   ficha do Produtor?
5. **Fim de semana:** estúdio vazio com o vigia, como no protótipo, ou equipe
   no café?
6. **Beta com a maquete do protótipo,** ou esperar o visual final?
