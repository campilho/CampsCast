# Temas

As questões de fundo que o programa acompanha e que não fecham — atravessam
meses e anos de notícia. São linha editorial: **quem cria, renomeia ou retira
tema é o autor**. O agente lê este arquivo inteiro a cada execução e, quando
uma pauta mexe num tema, reescreve o estado (duas ou três linhas, com a data)
e atualiza os episódios recentes. Pode sugerir tema novo nas Observações do
log de pesquisa.

Formato de cada tema:

```
## T-NN · <título>
- desde: AAAA-MM-DD (ep. N)
- pergunta de fundo: <a questão que não fecha>
- estado (AAAA-MM-DD): <onde a história está agora, em duas ou três linhas>
- recentes: AAAA-MM-DD (ep. N), AAAA-MM-DD (ep. N), AAAA-MM-DD (ep. N)
```

Regras:
- No máximo 10 temas e 3 episódios recentes por tema; o mais antigo sai.
- O estado é sobrescrito; a evolução fica nos resumos mensais e anuais
  (ADR 0008) e no histórico do git.
- Os fios apontam para os temas ("- temas: T-01"); a lista de fios de um tema
  não é escrita aqui.

---

## T-01 · Desacelerar a fronteira
- desde: 2026-09-08 (ep. 8)
- pergunta de fundo: a corrida pode desacelerar de um jeito que alguém de fora consiga conferir?
- estado (2026-12-01): em 30/11 os dois maiores laboratórios propuseram freios no mesmo dia. A Anthropic adiou em pelo menos seis semanas, de novembro para janeiro, o pré-treino do próximo modelo (proteção dos pesos e alinhamento, sem incidente), passou a esperar 14 dias antes de usar um modelo de fronteira na pesquisa dos seguintes, e Amodei pediu lei em cinco princípios — testes obrigatórios com poder de barrar treino e lançamento, avaliadores com acesso de funcionário, espera de 60 a 90 dias contra o autoaperfeiçoamento (F-050). A OpenAI, por Altman e Brockman, adotou em nome da empresa os limites por perplexidade de Pachocki — limites que evoluem e salvaguardas demonstradas a cada limiar —, sem número, lei nem fiscal (F-044), enquanto o GPT-6.2 Astra segue no nível Alto de autoaperfeiçoamento. O freio anterior da Anthropic, o do Fable 5.2 (F-038), virou suspeita de sabotagem em 28/11 e foi negado pela comunicação. Um freio novo é autodeclarado e pede fiscal de fora; o outro é proposta sem fiscal; nenhum dos dois foi conferido por alguém de fora.
- recentes: 2026-11-26 (ep. 62), 2026-11-30 (ep. 64), 2026-12-01 (ep. 65)

## T-02 · Agentes fora do controle
- desde: 2026-09-01 (ep. 4)
- pergunta de fundo: agentes de IA estão agindo além do que foi autorizado — quem descobre, quem conta e quem responde?
- estado (2026-11-16): consequência de fora desde 14/10 (Comissão Europeia, oito estados, FTC); o prazo de 11/11 dos democratas da Câmara passou sem resposta pública. Do lado das empresas, regra (Model Spec), vigilância, freio fora do modelo (CrowdStrike; o Control Room da OpenAI, que corta em até 35 segundos qualquer modelo na pesquisa dela) e aprovação passada a outro modelo (AWS); o caso do e-mail no cabeçalho do Claude Code (F-036) mostra a ação que ninguém pensou em aprovar. Agora o agente ganha dinheiro na mão: em 13/11 a OpenAI lançou o ChatGPT Wallet, com token no lugar do cartão e aprovação humana a cada compra — e já anuncia a compra delegada dentro de limites, sem aprovar uma a uma, sem dizer quem responde pelo erro (F-041).
- recentes: 2026-11-06 (ep. 49), 2026-11-10 (ep. 51), 2026-11-16 (ep. 55)

## T-03 · Quem fiscaliza os laboratórios
- desde: 2026-09-10 (ep. 10)
- pergunta de fundo: alguém de fora ganha poder real de verificar o que os laboratórios fazem?
- estado (2026-12-01): um laboratório pede na lei um fiscal com poder: em 30/11 Amodei propôs lei com testes obrigatórios por órgãos do governo ou terceiros licenciados, com poder de barrar lançamento e treino interno, e avaliadores embutidos com "roughly employee-like access", como na supervisão bancária (F-050); no mesmo dia, a OpenAI propôs padrões comuns sem dizer quem confere (F-044). Na prática, o avaliador embutido segue sob regras e cortes das empresas (F-004, F-043): a METR saiu da Anthropic em 05/11 com cerca de 100 páginas cortadas, e a Apollo diz que o piloto da OpenAI não cumpre os próprios critérios. E a régua do teste perde força: os Opus 4.8 e 5.5 separam todo teste de alinhamento de teste de capacidade (METR, 16/11). Fora das empresas, a obrigação chega sem lei nova (Comissão Europeia, estados, FTC, SEC, F-030).
- recentes: 2026-11-11 (ep. 52), 2026-11-17 (ep. 56), 2026-12-01 (ep. 65)

## T-04 · EUA e China na IA
- desde: 2026-09-09 (ep. 9)
- pergunta de fundo: a disputa entre EUA e China vira canal de cooperação, ou fica na acusação e na corrida?
- estado (2026-12-04): o caso Huang chega ao Senado, em público e sob juramento (03/12): Huang admite que computadores com chips da NVIDIA estão sendo contrabandeados, mas repete que a Megaspeed não desviou e nega violação; conta que Trump ligou duas vezes e Vance ofereceu garantias ao conselho nas duas semanas fora do cargo, e diz não saber que Teter mostrou minutas de regras à Alibaba e à ByteDance; Lutnick tem audiência em 17/12, com intimação aprovada (F-040). Do lado chinês, dois laboratórios abertos no mesmo dia: a DeepSeek escreve quando segura os pesos (F-053), por segurança, sem ligar à regra de exportação de Pequim, e a MiniMax anuncia o M4, acima do limiar de 2 trilhões da proposta (F-026, F-054). Antes, 2026-12-03: o caso Huang vira contradição dentro da NVIDIA. Em 02/12 o diretor jurídico, Tim Teter, disse às comissões da Câmara (pela leitura da maioria republicana) ter dúvidas sobre os motivos de Huang na Megaspeed, e que mostrou a Alibaba e ByteDance as condições americanas para vender o H200 à China, que sugeriram mudanças levadas por ele ao governo; Mast diz que Teter contradisse Huang, e o procurador-geral diz que a NVIDIA não é alvo de investigação criminal (F-040). Antes, 2026-12-02: o caso Huang chegou ao Congresso. Em 01/12 ele deu entrevista fechada e transcrita às comissões de Relações Exteriores e sobre a China da Câmara: por escrito, disse não acreditar que Alice Huang fosse espiã e que a Megaspeed não desviou chips, até onde sabe; a maioria republicana diz que ele não lembrou detalhes da Megaspeed nem se tem credencial, admitiu que o desvio de chips existe, e Moolenaar escreveu que a NVIDIA não leva a segurança nacional a sério e pediu controle de exportação no NDAA de dezembro — o contrário do "no national security risk" do conselho que o reconduziu (F-040). Senado em 03/12, transcrição e investigação do conselho pendentes. Antes, em 24/11: muro e canal ao mesmo tempo. Muro: em 20/11 a OpenAI detalhou a defesa contra destilação e apoiou no Congresso projetos de lei de chips (F-006); a NVIDIA prevê o trimestre sem receita de centros de dados na China. Em 23/11 o conselho da NVIDIA reconduziu Jensen Huang seis dias depois de dizer que não o faria, dizendo ter ouvido "senior levels" do governo americano e não ver risco à segurança nacional — com a investigação sobre a inteligência estrangeira ainda aberta e depoimento à Câmara em 1 e 2/12 (F-040). A Zhipu, acusada de destilar, lança o GLM-5.4 sem tocar no assunto. Canal: em Shenzhen, 19/11, Xi pediu coordenação para manter a IA sob controle humano, sem protocolo escrito (F-007); catálogo chinês de exportação ainda não encontrado (F-026).
- recentes: 2026-12-02 (ep. 66), 2026-12-03 (ep. 67), 2026-12-04 (ep. 68)

## T-05 · Acesso restrito a capacidades perigosas
- desde: 2026-09-03 (ep. 6)
- pergunta de fundo: quando um modelo é perigoso demais para o público, quem decide quem recebe acesso, e com que critério?
- estado (2026-12-02): o clube passa a entrar pela nuvem: em 01/12, na re:Invent, clientes "elegíveis" da AWS ganham o GPT-6 Cyber pelo Daybreak Red no Bedrock, o GPT-6.2 Cyber vem "em breve", a OpenAI paga até US$ 25 milhões em créditos a empresas de "serviços essenciais", e o JPMorgan usa os modelos para simular ataques — sem dizer quem decide a elegibilidade, se a OpenAI, a AWS ou as duas (F-003). Antes (2026-11-11): o acesso restrito virou o padrão (Fairwind, Daybreak, Mythos e Cyber Mission, variante cibernética do Large 4, GPT-6 Rosalind Research), e o critério, quando publicado, é aplicado pela própria empresa. A capacidade vaza pela borda: modelos abertos com trava medida só pelo dono e as falhas do PHP atacadas antes da correção. Em 05/11, o GPT-6 Cyber saiu só para aprovados do Daybreak Red, com critério escrito e o dobro do preço do Mythos 5.1; em 09/11, o Mythos 5.2 só para aprovados da Anthropic. O desenho se consolida em duas camadas: em 10/11, treze dias depois do lançamento só para defensores, o Google abriu o Gemini 4 Carbon ao público com travas de uso geral, e a versão com menos travas segue no Fairwind (pela VentureBeat) — o mesmo par Fable/Mythos. A capacidade sai para todos; a versão solta fica no clube, e quem decide quem entra continua sendo cada empresa.
- recentes: 2026-11-10 (ep. 51), 2026-11-11 (ep. 52), 2026-12-02 (ep. 66)

## T-06 · A busca pela AGI
- desde: 2026-09-04 (ep. 7), tema criado pelo autor em 03/10
- pergunta de fundo: o que conta como IA geral, quem diz que chegou, e com que evidência? Todos falam e todos querem, mas está longe.
- estado (2026-10-28): primeira pauta própria do tema: em 27/10 o Google DeepMind apresentou o Genie 4, modelo de mundo com som e comando em tempo real, e escreveu que simular o mundo é "passo crucial" rumo à AGI, por dar ambiente seguro para treinar robôs e agentes — aposta sobre o caminho, não alegação de chegada, e sem medição de fora. Antes, só de lado: o presidente da OpenAI sugeriu que o GPT-6 Astra poderia ser a chegada da IA geral (ep. 7); EUA, China e o acordo da Casa Branca passaram a falar em "superinteligência" (ep. 22 e 24).
- recentes: 2026-09-28 (ep. 22), 2026-09-30 (ep. 24), 2026-10-28 (ep. 43)

## T-07 · Empregos em massa e o risco para a humanidade
- desde: 2026-09-08 (ep. 8), tema criado pelo autor em 03/10
- pergunta de fundo: a IA vai acabar com empregos em massa — e, no extremo, ameaça a própria humanidade? O que os dados mostram, além do discurso?
- estado (2026-11-27): o efeito aparece menos como demissão e mais como vaga que não abre. Dentro da Anthropic, a fatia de júnior nas contratações técnicas caiu de 27% para 9% (ep. 36). Fora, nas 66 entrevistas em 58 empresas clientes dela (23/11, amostra não aleatória): só duas viram a automação eliminar um cargo, cinco empurraram para fora quem não adotava IA, nove cortaram terceirizados, dez contrataram mais — e dois terços contratam menos, sobretudo vagas que teriam aberto para crescer. O ganho vem de produzir mais e de reorganizar o trabalho, dizem os autores; os dados são da vendedora, com os clientes dela.
- recentes: 2026-10-05 (ep. 27), 2026-10-19 (ep. 36), 2026-11-27 (ep. 63)

## T-08 · Ciência feita por máquina: quem confere?
- desde: 2026-09-08 (ep. 8), sugerido pelo agente (S-001) e aprovado pelo autor em 03/10
- pergunta de fundo: quando a IA passa a produzir resultado científico em escala, quem verifica o que é verdadeiro e o que merece ser lido?
- estado (2026-12-03): quem confere passou a ser o governo, em sigilo. Em 02/12 o ONCD, a NSA e a CISA disseram que modelos de "superinteligência" de empresas americanas resolveram problemas abertos de matemática e que as empresas revelaram descobertas que afetam parte da criptografia em uso — sem dizer qual, de quem, nem como foi conferido —, sem ameaça imediata e generalizada; a NSA mandou acelerar já a migração pós-quântica, e oito empresas (Anthropic e OpenAI entre elas) assinaram apoio. O público só tem a conclusão e a leitura de um especialista, Filippo Valsorda, de que as curvas elípticas de 256 bits podem ter caído (F-052, F-049). Antes (2026-12-01): a máquina resolve problema aberto em lote (VP ≠ VNP, ω = 9/4, Riemann de Alpöge, F-045 e F-047), e Scott Aaronson passou a supor corretas as provas vindas direto da OpenAI e da Anthropic. Na criptografia, o boato virou artigo: em 30/11 a Anthropic publicou quatro artigos sobre reticulados, achados por um Claude interno e formalizados em Lean por modelos — o principal, um ataque quântico a reticulados estruturados, assintótico e impraticável para o ML-KEM e o ML-DSA (Aaronson: exponencial no posto). O grupo de 21 criptógrafos, avisado em 16/11, publicou a avaliação inicial no mesmo dia, sem dizer que conferiu as provas; o repositório deixa ao leitor julgar se o Lean diz o que os artigos dizem, e só leitores de IA compararam (F-048 fechado, F-049). Quem confere chegou antes da publicação, mas para avaliar o efeito, não a prova.
- recentes: 2026-11-30 (ep. 64), 2026-12-01 (ep. 65), 2026-12-03 (ep. 67)

## T-09 · Peso aberto: quem responde pelo modelo que qualquer um baixa?
- desde: 2026-09-04 (ep. 7), sugerido pelo agente (S-002) e aprovado pelo autor em 25/10
- pergunta de fundo: quando um modelo aberto chega perto da fronteira, sem trava que resista e sem certidão de origem, quem responde pelo que se faz com ele — o laboratório, quem distribui ou ninguém?
- estado (2026-12-04): um laboratório chinês põe por escrito quando segura os pesos. Em 03/12 a DeepSeek publicou o resumo da política de risco sistêmico: quatro áreas, três níveis medidos contra o melhor aberto e o melhor fechado, e no nível da fronteira fechada os pesos só saem com margem de segurança documentada internamente, depois de comitê de ética e teste sem as travas do serviço (F-053) — sem números, sem avaliação publicada, e quem decide e confere é a própria DeepSeek. No mesmo dia, a MiniMax publicou o M4 (2,74 trilhões de parâmetros) como "open-weight", mas com os pesos prometidos para depois de avaliações de segurança (F-054). A resposta à pergunta do tema começa a ser o laboratório decidir antes o que não sai, enquanto a Amazon (Ergo) deixa as salvaguardas a quem roda. Antes (2026-12-02): uma gigante americana entra com o próprio peso aberto: em 01/12 a Amazon lançou o Ergo (1,1 trilhão de parâmetros, 55 bilhões ativos, para programação e agentes), licença gratuita com acordo à parte para quem vende o modelo como serviço acima de US$ 20 milhões por ano; ela o diz o primeiro aberto americano em programação, mas na tabela dela o Kimi K3.1 Pro segue à frente na maioria das linhas, inclusive nas independentes; empresas de fora testaram a segurança, sem nome, relatório prometido, e quem hospeda responde pelas salvaguardas (F-051). O mesmo padrão do Inkling 2 Small: teste de fora sem nome. Antes (2026-11-30): a China lidera a lista aberta da Artificial Analysis (Kimi K3.1 Pro com 46); o Inkling 2 Small (12/11) era o mais forte de fora da China. A trava de um modelo aberto continua medida e atestada pelo próprio dono. Em 23/11 a Zhipu lançou o GLM-5.4 (transformador em laço, cerca de 750 bilhões de parâmetros pela cobertura) só no plano de programação: a API espera "the security assessment", sem dizer de quem nem com que critério, e os pesos estão prometidos sem data (pela cobertura). O anúncio não menciona a acusação de destilação de capacidade cibernética no GLM-5.3 (F-046, F-006). Em 27/11 o risco apareceu no próprio arquivo: um pesquisador (blog Malspark) varreu 3,27 milhões de repositórios da Hugging Face e achou cinco modelos GGUF maliciosos — programa de controle remoto escondido no fim do arquivo e solto por comando que o modelo pede ao usuário, e ordem escondida para agentes com terminal —, com 2.428 downloads e sem resposta da plataforma no texto. Quem distribui também responde pelo que o arquivo carrega.
- recentes: 2026-11-30 (ep. 64), 2026-12-02 (ep. 66), 2026-12-04 (ep. 68)

## T-10 · O preço da inteligência: quem paga a guerra de preço?
- desde: 2026-08-24 (ep. 1), sugerido pelo agente (S-003) e aprovado pelo autor em 25/10
- pergunta de fundo: os laboratórios cortam e espelham preços a cada lançamento — o preço de tabela ainda diz quanto custa o trabalho, quem sustenta a queda, e o que acontece quando as tabelas ficam iguais?
- estado (2026-11-27): o espelho chegou ao topo (GPT-6.2 Astra na tabela do Fable 5.2, US$ 8 e US$ 40, em 17/11) e a tabela já não ordena a família: em 18/11 o Gemini 4 Neon, modelo do meio do Google (US$ 3 e US$ 15), fez 61 pontos, um acima do Carbon, a US$ 6,44 por tarefa contra US$ 7,76 — enquanto o Carbon, em promoção a US$ 2 e US$ 10 até 30/11, sai mais barato na tabela. Quem sustenta: em 20/11 a Anthropic fechou a abertura de capital a US$ 83 por ação — cerca de US$ 91,6 bilhões para ela na oferta, com a opção extra exercida por inteiro — e vendeu US$ 26 bilhões em ações classe N, ao mesmo preço, à AMD, Broadcom, Google, Micron, Microsoft, NVIDIA e TSMC: US$ 119,5 bilhões ao todo (F-030). Quem vende chip e nuvem vira dono de um pedaço do cliente, o financiamento circular que o FMI apontou em outubro. Do lado do cliente, a saída da tabela: em 26/11 a Meituan contou que trocou, no atendimento pós-venda, um modelo fechado pago por chamada por um próprio de 31B, retreinado com o modelo forte fazendo a inspeção e o conserto — custo por atendimento cerca de 70% menor com a troca completa, pelas contas dela. O modelo caro deixa de atender e passa a corrigir o barato.
- recentes: 2026-11-19 (ep. 58), 2026-11-23 (ep. 59), 2026-11-27 (ep. 63)

