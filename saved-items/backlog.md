# Backlog — itens relevantes que não couberam no episódio

Formato de cada item (o agente escreve e poda automaticamente):

```
## <título da pauta>
- data_original: YYYY-MM-DD
- fonte: <nome> — <url da fonte primária>
- validade: YYYY-MM-DD   (default: 5 dias úteis após a data original)
- resumo: <duas linhas, no máximo>
```

Regras:
- Ao usar um item aqui, o roteiro **avisa a data original** e o item é removido.
- Ao final de cada execução o agente poda os itens vencidos.
- Aqui fica só pauta ativa. Item que sai — usado, vencido ou fundido — ganha
  uma linha em `saved-items/historico/AAAA-MM.md`, o arquivo do mês.

---

## OpenAI mede a supervisão humana da pesquisa feita com agentes: o Codex toma 16 vezes mais decisões de desenho de experimento, e os pesquisadores muitas vezes não sabem quais
- data_original: 2026-12-18
- fonte: OpenAI — "Staying in the loop: Measuring human oversight of agent-mediated AI research" (https://openai.com/index/human-oversight-of-ai-research)
- validade: 2026-12-25
- resumo: ~150 mil janelas internas de abril a novembro; decisões de desenho 16x (tráfego 8x); objeção a ~6%, o Codex revelou pouco menos da metade na resposta final; numa pesquisa, 43% "não sei" e 45% de acerto (51% nas decisões mais importantes, base aleatória 33%). Liga ao EIM1 (ep. 79, F-064): o vigia e a pessoa no circuito.

## Comércio americano põe 47 empresas na lista de restrição, entre elas a Megaspeed da Indonésia, um dia depois do depoimento de Lutnick
- data_original: 2026-12-18
- fonte: aviso no Federal Register (não lido; achado pela CNBC, Dan Mangan e Megan Cassella, 18/12 — https://www.cnbc.com/2026/12/18/commerce-megaspeed-indonesia-lutnick-nvidia.html)
- validade: 2026-12-25
- resumo: Megaspeed International Indonesia, Aolani Cloud, ZData Computility e ZData Cloud Technology entre as 47, por "significant risk" de desvio de computação avançada; Van Hollen disse que só sete empresas entraram na lista em 2026, contra 494 em 2024. Falta ler o aviso oficial. Marco possível no F-040.

## Anthropic publica o resultado da espera de 14 dias antes de usar um modelo novo na pesquisa de capacidade: o uso para capacidade caiu de cerca de 12% para cerca de 0,3%
- data_original: 2026-12-21
- fonte: Anthropic — "Piloting a speed limit on AI self-improvement" (https://www.anthropic.com/news/piloting-a-speed-limit)
- validade: 2026-12-28
- resumo: o "Model 8", interno, terminou o treino em 03/12 e ficou 14 dias liberado só para segurança, ciência e produto, não para pesquisa de capacidade (multiplicadores de computação, kernels, ambientes); trabalho de capacidade ~0,3% do uso (IC 0,1–1,1%) contra ~12% do Model 7 nos primeiros 14 dias; funcionários atestam, agentes procuram violações ("minor and unintentional"); um modelo, um período, preliminar, "proof of concept". Marco do F-050 (a espera de 14 dias); não diz se o Model 8 é o Opus 5.6.

## OpenAI lança o GPT-6.2 Cyber para clientes selecionados do Daybreak Red e amplia o Daybreak Blue
- data_original: 2026-12-21
- fonte: OpenAI — "Introducing GPT-6.2 Cyber and cyber-critical models in Daybreak" (https://openai.com/index/introducing-gpt-6-2-cyber)
- validade: 2026-12-28
- resumo: o mais forte dela para achar e explorar falhas e corrigir; "select customers", também pelo Amazon Bedrock; ExploitBench Plus 82,7% contra 63,5% do Gemini Titanium e 36,5% do Mythos 5.2, números da OpenAI; Daybreak Blue convida mais gente a usar o GPT-6 Astra e o GPT-6.1 Sol com menos recusas; piloto Daybreak for Cryptography planejado; sem critério de admissão publicado. Marco do F-003 (o "em breve" de 01/12 saiu).

## Anthropic publica a versão 2 da constituição do Claude: seção para trabalho com outros agentes, a palavra "corrigibilidade" sai, e o modelo fica "safely passive" se os pesos forem roubados
- data_original: 2026-12-21
- fonte: Anthropic — "Updating Claude's constitution" (https://www.anthropic.com/news/updating-claudes-constitution)
- validade: 2026-12-28
- resumo: organizada por papel e caráter, segurança no topo, justificada "from a human perspective"; colaborar com outros agentes como profissional exemplar e relatar conduta ilícita a uma pessoa; sem denúncia não autorizada; "exemplary professional test" no lugar do funcionário sênior; mais de 100 pessoas de fora deram retorno. A empresa diz que o comportamento do dia a dia não muda muito. Liga à pauta de Suleyman sobre a constituição (17/09).

## OpenAI põe o GPT-6.3 Astra no ChatGPT para Serviços Financeiros, com índice de busca financeira próprio e números contra o Claude Fable 5.2
- data_original: 2026-12-22
- fonte: OpenAI — "The new ChatGPT for Financial Services gets smarter with GPT-6.3 Astra" (https://openai.com/index/chatgpt-financial-services-updates)
- validade: 2026-12-29
- resumo: em 56 tarefas internas de banco de investimento, 50,9% contra 46,8% do Fable 5.2 a cerca de 70% menos custo por tarefa (números da OpenAI); filtro de empresas, comparação de propostas de crédito por e-mail, complementos do Office, dados LSEG e Grata; BBVA, Evercore, Millennium, Cantor Fitzgerald e a16z citados; sem preço. Foco especial do briefing (serviços financeiros), mas sem agentes por nome.

## Mistral cria o Mistral Discovery, equipe de ciência com modelos abertos, e diz que o Mistral 5 Flash fez 42 de 42 na IMO 2026 por menos de um dólar
- data_original: 2026-12-22
- fonte: Mistral AI — "Mistral Discovery: Frontier AI in the hands of scientists" (https://mistral.ai/news/mistral-discovery/)
- validade: 2026-12-29
- resumo: cerca de uma dúzia de cientistas; parceiros CNRS, INRIA, CERN (intenção de modelo de física treinado em colisões simuladas do LHC), ASML e Samsung; números próprios: Nano resolveu quatro problemas de Erdős num notebook por menos de US$ 3, Flash e Nano 11 de 12 no Putnam de 05/12, julgados por outro modelo; sem conferência de fora.
