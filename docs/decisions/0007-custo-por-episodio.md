# ADR 0007 — Quanto custa um episódio

- **Status:** aceito
- **Data:** 2026-10-03

## Contexto

Desde a Fase 2, a pergunta de fundo é "cada episódio publicado custa X reais".
O registro de execução (`metricas/execucoes.jsonl`, ADR 0005) mede o consumo de
cada episódio desde 13/09. Faltava juntar o consumo com o que é efetivamente
cobrado, e separar o que é custo de verdade do que é só preço de referência.

## O que é cobrado — setembro de 2026

| Item | Cobrança | Por mês |
|---|---|---|
| ElevenLabs, plano Creator | US$ 22 por mês; R$ 122,02 cobrados em 24/09 | R$ 122,02 |
| Domínio `campscast.com.br`, registro.br | R$ 40 por ano; vence em 05/09/2027 | R$ 3,33 |
| Domínio `campscast.com`, GoDaddy — **sem uso** | R$ 109,00 no primeiro ano (registro R$ 66,01 + proteção R$ 42,99); renova sozinho em 05/09/2027 por R$ 174,98 | R$ 9,08 |
| AWS — parte do CampsCast | Route 53 US$ 0,51 + S3 US$ 0,01, mais o imposto proporcional; CloudFront no plano gratuito, sem custo | R$ 3,12 |
| Claude, assinatura Max | plano de US$ 100; R$ 569,14 cobrados em 08/09 | R$ 569,14 |

**A fatura da AWS tem uma surpresa:** dos US$ 2,34 de setembro (R$ 12,30 em
reais), só US$ 0,59 são do CampsCast. KMS (US$ 0,99) e "EC2 - Other" (US$ 0,54)
aparecem todo mês desde maio, antes de o projeto existir: são sobras de outros
projetos, e custam quase o triplo do que o podcast gasta na AWS.

O IOF dos dois serviços cobrados em dólar — R$ 4,27 na ElevenLabs e R$ 19,92 no
Max — foi devolvido pelo cartão no mesmo dia. Se essa devolução acabar, o mês
fica R$ 24,19 mais caro.

## O consumo, medido

**ElevenLabs.** O registro bate com o painel da ElevenLabs: no ciclo iniciado em
24/09, sete episódios em produção somaram 26.139 créditos, o teste do sandbox de
26/09 gastou 4.379, e o painel mostrava 30.529 em 03/10 — a diferença de 11
créditos é um teste de voz de 26 caracteres feito no mesmo dia. A leitura exata
do cabeçalho `character-cost`, adotada em 13/09, está validada contra a
cobrança.

Um episódio gastava de 4.200 a 4.400 créditos até 28/09, e de 3.200 a 3.450
depois. A causa ainda não foi medida — a hipótese é roteiro mais curto na
semana do Opus 5.5. O plano dá 136.847 créditos por ciclo; a 3.300 por
episódio, cabem uns 41, e com 22 episódios por mês usamos pouco mais da metade.

**Claude.** O CLI informa o custo de cada execução a preço de API. Em setembro,
13 episódios tiveram o custo medido: US$ 98,87 no total, com mediana de US$ 8,30,
quase todos no Opus 5. No Opus 5.5, de 28/09 a 02/10, a mediana foi de
**US$ 4,41** (ADR 0005). Esse valor não é cobrado: o pipeline roda na
assinatura Max.

**Fora do pipeline (25/10).** A linha de base da verificação de fatos (ADR
0010) gastou US$ 149 do crédito promocional de sessões na nuvem — US$ 102 e
US$ 47, em duas rodadas sobre os 40 episódios. Não entra na conta mensal, mas
fica anotada: é o preço de conferir 949 afirmações.

## Custo por episódio

Com 22 episódios por mês e o custo fixo dividido igualmente:

| Parcela | Por episódio |
|---|---|
| ElevenLabs | R$ 5,55 |
| Domínios | R$ 0,56 |
| AWS | R$ 0,14 |
| **O que o CampsCast acrescenta** | **R$ 6,25** |
| Claude, se o Max fosse só para o CampsCast | R$ 25,87 |
| **Tudo somado** | **R$ 32,12** |

A resposta honesta tem duas linhas porque o Max é compartilhado. Ele já estava
pago antes do podcast, serve a outros usos do autor e cobre também as sessões
em que o projeto é desenvolvido — como a que escreveu este ADR. Enquanto o
pipeline couber nos limites da assinatura, **o custo que o CampsCast acrescenta
é de R$ 6,25 por episódio**. Os R$ 32,12 são o teto: o que custaria se a
assinatura existisse só para ele.

## A comparação que este ADR existe para alimentar

A preço de API, 22 episódios no Opus 5.5 dariam uns **US$ 97 por mês** — quase
exatamente o valor do Max. Para a escolha de onde rodar na Fase 3:

- **Mac mini, emprestado ou comprado, e nuvem do Claude Code** continuam na
  assinatura Max. O custo do Claude não muda.
- **AWS com Bedrock** cobra por token. Seriam uns US$ 97 por mês a mais, salvo
  se o Max fosse cancelado — e ele cobre outros usos. Fica como caminho da Fase
  4, em que o desenho muda, e não como forma de economizar.

Essa conta só fecha porque o Opus 5.5 custa metade do Opus 5. No Opus 5, a
mediana de US$ 8,66 daria uns US$ 190 por mês por API.

## Revisão de outubro de 2026

Feita em 14/11, pelo registro de execução; as faturas do mês não foram
reconferidas.

| | Setembro | Outubro |
|---|---|---|
| Episódios | 21 | 21 |
| Claude, a preço de API | US$ 98,87 (13 medidos), mediana US$ 8,30 | **US$ 100,13** (21 medidos), mediana **US$ 4,75** |
| ElevenLabs, créditos | 76.752, mediana 4.300 por episódio | 70.326, mediana 3.339 |

A conta do Claude bateu com a previsão acima: um mês inteiro no Opus 5.5
custaria uns US$ 100 por API, o preço do Max. O ciclo da ElevenLabs vai do dia
23 ao 22, então o total do mês não se compara direto com a cota; por episódio,
a narração ficou em uns 3.300 créditos, com o Eleven v4 desde 26/10.

## Revisão de novembro de 2026

Feita em 05/12, pelo registro de execução; as faturas do mês não foram
reconferidas.

| | Outubro | Novembro |
|---|---|---|
| Episódios | 21 | 19 (feriados em 02 e 20/11) |
| Claude, a preço de API | US$ 100,13, mediana US$ 4,75 | **US$ 114,96** em 20 execuções (os 19 episódios e a de 25/11 que falhou, US$ 3,94), mediana **US$ 5,35** (4,12 a 9,11) |
| ElevenLabs, créditos | 70.326, mediana 3.339 | 66.246, mediana 3.577 |
| AWS, conta inteira | US$ 4,33 | US$ 3,16 até 20/11; previsão de US$ 4,45 (`docs/custos.md`) |

**A mediana subiu 13%, e não por uma causa só.** Três dias saem do padrão: 05
e 06/11 (US$ 7,03 e 7,83), quando um experimento da Anthropic trocou a leitura
de páginas por subagentes ([ADR 0013](0013-leitura-de-paginas.md)), e 25/11
(US$ 9,11 mais os 3,94 da execução que falhou), quando o filtro de segurança
interrompeu as sessões. Sem eles, a mediana fica em US$ 5,27, ainda 11% acima
de outubro. O que entrou no mês e encarece, sem que as partes tenham sido
separadas:
- as regras do Editor 1.1 a 1.3 (`docs/editor.md`). O 1.2 custou 7% a mais
  que o 1.1 no ensaio (US$ 4,86 contra 5,19), e o 1.3, 9% a mais que o 1.2 na
  sombra (5,31 contra 5,78);
- o prompt, relido a cada chamada: foi de 24 KB (03/11) a 27 KB (04/12);
- os fios: foram de 15 KB a 37 KB.

**O Max passou a ser medido** (`scripts/limites_max.py`, desde 16/11). Em 14
episódios, de 16/11 a 04/12:
- **Janela de 5 horas:** cada um gastou uns 6 pontos percentuais (de 4 a 8; 15
  no dia do filtro).
- **Semana:** os cinco episódios somam cerca de 1 ponto, uns 1% do limite.

A precisão é de um ponto, então é ordem de grandeza. Pela primeira vez, a
segunda linha da conta deixa de ser só o teto. Se o Max inteiro fosse do
podcast, seriam R$ 29,95 por episódio com os 19 de novembro. Pela parte medida,
uns R$ 0,30. A sombra, os ensaios e as sessões de desenvolvimento ocupam o
resto da semana: em 05/12, sábado, ela estava em 33%.

**O que o CampsCast acrescenta**, com as faturas de setembro e os 19 episódios:
- ElevenLabs: R$ 6,42;
- domínios: R$ 0,65;
- AWS: uns R$ 0,80, a parte do podcast (a previsão menos os US$ 1,78 que a
  conta já tinha, uns US$ 2,67, contra US$ 0,59 em setembro).

São uns **R$ 7,90 por episódio**, contra R$ 6,25 em setembro. A diferença vem
de dividir por 19 episódios em vez de 22 e da AWS. Por que a AWS subiu não se
sabe, porque o detalhe por serviço não aparece para o papel de administrador.
Câmbio e IOF a conferir nas faturas de novembro.

**Créditos de API, fora do episódio:** o verificador da sombra e dos ensaios
custou US$ 41,48 em 28 roteiros desde 24/11, da `chave-campscast`
(`docs/custos.md`).

## Pontos para decidir

- **O plano anual da ElevenLabs** tem desconto, mas fica para depois das
  próximas fases: um formato novo, como entrevista ou uma voz regravada, muda o
  consumo de créditos.
- **O domínio `campscast.com` não é usado** e renova em 05/09/2027 por R$ 174,98,
  60% mais caro que o primeiro ano. Decidir até agosto de 2027 entre
  redirecioná-lo para o `.com.br` ou desligar a renovação automática.
- **Fora do projeto:** as sobras de KMS e EC2 na conta da AWS custam US$ 1,53
  por mês.

## Como manter

Rever uma vez por mês, no mesmo fim de semana do relatório de audiência: o
registro de execução dá o consumo, e as faturas dão o preço. A mudança que vale
um adendo é a do custo por episódio, não a da fatura total.
