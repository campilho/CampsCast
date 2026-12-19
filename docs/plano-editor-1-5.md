# Editor 1.5: o título que alguém procura

Proposto em 28/11/2026. Os números de audiência ficam em
`privado/audiencia.md`; aqui vai o desenho e o que se mede. Entra em cima do
1.3: em 05/12 o autor manteve o 1.3 e arquivou o 1.4 ([editor](editor.md)).
Na mesma data a medida principal mudou (ver "Como medir"). O ensaio passou
(05/12), e o 1.5 vai ao ar em 14/12 ([editor](editor.md)); falta a medida da
produção, no fim de janeiro.

## Por quê

- **Mais da metade das impressões do programa no Spotify vem da Busca**, e a
  parte cresceu de uma leitura para a outra (20/11 e 28/11). Início e
  Biblioteca vêm depois.
- **Os episódios com mais impressões abrem com um nome que se digita na
  busca.** Em 30 dias, três dos cinco primeiros começam pelo nome de um
  modelo (Fable 5.2, Sonnet 5.5, Gemini 4); o do Sonnet 5.5, de 29/09, ainda
  aparecia sete semanas depois. Não prova: esses também foram notícias
  grandes, e o painel não separa Busca de Início por episódio.
- **A leitura do autor sobre 24/11:** o que chamava no título era "Huang volta
  à NVIDIA", não "VP ≠ VNP". Ninguém digita "VP ≠ VNP", "perplexidade" ou
  "expoente" na busca.
- **O começo do título é o que aparece.** As listas no celular cortam por
  volta de 40 caracteres (comentário em `scripts/publish.py`). Hoje o prompt
  só pede "manchete do dia, até 70 caracteres".

## O que muda

Só o campo `title` do cabeçalho do roteiro. Pautas, ordem, roteiro e
descrição do feed ficam como estão: uma mudança por vez.

Rascunho da regra para o `prompts/master.md`:

1. **Os primeiros 40 caracteres levam o nome que alguém digitaria para achar
   o episódio**: o modelo, a empresa ou a pessoa conhecida, escrito como as
   pessoas escrevem ("Claude", "GPT-6", "NVIDIA", "Huang").
2. **O nome sai da pauta mais procurada entre as do dia**, não
   necessariamente da que abre o episódio. Se a manchete não tem nome
   conhecido e a segunda pauta tem, o título começa pela segunda.
3. **Termo técnico fica para depois da vírgula**, se couber.
4. **Até 70 caracteres, como hoje.** A certeza é a da fonte (Editor 1.2):
   "diz ter provado" não vira "prova". Nada de pergunta nem de suspense.
5. **No log de pesquisa entra uma linha "Título"**: o termo de busca escolhido
   e por que ele, entre os nomes do dia. É ela que a medida usa.

## Como medir

O título não muda a notícia; muda quem acha o episódio.

**Mudança de 05/12: a busca da API não serve de medida principal.** Medido
naquele dia pela chave do app (`scripts/termometro.py`, mercado Brasil, 10
primeiros): o CampsCast fica fora dos 10 primeiros em "Fable 5.2", e o
episódio de 10/11 já começa por esse nome e foi o de mais impressões do mês.
Fica fora também em "Sonnet 5.5", "Gemini 4 Neon", "MiniMax M4", "Amazon
Ergo", "MedGemma 2", "Gemini 4 Live" e em todos os nomes do termômetro de
27/11 e 04/12. Com dois termos do título ("Fable 5.2 OpenAI botão") ele vem
em 1º, e em "CampsCast" também. A busca da API ficaria no chão antes e depois
do 1.5 e não mostraria efeito. Uma explicação possível, não medida: a busca do
aplicativo leva em conta quem busca, e a da API não. Outra, do autor: boa
parte das impressões da Busca vem de quem procura "CampsCast" pelo nome, pelo
boca a boca. Por isso a ordem das medidas passa a ser:

1. **Impressões por episódio nos primeiros 7 dias** (a antiga medida 2, abaixo):
   a principal. Se o título com o nome não mudar as impressões, fica a
   hipótese do autor; se mudar, o nome conta.
   **18/12:** lê-se na página de cada episódio (Episódios → o episódio →
   Analytics → Descobertas), que traz a origem e o gráfico por dia; a lista
   geral só mostra os 10 primeiros. Comparar sempre na mesma idade (primeiros
   4 dias, primeiros 7), porque episódio velho junta mais.
2. **Conversão de impressão em play e a parte da Busca** (a antiga 3).
3. **A busca da API** (a antiga 1), só como sinal: o termo da linha "Título",
   sozinho e com o segundo nome do título.

O texto original das três medidas segue abaixo, para registro.

1. **Posição na busca do Spotify.** Para cada episódio, o termo da linha
   "Título" vai à busca da API do Spotify (tipo episódio, mercado Brasil): o
   episódio aparece entre os 10 primeiros? Em que posição? Mede-se no dia e
   sete dias depois. A busca da API não é personalizada, então não depende do
   tamanho da audiência nem da semana. Linha de base: os episódios de
   novembro, com o termo que um título 1.5 teria escolhido, montado à mão.
   - Precisa de um app no Spotify for Developers, criado pelo autor. Desde
     fevereiro de 2026, o modo de desenvolvimento pede conta Premium, e a
     busca devolve no máximo 10 resultados. A busca por client credentials
     funciona nesse modo, segundo guias de terceiros: **a conferir** na
     Fase 0. Biblioteca padrão: `urllib` e `base64`, sem dependência.
2. **Impressões por episódio nos primeiros 7 dias** (Descobertas, "Mostrar
   mais"), lidas às sextas pela extensão do Chrome.
3. **Conversão de impressão em play** do programa e a parte da Busca, também
   no painel.

**O que o volume permite dizer.** Com dezenas de impressões por episódio,
quatro semanas só mostram efeito grande, como dobrar as impressões. A posição
na busca é a medida que decide; as outras confirmam a direção.

**Ensaio antes da produção**, como toda versão: o 1.5 contra a versão da
produção em duas ou três fotos de novembro. O que se confere: os títulos lado
a lado, se a escolha de pautas e o roteiro ficaram iguais (só o título podia
mudar), o custo e o verificador num dia. O ensaio não mede a busca, que só
existe depois de publicar.

**Como ficou o ensaio** (preparado em 05/12, fora do repositório, como o do
1.4):

- **O 1.5** mora em `~/CampsCast-ensaios/editor-1.5/` (o `prompts/master.md`
  da produção com a regra do título e a seção "Título" no log, e a ficha com
  a versão 1.5). Os exemplos do prompt não vêm dos dias do ensaio: o "VP ≠
  VNP" e o "Huang" do rascunho acima entregariam a resposta de 24/11.
- **Três fotos da sombra**, cada uma um caso: 24/11 (o termo técnico antes do
  nome), 27/11 (manchete com nome pouco procurado, Meituan, e Anthropic e
  OpenAI nas outras pautas) e 30/11 (nenhum nome nos primeiros 40
  caracteres). Em cada dia, B (o 1.3 da produção) e depois F (o 1.5), os dois
  com o CLI e o Haiku da produção; o verificador só em 30/11, nos dois.
- **Rodar:** `bash ~/CampsCast-ensaios/ensaio-1.5/roda.sh`, fora do horário
  da produção (ele não começa se a produção, a sombra ou outro ensaio estiver
  rodando). Os três dias, em fila, devem levar umas duas horas: cada
  execução levou de 14 a 18 minutos no ensaio do 1.4.
- **Onde ler:** `~/CampsCast-ensaios/ensaio-1.5/sombra-AAAA-MM-DD.md`, que
  passou a ter a seção "Títulos" (o título inteiro, o pedaço que as listas
  mostram e o termo do log). A comparação vai para a pasta do ensaio
  (`SOMBRA_LOGS`), e não para `logs/`: no ensaio do 1.4, a de 26/11 regravou
  a sombra de verdade daquele dia, que foi restaurada à mão (o ensaio ficou
  em `logs/ensaio-1.4-2026-11-26.md`).
- **Passa se:** o título do F põe o nome nos primeiros 40 caracteres quando
  o dia tem um, sem nome inventado e com a certeza da fonte; a linha "Título"
  sai no log; o resto do roteiro não piora no verificador; e o custo fica
  perto do B. Pautas diferentes entre B e F não reprovam: duas execuções do
  mesmo dia já escolhem pautas diferentes (`docs/aprendizados.md`, 02/11).

**Resultado do ensaio** (05/12, das 18:35 às 20:16, seis execuções sem erro;
títulos lado a lado em [editor](editor.md)): passou. O 1.5 pôs o nome nos
primeiros 40 caracteres nos três dias (Anthropic, GPT-6.2, OpenAI), o 1.3 em
dois (Huang, Anthropic); a linha "Título" saiu nos três logs; custo de US$
17,74 contra 17,61; no verificador de 30/11, 1 erro em 25 contra 1 em 23. Em
24/11 o 1.5 abriu com o estudo da Anthropic, publicado em 23/11 e dentro da
janela, e não achou a volta de Huang à NVIDIA, que o 1.3 deu: variação da
pesquisa, não da regra. Em 30/11 o título veio da terceira pauta (OpenAI
contra a Apple), e a manchete tinha a Anthropic; o autor manteve a regra 2
como está (07/12).

## Calendário

| Quando | O quê |
|---|---|
| 30/11 a 04/12 | o 1.4 em sombra; nenhuma mudança no Editor. Em paralelo, a Fase 0 do [plano de divulgação](plano-divulgador-2.md): app do Spotify, linha de base das posições |
| 05/12 | o autor mantém o 1.3 e arquiva o 1.4; o 1.5 parte do 1.3 |
| 05/12 | ensaio do 1.5, adiantado para aproveitar o limite do Max: passou |
| 07/12 | o autor mantém a regra 2 e marca a produção para 14/12 |
| 14/12 | o 1.5 na produção |
| 21/12 a 03/01 | festas: os dias continuam sendo medidos, mas ficam fora da comparação |
| sempre | dia com fator de fora conhecido (post, curso, alguém falando do programa para muita gente) fica marcado no registro de audiência; as impressões dele não contam como efeito do título |
| fim de janeiro | quatro semanas úteis de 1.5 contra a linha de base; vira seção em `docs/editor.md` |

## O que fica de fora

- **A descrição do episódio no feed** ("Pautas de hoje: ..."). Não sabemos se
  a busca do Spotify lê a descrição; se o título funcionar, ela é a mudança
  seguinte.
- **Tendência escolhendo pauta.** O termômetro do
  [plano de divulgação](plano-divulgador-2.md) pode sugerir qual nome está
  sendo procurado, mas a escolha das pautas segue a régua e a fonte primária.
  Tendência entrar no Editor seria outra versão, com outro ensaio.
- **Capítulos no Spotify**, já no TODO.
