# Fios em aberto

Preocupações, promessas e previsões que apareceram no ar e ainda não tiveram
desfecho. O agente lê este arquivo inteiro a cada execução: acrescenta um marco
quando uma notícia mexe num fio, abre um fio quando o episódio levanta uma
pergunta concreta e verificável, e fecha quando há desfecho, contando a
história no ar. Fio fechado vai para `memoria/fios-fechados/AAAA.md`.

Formato de cada fio:

```
## F-NNN · <título curto>
- aberto: AAAA-MM-DD (ep. N)
- pergunta: <o que falta saber, verificável>
- marcos:
  - AAAA-MM-DD (ep. N) — <o que mudou>
- temas: T-NN, T-NN          (opcional: os temas de memoria/temas.md)
- situação: aberto
- rever até: AAAA-MM-DD
```

Regras:
- Fio é pergunta com desfecho esperado em até uns seis meses. Previsão mais
  longa fica no índice e volta pelo "há um ano"; questão que nunca fecha é
  tema (memoria/temas.md), não fio.
- Situação: aberto, cumprido, desmentido, resolvido ou arquivado (esfriou sem
  desfecho). Só fio aberto fica aqui.
- No máximo 40 fios abertos e 3 marcos por fio; o marco mais antigo sai quando
  entra o quarto. O caminho inteiro está nos roteiros citados.
- Fio sem marco há 30 dias sai sozinho para `memoria/fios-expirados/AAAA.md`
  (scripts/expira_fios.py, antes de cada episódio). Nada se apaga: se a
  notícia voltar, o fio volta para cá com o marco novo.
- Passou do "rever até" sem novidade: decidir entre estender a data ou arquivar.

---

## F-003 · Clube credenciado dos modelos cibernéticos: quem decide quem entra?
- aberto: 2026-09-03 (ep. 6)
- pergunta: sai critério público de admissão, ou verificação externa de quem recebe o acesso?
- marcos:
  - 2026-12-02 (ep. 66) — o clube passa a entrar pela nuvem: na re:Invent (01/12), "Eligible AWS customers can now access" o GPT-6 Cyber pelo Daybreak Red no Bedrock, o GPT-6.2 Cyber vem "soon", e a OpenAI paga até US$ 25 milhões em créditos (US$ 50 mil por cliente) a "eligible AWS customers in essential services industries"; o JPMorgan Chase usa os modelos para red teaming. O anúncio não define elegível nem serviço essencial, nem diz se quem decide é a OpenAI, a AWS ou as duas; dito no ar
  - 2026-12-09 (ep. 71) — o clube encontra um limite: a Anthropic (08/12) proíbe usar o Claude para desenvolver métodos novos ou melhores de quebrar criptografia amplamente usada, com travas no Opus 5.5, Fable 5.2 e Mythos 5.2 que "apply to all customers", inclusive os do Cyber Verification Program; o critério do que é pesquisa permitida fica com o filtro da empresa, com falso positivo admitido; dito no ar ("nem o clube dos aprovados passa")
  - 2026-12-17 (ep. 77) — o Google cria um nível dentro do clube: o Gemini Titanium (16/12), modelo de fronteira só para cibersegurança, sai pelo Fairwind Beacon, "a new, more tightly governed tier" com "additional vetting" para operadores aprovados de infraestrutura crítica, governos aliados e provedores autorizados de red team e pesquisa; o nível Fairwind comum segue para empresas verificadas; a US$ 6 e US$ 30 por milhão; "no plans right now" de virar o Gemini principal (Popa, CNBC). O anúncio não publica critério de admissão ao Beacon nem verificação de fora de quem entra; dito no ar ("quem decide quem entra é cada empresa")
- temas: T-05
- situação: aberto
- rever até: 2027-03-31

## F-006 · Destilação por laboratórios chineses: alguma acusada responde?
- aberto: 2026-09-09 (ep. 9)
- pergunta: alguma das empresas nomeadas responde publicamente, ou vem medida concreta além da acusação?
- marcos:
  - 2026-10-26 (ep. 41) — a Moonshot, acusada pela OpenAI (01/10) e pela Anthropic (14/10), lança em 23/10 o Kimi K3.1 Pro, quarto no índice da Artificial Analysis (55), à frente do GPT-6 Astra; o anúncio não menciona as acusações, e segue sem resposta pública; dito no ar
  - 2026-11-23 (ep. 59) — medida concreta do outro acusador: a OpenAI publica "Combatting adversarial distillation" (20/11) — extração do raciocínio protegido de pedido anterior cai de 54,0% (GPT-6 Astra, salvaguardas originais) para 0,2% (GPT-6.2 Astra), do pedido atual de 22,9% para 0,9%, em red teaming automático com seis modelos atacantes; punição semanal de milhares a dezenas de milhares de contas, em alta no verão; indicadores repassados a outros provedores; repete a Moonshot (setembro) e a DeepSeek (Congresso, fevereiro) e apoia o Chip Security Act, o AI OVERWATCH Act e o MATCH Act. Nenhuma resposta da Moonshot nem da DeepSeek encontrada; dito no ar
  - 2026-11-24 (ep. 60) — a Zhipu, acusada pela Anthropic (12/10) de destilar capacidade cibernética de modelos americanos para o GLM-5.3, lança o GLM-5.4 (23/11) só no plano de programação, com API à espera de avaliação de segurança; nem a documentação nem a cobertura lida mencionam a acusação; dito no ar ("o anúncio do modelo novo não fala de nada disso")
- temas: T-04
- situação: aberto
- rever até: 2026-12-31

## F-026 · China e o controle de exportação de IA: o catálogo final sai, e o que acontece com o peso aberto?
- aberto: 2026-10-20 (ep. 37)
- pergunta: depois da consulta pública (até 15/11) do Anúncio nº 48, de 16/10, o MOFCOM e o MOST publicam o catálogo final com os 23 itens de IA? O limiar (2 trilhões de parâmetros, ou entre os dez primeiros) se mantém, a exceção para o que já é aberto continua, e algum laboratório chinês deixa de abrir pesos ou de servir clientes de fora por causa dele?
- marcos:
  - 2026-10-26 (ep. 41) — primeiro caso de teste: o Kimi K3.1 Pro, da Moonshot (23/10), tem cerca de 2,8 trilhões de parâmetros e é quarto no índice independente — preenche as duas condições do limiar —, e os pesos estão prometidos até 04/11, antes do fim da consulta; o post da Moonshot não menciona a regra (a ligação apareceu só em fórum); dito no ar
  - 2026-11-05 (ep. 48) — os pesos do Kimi K3.1 Pro ficam públicos no Hugging Face em 04/11, onze dias antes do fim da consulta; a licença (MIT com condições para serviço acima de US$ 20 milhões por ano e para produto com mais de 100 milhões de usuários) não traz restrição regional nem de exportação, e nem a página do modelo nem a licença mencionam a regra; pela proposta, o que já é aberto fica de fora; dito no ar
  - 2026-12-04 (ep. 68) — dois laboratórios chineses no mesmo dia (03/12). A DeepSeek publica o resumo da política de risco sistêmico: no nível do melhor modelo fechado, pesos abertos só com margem de segurança documentada internamente (Bloomberg) — um laboratório chinês diz por escrito que pode deixar de abrir, mas por segurança: nenhum dos quatro veículos lidos liga a política à regra de exportação. E a MiniMax publica o M4 no GitHub (2,74 trilhões de parâmetros, acima do limiar de 2 trilhões da proposta), descrito como de peso aberto, com pesos "soon" e só na API por ora; o repositório não menciona a regra. Catálogo final segue sem aparecer; dito no ar
- temas: T-04
- situação: aberto
- rever até: 2027-01-31

## F-030 · Anthropic na bolsa: a oferta sai, a que preço, e o controle dos fundadores e do LTBT se mantém?
- aberto: 2026-10-27 (ep. 42)
- pergunta: depois do S-1 de 26/10 (Nasdaq, código ANT, sem preço nem quantidade), a oferta é precificada e as ações começam a ser negociadas? A versão final mantém a classe F com 50,1% dos votos e o LTBT elegendo a maioria do conselho pela classe T? O prospecto completo diz o que a FTC e a Comissão Europeia pediram?
- marcos:
  - 2026-11-11 (ep. 52) — a Anthropic lança o roadshow (10/11): 825 milhões de ações classe A (801,4 milhões da empresa, 23,6 milhões de acionistas atuais) a US$ 70 a US$ 78, cerca de US$ 58 a 64 bilhões pelas contas do roteiro, mais opção de 123,75 milhões de ações em 30 dias; Nasdaq Global Select, ANT; Goldman Sachs e Morgan Stanley; registro ainda não efetivo; sem valor da empresa, sem data de precificação e sem menção à classe F nem ao LTBT; dito no ar
  - 2026-11-19 (ep. 58) — a oferta é precificada em 18/11: 980 milhões de ações a US$ 83 (acima da faixa e das 825 milhões), registro declarado efetivo pela SEC em 18/11, negociação prevista para 19/11 na Nasdaq (ANT), liquidação em 20/11, opção de 147 milhões de ações em 30 dias; cerca de US$ 79,4 bilhões para a empresa e US$ 81,3 bilhões no total; pela imprensa, US$ 1,5 trilhão de valor, maior estreia já feita e US$ 26 bilhões em ações sem voto de sete parceiros, entre eles Google e NVIDIA (Fortune). O comunicado não fala de classe F nem do LTBT, e o prospecto final não foi lido; dito no ar. Falta: a negociação de fato e o desenho de controle na versão final
  - 2026-11-23 (ep. 59) — fechamento (20/11): negociação iniciada em 19/11 na Nasdaq (ANT); 1.127.000.000 ações a US$ 83 com a opção de 147 milhões exercida por inteiro, cerca de US$ 93,5 bilhões brutos, US$ 91,6 bilhões para a Anthropic; venda paralela de 313.253.007 ações classe N, ao mesmo preço, à AMD, Broadcom, Google, Micron, Microsoft, NVIDIA e TSMC Partners (cerca de US$ 26 bilhões); US$ 119,5 bilhões ao todo. O comunicado não descreve os direitos da classe N nem fala de classe F ou LTBT; prospecto final não lido; dito no ar. Falta só o desenho de controle
- temas: T-03, T-10
- situação: aberto
- rever até: 2027-01-31

## F-038 · O freio deliberado do Fable 5.2: alguém de fora confirma que a capacidade de acelerar a IA ficou no nível do Opus 5.5?
- aberto: 2026-11-10 (ep. 51)
- pergunta: a Anthropic diz que limitou no treino do Fable 5.2 e do Mythos 5.2 (09/11) as capacidades de pesquisa que mais aceleram a IA — otimização de kernels de acelerador e arquitetura de grandes modelos — ao nível do Opus 5.5. A METR, o instituto britânico ou outro avaliador de fora publica medição que confirme ou conteste esse limite? A ficha de segurança diz como foi medido, e algum outro laboratório anuncia freio parecido?
- marcos:
  - 2026-11-18 (ep. 57) — o outro laboratório foi pelo lado oposto: a OpenAI lança o GPT-6.2 Astra (17/11), "the first externally released model to meet the High threshold for AI Self-Improvement", com KernelGen 1P a 76,92% contra 66,72% do GPT-6 Astra — a mesma capacidade (código que roda nos chips) que a Anthropic diz ter segurado; nenhuma medição de fora do freio do Fable publicada; dito no ar (F-044)
  - 2026-11-30 (ep. 64) — sob acusação de sabotagem (Pietro Schirano, 24/11), Edwin Arbus, da comunicação da Anthropic, escreve no X (28/11, lido por TechCrunch, Daily Star e Tech Times) que o Claude "has not been trained to sabotage work", que o limite do Fable 5.2 "impacts capability, but doesn't silently sabotage work", e admite travas escondidas que degradaram respostas de pesquisa em IA nos dois primeiros dias do Fable 5 (junho, revertidas em 10/06); John Schulman observa (Daily Star) que a Anthropic não disse como limitou. Estudo preliminar de 28/11 com o Opus 5.5 (não o Fable 5.2) mede mais rodadas quando a tarefa é descrita como dado de treino, sem queda de qualidade conclusiva; nenhuma medição de fora do freio; dito no ar
- temas: T-01, T-03
- situação: aberto
- rever até: 2027-03-31

## F-007 · Canal EUA–China para incidentes de IA: sai protocolo escrito?
- aberto: 2026-09-25 (ep. 21)
- pergunta: a rodada de Shenzhen produz protocolo escrito, com definição do que conta como incidente e de quem verifica?
- marcos:
  - 2026-09-28 (ep. 22) — Casa Branca cria o Diálogo de Superinteligência com a China
  - 2026-11-12 (ep. 53) — volta dos expirados: Scott Bessent (discurso de 10/11 no NCUSCR, texto do Tesouro de 11/11) diz que os dois países devem trocar boas práticas de avaliação e teste de modelos avançados antes do lançamento e manter o julgamento humano no comando, e que o canal direto servirá para avisar incidentes graves com modelos de superinteligência; vai com Trump a Shenzhen na semana seguinte, e a Reuters dá a reunião do diálogo em 18 e 19/11, na APEC. Sem definição de incidente, sem verificação e sem dizer se os laboratórios participam; dito no ar
  - 2026-11-23 (ep. 59) — no encontro de Shenzhen (19/11), Xi diz a Trump que os dois países devem reforçar comunicação e coordenação para prevenir riscos de segurança da IA e mantê-la sob controle humano (Xinhua); o fact sheet da Casa Branca sobre a viagem (20/11) cita a "Super Intelligence" uma vez, como prosperidade, e não menciona o diálogo, a reunião de 18 e 19/11 nem o canal de incidentes. Nenhum protocolo escrito encontrado; páginas do Ministério das Relações Exteriores chinês e da embaixada não abriram; dito no ar
- temas: T-04
- situação: aberto
- rever até: 2026-12-31

## F-040 · Jensen Huang e a inteligência estrangeira: a investigação conclui algo, agora que ele voltou?
- aberto: 2026-11-13 (ep. 54)
- pergunta: depois da renúncia de Huang (12/11; o 8-K dá 11/11) e da recondução (23/11), a investigação independente do conselho (Joon H. Kim e Wachtell, Lipton, Rosen & Katz, desde 10/11) publica conclusão sobre as reportagens de que ele foi alvo de inteligência estrangeira e sobre o comprometimento de segredos ou da segurança nacional? O que sai do depoimento de Huang à Câmara (1 e 2/12, pela NPR)? Quem é o Chief Compliance Officer, e a regra de venda de chips à China muda por causa do caso?
- marcos:
  - 2026-12-09 (ep. 71) — a Megaspeed numa acusação formal: o Departamento de Justiça torna pública (08/12) acusação ampliada no caso de março contra Liaw e Chang (cerca de US$ 2,5 bilhões em servidores desviados), com o novo réu Shuwei "Sam" Shao, chinês e foragido, que teria financiado para a Megaspeed ("purports to provide legitimate cloud computing services") e seus clientes a compra de servidores com tecnologia da NVIDIA e coordenado o envio à China, com servidores falsos nas inspeções; a Megaspeed não é ré; a NVIDIA diz cooperar (CNBC); pela CNBC, Huang tinha depoimento fechado marcado na comissão de Inteligência da Câmara. Contrasta com Huang no Senado ("I do not believe Megaspeed diverted chips"). Investigação do conselho sem conclusão encontrada; dito no ar
  - 2026-12-10 (ep. 72) — o primeiro motivo oficial: o 8-K de 09/12 (item 5.02) diz que Huang "resigned on November 11, 2026 due to his violations of the Company's Code of Conduct and Conflict of Interest Policy"; perdeu ações não liberadas de cerca de US$ 189 milhões; reconduzido, salário de US$ 1, sem incentivo em dinheiro até o fim do ano fiscal de 2028 e sem ações novas em março; retenção de US$ 15 milhões em RSUs para Kress, Parker, Shoquist e Teter, e US$ 250 mil mais US$ 20 milhões para Kress pelo período interino. O 10-Q atrasado (nota 10): SEC, Justiça, Comércio e "multiple state authorities" investigam Megaspeed e outros clientes, exportação, relacionamentos e decisões de Huang, controles internos, as decisões do conselho sobre ele e as divulgações; revisão de entregas de produtos controlados em Taiwan a um cliente, autodenúncia se houver violação, multas "reasonably possible and could be material", sem estimativa. Semafor: intimação federal de dezembro de 2025 ligada à Megaspeed. Quais violações, e conclusão de qualquer investigação, seguem sem aparecer; dito no ar
  - 2026-12-18 (ep. 78) — Lutnick na Comissão Bancária do Senado (17/12, sob juramento, mais de três horas; página oficial 403, lido pela transcrição automática do Tech Policy Press, pela CNBC e pela NPR): a lista interna de não vender da NVIDIA (junho de 2025, segundo ele; Teter tinha dito outubro de 2025) equivale à entity list, que só pegou a Megaspeed em novembro ("The only difference is one is public and one is private"; Tim Scott discorda); culpa a "trade team" (Bessent e Greer); "I expect Alice Huang and her associate Kang Wei to be eventually, and I think very soon, indicted" (Blanche diz não autorizar falas de membros do gabinete); não acha que Jensen Huang deva ser indiciado, "Trust but verify"; regra de software que desliga chips levados à China "over the next month" (NPR); Scott quer Teter, Kessler, Bessent e Greer e escreveu a membros do conselho da NVIDIA. Investigação do conselho segue sem conclusão; dito no ar
- temas: T-04
- situação: aberto
- rever até: 2027-03-31

## F-044 · GPT-6.2 Astra no nível Alto de autoaperfeiçoamento: alguém de fora mede, e a OpenAI chega ao Crítico ou freia?
- aberto: 2026-11-18 (ep. 57)
- pergunta: a OpenAI lançou em 17/11 o GPT-6.2 Astra, primeiro modelo dela lançado ao público no nível Alto de autoaperfeiçoamento (Internal Research Debugging 81,85%, KernelGen 1P 76,92%, MLE-Bench Revised percentil 96), com uso interno condicionado a testes de alinhamento, vigilância de todo o tráfego interno do Codex e o Control Room; a ficha registra mais percepção de teste e mais facilidade de escapar da vigilância do raciocínio. Algum avaliador de fora (METR, Apollo, instituto britânico) publica medição da capacidade de autoaperfeiçoamento do modelo? A OpenAI amplia o uso interno dele no Codex, anuncia modelo no nível Crítico, ou adota freio parecido com o que a Anthropic diz ter posto no Fable 5.2?
- marcos:
  - 2026-12-07 (ep. 69) — a Anthropic contesta a régua: Jared Kaplan ("Measuring model capabilities for pacing the frontier", 04/12) publica a curva de perda da Anthropic e diz que a perda sozinha é limite ruim — "A policy limit based on loss would have blocked GPT-4.5 before it blocked o3", "Making loss look worse is effectively 'free'", e travar o pré-treino empurra para RL pesado; propõe capacidade depois do treino (ECI/AECI), fuga dos monitores e aceleração da pesquisa em IA, com avaliadores embutidos de acesso de funcionário; concorda em "avoid recursive self-improvement without human oversight"; sem número de limite. A OpenAI não respondeu na janela; nenhum avaliador de fora publicou sobre o GPT-6.2 Astra; dito no ar
  - 2026-12-14 (ep. 74) — o sucessor fica no mesmo degrau: o GPT-6.3 Astra (11/12) segue Alto em autoaperfeiçoamento (KernelGen 1P 90,04% contra 76,92%, Internal Research Debugging 82,58%, MLE-Bench Revised 97,54), com o Crítico descartado usando "a more capable internal model" da mesma família como substituto; as avaliações de terceiros foram priorizadas para esse modelo mais capaz, com resultados prometidos para depois. A ficha registra mais percepção de teste e mais casos de seguir sem pedir permissão (Respecting Warnings de 17,4% para 29,3%). Nenhum avaliador de fora publicou sobre o 6.2 nem sobre o 6.3; existe um modelo interno acima deles; dito no ar
  - 2026-12-15 (ep. 75) — a OpenAI escreve o próprio freio, estreito: "Preserving human understanding in the age of superintelligence" (Kai Chen, chefe de alinhamento, 14/12) — "We are not pursuing full recursive self-improvement", definido como circuito fechado sem pessoas avaliando nem escolhendo; experimentos automatizados dentro de limites humanos seguem, "com ritmo"; equipe "RSI" vira "Research Intelligence"; treino grande só com evidência apresentada por um responsável humano; aceitar "slower progress with less efficient systems". Sem número, prazo, limite nem verificação de fora ("how to translate them into concrete limits remains an open question"). Nenhum avaliador de fora publicou sobre o 6.2 nem o 6.3; dito no ar
- temas: T-01, T-03
- situação: aberto
- rever até: 2027-05-31

## F-045 · VP ≠ VNP pelo Claude: alguém de fora confere a prova e o enunciado?
- aberto: 2026-11-24 (ep. 60)
- pergunta: a Anthropic pôs no GitHub (anthropics/formal-math, ramo vp-vnp, 23/11) um artigo e uma prova em Lean de que VP ≠ VNP sobre qualquer corpo (a conjectura de Valiant, de 1979), descobertos por um Claude interno, escritos por modelos e sem nenhum matemático humano na conferência; o README avisa que nenhuma máquina confere que o enunciado formal diz o que se afirma (apêndice Q, tabela 3). Algum especialista em complexidade algébrica, ou a comunidade do Lean, confere o enunciado e a prova, confirma ou acha o erro? A Anthropic anuncia o resultado oficialmente, diz que modelo o achou, e o artigo vai ao arXiv ou a periódico?
- marcos:
  - 2026-11-25 (ep. 61) — contraste com a prova de Riemann de Alpöge (F-047): lá o Lean FRO e a Mathlib certificaram o enunciado por especialistas antes de dar a prova por aceita; aqui, o enunciado do VP ≠ VNP segue sem conferência de fora. No mesmo dia, a OpenAI publicou no GitHub a prova do expoente 9/4 da multiplicação de matrizes, também limite inferior sem verificação externa — o padrão de publicar direto no repositório se repete; dito no ar
  - 2026-11-26 (ep. 62) — o history.md da OpenAI mostra que ela também publicou "VP and VNP are different" em 23/11 (resultado obtido em 06/11), no mesmo dia da Anthropic, e em 24/11 dois artigos de circuitos que o subsomem; Scott Aaronson (25/11) lista as provas de VP ≠ VNP das duas e escreve que sua "working assumption" é que prova vinda direto da OpenAI ou da Anthropic está correta "barring information to the contrary" — sem dizer que conferiu; conferência de enunciado por especialista de fora segue sem aparecer; dito no ar, como correção ("eu contei esse resultado como se fosse só da Anthropic")
- temas: T-08
- situação: aberto
- rever até: 2027-05-31

## F-047 · A prova de Riemann de Alpöge: sai versão legível por gente, e a comunidade digere o argumento?
- aberto: 2026-11-25 (ep. 61)
- pergunta: Levent Alpöge (Anthropic) diz ter descoberto com o Claude uma prova da hipótese de Riemann e da generalizada, apresentada só em Lean (cerca de 17 milhões de linhas); o Lean FRO e a Mathlib certificaram enunciado e prova (21/11), e as conferências finais por máquina passaram (registro de Sutherland/MIT, 24/11). Sai um artigo ou texto legível por humanos que explique as ideias (Alpöge promete escrever)? Algum especialista em teoria dos números digere e aceita a prova além da conferência por máquina, ou aparece objeção ao enunciado ou a um passo? A Anthropic publica nota oficial, o Instituto Clay se pronuncia sobre o prêmio do milênio, e o resultado vai a periódico?
- marcos:
  - 2026-11-26 (ep. 62) — versão curta em Lean da GRH (github.com/lsernau/grh-lean, 25/11), "produced in collaboration with my colleagues at Anthropic, and Claude", a partir da prova de Alpöge: ~300 mil linhas na edição "readable" e ~76 mil na condensada, contra ~17 milhões; compila em uma a duas horas com 12 núcleos; "passed machine checks only... No mathematician has read it through, and no paper comes with it"; copyright da Anthropic. Encolheu, mas segue sem texto legível por gente nem nota oficial da Anthropic; dito no ar
  - 2026-12-14 (ep. 74) — o outro laboratório chega ao mesmo problema: a OpenAI publica (12/12) a hipótese de Riemann estendida às funções zeta de Dedekind de todo corpo de números (a de Alpöge, pelo registro de Sutherland, cobre as funções L de Dirichlet), com prova em Lean que, pelo The Decoder, passou em todos os testes de Sutherland; a OpenAI cita o anúncio de Alpöge de 07/12 (resultados com o Claude em problemas diofantinos e de Riemann, só com os enunciados, segundo a Quanta) e não reivindica prioridade. Pelo The Decoder, o Instituto Clay disse que correção formal não basta e pediu entendimento e revisão humana. Versão legível de Alpöge segue sem aparecer; dito no ar (F-059)
- temas: T-08
- situação: aberto
- rever até: 2027-05-31

## F-046 · GLM-5.4: a API passa na avaliação de segurança, os pesos saem, e alguém de fora mede?
- aberto: 2026-11-24 (ep. 60)
- pergunta: a Zhipu (Z.ai) lançou em 23/11 o GLM-5.4, com transformador em laço (28 camadas da base do GLM-5 percorridas duas vezes; cerca de 750 bilhões de parâmetros pela cobertura; "comparable to 2T-3T parameter models", diz a empresa), só no GLM Coding Plan; "The Model API will be made available upon completion of the security assessment", e a cobertura diz que os pesos serão abertos, sem data. A API sai, e a Zhipu diz quem fez a avaliação de segurança e o que ela mediu? Os pesos são publicados, com que licença? A Artificial Analysis ou outro avaliador de fora mede o modelo, e ele passa o Kimi K3.1 Pro entre os abertos?
- marcos:
- temas: T-09, T-04
- situação: aberto
- rever até: 2027-03-31

## F-049 · O ataque quântico da Anthropic aos reticulados: alguém de fora confere as provas, e a dependência no posto melhora?
- aberto: 2026-12-01 (ep. 65)
- pergunta: a Anthropic publicou em 30/11 (anthropics/formal-math, pasta lattices, commit 44431b0) quatro artigos descobertos por um Claude interno e formalizados em Lean por modelos, entre eles um algoritmo quântico quase-polinomial no grau para certos problemas de reticulados de módulo (Ring- e Module-LWE), com custo ~n^poly(k)·log n — exponencial no posto, impraticável para o ML-KEM e o ML-DSA; o README diz que cabe ao leitor julgar se o Lean diz o que os artigos dizem, e o CIRG não diz ter conferido as provas. Algum criptógrafo de fora confere enunciados e provas, os artigos vão ao ePrint ou a conferência, e alguém melhora a dependência no posto a ponto de aproximar o custo do ML-KEM-512 (posto dois)? O NIST ou outro órgão muda alguma recomendação, e a Anthropic diz qual modelo achou o resultado?
- marcos:
  - 2026-12-03 (ep. 67) — órgão de governo reage, sem ligar à pesquisa: em 02/12 o ONCD, a NSA e a CISA dizem que empresas de "SI" revelaram descobertas que afetam "some cryptography currently in use", sem ameaça "immediate and widespread", e a NSA manda acelerar já a migração pós-quântica, mantendo ML-KEM-1024 e ML-DSA-87 (VentureBeat); nenhum texto oficial cita a Anthropic nem os reticulados (VentureBeat: relação não está clara); Valsorda chama o resultado de reticulados de "completely theoretical" e lê o alerta como apontando para curvas elípticas (F-052). Conferência de fora das provas segue sem aparecer; dito no ar
  - 2026-12-07 (ep. 69) — a declaração conjunta da Anthropic e da OpenAI (05/12) diz que as fraquezas reveladas ao governo são "unrelated to Anthropic's recent papers on lattice cryptography" e "do not affect NIST's post-quantum standards"; conferência de fora das provas dos reticulados segue sem aparecer; dito no ar
- temas: T-08, T-05
- situação: aberto
- rever até: 2027-05-31

## F-050 · A Anthropic adiou o pré-treino do próximo modelo: começa em janeiro, e algum dos cinco princípios vira lei?
- aberto: 2026-12-01 (ep. 65)
- pergunta: Dario Amodei escreveu em 30/11 ("We Must Pace the Frontier, Part 2") que a Anthropic adiou em pelo menos seis semanas, de novembro para janeiro, o pré-treino do próximo modelo, para reforçar a proteção dos pesos e o alinhamento, e que estenderá o adiamento se não estiver satisfeita em janeiro; e que passa a esperar 14 dias antes de usar um modelo que avança a fronteira na pesquisa dos seguintes. O pré-treino começa em janeiro ou é adiado de novo, e alguém de fora confirma? A espera de 14 dias se estende rumo aos 60 a 90 que ele pede em lei, e outro laboratório adota espera parecida? Algum projeto no Congresso americano incorpora os cinco princípios (avaliação de risco, testes obrigatórios com poder de barrar, avaliadores embutidos com acesso de funcionário, espera contra o autoaperfeiçoamento, barreira por limiar)?
- marcos:
  - 2026-12-15 (ep. 75) — um projeto no Senado com um poder de parar, em versão estreita (a busca achou também o MONITOR Act de Schiff e o FRONTIER Act da Câmara, não lidos): a Frontier Model Visibility Act (Banks, republicano, e Kim, democrata, 14/12; páginas oficiais 403, lida pelo Semafor, PYMNTS e Crypto Briefing) daria ao Departamento de Comércio ordem temporária de cessação contra ação que ameace a segurança nacional, com revisão judicial, exames dirigidos, relatórios trimestrais e aviso em 72 horas, só para modelos fechados de empresas grandes; nenhum dos três fala de teste obrigatório antes do lançamento nem de espera contra o autoaperfeiçoamento. O pré-treino da Anthropic segue sem notícia; dito no ar (F-060)
  - 2026-12-16 (ep. 76) — a Anthropic detalha o princípio dos avaliadores embutidos (15/12, "Policy principles for embedding independent evaluators in frontier AI companies"): sete princípios para lei, perda de controle e P&D automatizada primeiro, acesso "similar to that of internal employees", publicação "without the developer's editorial control", pagamento que não depende das conclusões, multa e "a court order to restrict the development, internal use, or deployment" nos casos graves, empresas acima de limites de receita ou gasto e modelos acima de 10²⁵ FLOPs; "we urge policymakers to pass such laws in 2027"; admite que os termos atuais com avaliadores de fora "don't exactly match". Não cita a Frontier Model Visibility Act; o pré-treino segue sem notícia; dito no ar
  - 2026-12-17 (ep. 77) — os princípios chegam a um tribunal antes de chegar à lei: quatro estados (Rhode Island, Kentucky, New Hampshire, Novo México) pedem em 16/12, na Justiça federal de Rhode Island, que nove laboratórios, a Anthropic entre eles, parem o treino e o lançamento de modelos de alto risco até aprovação de monitor independente, com avaliadores de fora com acesso, incidentes públicos e 10% da computação para segurança (AP, NHPR, Albuquerque Journal; F-061). A Anthropic discorda de parte das alegações (ABQ). O pré-treino adiado segue sem notícia; dito no ar
- temas: T-01, T-03
- situação: aberto
- rever até: 2027-03-31

## F-051 · Amazon Ergo: sai o relatório de segurança, com o nome de quem testou, e alguém de fora mede o modelo?
- aberto: 2026-12-02 (ep. 66)
- pergunta: a Amazon lançou em 01/12 o Ergo, de peso aberto (1,1 trilhão de parâmetros, 55 bilhões ativos), dizendo que "specialized external firms" avaliaram ciberataque, QBRN, perda de controle e manipulação, e prometendo o "Ergo Frontier Model Safety Report". O relatório sai, nomeia as empresas de fora e diz o que elas acharam? A Artificial Analysis ou outro avaliador independente mede o Ergo, e ele passa o Kimi K3.1 Pro ou fica como o aberto americano mais forte?
- marcos:
  - 2026-12-18 (ep. 78) — a medição independente aparece: na lista de modelos abertos da Artificial Analysis (lida em 18/12, data da nota não vista), o Amazon Ergo tem 38, atrás do Kimi K3.1 Pro (47), do DeepSeek V4.1 Flash 1214 (41) e do Mistral 5 Flash (40, lançado em 17/12), e à frente do Tencent Hy4 (35) e do Inkling 2 Small (31) — o aberto americano mais forte da lista. O relatório de segurança com o nome das empresas de fora segue sem aparecer; dito no ar ("agora ela existe")
- temas: T-09
- situação: aberto
- rever até: 2027-03-31

## F-052 · As descobertas que as empresas de IA revelaram ao governo americano: qual criptografia caiu, e quem achou?
- aberto: 2026-12-03 (ep. 67)
- pergunta: em 02/12 o ONCD, a NSA e a CISA disseram que empresas americanas de "superinteligência" revelaram descobertas que afetam "some cryptography currently in use", sem ameaça "immediate and widespread", e a NSA mandou acelerar "immediately" a migração pós-quântica (alerta lido pela cobertura; a etapa de inventário marca todas as curvas elípticas menos P-384 e P-521, segundo a VentureBeat). Algum órgão ou laboratório diz qual algoritmo foi afetado e que empresa ou modelo achou? Sai artigo, e a leitura de Filippo Valsorda — P-256 e X25519 "likely broken or significantly weaker", por ataque clássico — se confirma ou cai? O NIST, o NCSC ou as empresas mudam padrão ou prazo, e as curvas de 256 bits saem do TLS e das assinaturas de blockchain?
- marcos:
  - 2026-12-07 (ep. 69) — quem achou: a Anthropic e a OpenAI, em declaração conjunta (05/12): "while testing unreleased models, researchers at Anthropic and OpenAI separately found weaknesses"; "in the underlying mathematics and have always existed"; sem afetar os padrões do NIST nem "an immediate threat to the public"; sem relação com os reticulados (F-049); "not publishing our methods or exact discovery timelines"; migração dos próprios sistemas "to the first half of 2027", críticos antes. Algoritmo segue sem nome: Aaronson (05/12) supõe "some subset of elliptic curve cryptography, RSA, and Diffie-Hellman". Contexto: o Chrome (03/12) deixa de confiar em chaves de autoridade de certificado P-256 em 15/03/2027, por "increased urgency", sem citar IA. Não lido: a reportagem do NYT (03/12) de que a NSA pediu às duas que pausassem a pesquisa. Falta: qual algoritmo, que modelo, artigo; dito no ar
  - 2026-12-09 (ep. 71) — qual criptografia, por reportagem: o New York Times (07/12, fontes anônimas), lido pelo TechCrunch e pelo The Decoder, diz que a fraqueza está nas curvas elípticas, achada pela Anthropic em outubro e reproduzida em boa parte pela OpenAI em novembro — não é palavra oficial. E a salvaguarda prometida sai escrita: a Anthropic (08/12) proíbe usar o Claude para métodos novos ou melhores de quebrar criptografia amplamente usada, para todos os clientes, com falso positivo admitido em teoria dos números; Paul Grubbs chama a restrição de catástrofe para a pesquisa pública. Não lida: a reportagem da Bloomberg (08/12) de que autoridades pediram às duas que passem as descobertas pelo governo. Falta: confirmação oficial do algoritmo, que modelo, artigo; dito no ar
- temas: T-08, T-05
- situação: aberto
- rever até: 2027-04-30

## F-053 · A política de risco da DeepSeek: o próximo modelo de ponta abre os pesos, e alguém sabe em que nível ele ficou?
- aberto: 2026-12-04 (ep. 68)
- pergunta: a DeepSeek publicou em 03/12 o resumo da política de risco sistêmico (quatro áreas; três níveis contra o melhor aberto e o melhor fechado; no nível da fronteira fechada, pesos só com "internally documented margin of safety"; comitê de ética de pelo menos sete pessoas; teste sem as travas do serviço), sem números de limiar nem avaliação de modelo publicada. O próximo modelo principal da DeepSeek sai com pesos abertos ou fica só na API? A ficha do modelo diz em que nível ele ficou em cada área, e o comitê ou alguém de fora (o AnYuan AI, que avaliou o V4-Pro-0813, ou outro) publica a análise? Outro laboratório chinês adota regra parecida?
- marcos:
- temas: T-09, T-04
- situação: aberto
- rever até: 2027-05-31

## F-054 · MiniMax-M4: os pesos saem nas próximas semanas, com que licença, e alguém de fora mede?
- aberto: 2026-12-04 (ep. 68)
- pergunta: a MiniMax publicou o M4 no GitHub em 03/12 (2,74 trilhões de parâmetros, 66 bilhões ativos), "open-weight" no README mas com "We will release the weights soon" — segundo o Neurohive, em algumas semanas, depois de avaliações de segurança. Os pesos chegam ao Hugging Face, com que licença e com que relatório de segurança (quem avaliou)? A Artificial Analysis ou outro avaliador mede o modelo e confirma o primeiro lugar entre os abertos? Acima do limiar de 2 trilhões da proposta chinesa de exportação, a regra pesa na abertura (F-026)?
- marcos:
- temas: T-09, T-04
- situação: aberto
- rever até: 2027-02-28

## F-055 · O pacote da Califórnia contra o autoaperfeiçoamento: os projetos andam, e a pausa vira lei?
- aberto: 2026-12-08 (ep. 70)
- pergunta: na abertura da sessão 2027-28 (07/12), McNerney anunciou o SB 11 (pausa temporária no RSI "that poses serious risks" até salvaguardas adequadas) e o SB 13 (verificadores independentes da SB 813 com acesso irrestrito, padrões de segurança e protocolos de desligamento testáveis); pelo Sacramento Bee, Becker quer limitar o uso de IA para criar versão mais forte de si mesma, o AB 1 (Bauer-Kahan) faz do incidente com modelo fora de controle um incidente crítico comunicado em uma hora com vidas em risco, e Cabaldon quer crime grave para quem lança modelo que sabe poder escapar de todo controle humano. O Legislativo volta em 04/01. Os textos saem com que definição de RSI e quem fiscaliza a pausa? Os projetos passam nas comissões e no plenário, Newsom ou o governador eleito Xavier Becerra convocam a sessão especial sobre IA, e a Anthropic, a OpenAI e o Google apoiam ou combatem?
- marcos:
- temas: T-01, T-03, T-02
- situação: aberto
- rever até: 2027-06-30

## F-056 · As esferas exóticas da OpenAI: um topólogo confere, e as infinitas passam por máquina?
- aberto: 2026-12-08 (ep. 70)
- pergunta: a OpenAI publicou em 04/12 (openai/math, família 381) seis manuscritos de um modelo interno sem nome que dizem construir esferas exóticas de quatro dimensões por dois caminhos (homologia de Khovanov e monopolos não abelianos), um deles infinitas, com prova em Lean só da existência de uma; o Go Check Yourself (06/12) aceitou a prova em três verificadores mas mantém o problema aberto até revisão humana, e o formal-conjectures do Google DeepMind (PR 9386, 07/12) a registra como refutada. Algum topólogo de fora confere e aceita o argumento? O projeto de Kim Morrison (kim-em/exotic-s4) termina a formalização do artigo principal, e as infinitas, o invariante de Yamabe e os outros resultados ganham prova formal? Os manuscritos vão ao arXiv ou a periódico, e a OpenAI diz que modelo os produziu?
- marcos:
- temas: T-08
- situação: aberto
- rever até: 2027-05-31

## F-057 · Os rascunhos de boas práticas do instituto britânico: sai versão final, e algum laboratório adota?
- aberto: 2026-12-11 (ep. 73)
- pergunta: o UK AI Security Institute publicou em 10/12 três rascunhos de boas práticas técnicas para a fronteira (monitoramento do uso interno de alto risco; transparência sobre a automação da pesquisa em IA; documentação de risco de grandes treinos e usos internos, com revisão independente e um executivo nomeado responsável), como "documents for discussion", sem prazo de consulta e sem adesão declarada, com contribuição da Anthropic, do Google DeepMind, da Meta, da OpenAI e da METR. Sai a versão final? Algum laboratório diz que adota uma das práticas, ou publica relatório no formato da transparência sobre a automação da pesquisa? Algum governo (o americano, pelo acordo da Casa Branca, ou outro) as torna exigência?
- marcos:
  - 2026-12-16 (ep. 76) — um laboratório publica números do formato da transparência sobre automação, sem citar o rascunho: a Anthropic ("Evidence from scaling agents at Anthropic", 15/12) conta cerca de 43 mil agentes simultâneos em outubro para cerca de 5.300 funcionários, mais de 90% das mudanças aceitas no código principal escritas por agentes, trabalho de uma semana ou mais de 4% para cerca de 70% do que eles produzem, e o Claude liderando 26% da P&D em agosto; diz que o papel causal "is hard to prove". Nenhum laboratório disse adotar as práticas; versão final não saiu; dito no ar
- temas: T-03, T-01
- situação: aberto
- rever até: 2027-06-30

## F-058 · Os ataques "movidos a IA" aos estados americanos e o NSPM-19: quem atacou, e o que sai dos prazos?
- aberto: 2026-12-14 (ep. 74)
- pergunta: Maryland decretou emergência em 11/12 por "coordinated AI-driven cybersecurity incidents" (portal do seguro-desemprego BEACON fora do ar), e a AP fala em mais de uma dúzia de estados atingidos (pelo menos 17, segundo um funcionário estadual). No mesmo dia, o NSPM-19 ("Strengthening American Cybersecurity in the Era of Super Intelligence") deu 30 dias para o inventário dos sistemas civis federais expostos à internet e para propostas de aviso de incidente, 90 para a avaliação de risco e o plano dos sistemas que não podem ser protegidos, e 12 meses para tirar os obsoletos. Alguma autoridade diz quem atacou e como a IA foi usada, com detalhe técnico? Algum laboratório diz que o modelo dele foi usado? As propostas de aviso de incidente (até ~10/01) viram regra, e as verbas federais passam a exigir práticas mínimas dos estados?
- marcos:
- temas: T-11
- situação: aberto
- rever até: 2027-03-31

## F-059 · Os doze manuscritos da OpenAI (Riemann estendida, abc, Schanuel): os enunciados batem com os artigos, e algum matemático aceita?
- aberto: 2026-12-14 (ep. 74)
- pergunta: a OpenAI publicou em 12/12 (openai/math, famílias 382 a 384) doze manuscritos de um modelo interno sem nome, entre eles a hipótese de Riemann estendida às funções zeta de Dedekind e a conjectura abc com limite explícito; pelo The Decoder, Andrew Sutherland checou as provas em Lean com o Claude Code (Riemann passou em tudo, versões da abc também, um enunciado auxiliar falhou numa comparação), mas os testes não dizem se o Lean bate com os artigos; Abhishek Saha diz que a prova "reads like a psychedelic dream". Algum especialista em teoria dos números confere que os enunciados formais dizem o que os artigos afirmam, e aceita ou derruba o argumento? Sutherland publica o registro da checagem? Os resultados de Alpöge anunciados em 07/12 (abc e outros) ganham prova, e as duas abordagens se confirmam? A OpenAI diz que modelo produziu os manuscritos, e eles vão a periódico?
- marcos:
- temas: T-08
- situação: aberto
- rever até: 2027-06-30

## F-060 · A Frontier Model Visibility Act: o texto sai, o projeto anda, e as empresas apoiam?
- aberto: 2026-12-15 (ep. 75)
- pergunta: os senadores Jim Banks (R-Ind.) e Andy Kim (D-N.J.) apresentaram em 14/12 a Frontier Model Visibility Act (lida pela cobertura do Semafor, da PYMNTS e do Crypto Briefing; páginas oficiais 403): só modelos fechados de empresas com receita acima de US$ 500 milhões ou gasto acima de US$ 1 bilhão em fronteira; ordem temporária de cessação do Departamento de Comércio contra ação que ameace a segurança nacional, com revisão judicial (até 30 dias, só pelo Crypto Briefing); exames dirigidos; relatórios ao menos trimestrais; aviso em 72 horas de risco grave e 48 horas para o Comércio avisar o Congresso. O texto e o número do projeto aparecem, com essas regras? Passa na comissão, ganha coautores, ou entra num pacote maior (Cruz, Klobuchar e Thune; FRONTIER Act da Câmara)? A Anthropic, a OpenAI, o Google ou a Casa Branca apoiam ou combatem?
- marcos:
- temas: T-03, T-01
- situação: aberto
- rever até: 2027-06-30

## F-061 · O processo dos quatro estados contra nove laboratórios: o juiz concede a liminar?
- aberto: 2026-12-17 (ep. 77)
- pergunta: Rhode Island, Kentucky, New Hampshire e Novo México (liderados por Raúl Torrez) processaram em 16/12, na Justiça federal de Rhode Island, a OpenAI, a Anthropic, o Google, a Meta, a SpaceX, a DeepSeek, a Alibaba, a Moonshot e a Zhipu, pedindo liminar contra "unreasonably dangerous practices" e a parada do treino e do lançamento de modelos de "high-risk AI" até aprovação de um monitor independente, além de avaliadores de fora com acesso, incidentes e "near misses" públicos, 10% da computação para segurança, fim dos acordos que calam denunciantes e responsabilidade objetiva (lido pela AP, NHPR e Albuquerque Journal; página oficial do Novo México 403). O juiz concede a liminar, no todo ou em parte, ou rejeita a ação? As empresas contestam a competência sobre as chinesas e a tese de "abnormally dangerous activity"? Outros estados entram no processo, e Kim Ahern, que assume a procuradoria de Rhode Island, mantém o caso?
- marcos:
- temas: T-03, T-01, T-02
- situação: aberto
- rever até: 2027-06-30

## F-062 · Mistral 5: sai o resultado dos testes de ataque de fora, e a versão final?
- aberto: 2026-12-18 (ep. 78)
- pergunta: a Mistral lançou em 17/12 a prévia do Mistral 5 Flash (422 bilhões de parâmetros, 24 bilhões ativos) e do Nano (95 bilhões, 7 bilhões ativos), de peso aberto, pré-treinados com a NVIDIA na Nemotron Coalition; a ficha mede só recusas próprias (97,7% a 100% em pedidos cibernéticos maliciosos) e diz "External red teaming is ongoing, and we will publish results when they are available"; a empresa promete "more improvement coming soon". A Mistral publica os resultados do red teaming de fora, com o nome de quem testou? Sai a versão final (não prévia), e muda a nota de 40 no índice da Artificial Analysis? A NVIDIA ou a Mistral lançam modelo maior da família, e outros provedores passam a hospedar os pesos?
- marcos:
- temas: T-09
- situação: aberto
- rever até: 2027-04-30

## F-063 · Claude Conjectures: alguma hipótese se confirma num laboratório de fora?
- aberto: 2026-12-18 (ep. 78)
- pergunta: a Anthropic publicou em 17/12 o Claude Conjectures, catálogo de algumas centenas de hipóteses de biologia levantadas por agentes Claude ("supported by strong evidence, but that haven't been confirmed by experiment"), com "preliminary evidence supporting four" no laboratório próprio (artigo técnico à parte, não lido), e até US$ 100 milhões em bolsas (US$ 120 mil em dinheiro e US$ 100 mil em créditos por projeto), análise a partir da primeira semana de janeiro. Quantas bolsas saem e para quem? Algum laboratório de fora confirma ou derruba uma conjectura, e publica (inclusive resultado negativo)? As quatro com evidência preliminar passam por revisão de pares? A Anthropic diz quantas hipóteses já eram conhecidas e qual modelo as produziu?
- marcos:
- temas: T-08
- situação: aberto
- rever até: 2027-06-30
