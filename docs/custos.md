# Custos e orçamentos

O controle de gastos do CampsCast: o que é pago, os créditos que o projeto usa
e quanto cada experimento pode gastar antes de começar. O custo por episódio e
a revisão de cada mês ficam no
[ADR 0007](decisions/0007-custo-por-episodio.md); o custo de cada execução, em
`metricas/execucoes.jsonl` (`scripts/registro.py mostra`). Números de audiência
não entram aqui: ficam em `privado/`.

## Como a conta fecha

- **Assinaturas** pagam a produção: o Max (Claude Code), compartilhado com
  outros usos do autor, e a ElevenLabs. O "custo a preço de API" do registro
  não é cobrado: é o que o episódio custaria fora da assinatura.
- **Créditos de API** pagam experimento que roda fora da assinatura. Cada um
  ganha um orçamento aqui antes de rodar, e o gasto real entra nos lançamentos
  quando termina.
- **O verificador da sombra e dos ensaios passou ao Max em 26/12**, como o
  diário já era. Ficava na API desde novembro para não disputar o limite com o
  episódio, quando ainda não se sabia quanto gastava: são de 1 a 3 pontos da
  janela de 5 horas e nada visível na da semana (`metricas/verificador.jsonl`).
  `"paga": "api"` na configuração da sombra volta à chave.
- A chave de API de experimento nunca se chama `ANTHROPIC_API_KEY` no `.env`:
  o `run_episode.sh` exporta tudo o que está no `.env`, e com essa variável o
  episódio das 05:00 sairia cobrado na API em vez do Max.

## A conta da AWS

O site, o feed, os áudios e as capas saem de um bucket S3 atrás do CloudFront.
A conta da AWS é do autor e já custava US$ 1,78 por mês antes do projeto (de
novembro de 2025 a agosto de 2026, todo mês igual); o que passou disso é o
podcast: US$ 2,37 em setembro, US$ 4,33 em outubro e US$ 3,16 em novembro até
o dia 20 (previsão da AWS: US$ 4,45). O detalhe por serviço não aparece para o
papel de administrador do autor: o painel de custos exige que a conta raiz
libere o acesso do IAM à cobrança.

Há um orçamento de US$ 25 por mês (AWS Budgets), com aviso por e-mail ao autor em dois
limites de custo real: 40% (US$ 10, o dobro do normal; acrescentado em 20/11, quando
o plano Free do CloudFront saiu e com ele o teto de custo) e 80% (US$ 20).

**CloudFront.** Até 20/11 a distribuição estava no plano Free de preço fixo,
que não tem registros de acesso — e sem eles não se mede quem visita o site.
Em 20/11 o autor a passou para o pague pelo uso e desligou o WAF que vinha com
o plano (avulso, custaria uns US$ 8 a 10 por mês). O tráfego cabe na franquia
gratuita permanente do CloudFront, de 1 TB e 10 milhões de pedidos por mês: na
semana de 13 a 19/11 foram 9,4 mil pedidos. O que muda é que não há mais teto
de custo; o orçamento acima é o alarme.

## O limite do Max

O Max não cobra por episódio: cobra em limite. São duas janelas, e o app
mostra quanto de cada uma está usado:

- **5 horas**, que começa na primeira chamada e reinicia cinco horas depois;
- **semana**, que reinicia aos sábados às 23:00 (horário de Brasília), para
  todos os modelos (há ainda um teto semanal só do Fable).

Desde 16/11 o orquestrador lê as duas antes e depois do agente
(`scripts/limites_max.py`), e a diferença, em pontos percentuais, vai para o
log ("Max: 5 h 9% → 12% (+3) · semana 18% → 20% (+2)") e para o registro
(campo `max`; coluna "Max 5h/sem" no `registro.py mostra`). A leitura vem do
próprio CLI: com `--output-format stream-json`, ele manda um evento
`rate_limit_event` com a utilização de cada janela. Custa uma chamada mínima ao
Haiku de cada lado, de uns 2 segundos.

Como ler:

- A janela de 5 horas das 05:00 quase só tem o podcast, porque o autor quase
  não usa o Max de manhã: a diferença ali é o episódio.
- A semana é dividida com tudo o mais que o autor faz no Max (este
  desenvolvimento, o CampsVerso). A diferença diz quanto da semana o podcast
  ocupa; somada de segunda a sexta, é a parte dele no plano.
- A precisão é de um ponto percentual. Se uma janela reiniciar no meio da
  execução, a conta daquela janela não vale, e o registro marca "reiniciou".
- Leitura de 14/11, 12:30, sábado, sem episódio: 5 horas em 9%, semana em 19%.

## Chaves de API

| Chave | Onde | Para quê | Vence | Limite |
|---|---|---|---|---|
| `chave-campscast-2027-01`, criada em 26/12 | Console da Anthropic, ligada à conta do autor | reserva desde 26/12: o experimento que não deva usar o Max; no `.env` como `ANTHROPIC_API_KEY_VERIFICADOR` | **01/07/2027, 00:00** | teto por execução com `--max-budget-usd` |
| `chave-campscast`, criada em 14/11 | Console da Anthropic, espaço de trabalho Default, ligada à conta do autor | verificador e outros experimentos fora do Max | desativada em 26/12/2026 | nenhum no Console (decisão do autor em 14/11: o saldo da conta é pequeno); teto por execução com `--max-budget-usd` |

A chave é separada da do CampsVerso (`chave-campsverso`) para que a coluna
"Custo" do Console mostre o gasto de cada projeto. Os lembretes de renovação
estão em `config/lembretes.json` e aparecem no relatório semanal do autor a
partir de 14 dias antes: renovar até 23/06 e, no último caso, em 30/06.

O `run_episode.sh` remove `ANTHROPIC_API_KEY` do ambiente antes do agente, com
aviso no log: o episódio roda sempre no Max.

## Orçamentos

| Experimento | Fonte | Orçamento | Gasto | Situação |
|---|---|---|---|---|
| Linha de base dos fatos (ADR 0010) | crédito promocional da nuvem (US$ 250) | — | US$ 149 | feito em 25/10; os US$ 101 restantes expiraram em 05/11 sem uso |
| Verificador V1, ensaio (episódios 41 a 54 e calibração nos 35 e 38) | crédito de API da Anthropic do autor, dividido com o CampsVerso (saldo de US$ 138,03 em 14/11), pela `chave-campscast` | **US$ 50** | US$ 37,72 | feito em 14/11: etapa 1 (US$ 17,07, 8 episódios novos e a calibração, subagentes no Sonnet), etapa 2a (US$ 6,17, a calibração no Opus), etapa 2b (US$ 14,47, os 6 episódios restantes no Opus) e teste da chave (US$ 0,01); sobraram US$ 12,28 |

## Lançamentos

| Data | Provedor | Movimento | Valor | Nota |
|---|---|---|---|---|
| 08/09/2026 | Anthropic | assinatura Max | R$ 569,14 | plano de US$ 100; compartilhado (ADR 0007) |
| 24/09/2026 | ElevenLabs | assinatura Creator | R$ 122,02 | US$ 22 por mês (ADR 0007) |
| 03/10/2026 | Anthropic | crédito promocional | US$ 250 | sessões na nuvem; não paga rotinas; expira em 05/11 |
| 25/10/2026 | Anthropic | gasto do crédito | US$ 149 | linha de base dos fatos, duas rodadas sobre 40 episódios |
| 05/11/2026 | Anthropic | crédito expirado | US$ 101 | sobra do crédito da nuvem, sem uso |
| 14/11/2026 | Anthropic | orçamento | US$ 50 | verificador V1, do crédito de API do autor |
| 14/11/2026 | Anthropic | gasto | US$ 0,01 | teste da `chave-campscast` (Haiku, uma chamada) |
| 14/11/2026 | Anthropic | gasto | US$ 17,07 | verificador V1, etapa 1: Opus 5.5 US$ 2,22, subagentes no Sonnet 5 US$ 12,01, Haiku 4.5 US$ 2,84 |
| 14/11/2026 | Anthropic | gasto | US$ 6,17 | verificador V1, etapa 2a (calibração no Opus): Opus 5.5 US$ 3,16, subagentes no Opus 5 US$ 2,37, Haiku 4.5 US$ 0,65 |
| 14/11/2026 | Anthropic | gasto | US$ 14,47 | verificador V1, etapa 2b (6 episódios no Opus): Opus 5.5 US$ 11,20, Haiku 4.5 US$ 2,14, Sonnet 5 US$ 1,14 |
