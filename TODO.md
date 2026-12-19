# TODO

Lista curta do que está em cima da mesa. O planejamento de longo prazo vive em
[PROJETO.md](PROJETO.md); o que já foi feito, no git, nos ADRs e em
[docs/aprendizados.md](docs/aprendizados.md). Atualizada em 12/12/2026.

## Fim de semana de 05–06/12 e semana de 07/12

- [x] **05/12 — o autor decidiu: fica o 1.3, e o 1.4 vai para o arquivo**
      ([editor](docs/editor.md), com a regra guardada por inteiro). Na sombra
      de 30/11 a 04/12: 10 erros em 112 (8,9%) contra 8 em 131 (6,1%) da
      produção, paráfrase que acrescenta 7 contra 4, e o caso que a regra
      mirava não apareceu ([aprendizados](docs/aprendizados.md)). A sombra
      parou sozinha (`"ate": "2026-12-04"` em `config/sombra.json`); o
      agendamento continua instalado e sai sem fazer nada.
- [ ] **Editor 1.5, o título, em cima do 1.3** (aprovado pelo autor em
      05/12). Ensaio de 07 a 11/12 em 2 ou 3 fotos de novembro, uma variante
      depois da outra; produção em 14/12 se passar. A medida principal mudou
      para as impressões por episódio em 7 dias: a busca da API deixa o
      CampsCast fora dos 10 primeiros até em "Fable 5.2"
      ([plano](docs/plano-editor-1-5.md)).
      - [x] 05/12 — preparado: o 1.5 em `~/CampsCast-ensaios/editor-1.5/`
        (ficha confere), as fotos de 24/11, 27/11 e 30/11, o verificador só
        em 30/11 e o do roteiro que foi ao ar reaproveitado da sombra. A
        comparação da sombra ganhou a seção "Títulos", e o ensaio escreve a
        dele na própria pasta (`SOMBRA_LOGS`), sem regravar a sombra daquele
        dia em `logs/`: no ensaio do 1.4, a de 26/11 foi regravada e
        restaurada à mão.
        Teste a seco ok.
      - [x] 05/12, 18:35–20:16 — rodado (o autor pediu para aproveitar o Max,
        que zerava às 23h): seis execuções sem erro, comparações em
        `~/CampsCast-ensaios/ensaio-1.5/sombra-AAAA-MM-DD.md`. O 1.5 pôs um
        nome procurado no começo do título nos três dias (Anthropic, GPT-6.2,
        OpenAI), com a linha "Título" no log; o 1.3, em dois (Huang,
        Anthropic). Custo igual (US$ 17,74 contra 17,61 nos três dias);
        verificador em 30/11, 1 erro em 25 contra 1 em 23. Ponto para o
        autor: em 30/11 o título do 1.5 abriu com a terceira pauta (OpenAI
        contra a Apple), embora a manchete tivesse "Anthropic".
      - [x] 07/12 — o autor decidiu: a regra 2 fica como está (o título pode
        vir de outra pauta que não a manchete), e o 1.5 vai ao ar em 14/12.
      - [x] 12/12 — o 1.5 no repositório: o prompt em `prompts/master.md`
        (e1c97dde81d3, idêntico ao do ensaio), a versão na ficha com o
        "medido", a seção em `docs/editor.md` e o resultado no plano. O
        primeiro episódio com ele é o de segunda, 14/12.
      - [x] 14 a 18/12: conferir a linha "Título" no log e, no relatório de
        sexta, se o título abriu com outra pauta que não a manchete.
        **18/12:** a linha saiu nos cinco logs, e os cinco títulos abrem com
        um nome procurado (GPT-6.3 Astra, OpenAI, Anthropic, OpenAI, Claude).
        Quatro abriram com a manchete; o de 18/12 abriu com a segunda pauta
        (Claude Conjectures), e a manchete, o Mistral 5, ficou depois do ponto
        e vírgula.
- [ ] **Divulgação da semana 49, junto com a decisão do Editor:** a pauta de
      05/12 (post para terça, 08/12) conta que a versão que ganhou o ensaio
      de um dia errou mais na semana. Dezembro ainda não tem post.
- [x] **05/12 — fios:** o autor arquivou F-004 (auditoria da METR) e F-032
      (carta dos democratas da Câmara), que venciam em 15/12, e subiu o teto
      do `fios.md` de 30 para 50 KB (ADR 0008, adendo de 05/12). Ficam 26
      fios, 36 KB.
- [x] **05/12 — o teste do watcher** voltou a ter watcher vivo (desde 03/10
      passava sem ele) e mede só o que ele segura
      ([aprendizados](docs/aprendizados.md)).
- [ ] **O Kaspersky do Mac** (`kavd`) chegou a ~150% de CPU em 03/12, e a
      suíte levou 18 minutos por rodada, contra 2 min 48 s em 05/12. Ele pede
      reinício para usar os bancos atualizados. Exclusão de pasta: decisão do
      autor; se vier, a cópia da suíte pode passar a nascer numa pasta só
      (`~/CampsCast-ensaios/`), para a exclusão ser estreita.
- [x] **05/12 — relatório de audiência de novembro** em
      `privado/audiencia.md` (Spotify, site, GitHub, LinkedIn e Google), e o
      Search Console (o item de sexta, abaixo).
- [x] **05/12 — o Claude Code da produção é só do CampsCast.** O headless
      rodava o `/usr/local/bin/claude`, o mesmo que um `npm i -g` de qualquer
      projeto troca, e o autor planeja atualizar os componentes do CampsVerso
      no mesmo Mac. Agora roda uma cópia da 2.1.326, idêntica byte a byte à
      de antes, em `~/CampsCast-cli/` (só leitura, `CLAUDE_BIN` no `.env`), e o
      CLI não se atualiza sozinho (`DISABLE_AUTOUPDATER=1`, com teste).
      Conferido pela cópia: versão, limite do Max e uma tarefa com Grep e
      WebFetch. O primeiro episódio com ela é o de segunda, 07/12; o log diz
      a versão. Continuam compartilhados o `~/.claude/`, o Max e o Python.
      **07/12, conferido:** o log diz "Claude CLI: 2.1.326 em
      ~/CampsCast-cli/claude", e o episódio saiu às 05:16, sem repescagem.
- [ ] **O Python só do CampsCast**, no molde do CLI (o autor adiou em 05/12
      para quarta, 09/12; não saiu, o autor viajou; nova data a combinar, e
      não na segunda, 14/12, que é o primeiro dia do 1.5). Hoje a produção roda
      o 3.13.0 do python.org (out/2024) pelo `/usr/local/bin/python3`, o
      primeiro do PATH do plist, e o HTTPS dele depende do `certifi` no
      site-packages da máquina, onde outro projeto pôs pillow, qrcode,
      fonttools e pypdfium2 em 23/07. O plano: copiar o 3.13.9 que o `uv` já
      tem (54 MB, funciona em qualquer pasta, sem download) para
      `~/CampsCast-cli/`, só leitura e com link; pôr a pasta dele à frente no
      PATH dos três agendamentos (os `install_launchd*.sh` leem do `.env`);
      a versão e o caminho no log, como o CLI; suíte, `tts.py --check` e
      publicação em `--dry-run` antes de valer. Já medido: a suíte passa
      inteira nele (212 ok) e ele fecha TLS com os 9 serviços da produção
      pelos certificados do macOS, sem `certifi`. Voltar é o link de volta.
      **Até lá, o autor não mexe no Python da máquina:** nada de instalador
      do python.org nem de `pip install` fora de venv. O `brew upgrade` e o
      `uv` não chegam a ele (o `/opt/homebrew/bin` vem depois no PATH do
      plist, e o CampsVerso usa o 3.14 do `uv` no `.venv` dele).

## Semana de 30/11

- [x] **Antes de segunda, 05:00 — o autor atualiza o Claude CLI da produção**
      de 2.1.283 para 2.1.326 (canal estável em 27/11; a última era a 2.1.332):
      `sudo npm i -g @anthropic-ai/claude-code@2.1.326`. O primeiro episódio
      avisa "o CLI mudou" no log e no registro. **Feito em 28/11:**
      `/usr/local/bin/claude` responde 2.1.326, e é o primeiro do PATH do
      launchd.
- [ ] **Divulgação: um post por mês, ou quando o tema for muito relevante**
      (decisão do autor, 28/11; antes, um por semana). O Divulgador segue
      mandando a pauta todo sábado, e o autor lê e decide; se o mês estiver
      acabando sem post, ele escolhe uma das pautas do mês e o post se escreve
      numa sessão de trabalho. O lembrete do primeiro comentário só sai para a
      semana marcada como agendada (desde 28/11, com teste). A semana 47
      ficou sem post; a pauta da 48 (o filtro que passou a sessão ao Opus
      4.8) sai na terça, 01/12, se o autor escrever: `divulga.py --semana
      2026-W48 --marca agendado --minutos N`. Dezembro: se até ~26/12 não
      houver post, escolher entre as pautas de 05, 12, 19 e 26/12.
- [ ] **Planos aprovados em 28/11:**
      [Editor 1.5, o título que alguém procura](docs/plano-editor-1-5.md)
      (só o `title`: o nome procurado nos primeiros 40 caracteres; medido
      pela posição na busca do Spotify; ensaio 07–11/12, produção 14/12) e
      [Divulgador 2.0](docs/plano-divulgador-2.md) (termômetro da semana sem
      modelo, links rastreáveis por canal, um canal por vez a partir de
      05/01, nada pago na primeira versão).
      - [x] 28/11: `?de=` contado pelo `acessos_site.py` (só os canais de
        `config/divulgacao.json`), frase na página de privacidade (sobe com o
        site na segunda) e `scripts/termometro.py` na sexta do relatório, em
        sombra. Primeira leitura (21–27/11) em `logs/termometro-2026-11-27.md`.
      - [x] 29/11, do autor: campo `cs-uri-query` no registro do CloudFront
        (aparece desde 00:01), link `amigos` do programa no Spotify for
        Creators (aba Programa do compartilhar; o endereço fica em
        `privado/divulgacao.md`; primeiro uso na terça, 01/12, com o time),
        app no Spotify for Developers com a
        chave no `.env`, domínio verificado no Search Console (o TXT do
        Google entrou junto do SPF e do encaminhamento; MX intacto). A busca
        do Spotify funciona com a chave do app: na semana 21–27/11, o
        CampsCast fica fora dos 10 primeiros nos cinco nomes da semana.
        Conferido no mesmo dia: um `?de=teste` (por `curl`, que conta como
        robô) chegou ao registro das 00:06 com a query `de=teste`, mesmo sem
        a política de cache repassar a query.
      - [x] Sitemap (29/11): o `estudio.py` grava `site/sitemap.xml`
        (páginas fixas e os roteiros) e `site/robots.txt`; bucket policy
        nova colada pelo autor, site no ar, os dois com 200 e o podcast
        intacto (commit ae774d0).
        Enviado pelo autor no mesmo dia (na propriedade de domínio vai a URL
        inteira): "Processado", 22 páginas encontradas. Não precisa reenviar;
        o Google relê o mapa sozinho.
        No mesmo dia, a Inspeção de URL: a página inicial já estava no
        índice; o roteiro de 27/11, ainda não ("o Google não reconhece o
        URL", com o mapa recém-lido). Os 45 episódios de antes de
        03/11 ganharam página (`estudio.py --paginas-antigas`,
        `publica_site.py --todas-as-paginas`): o mapa passa a 67 endereços.
      - [x] 03/12: e-mail do Search Console, "Página com redirecionamento".
        Relatório de Páginas com dados de 29/11: 4 indexadas, 24 não (15
        detectadas, 8 rastreadas, 1 redirecionamento). O redirecionamento é
        de propósito (`http://` e as pastas sem barra). Os roteiros eram
        órfãos, só o mapa os apontava: ganharam a lista de todos os episódios
        em `/estudio/roteiros/`, anterior e próximo em cada roteiro, e toda
        página, o `canonical` (o `www` entrega o site sem redirecionar).
        Refeitas todas com `estudio.py --refaz-paginas` ([site](docs/site.md)).
      - [x] 05/12 (era para sexta): Páginas ainda com dados de 29/11, os
        mesmos de 03/12 (4 indexadas, 24 não). O redirecionamento é
        `http://campscast.com.br/`, de propósito. O mapa foi relido em 05/12,
        com 73 páginas. Desempenho só tem até 03/12; anotado em
        `privado/audiencia.md` (relatório de novembro).
      - [x] 12/12 (era para sexta): Páginas com dados de 06/12, a primeira
        leitura depois da lista e do `canonical` (no ar em 03/12, 23:31): 8
        indexadas (eram 4) e 115 não, 113 delas "rastreada, mas não indexada"
        (63 roteiros, 49 logs de pesquisa e o `feed.xml`), quase todas
        rastreadas em 04/12, já com a lista e o `canonical`. O lado técnico
        está resolvido: o Google rastreia, relê o mapa (12/12, 78 páginas) e
        acha os roteiros; indexar é escolha dele, e site novo com poucos links
        de fora costuma esperar semanas. Uma cópia entrou: o
        `/estudio/?replay=1` (o botão "Ver a gravação" da capa), rastreado às
        19:04 de 03/12, antes do `canonical`; a Inspeção de URL diz "canônico
        declarado: nenhum". Deve se juntar ao `/estudio/` no próximo
        rastreamento. Desempenho anotado em `privado/audiencia.md`.
      - [ ] Relatório de dezembro (início de janeiro): Páginas de novo, e se o
        `?replay=1` saiu do índice. Se não saiu, o botão da capa pode levar a
        `/estudio/#replay`, que o Google não conta como outro endereço.
      - [ ] Depois, se o `www` aparecer no Search Console como cópia: a função
        do CloudFront redireciona o `www` para o domínio sem `www`.
      - [ ] 14/12: primeira leitura de duas semanas do termômetro.
- [ ] **Segunda, 30/11 — três mudanças juntas, por decisão do autor:** o
      Editor 1.3 (portas e ligação de causa), o CLI 2.1.326 e o Haiku 5.5 como
      modelo pequeno (fixado no `run_episode.sh`, como o 4.5 estava). Cada uma
      medida à parte na sombra de 24 a 27/11 ([editor](docs/editor.md)): 1.3
      com 2 erros em 76 contra 9 em 79 do 1.2; Haiku 5.5, 6 em 74 contra 4 em
      76 do 4.5. Conferir na semana: custo, duração, o `confere_claude.py` sem
      modelo inesperado nem subagente, e a seção "Conferência da certeza" com
      as frases de causa.
- [x] **Ensaio do Editor 1.4 (o dia seguinte) contra o 1.3**, na foto de 26/11
      (`~/CampsCast-ensaios/sombra-2026-W48/2026-11-26/foto`), os dois no CLI
      2.1.326 com o Haiku 5.5, com o verificador; rodado de 27 para 28/11,
      relatório em `logs/ensaio-1.4-2026-11-26.md`. Nenhum abriu com Riemann;
      o 1.3 abriu com outra matemática por IA (aviso: F-045 volta e abre), o
      1.4 com a Starmind da FCC. Erros: 3 leves em 21 contra 2 leves em 23.
      Um erro do 1.4 veio do resumo do Haiku 5.5 ("often" no lugar de
      "sometimes"), que a conferência da certeza não vê
      ([aprendizados](docs/aprendizados.md)).
- [x] **05/12 — de onde vêm os erros do verificador:** dos 18 da semana de
      30/11 a 04/12, 11 nasceram no roteiro, 6 no resumo do Haiku 5.5 e 1 nos
      dois ([aprendizados](docs/aprendizados.md); tabela em
      `logs/origem-erros-2026-W49.md`). O resumo chega a pôr entre aspas uma
      frase sem a ressalva do começo. Pedir a frase literal ao WebFetch não
      basta: o agente já pede em 113 de 476 leituras, e o resumo devolve aspas
      assim mesmo. O que
      fazer com os 6 fica para o autor decidir, uma mudança por vez.
- [x] **Segunda a sexta, 30/11 a 04/12 — o 1.4 na sombra**, só ele (variante F,
      `~/CampsCast-ensaios/editor-1.4`), depois da produção, com o verificador
      nos dois roteiros (uns US$ 3 por dia). A semana 48 da sombra foi para
      `~/CampsCast-ensaios/sombra-2026-W48/` (`SOMBRA_DIR=... sombra.py
      --semana` refaz a tabela). Na sexta, `sombra.py --semana` decide se o
      1.4 vai à produção; depois, `scripts/install_launchd_sombra.sh
      --uninstall`, se não houver outra variante a medir.

## Semana de 23/11

- [x] **Segunda, 23/11 — primeiro episódio do Editor 1.2.** Cinco episódios,
      59 a 63, US$ 30,14 a preço de API; na sombra, 9 erros em 79 afirmações
      verificáveis nos três dias comparáveis.
- [x] **Terça a sexta, 24 a 27/11 — a sombra do dia.** Resultado (24, 26 e
      27/11; em 25/11 o filtro de segurança cortou todas as variantes): Editor
      1.3, 2 erros em 76; CLI 2.1.323 com Haiku 4.5, 4 em 76; com Haiku 5.5, 6
      em 74; Parallel, 4 em 73 por US$ 0,76 a mais por dia que a produção.
      Decisão do autor (27/11): 1.3, CLI 2.1.326 e Haiku 5.5 na segunda; as
      outras variantes param, e a sombra seguinte mede só o 1.4.
- [x] **Sexta, 27/11 — a regra do dia seguinte** vira o Editor 1.4, em cima
      do 1.3: a história do episódio anterior só volta, e só abre, se
      responder à pergunta do fio ou mudar a história de fato. O
      `confere_repeticao.py` já registra o fio que volta (12 casos em 62
      episódios, 6 nos últimos cinco).

## Semana de 16/11 — sexta, 20/11, é feriado (Consciência Negra)

- [x] **Segunda, 16/11 — primeiro episódio do Editor 1.1** (publicação oficial
      fechada por todas as portas entra com três veículos de texto próprio,
      dito no ar; reportagem não entra). Conferir: custo contra a semana
      anterior, se a porta foi usada e como (endereço tentado no log, veículos
      que contaram) e se algum furo de reportagem passou. Do ensaio de 12/11,
      ficaram para o autor: o mesmo site menor (Let's Data Science) contando
      como veículo nas três pautas, um comentário no Hacker News citado como
      fonte e o X que não foi tentado. Nenhuma outra mudança no agente até medir.
      **Conferido em 20/11 (eps. 55 a 58):** custo de US$ 5,08 por episódio,
      contra 5,55 na semana 46, com turnos e páginas iguais. A porta da
      cobertura foi usada em 16/11 (Wallet: Reuters, 9to5Mac, Cointelegraph),
      em 17/11 junto com os posts dos avaliadores (TechCrunch, CNBC, Unite.AI)
      e em 19/11 (jagged frontier: StartupHub.ai, Blockchain.News, FourWeekMBA,
      BigGo); em 18/11 a outra porta da própria OpenAI resolveu, sem imprensa.
      Duas pautas foram recusadas certo por falta de três veículos. Abri pelo
      Chrome as três páginas da OpenAI que deram 403 ao agente: **o que foi ao
      ar bate com todas**, número a número (no 19/11, o "por mês" do
      StartupHub estava errado, e o roteiro seguiu a maioria, que estava
      certa). Nenhum comentário do HN citado; o X foi tentado (402). Dois
      pontos para o Editor 1.2: (a) em 16/11, a fala de Craig ("liderou a
      prova") e os três revisores vieram de newsletter (AI Weekly) e DEV
      Community, numa pauta que entrou pelo arXiv; o ar disse só "e a
      cobertura", sem contar veículos — estava certo, mas por sorte; (b) a
      segunda porta, o arquivo público, não abre nunca (a ferramenta não lê
      web.archive.org) e conta como página fechada na ficha todo dia. Os
      quatro veículos de 19/11 são sites pequenos; desta vez acertaram
- [x] **Quanto do Max o podcast gasta** — a partir de 16/11, cada episódio
      lê a janela de 5 horas e a semana do Max antes e depois do agente
      (`scripts/limites_max.py`, [docs/custos.md](docs/custos.md)). Na quinta,
      19/11, somar a semana: quantos pontos da semana do Max os quatro
      episódios ocupam, e quanto cada um gasta da janela de 5 horas.
      **Somado em 20/11:** a janela de 5 horas sobe 8, 6, 6 e 5 pontos (média
      6,25); a semana sobe 1, 0, 0 e 0 — **cerca de 1 ponto da semana do Max
      para os quatro episódios**, abaixo da resolução da leitura (1 ponto) em
      três dias. A semana foi de 21% a 34% entre segunda e quinta às 5h; o
      resto é o uso do autor fora do podcast
- [ ] **Varredura por feeds (H2), em sombra desde 13/11** —
      [plano](docs/plano-varredura-por-feeds.md). Fase 0 em 12/11, sem custo: os
      feeds e sitemaps trazem 93% das pautas de sites com feed (53 de 57 desde
      01/10) em 28 a 37 linhas por dia. `scripts/varredura.py` roda depois do
      agente e grava `logs/varredura-AAAA-MM-DD.md`, fora do prompt. Até
      19/11: comparar todo dia a lista com o que o agente leu e com o que foi
      ao ar (seis medidas no plano) e podar as fontes que só ocupam linha.
      Primeiro dia (13/11): 34 linhas, duas das três pautas na lista; faltou o
      Inkling 2 Small, pesos num repositório criado em 04/11 e aberto em 12/11,
      que nem o feed nem a API do Hugging Face (data de criação) pegam.
      Depois, ensaio de um Editor com a lista no prompt, usando as listas
      gravadas na sombra.
      **Sombra fechada em 20/11 (13, 16 a 19/11):** 34 a 46 linhas por dia.
      Das 15 pautas no ar, 9 estavam na lista (60%, abaixo dos 80% da fase
      0); mais 1 estava no feed e o teto de 6 por fonte cortou — a manchete de
      17/11, as avaliações embutidas da OpenAI. As outras 5: Google Research
      e METR (têm feed, `research.google/blog/rss/` e `metr.org/feed.xml`,
      mas não estão no `varredura.json`), MLCommons e microsoft.ai (feed dá
      403) e o repositório do Inkling. Fontes que só ocuparam linha: AWS (30
      linhas, 0 pautas), Google Cloud (27), NVIDIA blog e Microsoft (11
      cada), e as páginas "editadas" do sitemap da Anthropic (quase todas as
      23 linhas dela). Feed que falha: Thinking Machines, 4 de 5 dias.
      **A lista viu o que o agente perdeu:** "Claude Fable 5.2 solves two
      open problems in the physics of black holes" (anthropic.com/research,
      página datada de 17/11, no sitemap desde 18/11 às 18h42; o agente lê só
      /news) e o "GTIG AI Threat Tracker: Agentic Threat Activity Crosses a
      Significant Threshold" (Google Cloud, 16/11). Nenhum dos dois foi ao
      ar, e os dois ficam fora da janela de 23/11. Medida 4 (data do feed
      contra a da página): o caso do buraco negro, um dia de diferença.
      **Acertado em 20/11** (plano, "Resultado da sombra"): Google Research e
      METR entram, primeira mão sem teto, página só editada fora da lista, AWS
      fica. O buraco negro não vai ao backlog: passou, e faz parte do
      processo (autor). Sombra segue de 23 a 27/11 com o acerto; o a16z deu
      404 em 20/11, e o Thinking Machines
      falhava: os dois passam a ler sitemap (acertado em 20/11)
- [x] **Verificador V1 — ensaio pela API** (14/11, US$ 37,72 dos US$ 50,
      [docs/custos.md](docs/custos.md); resultado em
      `verificacao/v1/resumo.md` e em `docs/aprendizados.md`, "O verificador
      barato concordava com o roteiro"). Os 14 episódios novos conferidos: 8
      com subagentes no Sonnet (2,0%, um piso: na calibração pegaram 1 dos 7
      erros da linha de base) e 6 no Opus (11,3%, contra 5,9% da linha de
      base; o Opus pegou 5 dos 7 na calibração). Metade dos erros é paráfrase
      que tira a cautela da fonte. Para a v2 da rubrica: a regra 5 pune meio
      ponto de arredondamento, e a regra 10 depende do web.archive.org, que o
      WebFetch não abre
- [x] **Medir os acessos ao site** — pedido do autor em 20/11. A página de
      privacidade promete "sem cookies, sem ferramentas de análise, sem
      rastreamento"; a medida tem de caber nisso. Proposta: já, os relatórios
      do próprio CloudFront no console (60 dias, sem configurar nada); depois,
      os registros de acesso do CloudFront num bucket privado, apagados em
      poucos dias, e um script sem dependência que guarda só contagens em
      `privado/` (páginas, origens, dispositivo, robôs à parte), como o do
      GitHub. Pede: bucket e permissão no console (autor) e uma frase nova na
      página de privacidade.
      **Em 20/11:** os relatórios do CloudFront vinham vazios porque a
      distribuição estava no plano Free, sem registros. O autor passou para o
      pague pelo uso e desligou o WAF (custos em `docs/custos.md`). O painel
      do WAF, antes de sair, deu a linha de base: 9,4 mil pedidos em 7 dias,
      88,8% de robôs, o Brasil fora dos dez países (`privado/audiencia.md`).
      **Montado em 20/11:** bucket privado `campscast-registros` (apaga em 7
      dias), Logging v2 da distribuição em W3C com só 11 campos (sem cookie,
      consulta nem porta; o registro não tem país, e o `x-edge-location` dá a
      região), leitura para o usuário `campscast`, `scripts/acessos_site.py`
      no fim de toda execução e a seção "Contagem de visitas" na página de
      privacidade, no ar antes do primeiro registro. Primeira leitura às
      18h: 3 pedidos, dois deles o feed lido pelo Spotify e pelo Podimo.
      Na sexta, 27/11, olhar a primeira semana
- [ ] **Crescer fora da rede do autor** — pedido do autor em 20/11. A rede
      (7.355 seguidores) é quase toda de quem trabalhou com ele, em TI de São
      Paulo, e o post da memória circulou ainda mais entre colegas (detalhe em
      `privado/divulgacao.md`). O único salto de alcance até hoje veio de fora
      dela: o LinkedIn News, em 01/10. Antes de planejar, medir por onde
      chegam os ouvintes que não vieram do LinkedIn: aba "Descobertas" do
      Spotify for Creators, tráfego do GitHub (referências, precisa do
      autor ou do `gh`) e o site. Depois, um plano curto com uma ou duas
      frentes, cada uma com medida.
      **Medido em 20/11** (`privado/audiencia.md`): no Spotify, metade das
      impressões vem da **Busca** (1.263 de 2.488 em 30 dias), 42% do Início;
      conversão de 7,9%. No GitHub, 37 visualizações de 11 pessoas em 14 dias,
      4 vindas do LinkedIn, e a primeira estrela. O `gh` foi instalado (com o
      Homebrew) e o `scripts/trafego_github.py` guarda o tráfego toda sexta,
      no relatório; linha de base de 06 a 19/11, e testado dentro do launchd.
      Próximo: os títulos dos episódios pensando em quem busca. Primeiro indício
      (20/11): os dois episódios com mais impressões por dia abrem com o nome
      do modelo (Fable 5.2, Sonnet 5.5 — este de 29/09 e ainda aparecendo);
      não separa título de tamanho da notícia. Mudar o título é mudar o agente:
      entra na fila, uma mudança por vez
- [ ] **LinkedIn — post sobre a memória** — não saiu (adiado em 13, 15, 20 e
      27/10 e em 03/11). Rascunho em `privado/divulgacao.md`, com a métrica da
      linha de base (memória do programa de 30% para 1,7% de erro). Reconferir
      números e tempos antes de postar. O autor posta à mão. O efeito de ficar
      sem divulgação em outubro está no relatório de audiência (`privado/`)

## Fase 3 — onde está

Critério de saída (PROJETO.md): dez dias úteis seguidos sem o Mac ligado,
formulário no ar com as sugestões chegando ao agente, e site novo publicado.
Em 14/11: o site está no ar desde 02/11 (beta 1); o formulário e a
independência do Mac não começaram.

## Fase 3 — vários agentes

Proposta no [ADR 0010](docs/decisions/0010-redacao-com-varios-agentes.md):
estudar orquestração e aprendizado de agentes com o podcast como banco de
provas. Claude Code headless no Mac, em sombra, uma mudança por vez.

- [ ] **Tema de fundo: uma redação de agentes especialistas** (o autor quer,
      14/11). O podcast do futuro tem vários agentes, cada um com um ofício —
      quem descobre o que saiu, quem lê, quem confere, quem guarda a memória,
      quem escreve — e não um agente só fazendo tudo. Os itens abaixo (V1 a
      V5, a redação de vários modelos no CampsVerso) são os passos. A lição do
      Jornalista 1.x, arquivado em 14/11: um especialista que só lê páginas
      para o Editor não pagou o próprio custo, porque o Editor seguiu buscando
      e o contexto dele não encolheu (`docs/plano-leitura-por-subagente.md`).
      O próximo especialista tem de tirar trabalho inteiro do Editor — a
      descoberta (varredura), a conferência (V1), a memória (V3) —, e não um
      pedaço dele
- [ ] **`scripts/ensaio.sh` antes de tudo** — feito em 01/11, com teste: cópia
      fora do repositório no estado do commit anterior ao dia, `env -i` e o
      `PATH` do plist, só o token do Claude no `.env`, S3 e aviso desligados.
      Dias com estado exato em outubro: 05, 13, 15, 19, 26 e 29/10; e 03/11,
      do commit atual. Nos outros, só variante contra variante. Primeiro ensaio
      de verdade em 02/11, 29/10 com o código atual: ok, 84 turnos contra 110,
      US$ 3,78 contra 4,62, 9,7 min contra 11,2, 1.409 palavras contra 1.381;
      a manchete igual e as outras **duas pautas diferentes** do que foi ao ar
      (ver `docs/aprendizados.md`, "Duas execuções do mesmo dia"). O log no
      formato novo saiu certo e o `estudio.py` leu (30 de 32 leituras com
      nota, 4 escolhas). Mais dois ensaios do mesmo dia em 02/11: a
      manchete sempre igual, a vaga do backlog em 3 de 4, a outra vaga com 4
      escolhas diferentes; custo entre US$ 3,66 e 3,80 nos três ensaios, uns
      20% abaixo do que foi ao ar (tabela em aprendizados). E um com o
      código de 29/10 (`43f841f`): 18 buscas e 31 pautas avaliadas, como a
      produção, contra 9 a 14 e 24 a 29 com o código novo; US$ 4,11. O prompt
      de depois de 29/10 cortou buscas e uns 10% do custo
- [ ] **Nota das pautas** — [ADR 0012](docs/decisions/0012-nota-das-pautas.md),
      proposto em 02/11: régua de 5 critérios em `config/rubrica-pautas.md`,
      o agente dá as notas e o código escolhe. Calibração de 02/11 sobre as 31
      candidatas de 29/10: três rodadas, as mesmas três escolhidas, soma
      variando no máximo 3 pontos. Régua v2 aprovada e calibrada no mesmo dia
      (fonte como porteira, foco 4 mais estreito, backlog concorrendo junto):
      as mesmas três de novo, soma sem variar em 20 de 31. A terceira vaga
      saiu por um ponto para créditos promocionais da OpenAI; o autor escolheu
      a "política" mais estreita no foco 4 (v2.1). Na fila, uma mudança por vez: a sombra
- [ ] **Base de fontes medida** — o que rende pauta e o que só dá erro, para
      a lista do `config/sources.yaml` melhorar com dado. Em 02/11: 135 pautas
      em 45 episódios vieram de 65 domínios; 44% de fora da lista fixa;
      anthropic.com sozinha deu 32 (24%). Ver a conversa de 02/11: camadas
      obrigatória, desejável e derivação; rendimento por domínio (lido,
      falhou, candidata, nota média, vaga); editorias fixas e temas por pauta.
      Por assunto, a Anthropic (50 títulos) e a OpenAI (49) estão empatadas; o
      que pesa é o acesso: openai.com deu 403 em 42 de 42 logs e x.ai em 37, e
      a xAI só foi pauta duas vezes. Laboratórios que já foram notícia e não
      estão no briefing: Moonshot (Kimi), Zhipu (GLM), Alibaba (Qwen),
      DeepSeek, MiniMax, Hugging Face, Reflection, Cohere, Sakana. Em 02/11: os
      cinco chineses de peso aberto viraram grupo explícito no briefing e a
      camada `abertos` (desejável) no `sources.yaml`, com as portas que abrem;
      a xAI ganhou três `outras_portas` (docs.x.ai, as notas de lançamento e o
      GitHub), todas medidas com o leitor do agente. O Kimi K3.1 Pro, de
      24/10, foi ao ar em 26/10: os grandes chineses já aparecem; o grupo é
      para não depender disso. Conferir no relatório de sexta se as portas
      novas foram lidas
- [ ] **Agente de produção carrega a memória das sessões de desenvolvimento** —
      a transcrição de 30/10 tem o `MEMORY.md` de `~/.claude/projects/` e as
      instruções de memória automática, além do `CLAUDE.md`. Mesmo vazamento
      que o `a038297` fechou para MCP e skills. Na fila, uma mudança por vez: cortar e medir
      com o `ensaio.sh` se o episódio muda
      **12/12, preparado e desligado:** ainda entra (episódios de 07 a 11/12 e
      o Divulgador de 12/12), com linha sobre audiência no índice; nenhuma
      sessão da produção escreveu na memória. O ensaio e a sombra rodam noutra
      pasta e nunca tiveram o índice, só as instruções
      ([aprendizados](docs/aprendizados.md)). `MEMORIA_DEV=0` corta os dois
      (`CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`, medido no CLI 2.1.326: o
      `CLAUDE.md` fica) no `run_episode.sh` e no `divulga.py`, passa ao ensaio
      e à sombra, e o log diz qual rodou; com teste. Para ligar: um ensaio de um
      dia passado com `MEMORIA_DEV=0` contra o padrão (o episódio sai, custo e
      turnos no mesmo patamar, e a transcrição sem o índice e sem as
      instruções); depois o padrão passa a 0 nos dois scripts, com a nota na
      ficha do Editor. Data: decisão do autor, depois da primeira semana do
      1.5 e sem cair no mesmo dia do Python isolado.
- [ ] **V1. Verificador diário** — `claude -p` separado depois do agente, com
      a rubrica v1; registra, não bloqueia. O ensaio de 14/11 decidiu o
      modelo: Opus, porque o Sonnet concorda com o roteiro (1 de 7 erros na
      calibração). No Opus, uns US$ 2 a 3 por episódio a preço de API.
      Decidir se roda no Max ou na API depois de medir quanto do Max o
      episódio já gasta (semana de 16/11).
      **12/12, preparado e desligado:** `scripts/verificador.py`, a régua da
      sombra (mesmo prompt, rubrica v1, Opus 5.5) no Max, pelo token da
      assinatura: o episódio gasta 4 a 8 pontos da janela de 5 horas e 0 a 1
      da semana (registro, 23/11 a 11/12), e a chave de API do verificador
      vence em 31/12. Roda numa pasta fora do repositório, o agente não recebe
      nenhum segredo do `.env` além do token, e o resultado vai para
      `metricas/verificador.jsonl` (`--mostra`). No orquestrador, no fim de um
      dia que terminou bem, só com `VERIFICADOR=1`; com teste. A conta das
      afirmações é uma só para ele e a sombra. **Rodado à mão no episódio de
      11/12:** 4 minutos, 32 turnos, US$ 1,41 a preço de API, +2 pontos na
      janela de 5 horas e 0 na semana; 27 verificáveis, 1 impreciso (regra 8:
      o roteiro tirou o "plausible" e o "conclusively" da avaliação de risco
      da Anthropic), 0 errados. **Ligado a partir de 14/12** (`VERIFICADOR=1`
      no `.env`, decisão do autor em 12/12): roda depois do estado, do aviso e
      do site, e a produção terminou entre 05:12 e 05:25 nas últimas três
      semanas, então nem com o prazo inteiro (30 min) chega à repescagem das
      06:00. No mesmo dia do 1.5 porque não toca no que vai ao ar; ele vigia
      se o 1.5 piora os fatos, e o efeito no título é a linha "Título" do log.
      Base do 1.3: 30/11 a 04/12 pela sombra (chave de API, outro CLI), 131
      verificáveis e 8 erros (6,1%), 0 errados; 11/12 pelo caminho novo.
      **Rodado à mão em 12/12, 04 e 07 a 10/12:** pelo caminho novo, seis
      episódios do 1.3 (com o de 11/12) somam 158 verificáveis e 9 erros (5,7%),
      0 errados, 1 grave (07/12: o palpite de "online sleuths" virou o de
      Aaronson). As cinco rodadas levaram de 3 a 6 minutos cada e +10 pontos
      da janela de 5 horas (2%→12%); a semana foi de 28% a 29%. O 04/12 de
      novo deu 1 erro contra 3 da sombra, sem nenhum em comum: o Verificador
      vale como taxa da semana, não como nota do dia (`docs/aprendizados.md`).
      **13/12:** a contagem entrou no relatório (taxa da semana, das 4
      anteriores e por versão do Editor, com graves, errados e dias sem
      conferência), e na sexta o orquestrador refaz o relatório depois do
      Verificador, para a sexta entrar na semana dela. Falta, quando o autor
      quiser: o Verificador na ficha (`config/agentes.json`, o que o põe no
      `elenco.json` do site).
      **14/12:** a primeira conferência na produção (05:39, 294 s, +1 ponto
      da janela de 5 horas) deu 24 verificáveis e 4 erros, todos leves, mas
      deixou 5 afirmações de memória "inacessíveis": a pasta não tinha os
      roteiros antigos, e o agente adivinhava o caminho do repositório (acertou
      em 04 e 11/12; errou em 08, 09, 10 e 14/12, e a sombra teve a mesma
      loteria). Desde então a pasta recebe os roteiros até a véspera, em
      `episodes/`, e o prompt diz onde estão. Os dias sem memória conferida
      ficam com a taxa um pouco mais baixa: na comparação entre versões, contar
      também quantas afirmações ficaram "inacessíveis".
      **18/12, primeira semana na produção:** 5 de 5 dias conferidos, 151
      verificáveis e 13 erros (8,6%), todos leves, 0 errados, 0 graves; a base
      do 1.3 era 5,7% com 1 grave. A diferença cabe no acaso (Fisher, p =
      0,38) e veio de dois dias: 10 erros em 56 em 14 e 15/12, 3 em 95 de 16 a
      18/12. A memória conferida não explica: 2 erros em 25 afirmações, a
      mesma taxa do resto. Olhar de novo na sexta seguinte, sem mexer em nada.
- [ ] **Precisão no roteiro** — os erros da linha de base se repetem em quatro
      formas: datas, contagem, paráfrase que acrescenta, modal mudado. Propor
      uma lista curta de conferência no `master.md`, ou esperar o revisor (V2).
      O V1 confirmou o principal (14/11): metade dos erros dos episódios 41 a
      46 é paráfrase que tira a cautela da fonte ("appeared", "could", "as
      many as"). Candidato a Editor 1.2, com ensaio, depois de medir o 1.1
- [ ] **V2. Revisor** com rubrica, em ciclo com o roteiro (no máximo duas
      voltas)
- [ ] **Ideia futura: o que a imprensa disse** (ideia do autor, 12/11). Para
      a notícia que vem de blog oficial (OpenAI, Anthropic e afins), um passo
      que procura a cobertura e a opinião da imprensa, inclusive dos veículos
      gerais que não são fonte diária (NYT, The Economist), e dá ao roteiro o
      contraponto ou a crítica que o post oficial não traz. Antes de desenhar,
      medir duas coisas: quantos roteiros já citam reação da imprensa, e quais
      veículos a ferramenta abre (em 11/11: NYT, WSJ, FT, Reuters e Bloomberg
      fechados; CNBC, NBC, TechCrunch e The Register abertos — ver
      aprendizados, "Os jornais que dão o furo"). Candidato natural a
      subagente barato, depois da escolha das pautas, como o V1
- [ ] **V3. Arquivista** — a memória sai do agente principal; junta com o C2
- [ ] **V4. Pesquisa em paralelo** — subagentes por camada de fontes, e o
      contrato em `runs/AAAA-MM-DD/`
- [ ] **V5. Cadernos de lições por agente** — o agente propõe, o autor aprova
      no relatório de sexta; medir reprovações e voltas antes e depois
- [ ] Fase 4: os mesmos papéis em Managed Agents ou no AgentCore, para
      comparar. Conferir antes se o WebSearch funciona no Bedrock
- [ ] **No CampsVerso: uma redação com vários jornalistas, de modelos
      diferentes** (ideia do autor, 02/11). Mais de um pesquisador, cada um num
      modelo, e cada um cobrindo a casa que conhece melhor: o que pesquisa a
      OpenAI pode ser um modelo da OpenAI, o que pesquisa a xAI, o próprio
      Grok. Todos pesquisam também o resto, e todos dão as notas da régua do
      [ADR 0012](docs/decisions/0012-nota-das-pautas.md). O Editor não recebe
      só as três de cima: recebe as três melhores de cada jornalista e escolhe
      pelas notas, pelo briefing e pelos temas. Ganhos a medir: cobertura (o
      que um modelo acha e o outro não), acesso (casa que bloqueia um leitor
      pode abrir para o seu) e viés (um modelo dando nota à casa dele, contra
      os outros dando nota à mesma pauta). Depende da régua em produção e do
      contrato de candidatas em `runs/AAAA-MM-DD/`

## Fase 3 — memória do agente

Plano no [ADR 0008](docs/decisions/0008-memoria-em-camadas.md): acervo sem
fim, leitura com teto (~115 KB por dia em qualquer ano). Feitos A, B, C1 e C4a,
sugestões de tema e relatório do autor (03/10); fios com teto de 40 e
expiração em 30 dias (25/10). Temas em 10 de 10 desde 25/10: o próximo exige
aposentar, juntar ou subir o teto.

- [ ] **C2. Resumos semanais** — não começou. Passo depois da publicação,
      `prompts/memoria.md`, `confere_resumo.py` e carga das semanas desde
      24/08. Medir junto se 4 resumos permitem ler 3 roteiros na íntegra em vez
      de 5. Ler os primeiros resumos antes de o agente passar a usá-los
- [x] **O estado dos temas incha** — 12 KB em 27/11, 38 KB em 18/12, com os
      mesmos 10 temas ([ADR 0008](docs/decisions/0008-memoria-em-camadas.md),
      adendo de 19/12): o agente acumulava "Antes (data)" em vez de reescrever.
      Em 19/12 os estados voltaram a duas ou três linhas, o acumulado foi para
      `memoria/temas-historico/2026.md`, e o `confere_fios.py` avisa estado
      acima de 1.200 bytes.
- [ ] **O acúmulo voltou?** — olhar no relatório de quinta, 24/12 (sexta é
      Natal), o aviso de tamanho dos temas. Se voltou, a regra do prompt fica mais dura, com
      versão nova do Editor e ensaio.
- [ ] **C3. Resumo mensal** — setembro como piloto, com uma seção por tema;
      depende do C2
- [ ] **Velocidade dos fios** — acompanhar no relatório de sexta por algumas
      semanas. Semana 44: 4 abertos, 2 fechados, 1 expirado; 18 abertos.
      Revisão do cemitério no relatório mensal; episódio especial dos que
      nunca fecharam no fim do ano
- [ ] **Acervo como linha do tempo (C7, antecipado)** — nada se apaga, e o
      acervo vira um registro de como a IA evoluiu. Gravar desde já, em cada
      pauta do índice, campos estruturados: tipo de evento (lançamento, preço,
      regulação, incidente, pesquisa), empresa e os números do dia (preço por
      milhão de tokens, nota em índice independente). Dado anotado na hora vale
      mais que dado reconstruído depois
- [ ] **C4b. Teto de 90 dias na lista do prompt** — quando passar de ~30 KB,
      por volta de janeiro de 2027
- [ ] C5 trimestre e ano (dez/26) · C6 "há um ano" no prompt (ago/27) · C7
      linha do tempo da IA, projeto paralelo do acervo

## Fase 3 — independência do Mac

- [ ] **Piloto no Claude Code na nuvem** — desenho no
      [ADR 0009](docs/decisions/0009-piloto-na-nuvem.md) (04/10): rotina às
      04:00, antes do Mac, num ramo `piloto` refeito a cada dia da `main`,
      publicando num bucket de testes; uma semana em paralelo, comparando
      roteiro, custo e horário. O crédito da nuvem não paga a rotina, que sai
      do Max. P0 (credencial da AWS que não é a raiz) feito em 04/10; o resto
      parado desde então:
      - [ ] **P1 — o pipeline local passa a comitar e enviar** o que produz
            (lista fechada de caminhos), com teste e ensaio
      - [ ] **P2 — bucket `campscast-piloto`** e usuário que só grava nele
      - [ ] **P3 — ajustes de código:** `tts.py` com credencial gerenciada,
            `BASE_URL` no `publish.py`, perfil `piloto`, `compara_piloto.py`
      - [ ] **P4 — ambiente na nuvem** (autor): rede aberta (a padrão barra
            quase todas as fontes), credencial da ElevenLabs em `xi-api-key`,
            variáveis do bucket de testes, proteção da `main`
      - [ ] **P5 — primeira execução manual na nuvem:** testar a rede e se o
            `claude -p` funciona dentro da sessão
      - [ ] **P6 — uma semana de rotina** e comparação diária. Tem de ir junto:
            o passo de resumos da memória e o relatório de sexta
- [ ] **Onde rodar sem o Mac do Fernando Campilho** — AWS (plano B no ADR
      0009: EventBridge, Fargate, Bedrock), Mac mini do irmão ou Mac mini
      próprio, se o piloto na nuvem não resolver. Avaliação no `PROJETO.md`.
      **Docker:** avaliado em 05/12 para isolar o Mac, como o CampsVerso fez
      com a máquina dos decks, e não vale aqui. No Mac, ele é a VM do colima,
      a mesma do CampsVerso (Homebrew, 8 GiB), que teria de subir antes das
      05:00. O `prazo.py`, o `pmset` do registro, o `caffeinate` e o aviso
      são do macOS, e os 212 testes contam com a máquina. O que precisava de
      isolamento cabe em duas pastas só leitura (CLI e Python). Passa a
      valer junto com o Fargate, onde o contêiner é o próprio jeito de rodar
      o programa: o Claude Code de Linux é outro binário, então ele passaria
      uma semana na sombra.

## Fase 3 — formato do episódio

- [ ] **Siglas em inglês e "Gemini"** — o v4 leu "MIT" como sigla em
      português (30/10). Ele não tem marcação de idioma, mas a documentação diz
      que entende fonética IPA entre barras (`/ɛm aɪ ˈtiː/`). Teste no padrão
      do "Anthropic": as mesmas frases reais com IPA e duas grafias, o autor
      conta os acertos (uns 2 a 3 mil créditos). No mesmo áudio, "Gêmini"
      (saiu "Geminí" uma vez em quatro em 10/10). Se o IPA funcionar, testar o
      "IA" de volta como sigla. Em outubro também saíram METR (16 vezes),
      NIST, FTC e SEC
- [ ] **Repetição de nomes no roteiro** — "Anthropic" 7 a 16 vezes por
      episódio na semana de 12/10; 3 a 9 na de 26/10. Ideia: o
      `confere_roteiro.py` conta nomes por pauta e registra, e o prompt orienta
      a variar depois da primeira menção ("a empresa", "ela"), sem perder
      clareza quando duas empresas estão na mesma frase
- [ ] **Ficha técnica do encerramento** — está longa (~85 palavras, uns 35 s)
      e pode cansar quem ouve todo dia; o "cinco delas fechadas para mim" pode
      sair do ar. Em 30/10: 16% das leituras falham, quase todas com 403 de
      sites que nunca abrem; a OpenAI passou a ser lida pelo feed e pelas
      outras portas dela (ver `docs/aprendizados.md`, "O `robots.txt` da
      OpenAI libera; a portaria barra"). Decidir depois da medição de 06/11
- [ ] **Regravação da voz com o MV7+** — decidir. Medido em 18/10 (A1, modo
      Padrão do macOS): S/R de 54 dB contra 34 do iPhone, no mesmo quarto
      (`docs/benchmarks-audio.md`). A ElevenLabs recomenda de uma a três horas
      de áudio; a de setembro teve uns 28 minutos. Na gravação, subir o ganho
      uns 3 dB (fala entre −23 e −18 dB RMS, pico até −3). A vaga de clone
      profissional é uma só: apagar a voz atual derruba o episódio do dia
      seguinte até o treino terminar — fazer numa sexta, depois do episódio.
      A queixa dos ouvintes era o ritmo; o v4 já lê uns 4% mais rápido, então
      vale perguntar de novo antes de regravar
      - [ ] `check_recording.py` avisar quando o piso sair abaixo de −96 dBFS
            ("processamento, não sala"), como o Isolamento de Voz do macOS
- [ ] **Capítulos no Spotify** — o Spotify Web marca onde cada pauta começa,
      com um título por trecho, e é ele que gera. Conferir na documentação do
      Spotify for Creators de onde vêm e se dá para controlar. Para a chamada
      de seguir virar capítulo próprio: narrar cada parte do roteiro numa
      requisição separada e escrever as marcas de tempo na descrição
- [ ] **Chamada para seguir mais destacada** — no ar, sai colada no fim da
      primeira pauta e passa muito rápido. Pausa maior antes e depois, e rever
      a orientação do texto; a pausa pode vir do mesmo mecanismo dos capítulos
- [ ] **Capa própria por episódio** — **o teste deu certo em 19/11: o Spotify
      lê a capa do feed**, e a Apple também (carro, Android, iPhone; ver
      `docs/aprendizados.md`).
      **Decidido pelo autor em 19/11: capa do dia em verde**, a cor da marca,
      com número e data; no app do Spotify a miniatura do programa vira a do
      episódio mais novo, então ela tem de ser a identidade de sempre.
      **Feito em 20/11: `scripts/capa.py`**, sem modelo e sem dependência
      (PNG de 1400 px, 273 KB, meio segundo), com as medidas da capa
      original: grade de 12 px, linhas de varredura a cada ~11,7 px, dois
      brilhos. O orquestrador chama antes do `publish.py`; se falhar, o
      episódio sai com a capa do programa. Primeira no ar: episódio 59, de
      segunda 23/11 — conferir no Spotify e na Apple. Os episódios antigos
      ficam sem capa própria, por decisão do autor em 20/11: a capa começa
      no 59 e evolui daqui para a frente.
      **Ideia: cor própria para edição especial.** O âmbar do teste destacou o
      episódio na lista. Guardar uma cor diferente para um episódio que não é
      o diário comum, como um resumo da semana no sábado, se ele vier a
      existir.
      No carro, a capa aparece grande, e até 18/11 era a mesma em todos.
      Ideia: uma imagem por dia a partir da manchete, com a
      identidade da capa atual, medindo o custo. É o trabalho do Artista, que
      o estúdio já anuncia como "em breve".
      **Teste no ar na quinta 19/11** (sexta é feriado, sem episódio): a
      imagem já está em `assets/capas/`, e a execução das 5h publica com ela.
      Exigiu `capas/*` na policy de leitura pública do bucket (`s3.py
      --print-policy`), colada à mão no console. O `publish.py` põe
      `<itunes:image>` no episódio que tiver `assets/capas/AAAA-MM-DD.jpg`
      (sobe em `capas/`); sem o arquivo, nada muda. A imagem de teste é
      âmbar, "ep. 58 · 19/11", feita com o Chrome sem janela a partir do
      `teste-2026-11-19.html` ao lado. Na quinta: conferir o item no feed;
      o autor olha no Spotify (carro e celular) e na Apple, de novo à tarde,
      porque o Spotify demora a reler o feed. O painel do Spotify for Creators já respondeu em 18/11: não
      dá para editar episódio que vem por RSS (o menu só tem clip, vídeo e
      compartilhar), então só o feed pode mudar a capa. Resultado em
      `docs/aprendizados.md`

## Fase 3 — feedback e site

- [ ] **Site, beta 1: capa e estúdio** — **no ar desde 02/11** em
      campscast.com.br ([docs/site.md](docs/site.md), v3). Desde 04/11 o
      `run_episode.sh` atualiza os dados e sobe o site no fim de cada
      episódio publicado; falha vira AVISO no log, sem derrubar o episódio
      (conferido de 04 a 06/11).
      Falta: decidir o que o estúdio mostra quando a gravação falha (hoje fica
      a anterior e, depois das 08:00, "atrasado"). O "Ler o roteiro" e o log
      de pesquisa davam 404 até o commit da noite (03/11); decidido no mesmo
      dia: cópia no próprio site (`scripts/paginas.py`), sem push automático.
      Opcional: preencher o "Default root object" (`index.html`) na
      distribuição, redundante com a função
- [ ] **Estúdio em miniatura, ao vivo no site** — no CampsVerso
      (`~/CampsVerso`, github.com/campilho/campsverso), projeto à parte e em
      andamento; em 30/10 ainda não fala do CampsCast. Protótipo "Estudio
      Podcast 3D" no Claude Design: Jornalista, Editor, Locutor (cabine "ON
      AIR"), Artista e Zelador; quadro "Pauta do dia", balão de pensamento,
      relógio, barra "Episódio de amanhã", custo e tokens do dia. **O que cabe
      a este repositório:** o contrato de dados que o estúdio lê, agora
      `campscast.estudio/1` ([docs/site.md](docs/site.md), "Os dados"): o
      mesmo arquivo alimenta o protótipo 2D e, depois, o estúdio 3D. Falta o
      `ao-vivo.json` durante a gravação (S6)
- [ ] **Sugestões de tema dos ouvintes** — depois do site e do formulário: a
      sugestão entra em `memoria/temas-sugeridos.md` com "por ouvinte", e o
      autor decide como decide as do agente
- Vídeos e regravação da voz: ver Fase 3 no `PROJETO.md`

## Recorrente

- [ ] **Toda sexta — estatísticas da semana:** execução e custo
      (`registro.py mostra`), audiência no Spotify pela extensão do Chrome
      (anotada em `privado/audiencia.md`) e o relatório do autor
- [ ] **Relatório semanal do autor** — sai sozinho no último episódio da
      semana; o vigia avisa no celular. Decidir as pendências com `/relatorio`
- [ ] **Relatório mensal de audiência** — primeiro fim de semana do mês, em
      `privado/audiencia.md`: plays por dia do mês, tela principal
      (seguidores) e tabela de episódios, lidas pela extensão Claude in Chrome,
      sem baixar arquivo (desde 14/11, os plays por dia saem do gráfico do
      painel, num período personalizado; a soma confere com o total). Junto, a
      revisão de custos do ADR 0007 pelo registro, as faturas do mês e uma
      olhada no Apple Podcasts Connect (Análise e relatórios). A extensão
      **não** se usa no LinkedIn, cujos termos proíbem automação. Próximo:
      novembro, em 05–06/12
- [ ] **Apagar sugestões com mais de 12 meses** — é o prazo da página de
      privacidade. Até o formulário (S4), as sugestões chegam por e-mail ao
      `contato@`, encaminhado ao Gmail do autor: no relatório mensal de
      audiência, apagar as de mais de um ano; as primeiras vencem em 11/2027.
      Com o formulário, uma regra de ciclo de vida no bucket privado apaga
      sozinha em 365 dias
- [ ] **A cada 30 dias — olhar a versão do Claude Code da produção.** Ele
      troca de versão quase todo dia (em 05/12: produção 2.1.326, estável
      2.1.332, última 2.1.337), e trocas já mudaram coisas sem aviso. Desde
      05/12 o relatório de sexta lembra sozinho quando a produção passa 30
      dias na mesma versão, contando pelo registro (`relatorio.py`, com teste).
      Atualizar é decisão do autor, uma mudança por vez, passando pela sombra;
      desde 05/12, pasta nova em `~/CampsCast-cli/` e o link apontando para
      ela, sem `sudo` ([setup](docs/setup-macos.md#um-claude-code-só-do-campscast)).
      A primeira vez cai em 30/12
- [ ] O painel do Spotify for Creators tem um **"Programa sem título"** vazio,
      e é ele que abre primeiro. Apagar, se não tiver uso

## Operação

- [ ] **Gmail pessoal visível no DNS** — o TXT do Forward Email
      (`forward-email=contato:…`) traz o endereço do Gmail por extenso, e
      `dig TXT campscast.com.br` mostra para qualquer um (medido em 02/11). O
      site vai convidar a escrever para o `contato@`, então vale esconder
      antes de divulgar: o Forward Email cifra o valor desse TXT de graça
      (forwardemail.net/en/encrypt, conferido em 15/11), e aí é trocar a linha
      `forward-email=` no Route 53, sem mexer no SPF nem nos MX. Preferir isso
      a encaminhar para o Gmail do CampsCast: a senha de app daquela conta
      está no `.env` e abre a caixa, e as sugestões de ouvintes iriam parar lá.
      Anotação do encaminhamento em `privado/email-contato.md`

- [ ] **Sem rede, conferir a repescagem de verdade** — desde 28/10 a execução
      sem rede sai com erro no primeiro despertar depois de 60 s. Não medido:
      se a repescagem das 06:00 roda depois disso. O `man launchd.plist` diz
      que horário perdido com o Mac dormindo roda no próximo despertar, mas não
      diz o que acontece com o horário que passou enquanto o job rodava.
      Conferir no log da próxima vez que faltar rede
- [ ] **Agente preso na API** — em 28/10 o `claude -p` passou 1h35 tentando a
      API sem rede antes de desistir. Um teto de tempo para a etapa (a pesquisa
      mais longa no registro levou 19 min 50 s, em 16/09) cortaria isso;
      decidir o teto olhando o registro, não no chute
- [ ] **Antes da próxima viagem:** `claude setup-token` para um token longo;
      Remote Control ligado na sessão do app; Mac na tomada, tampa aberta
- [x] **E-mail de aviso pelo SMTP** (15/11) — um Gmail só do CampsCast envia,
      com senha de app; o Gmail do autor só recebe e não guarda credencial no
      `.env`. Teste pelo `notify.py` chegou. Se a senha vazar, revoga-se só
      ela, numa caixa que não guarda nada além dos avisos
- [ ] (ideia) **Detectar sozinho a troca de modelo ou de voz** e gerar a
      novidade — exige gravar os modelos usados no front-matter

## Datas fixas

- [ ] **24/12/2026 — renovar a chave de API `chave-campscast`**, que vence em
      31/12 às 23:00; último aviso em 30/12. Console da Anthropic, e trocar o
      valor de `ANTHROPIC_API_KEY_VERIFICADOR` no `.env`. Os dois avisos saem
      no relatório semanal (`config/lembretes.json`)
- [ ] **03/01/2027 — Apple Podcasts: sem nenhum acesso, sair** (ver Divulgação)
- [ ] **Janeiro de 2027 — o Fable 5.2 no lugar do Opus 5.5, uma semana em
      sombra** (decisão do autor em 05/12), depois que o 1.5 assentar e fora
      das festas. Seria o Editor 2.0 (modelo novo leva número grande), com o
      mesmo prompt e o verificador nos dois roteiros. O que medir: erros e
      paráfrase, custo (o Fable custa o dobro na entrada e na saída e o mesmo
      no cache lido; com os tokens de 04/12, uns US$ 8 contra 5,06 por dia),
      duração e o teto semanal do Fable no Max, que é à parte. Dois cuidados:
      o Fable continua lendo as páginas pelo resumo do Haiku 5.5, então o
      erro que nasce no resumo não muda; e a orientação da Anthropic diz que
      prompt escrito para modelo anterior costuma ser prescritivo demais para
      ele, o que pode pedir uma segunda variante com o prompt enxuto, em fila
- [ ] **05/08/2027 — renovar `campscast.com.br`** no registro.br (R$ 40 por
      ano), um mês antes do vencimento em 05/09/2027
- [ ] **Até 05/08/2027 — decidir o `campscast.com`**, que não é usado e renova
      sozinho na GoDaddy em 05/09/2027 por R$ 174,98: redirecionar para o
      `.com.br` ou desligar a renovação
- ElevenLabs renova todo dia 23, no plano Creator mensal. O anual fica para
  depois das próximas fases, que podem mudar o consumo

## Divulgação

- [ ] **O Divulgador** ([plano](docs/plano-divulgador.md),
      [ADR 0014](docs/decisions/0014-o-divulgador.md)) — escrito em 15/11, com
      a suíte verde. Ensaio em 15/11: US$ 0,83, +1 ponto na semana do Max,
      conferência ok (ADR 0014). O login que falhou era o token do `.env` que
      o script não passava; corrigido. Post às terças, 12:00. Agendamento
      instalado e e-mail configurado em 15/11. Falta: a primeira pauta, no
      sábado 21/11. Depois de cada domingo:
      `python3 scripts/divulga.py --marca agendado --minutos N`
- [ ] **Post sobre a memória** — ver a semana de 02/11. Rascunhos e regras em
      `privado/divulgacao.md`
- [ ] **Apple Podcasts: divulgar ou sair** — o foco é o Spotify. Se até
      03/01/2027 não houver nenhum acesso por lá, tirar o programa da Apple. Se
      ficar, corrigir a frequência que a Apple mostra ("duas vezes por
      semana") e a página Podcasts do Connect, que aparece vazia

## Feito em novembro

- **14/11:** relatório de audiência de outubro em `privado/audiencia.md` e
  revisão de custos de outubro no
  [ADR 0007](docs/decisions/0007-custo-por-episodio.md) (US$ 100,13 a preço de
  API em 21 episódios). Linha do Jornalista 1.x arquivada pelo autor: nenhuma
  versão baixou o custo sem perder pauta (1.2 a US$ 5,98 contra 5,05 do modo
  direto; o resumidor no Haiku 5.5 barateou, mas perdeu o RSA). O código fica,
  desligado (`JORNALISTA=1`); o tema dos agentes especialistas segue em "Fase 3
  — vários agentes". O crédito promocional da nuvem expirou em 05/11 sem uso
- **13/11:** Editor 1.1 no repositório, valendo a partir de 16/11 (o episódio
  de 13/11, sexta, ainda saiu no 1.0); varredura por feeds em sombra
- **12/11:** fase 0 da varredura (inventário de feeds e teste com o passado);
  ensaio do Editor 1.1 com o texto apertado
- **08/11:** leitura de páginas fixada no WebFetch depois do experimento da
  Anthropic ([ADR 0013](docs/decisions/0013-leitura-de-paginas.md)); ficha de
  versão dos agentes (`config/agentes.json`)
- **04/11:** site atualizado pelo orquestrador no fim do episódio; roteiro e
  log de pesquisa com cópia no próprio site
- **08/11, conferência da semana 45:** sem aviso de "IA" dobrada nem de
  assunto curto; páginas fechadas de 16% (26 a 30/10) para 9,5% (03 a 06/11),
  pela conta do próprio agente; episódios de 1.335 a 1.466 palavras, 8:44 a
  9:21. O log de pesquisa traz "Páginas lidas" e "Escolhas" nos quatro dias,
  com 16 a 19 mil caracteres (17,6 mil em 30/10). F-004 estendido até 15/12:
  o contrato de oito semanas venceu em 04/11 sem publicação da METR

## Feito em outubro

- **03/10 — abertura da Fase 3:** memória A, B, C1 e C4a, sugestões de tema e
  relatório do autor ([ADR 0008](docs/decisions/0008-memoria-em-camadas.md));
  smoke test numa cópia do repositório; episódio às 05:00, repescagem às 06:00
  e 07:00, vigia às 07:30. Fase 2 concluída no mesmo dia (PROJETO.md)
- **10/10:** relatório de sexta com o episódio do próprio dia
- **18/10:** "Anthrópic" no `pronuncia.json`; MV7+ medido
  (`docs/benchmarks-audio.md`)
- **25/10:** linha de base dos fatos, 7,9% de erro, todos leves, US$ 149 do
  crédito ([ADR 0010](docs/decisions/0010-redacao-com-varios-agentes.md));
  fios com teto de 40 e expiração; temas T-09 e T-10
- **26/10:** narração no Eleven v4
  ([ADR 0011](docs/decisions/0011-narracao-no-eleven-v4.md)); "IA" por
  extenso no áudio desde 27/10; ritmo remedido para 159 ppm em 30/10
- **28/10:** sem rede, o orquestrador para de cara
- **30/10:** abertura sem "IA" dobrada e transições sem "o terceiro assunto é
  curto", com contadores na conferência do roteiro; fonte fechada lida por
  outra porta da própria fonte (feed da OpenAI, `outras_portas`, cópia do
  arquivo público) antes da imprensa
