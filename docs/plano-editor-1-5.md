# Editor 1.5: o título que alguém procura

Proposto em 28/11/2026. Os números de audiência ficam em
`privado/audiencia.md`; aqui vai o desenho e o que se mede. Entra em cima do
1.3: em 05/12 o autor manteve o 1.3 e arquivou o 1.4 ([editor](editor.md)).
Na mesma data a medida principal mudou (ver "Como medir").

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

## Calendário

| Quando | O quê |
|---|---|
| 30/11 a 04/12 | o 1.4 em sombra; nenhuma mudança no Editor. Em paralelo, a Fase 0 do [plano de divulgação](plano-divulgador-2.md): app do Spotify, linha de base das posições |
| 05/12 | o autor mantém o 1.3 e arquiva o 1.4; o 1.5 parte do 1.3 |
| 07 a 11/12 | ensaio do 1.5 |
| 14/12 | o 1.5 na produção, se o ensaio passar |
| 21/12 a 03/01 | festas: os dias continuam sendo medidos, mas ficam fora da comparação |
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
