# O Editor, versão a versão

O Editor é o agente principal do CampsCast (`prompts/master.md`). Ele lê a
memória, pesquisa, escolhe as pautas e escreve o roteiro e o log. Este arquivo
conta como ele chegou à versão de hoje: o que mudou em cada versão, por quê e o
que se mediu.

O registro oficial é a ficha, em `config/agentes.json`. Ela guarda a impressão
digital do prompt, o modelo, as ferramentas, o que mudou e o que se mediu, e a
suíte falha se o prompt mudar sem ela. Para ver a ficha legível:
`python3 scripts/agentes.py mostra`. Este texto é o resumo para gente; quando
ele e a ficha discordarem, vale a ficha.

## A regra do jogo

Uma mudança por vez. Cada versão nova é ensaiada contra a anterior em dias
passados (`scripts/ensaio.sh`) antes de ir ao ar, e depois fica uma semana na
produção antes de alguém tocar no prompt de novo. Número pequeno (1.1) é
instrução; número grande (2.0) é ferramenta, modelo ou papel.

## Linha do tempo

| Versão | No ar desde | Em uma frase | Por que veio |
|---|---|---|---|
| antes | 24/08 | 14 mudanças no prompt sem número | o programa nascendo |
| 1.0 | 08/11 (prompt de 02/11) | a primeira com ficha; a leitura de páginas fica no próprio agente | a Anthropic trocou a leitura por um subagente sem aviso |
| 1.1 | 16/11 | fonte oficial fechada entra pela cobertura de três veículos; reportagem não | o RSA do DeepMind, que só se lia pela imprensa |
| 1.2 | 23/11 | a certeza é a da fonte, com a frase da fonte ao lado da do roteiro | o verificador achou que metade dos erros era paráfrase |
| 1.3 | 30/11 | fato de cobertura só de veículo com texto próprio, dito pelo nome; "porque" só quando a fonte liga | newsletter dando fato em 16/11 e o "porque" que sobrou no ensaio do 1.2 |
| 1.4 | não foi ao ar (arquivado em 05/12) | a história da véspera só volta, e só abre, com fato novo | Riemann abrindo dois dias seguidos; na semana de sombra, sem ganho e com mais paráfrase |
| 1.5 | 14/12 | o título abre com o nome que alguém digitaria na busca | a Busca é a maior porta do Spotify, e as listas cortam o título em uns 40 caracteres |

### Antes da ficha (24/08 a 02/11)

O prompt mudou 14 vezes no git (`git log -- prompts/master.md`), sem número
de versão. Por exemplo: em 30/10, ler fonte fechada por outra porta da própria
fonte antes da imprensa; em 31/10, o log com nota por página e as escolhas.

### 1.0: a versão de partida (ficha em 08/11)

- **O que é:** o prompt como estava desde 02/11. O primeiro episódio com ele
  foi o nº 46, de 03/11.
- **O que fixou:** o agente lê as páginas com o WebFetch dele mesmo
  (`CLAUDE_CODE_WEB_FETCH_AGENT=0`). De 05 a 08/11, um experimento da Anthropic
  tinha passado a leitura para um subagente sem aviso
  ([ADR 0013](decisions/0013-leitura-de-paginas.md)).
- **Medido:** US$ 4,98 e 5,25 por episódio em 03 e 04/11.
- **O que ficou de lição:** sem versão não dá para comparar. A ficha nasceu
  para que cada mudança tenha nome, data e medida.

### 1.1: quando a fonte oficial fecha (desde 16/11)

- **Por que:** em 09/11 o anúncio do RSA do DeepMind estava num post do X que
  recusou a leitura, e a notícia só se lia por cinco coberturas. A regra
  antiga não dizia o que fazer.
- **O que mudou:** publicação oficial fechada por todas as portas (a página,
  outra porta da fonte, a cópia do arquivo) entra pela cobertura de pelo
  menos três veículos de texto próprio, dito no ar. Newsletter, agregador e
  texto de agência repetido não contam. Reportagem de jornal não é publicação
  oficial.
- **Ensaio (09/11, rodado em 12/11):** US$ 6,25 contra 7,88 da 1.0, 14,0
  contra 15,7 min. Descartou quatro furos de reportagem, usou a porta da
  cobertura em três publicações fechadas e achou o RSA, que o primeiro texto
  da regra tinha perdido. O primeiro texto aplicava a regra a uma reportagem
  do New York Times; o escopo foi acertado antes de ir ao ar.
- **Produção (eps. 55 a 58):** US$ 5,08 por episódio. Abertas à mão, as três
  páginas da OpenAI que deram 403 ao agente bateram número a número com o que
  foi ao ar.
- **O que ficou de lição:** em 16/11 uma fala e três revisores vieram de
  newsletter, numa pauta que tinha outra fonte primária. Estava certo, mas por
  sorte: a proibição só valia dentro da porta da cobertura. Isso vai para o
  1.3.

### 1.2: a certeza é a da fonte (desde 23/11)

- **Por que:** o Verificador V1 (14/11, `verificacao/v1/resumo.md`) conferiu os
  episódios 41 a 46 e achou 11,3% de erro, contra 5,9% da linha de base.
  Metade dos erros era o mesmo: o roteiro tirava o "appeared", o "could", o
  "as many as" da fonte, ou trocava a medida por uma vizinha.
- **O que mudou:** o roteiro diz com a mesma certeza que a fonte, e arredondar
  é dizer "cerca de". O passo novo é a "Conferência da certeza" no log: para
  cada número e cada afirmação central, a frase do roteiro ao lado da frase da
  fonte.
- **Ensaio (eps. 41 a 46, 20 e 21/11, verificador nos doze roteiros):**

  | | 1.1 | 1.2 |
  |---|---|---|
  | Erros por afirmação verificável | 12,3% | 8,4% |
  | Paráfrase que acrescenta | 7,1% | 3,2% |
  | Custo do agente por dia | US$ 4,86 | US$ 5,19 |

  A direção é clara, mas com 155 afirmações por lado a queda ainda cabe no
  acaso (z = 1,54). A medida de verdade vem da produção
  ([plano e números](plano-editor-1-2.md)).
- **O que ficou de lição:** a regra solta a 1.1 já tinha ("incerteza é dita
  como incerteza"). O que mudou o texto foi obrigar a comparação com a fonte
  ([aprendizados](aprendizados.md)). Sobra a ligação de causa: o "porque" que a
  fonte não faz, que o agente anota como leitura dele e mantém no ar.

### 1.3: as portas e a ligação de causa (desde 30/11)

- **Por que:** em 16/11 a fala de Craig e os três revisores vieram de
  newsletter, numa pauta do arXiv, ditos no ar só como "e a cobertura". E no
  ensaio do 1.2 o único erro de paráfrase que sobrou foi um "porque" que o
  agente anotou como leitura dele e manteve.
- **O que mudou:** fato tirado de cobertura, em qualquer pauta, só de veículo
  com texto próprio; newsletter, agregador e resumo diário nunca dão fato, e o
  que veio da cobertura diz no ar de qual veículo. "Pela cobertura" diz quantos
  e quais. "Porque", "por isso", "graças a" só quando a fonte liga as duas
  coisas, e essas frases entram na conferência da certeza. A cópia do arquivo
  público sai das portas: o WebFetch não abre o web.archive.org, e cada
  tentativa contava como página fechada.
- **Medido na sombra (24 a 27/11, verificador nos dois roteiros de cada dia):**
  foi a primeira versão medida ao lado da produção, da mesma foto e com a web
  do mesmo dia, em vez de dias passados. Em 25/11 o filtro de segurança cortou
  todas as variantes; sobram 24, 26 e 27/11.

  | | 1.2 (produção) | 1.3 |
  |---|---|---|
  | Erros por afirmação verificável | 9 de 79 (11,4%) | 2 de 76 (2,6%) |
  | Paráfrase que acrescenta | 5 | 0 |
  | Custo do agente por dia | US$ 5,31 | US$ 5,78 |

  Fisher p ≈ 0,057: a mesma direção do ensaio do 1.2, ainda no limite do
  acaso.
- **Entra com duas outras mudanças, por decisão do autor:** o Claude CLI
  2.1.326 (canal estável; a produção estava na 2.1.283) e o Haiku 5.5 como
  modelo pequeno, o que resume as páginas do WebFetch e faz as buscas. Cada
  uma foi medida à parte na sombra contra a mesma produção; o Haiku 5.5, com o
  CLI 2.1.323 e o Editor 1.2, teve 6 erros em 74 contra 4 em 76 do 4.5 (5 dos
  6 em 27/11), por uns US$ 1,50 a menos por dia. A semana da produção não
  separa as três; a do 1.4 em sombra roda no mesmo CLI e no mesmo Haiku, e
  compara só o prompt. A primeira medida das três juntas veio no ensaio do
  1.4 (foto de 26/11): 3 erros leves em 21, contra 0 em 26 do mesmo 1.3 com
  o CLI e o Haiku antigos na sombra daquele dia. É um dia só, com a web de
  dois dias depois; um dos erros do 1.4 no mesmo ensaio veio do resumo do
  Haiku, não do Editor ([aprendizados](aprendizados.md)).

### 1.4: o dia seguinte (arquivado em 05/12, nunca foi ao ar)

- **Por que:** em 25 e 26/11 a prova de Riemann abriu dois episódios seguidos,
  o segundo por uma versão mais curta da mesma prova
  ([aprendizados](aprendizados.md)).
- **O que mudava:** um parágrafo no `prompts/master.md`, logo depois da regra
  de não repetir pauta. Fica aqui inteiro, para voltar se o caso voltar:

  > **No dia seguinte, a régua sobe.** Se a história esteve no episódio
  > anterior — o mesmo fato, ou um fio que ganhou marco nele —, ela só volta
  > hoje como pauta se responder à pergunta do fio ou mudar a história de fato:
  > uma conferência de fora, um número que muda a conclusão, um recuo, uma
  > decisão. Versão nova ou mais curta do mesmo resultado, mais um comentário
  > ou mais uma reação não bastam: viram uma frase dentro de outra pauta, ou
  > esperam o desfecho. E mesmo quando volta, ela só abre o episódio se for, de
  > longe, a maior notícia do dia; havendo outra de impacto parecido, abra com
  > a outra.

- **Ensaio** na foto de 26/11, de 27 para 28/11, contra o 1.3, os dois no CLI
  2.1.326 com o Haiku 5.5:

  | | 1.3 | 1.4 |
  |---|---|---|
  | Abertura | artigos do Cogentic (matemática por IA, de novo) | Starmind da FCC |
  | Aviso de repetição | F-045 volta e abre | nenhum |
  | Erros por afirmação verificável | 3 de 21 (leves) | 2 de 23 (leves) |
  | Custo do agente | US$ 6,38 | US$ 5,25 |

- **Sombra de 30/11 a 04/12**, só ele (variante F), da mesma foto da produção
  e depois dela, com o mesmo CLI e o mesmo Haiku: só o prompt mudava. O
  verificador conferiu os dois roteiros de cada dia
  (`python3 scripts/sombra.py --semana`).

  | | 1.3 (produção) | 1.4 (sombra) |
  |---|---|---|
  | Erros por afirmação verificável | 8 de 131 (6,1%) | 10 de 112 (8,9%) |
  | Paráfrase que acrescenta (regra 8) | 4 | 7 |
  | Erro grave | 0 | 0 |
  | Custo médio do agente | US$ 5,43 | US$ 5,06 |
  | Avisos de repetição | 3, nenhum na abertura | 1, na abertura |

  Os 18 erros são leves, e a diferença cabe no acaso (Fisher p ≈ 0,47 nos
  erros, 0,35 na paráfrase). As pautas saíram quase iguais: as três de 02/12
  e duas de três em 01/12. A história que voltou todo dia foi a do Huang
  (F-040), com fato novo a cada dia (a Câmara a portas fechadas, o diretor
  jurídico, o Senado em público); a produção a manteve em segundo, e o 1.4
  abriu com ela em 04/12. O caso que a regra mirava, a mesma história
  voltando sem fato novo, não apareceu na semana.
- **Decisão do autor (05/12):** fica o 1.3; o 1.4 vai para o arquivo. A
  semana não mostrou ganho, e a paráfrase que acrescenta, alvo do Editor desde
  o 1.2, foi um pouco maior. O `confere_repeticao.py` segue avisando o fio que
  volta e abre; se o caso de Riemann se repetir, a regra acima volta, com
  ensaio na foto do dia. O prompt completo fica em
  `~/CampsCast-ensaios/editor-1.4/`, fora do repositório.

### 1.5: o título que alguém procura (desde 14/12)

- **Por que:** mais da metade das impressões do programa no Spotify vem da
  Busca, e as listas do celular cortam o título por volta do 40º caractere.
  O de 24/11, "Um Claude interno diz ter provado VP ≠ VNP, e Huang volta à
  NVIDIA", mostrava "VP ≠ V" e escondia o nome que alguém digitaria
  ([plano](plano-editor-1-5.md)).
- **O que mudou:** só o `title`. Os primeiros 40 caracteres levam o nome que
  alguém digitaria (modelo, empresa ou pessoa conhecida), tirado da pauta mais
  procurada do dia, que não precisa ser a que abre; a ordem das pautas e o cold
  open não mudam por causa dele. Termo técnico depois da vírgula, até 70
  caracteres, com a certeza da fonte; sem nome conhecido no dia, a manchete
  como antes. O log de pesquisa ganha a seção "Título", com o termo e o porquê.
  Parte do 1.3, por decisão do autor em 05/12.
- **Ensaio em três fotos da sombra, rodado em 05/12** (o 1.3 e depois o 1.5,
  os dois no CLI e no Haiku da produção):

  | | 1.3 | 1.5 |
  |---|---|---|
  | 24/11 | Jensen Huang volta à NVIDIA, e Trump diz que convenceu o conselho | Anthropic ouve 58 empresas: poucas demissões, menos contratações |
  | 27/11 | O maior banco da Rússia abre os pesos de um modelo de 708 bilhões | GPT-6.2 gasta mais do plano; Banco da Inglaterra vê risco em agentes |
  | 30/11 | A Anthropic nega sabotagem do Claude, e Londres pede o relatório inteiro | OpenAI acusa a Apple, e comissão britânica cobra a Anthropic |
  | Nome procurado nos 40 primeiros caracteres | 2 de 3 | 3 de 3 |
  | Custo do agente, três dias | US$ 17,61 | US$ 17,74 |
  | Verificador (só 30/11) | 1 erro em 23 | 1 erro em 25 |

  A linha "Título" saiu no log nos três dias, sem nome inventado nem certeza
  acima da da fonte. O 1.3 às vezes já abria com o nome; a diferença é menor
  do que o plano supunha.
- **Decisão do autor (07/12):** em 30/11 o título do 1.5 abriu com a terceira
  pauta (OpenAI contra a Apple), embora a manchete tivesse a Anthropic. A
  regra permite, e fica como está: o título pode vir de outra pauta que não a
  manchete.
- **O que ainda não se sabe:** se o título muda quem acha o episódio. Isso só
  se mede na produção, pelas impressões de cada episódio nos 7 primeiros dias,
  até o fim de janeiro; aí este trecho ganha o resultado.

## O que vem

- **Fora do Editor:** o verificador diário em sombra mediria cada versão na
  produção de graça, e a redação com vários agentes
  ([ADR 0010](decisions/0010-redacao-com-varios-agentes.md)) tiraria trabalho
  inteiro do Editor. Os dois estão no `TODO.md`.

Ao lançar uma versão nova, acrescente a linha na tabela e a seção, no mesmo
commit da ficha.
