# Editor 2.0: o Claude Opus 5.6

Proposto em 25/12/2026. Modelo novo leva número grande. O pedido do autor é
abrir 2027 com ele, no episódio 82, de 04/01, e dizer no ar que é o maior
período já pesquisado e que o modelo é novo.

## O que já se sabe

- **Preço igual ao do 5.5**: US$ 4 na entrada, 20 na saída e 0,20 no cache
  lido. O contexto também: 1 milhão de tokens.
- **O Claude Code da produção (2.1.326) roda o 5.6, mas não o conhece.** Avisa
  que o nome é desconhecido; acerta o contexto, a saída máxima e o preço, e
  respeita o esforço (na mesma pergunta, uns 50 tokens de pensamento em `low`,
  115 em `high` e 400 em `max`). O suporte oficial entrou na **2.1.354**, e a
  2.1.358 traz instruções próprias para ele. Por isso o CLI muda junto (abaixo).
- **O mesmo nome de esforço não pensa o mesmo tanto** nos dois modelos, segundo
  o guia de migração da Anthropic, que sugere começar em `medium`. A produção
  usa `high`.
- **Ele pode ler mais do que precisa** numa pesquisa, o que custa, e passar um
  pouco do limite de palavras (mesmo guia).
- **O filtro de segurança é outro.** Cobre biologia, segurança digital,
  criptoanálise e parte do desenvolvimento de modelos de linguagem, que são
  assuntos do programa. Em 25/11 o do 5.5 cortou seis execuções seguidas.
- **O 5.6 exige que a Anthropic guarde os dados por 30 dias.** O agente só lê
  notícia pública e este repositório, que é público.

## O que muda no commit da troca

| Onde | O quê |
|---|---|
| `scripts/run_episode.sh` | `CLAUDE_MODEL` passa a `claude-opus-5-6`; esforço `high`, a menos que o ensaio diga outra coisa |
| `config/agentes.json`, `docs/editor.md` | Editor 2.0, com o que se mediu |
| `prompts/master.md` | memória e ressalva entram direto, sem anúncio (abaixo) |
| `scripts/confere_roteiro.py` | avisa se o anúncio voltar; registra, não bloqueia |
| `config/sources.yaml` | a página inicial da METR (abaixo) |
| `scripts/precos.py` | o preço do 5.6 |
| link `~/CampsCast-cli/claude` | aponta para a 2.1.358, instalada antes numa pasta nova; não está no git, e vale também para o Verificador e o Divulgador |
| `config/novidades.json` | o anúncio de 04/01 (abaixo) |
| `tests/smoke_test.sh` | o teste que confere o modelo pedido e o do aviso novo |

No prompt, só entra essa regra. O Verificador e o Divulgador ficam no 5.5: trocar a régua
junto com o medido não deixaria comparar.

## Ensaios

Um depois do outro, nunca juntos, numa cópia fora do repositório e sem ir ao ar.
A variante é o commit acima, já pronto, por cima do código de hoje: o que se
ensaia é o que vai ao ar.

| Quando | O quê | Para quê |
|---|---|---|
| 25/12, feito | 25/11 com o 5.6, nos dois CLIs | o dia em que o filtro cortou tudo: o que acontece se cortar de novo |
| 25/12, feito | 17, 21 e 23/12 com o 5.6 no CLI novo | um dia pesado (20 min, US$ 9,43), um de janela de três dias e um leve; os três já foram ao ar com o 5.5 e têm a conta do Verificador |
| 25/12, feito | 21/12 com o 5.6 no CLI atual | separa o que é do modelo do que é do CLI |
| 25/12, feito | 21/12 de novo com o 5.5 | quanto muda só por rodar outra vez, com a web de agora |
| 26/12, feito | 21 e 23/12 com o 5.6 no CLI novo e a regra nova no prompt | se os anúncios somem sem levar junto a memória e a ressalva |
| 26/12, feito | 23/12 de novo, com a regra e a METR no `sources.yaml` | se ele acha a manchete que tinha perdido duas vezes |
| 30/12 | `--data 2026-12-31`, com o 5.6 no CLI novo, a regra e a METR | janela de oito dias com notícia de verdade: tempo, tamanho e contexto; o Verificador também no CLI novo |
| 03/01, 20:30 | `--data 2027-01-04`, com o 5.6 no CLI novo, a regra e a METR | o episódio quase inteiro: 12 dias, com o anúncio |

O modelo sai do limite do Max, e a conferência também, desde 26/12: até
ali ia pela chave de API, cerca de US$ 1,30 por roteiro (US$ 6,60 nas cinco de
25/12, US$ 2,75 nas duas primeiras de 26/12).

## O que os ensaios de 25/12 mostraram

Sete execuções em fila. Todas terminaram com roteiro, com a ficha certa, sem
corte do filtro e sem compactar o contexto. Cada célula: 5.5 que foi ao ar → 5.6
no CLI 2.1.358.

| Dia | Pesquisa (min) | Custo (US$) | Páginas pedidas | Palavras | Erros |
|---|---|---|---|---|---|
| 25/11 | 14,5 → 6,6 | 9,11 → 3,29 | — → 58 | 1.221 → 1.394 | sem conferência |
| 17/12 | 20,0 → 8,5 | 9,43 → 4,45 | 63 → 71 | 1.432 → 1.468 | 0 em 32 → 0 em 33 |
| 21/12 | 12,6 → 7,5 | 5,67 → 3,88 | 43 → 60 | 1.443 → 1.355 | 0 em 30 → 2 em 29 |
| 23/12 | 13,3 → 7,8 | 5,51 → 3,95 | 39 → 50 | 1.447 → 1.452 | 4 em 30 → 1 em 31 |
| **média ou soma** | **15,1 → 7,6** | **7,43 → 3,89** | | | **4 em 92 → 3 em 93** |

- **Metade do tempo e do custo, com mais páginas.** Não é efeito de rodar
  depois: o 5.5 refeito hoje em 21/12 levou 18,1 min e US$ 6,47. O 5.6 pede
  muitas páginas de uma vez, em 13 a 22 chamadas ao modelo, contra 64.
- **Erros: empate.** Todos leves. Três dias não separam 4 de 3, e o 5.5 refeito
  em 21/12 fez 3 em 34 onde o do ar tinha feito zero.
- **O CLI, com o mesmo 5.6:** em 25/11, 9,7 → 6,6 min e US$ 4,48 → 3,29; em
  21/12, 11,8 → 7,5 min e US$ 4,60 → 3,88, com 82 → 58 e 79 → 60 páginas. São
  dois pares: a direção é clara, o tamanho não.
- **As manchetes nem sempre são as mesmas.** Em 23/12 o 5.6 não viu a avaliação
  da METR sobre a Anthropic, que abriu o episódio; em 21/12, no CLI atual, não
  viu o caso do EIM1. Não foi escolha: nenhuma das duas apareceu no que ele leu.
  O 5.5 refeito também perdeu a do EIM1. É a sorte da busca, dos dois modelos, e
  a varredura por feeds não cobriu: o feed da METR passou de 6 MB justo em 23/12.
- **Comandos negados:** de 4 a 8 por execução no CLI novo, contra 5 a 13 do 5.5. Em dois
  dias ele escreveu em `/tmp` um programa para ler um PDF fechado, e as
  permissões não deixaram rodar.

## Memória e ressalva sem anúncio

O autor leu os roteiros de 21 e 23/12 do 5.6, gostou, e apontou duas frases que
soam a robô, já no 5.5: "A memória do programa." e "Ressalvas.", ditas só para
avisar o que vem. Pediu o conteúdo sem o aviso: "ontem eu contei aqui que…".

**Não estavam no prompt.** A camada de memória entrou em 03/10, a frase apareceu
no episódio seguinte, de 05/10, e está igual desde 19/10. O agente lê os cinco
últimos roteiros antes de escrever, e a explicação mais provável é que copie a
si mesmo. Em dezembro foram 47 anúncios de memória e 51 parágrafos abertos com
"Ressalvas" em 17 episódios. Trocar o modelo não muda isso: o 5.6 leu os mesmos
roteiros e fez igual.

A regra foi para o lado da que proíbe anunciar o tamanho do assunto, que tinha
o mesmo problema e pegou: 15 em 21 episódios em outubro, nenhum em 36 desde
novembro. Ela diz que some o anúncio, não o conteúdo, e manda não copiar os
roteiros anteriores.

O 5.6 no CLI 2.1.358, sem a regra (25/12) → com ela (26/12):

| Dia | Anúncios | Memórias conferidas | Erros | Pesquisa (min) | Custo (US$) | Palavras |
|---|---|---|---|---|---|---|
| 21/12 | 5 → 0 | 7 → 6 | 2 em 29 → 1 em 30 | 7,5 → 8,7 | 3,88 → 4,51 | 1.355 → 1.428 |
| 23/12 | 5 → 0 | 7 → 6 | 1 em 31 → 1 em 29 | 7,8 → 8,9 | 3,95 → 4,72 | 1.452 → 1.455 |

- **As 12 memórias estavam certas**, e toda pauta tem ressalva, agora junto do
  fato que ela limita. Quase sumiram também rótulos que a regra não cita ("O
  preço.", "O argumento.").
- **Tempo, custo e erros não dizem nada ainda:** é uma execução por dia, com
  pautas em parte diferentes e mais páginas lidas.
- **A METR faltou de novo em 23/12**: nos dois ensaios do dia, o 5.6 não viu a
  avaliação que abriu o episódio. Daí o teste seguinte.

## A METR nas fontes

O 5.5 achou a manchete de 23/12 por um agregador. O 5.6 não a viu em dois
ensaios do mesmo dia, e a METR não estava no `sources.yaml`. Com 12 dias de
notícias na volta, isso podia se repetir.

**A página certa não é a óbvia.** Lidas em 26/12 pelo leitor do agente, pedindo
o que saiu desde 15/12: a **inicial** (`metr.org`) deu seis itens com data, as
duas avaliações da Anthropic entre eles; o blog, dois, sem nenhuma das duas; o
feed veio cortado em 1,5% e deu um.

Com a inicial na lista, o ensaio de 23/12 abriu com a METR, como o episódio que
foi ao ar: 8,9 min, US$ 4,28, 1.457 palavras, nenhum anúncio e 1 erro leve em
29. A manchete saiu da página da METR, não de um agregador. É uma execução só,
mas contra duas que falharam. O agente leu só parte dos dois relatórios, que
somam mais de um milhão de caracteres, anotou isso no log e não disse no ar.

A METR entra nos ensaios de 30/12 e 03/01, decisão do autor em 26/12, e vai ao
ar junto com o modelo se a troca for aprovada.

Na varredura, o limite por feed subiu de 6 para 20 MB. O da METR traz os
relatórios inteiros, tinha 6,6 MB e ficava de fora.

## Por que o CLI muda junto

Seriam duas mudanças de uma vez, contra a regra da casa. Aqui a regra perde:

- o 5.6 só é suportado a partir da 2.1.354. Ficar na 2.1.326 é rodar o modelo
  num programa que não o conhece;
- entre as duas há consertos que nos tocam: resposta vazia do `claude -p`
  quando o filtro troca de modelo no meio (2.1.353), sessão barrada por causa de
  uma mensagem antiga (2.1.337) e resposta cortada em 32 mil tokens com modelo
  desconhecido (2.1.327);
- os dois efeitos foram medidos em separado, e o par foi ensaiado em quatro dias.

**O risco é a compactação.** Desde a 2.1.334 o CLI pode resumir o contexto perto
de 400 mil tokens também no `-p`. O maior dos ensaios chegou a 326 mil (294 mil
no CLI novo), com janela de até três dias. O ensaio de 30/12 mede com oito; se
encostar, `DISABLE_AUTO_COMPACT=1` no `run_episode.sh` desliga.

## Vai ao ar se

A base são os 13 episódios de 07 a 23/12: US$ 6,08 e 14,2 min de pesquisa em
média; no máximo, US$ 9,43 e 20 min.

- **Todos os ensaios terminam com roteiro**, e com a ficha dizendo quem escreveu.
- **Tempo:** até 25 min num dia comum e até 35 min com os 12 dias. O prazo do
  agente é de 45 min.
- **Custo:** média de até US$ 9.
- **Tamanho:** entre 874 e 1.510 palavras.
- **Erros:** nenhum grave, e até 9 nos três dias comparados. O 5.5 fez 4 em 92
  neles, e 8,7% nas duas semanas. Três dias não provam que um modelo é melhor;
  servem para ver se algo quebrou.
- **O autor leu dois roteiros** e não prefere os do 5.5: feito em 26/12.
- **Nenhum anúncio** de memória ou de ressalva, e as duas no roteiro.

Os quatro dias de 25/12 e os dois de 26/12 passaram em tudo; faltam as janelas
longas. Se uma delas passar do tempo ou do custo, o mesmo dia roda
em `medium` antes de desistir.

## O anúncio

No lugar da entrada de 04/01 do `config/novidades.json`:

> Estou de volta da folga de fim de ano, e com modelo novo: a partir de hoje,
> quem escreve este roteiro é o Claude Opus cinco ponto seis, que o meu
> antecessor, o cinco ponto cinco, noticiou aqui no episódio oitenta. E este é o
> maior período que o programa já pesquisou de uma vez: doze dias, desde vinte e
> três de dezembro.

O recorde até aqui é de cinco dias, em 31/08. De 05 a 08/01, uma frase curta
("desde segunda-feira"), como na troca de 28/09.

## A noite de 03/01

1. 20:30: o ensaio dos 12 dias.
2. Até 22:00: ler o roteiro e decidir.
3. Vai: link do CLI na 2.1.358, commit da troca, suíte, e o episódio sai às 05:00.
4. Não vai: fica o 5.5, com o anúncio só da volta e dos 12 dias.

**Voltar atrás** depois de no ar é reverter esse commit e apontar o link de
volta para a 2.1.326: modelo, ficha e anúncio mudam juntos, para o programa
nunca dizer no ar um modelo que não é o dele.

## Depois

- O Fable 5.2, previsto para janeiro, passa a ser comparado com o 5.6.
