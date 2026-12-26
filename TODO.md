# TODO

Lista curta do que está em cima da mesa. O planejamento de longo prazo vive em
[PROJETO.md](PROJETO.md); o que já foi feito, no git, nos ADRs e em
[docs/aprendizados.md](docs/aprendizados.md). Atualizada em 25/12/2026; em 19/12
os itens prontos saíram da lista: o texto inteiro deles, com as medidas, está em
`git show 102cbea:TODO.md`.

## Agora

- [ ] **Verificador: acompanhar a taxa do Editor 1.5** — em duas semanas, 21
      erros em 241 (8,7%), contra 9 em 158 do 1.3 (5,7%). A diferença ainda cabe
      no acaso (Fisher, p = 0,33), e nenhum dos 21 foi grave.
- [ ] **Divulgação: um post a cada duas semanas até março** (decisão do autor,
      26/12; era um por mês). O Divulgador manda a pauta todo sábado, e o autor
      lê e decide. **Próximos:** 29/12, se o autor quiser (os temas que
      incharam), 12/01 (Opus 5.6) e 28/01 (episódio 100, uma quinta: o lembrete
      automático só roda na terça). As semanas 48, 49 e 50 estão sem marca
      (`divulga.py --semana 2026-W49 --marca sem-post`).
- [ ] **[Divulgador 2.0](docs/plano-divulgador-2.md)** — links rastreáveis por
      canal, um canal por vez a partir de 05/01. Revisto em 26/12: meta, radar
      semanal, respostas das IAs e dois testes pagos. A contagem do `?de=`, o
      termômetro em sombra e o mapa do site estão no ar.
      - [x] Ajustes do site para as IAs (26/12): título e descrição das
            páginas e texto da capa ([site](docs/site.md))
      - [ ] Construir, uma peça por vez: radar em sombra, gerador de story,
            tabela de ações, medição das IAs, prompt
      - [ ] Ler o termômetro: quatro semanas gravadas em `logs/termometro-*.md`
            (27/11 a 18/12); a leitura era para 14/12
      - [ ] Relatório de dezembro (início de janeiro): o Search Console de
            novo. O `/estudio/?replay=1` já saiu do índice (visto em 26/12)
      - [ ] Se o `www` aparecer no Search Console como cópia: a função do
            CloudFront redireciona o `www` para o domínio sem `www`
- [ ] **Varredura por feeds (H2), em sombra desde 13/11** —
      [plano](docs/plano-varredura-por-feeds.md). Na primeira semana, 9 das 15
      pautas do ar estavam na lista; as fontes foram acertadas em 20/11. Falta
      fechar a conta das semanas seguintes, que seguem gravadas em
      `logs/varredura-*.md`, e o ensaio de um Editor com a lista no prompt.
- [ ] **Crescer fora da rede do autor** — pedido do autor em 20/11. A medida
      está em `privado/audiencia.md`: a busca do Spotify é a maior porta de
      entrada. O título que abre com o nome procurado (Editor 1.5) está no ar
      desde 14/12; medir pelas impressões por episódio em 7 dias
      ([plano](docs/plano-editor-1-5.md)).
- [ ] **O Kaspersky do Mac** (`kavd`) chegou a ~150% de CPU em 03/12, e a suíte
      levou 18 minutos, contra 2 min 31 s em 19/12. Exclusão de pasta: decisão
      do autor; se vier, a cópia da suíte pode passar a nascer numa pasta só
      (`~/CampsCast-ensaios/`), para a exclusão ser estreita.

## Fase 3 — onde está

Critério de saída (PROJETO.md): dez dias úteis seguidos sem o Mac ligado,
formulário no ar com as sugestões chegando ao agente, e site novo publicado.
Em 19/12: o site está no ar desde 02/11 (beta 1); o formulário e a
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
- [ ] **V1. O Verificador na ficha** — no ar desde 14/12, registrando sem
      bloquear; falta, quando o autor quiser, entrar em `config/agentes.json`,
      o que o põe no `elenco.json` do site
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
expiração em 30 dias (25/10). Temas: 11 de 15 desde 19/12.

- [ ] **C2. Resumos semanais** — não começou. Passo depois da publicação,
      `prompts/memoria.md`, `confere_resumo.py` e carga das semanas desde
      24/08. Medir junto se 4 resumos permitem ler 3 roteiros na íntegra em vez
      de 5. Ler os primeiros resumos antes de o agente passar a usá-los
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
- [ ] **Regravação da voz com o MV7+** — o autor começa a gravar em dezembro,
      com meta de mais de 2 horas (19/12). A de setembro teve uns 28 minutos; a
      ElevenLabs pede 30 no mínimo e "closer to 2+ hours", em partes de ~30 min
      ([guia](docs/gravacao-voz.md)). Medido em 18/10 (modo Padrão do macOS):
      S/R de 54 dB contra 34 do iPhone, no mesmo quarto
      (`docs/benchmarks-audio.md`). Subir o ganho uns 3 dB (fala entre −23 e
      −18 dB RMS, pico até −3) e não misturar com a gravação antiga. A vaga de
      clone profissional é uma só, e trocar derruba o episódio do dia seguinte
      até o treino terminar: fazer na folga de 24/12 a 03/01, e só com as 2
      horas já medidas e aprovadas; senão, depois do episódio 100. Trocou a voz,
      remedir o ritmo (`calibrate_pace.py`)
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
- [ ] **Capa própria por episódio** — no ar desde o episódio 59 (23/11), a capa
      do dia em verde, com número e data (`scripts/capa.py`). Duas ideias
      guardadas:
      - [ ] **cor própria para edição especial:** o âmbar do teste de 19/11
            destacou o episódio na lista
      - [ ] **uma imagem por dia a partir da manchete**, com a identidade da
            capa atual e o custo medido: o trabalho do Artista, que o estúdio
            já anuncia como "em breve"

## Fase 3 — feedback e site

- [ ] **Site, beta 1: capa e estúdio** — no ar desde 02/11, atualizado no fim
      de cada episódio ([docs/site.md](docs/site.md)). Falta decidir o que o
      estúdio mostra quando a gravação falha (hoje fica a anterior e, depois das
      08:00, "atrasado"). Opcional: o "Default root object" (`index.html`) na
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
      dezembro, em 02–03/01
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
      A primeira vez vai junto com o Opus 5.6, em 04/01, porque só a partir
      da 2.1.354 o CLI o conhece
      ([plano](docs/plano-editor-2-0.md#por-que-o-cli-muda-junto))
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
- [ ] **Antes da próxima viagem:** `claude setup-token` para um token longo;
      Remote Control ligado na sessão do app; Mac na tomada, tampa aberta
- [ ] (ideia) **Detectar sozinho a troca de modelo ou de voz** e gerar a
      novidade — exige gravar os modelos usados no front-matter

## Datas fixas

- [ ] **23/06/2027 — renovar a chave de API `chave-campscast-2027-01`**, que
      vence em 01/07 às 00:00; último aviso em 30/06. Console da Anthropic, e
      trocar o valor de `ANTHROPIC_API_KEY_VERIFICADOR` no `.env`. Os dois
      avisos saem no relatório semanal (`config/lembretes.json`). A anterior,
      `chave-campscast`, foi desativada pelo autor em 26/12/2026
- [ ] **24/12 a 03/01 — folga de fim de ano.** Último episódio em 23/12 (o 81, se
      nenhum dia falhar), que anuncia a volta; o 82 sai em **04/01/2027**. Datas em
      `config/schedule.json`, anúncios em `config/novidades.json`, e o vigia na
      nuvem com as mesmas datas na instrução dele.
  - [ ] **04/01:** o log diz "Janela: 2026-12-23 → 2027-01-03 (12 dia(s))", sem
        aviso de truncada; a maior até aqui tinha 5 dias, então olhar também a
        duração da pesquisa (prazo de 45 min) e o que o agente deixou de fora
  - [ ] **04/01:** `acessos_site.py --mostra` tem todos os dias da folga
- [ ] **04/01/2027 — Editor 2.0, o Claude Opus 5.6, no episódio 82** — o plano, os
      ensaios e quando desistir estão em
      [docs/plano-editor-2-0.md](docs/plano-editor-2-0.md)
  - [x] ensaios de 25/11, 17, 21 e 23/12: feitos em 25/12, metade do tempo e
        do custo do 5.5, erros empatados (4 em 92 contra 3 em 93)
  - [x] instalar o Claude Code 2.1.358 em `~/CampsCast-cli/`, sem mexer no
        link: feito em 25/12
  - [x] o autor lê dois roteiros do 5.6: lidos em 26/12, aprovados
  - [x] renovar a chave que confere os ensaios: feito em 26/12, a nova vale
        até 01/07/2027 e respondeu nos dois modelos (Opus 5.5 e 5.6)
  - [x] memória e ressalva sem anúncio ("A memória do programa.", "Ressalvas."),
        pedido do autor: a regra passou em dois ensaios em 26/12, de 10 anúncios
        para nenhum; entra no prompt junto com o modelo
  - [ ] 30/12: ensaio com janela de oito dias, já com a regra e a METR
  - [ ] 03/01, 20:30: o ensaio dos 12 dias, e a decisão até 22:00
  - [x] o feed da METR na varredura, que passou de 6 MB em 23/12 e ficou de
        fora: limite de 20 MB desde 26/12
  - [ ] METR no `sources.yaml` (a página inicial dela): o ensaio de 26/12 achou
        a manchete de 23/12 que o 5.6 tinha perdido duas vezes; está nos ensaios
        de 30/12 e 03/01 e entra junto com o modelo, se ele for aprovado
- [ ] **03/01/2027 — Apple Podcasts: sem nenhum acesso, sair** (ver Divulgação)
- [ ] **28/01/2027 — episódio 100**, se nenhum dia falhar: um especial, feito
      antes e publicado às 05:00. Plano em `privado/`
- [ ] **Depois do Opus 5.6 assentar — o Fable 5.2, uma semana em sombra**
      (decisão do autor em 05/12, então contra o Opus 5.5). Se fosse ao ar,
      seria o Editor 3.0 (modelo novo leva número grande), com o mesmo prompt
      e o verificador nos dois roteiros. O que medir: erros e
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

- [ ] **Apple Podcasts: divulgar ou sair** — o foco é o Spotify. Se até
      03/01/2027 não houver nenhum acesso por lá, tirar o programa da Apple. Se
      ficar, corrigir a frequência que a Apple mostra ("duas vezes por
      semana") e a página Podcasts do Connect, que aparece vazia

## Feito em dezembro

- **21 a 23/12:** a última semana do ano, três episódios de primeira, já no
  Python só do CampsCast; o de 23/12 anunciou a volta na abertura e na
  despedida, e o aviso de férias entrou no site em 24/12. Os estados dos temas
  não voltaram a inchar: o maior tem 802 bytes, para um teto de 1.200
- **19/12:** o Python só do CampsCast (3.13.9, só leitura, em `~/CampsCast-cli/`)
  à frente no PATH dos três agendamentos; teto de 15 temas, o T-11, os estados
  dos temas enxutos e o aviso acima de 1.200 bytes
  ([ADR 0008](docs/decisions/0008-memoria-em-camadas.md)); esta limpeza
- **14/12:** Editor 1.5, o título que abre com o nome procurado
  ([editor](docs/editor.md)): na primeira semana, os cinco abriram, quatro com a
  manchete. E o **Verificador diário** (`VERIFICADOR=1`), no fim de cada dia que
  termina bem, no Max, com os roteiros antigos para conferir a memória
- **05/12:** o Claude Code da produção é só do CampsCast
  ([setup](docs/setup-macos.md#um-claude-code-só-do-campscast)); o Editor 1.4
  arquivado depois de uma semana de sombra; de onde vêm os erros do verificador
  (11 de 18 no roteiro, 6 no resumo do Haiku 5.5); teto do `fios.md` em 50 KB;
  relatório de audiência de novembro
- **03/12:** lista de todos os roteiros e `canonical` no site, para os buscadores

## Feito em novembro

- **30/11 a 04/12:** Editor 1.3, CLI 2.1.326 e Haiku 5.5 na produção: cinco
  episódios sem repescagem nem subagente, US$ 27,17 a preço de API, 8 erros em
  131 pela sombra
- **29/11:** sitemap e `robots.txt`, domínio no Search Console, `?de=` contado
- **23 a 27/11:** Editor 1.2 na produção, e a sombra do dia medindo uma variante
  por vez ([aprendizados](docs/aprendizados.md)). A precisão do roteiro virou as
  regras de certeza e de causa do 1.2 e do 1.3 ([editor](docs/editor.md))
- **20/11:** os acessos ao site, contados pelos registros do CloudFront; a capa
  do dia; quanto do Max cada episódio gasta ([custos](docs/custos.md))
- **17/11:** o post sobre a memória
- **15/11:** o Divulgador ([ADR 0014](docs/decisions/0014-o-divulgador.md)), com
  pauta todo sábado desde 21/11, e o e-mail de aviso por um Gmail só do CampsCast
- **14/11:** ensaio do Verificador V1 pela API: o Sonnet concordava com o
  roteiro, e o Opus ficou
- **01/11:** `scripts/ensaio.sh`, um dia passado rodado numa cópia
- **Prazo do agente** (`scripts/prazo.py`, 45 min): o agente preso na API de
  28/10 não se repete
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
