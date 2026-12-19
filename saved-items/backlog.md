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

## 255 criptógrafos pedem à Anthropic e à OpenAI que revertam as restrições à pesquisa de criptografia
- data_original: 2026-12-11
- fonte: carta aberta — https://cryptography-letter.ai/
- validade: 2026-12-18
- resumo: 175 acadêmicos, 42 da indústria e 38 estudantes (Boneh, Hellman, Schneier, Green, Rogaway, Dwork, Lindell) pedem acesso dos pesquisadores aos modelos mais capazes, com salvaguardas estreitas; dizem que as duas anunciaram limites. Falta confirmar a restrição da OpenAI e uma resposta das empresas (em 15/12, busca não achou resposta pública de nenhuma das duas; em 16/12 a CNBC fala em mais de 300 signatários, Hellman e Schneier entre eles).

## DeepSeek lança o V4.1-Flash-1214, de peso aberto sob MIT, treinado em chips da NVIDIA e no Ascend 950DT da Huawei
- data_original: 2026-12-14
- fonte: DeepSeek — notas de atualização da API, entrada de 14/12 (https://api-docs.deepseek.com/updates/) e ficha no Hugging Face (https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214)
- validade: 2026-12-21
- resumo: atualização do Flash (~763 bilhões de parâmetros, 1 milhão de tokens) com chamadas de ferramenta em paralelo e uso do computador; Terminal-Bench 4.1 de 39,2 para 61,1 e OSWorld 2.1 de 74,9 para 83,3, números da própria DeepSeek; preço da API igual. Ficha sem seção de segurança e sem citar a política de risco de 03/12 (F-053). Falta medição de fora.

## Google põe no app Gemini um agente que acompanha o dia e compra com o Google Pay, com aprovação em um toque
- data_original: 2026-12-14
- fonte: Google — "new Gemini agent" (https://blog.google/innovation-and-ai/products/gemini-app/new-gemini-agent/), sem data na página; SiliconANGLE, 14/12
- validade: 2026-12-21
- resumo: aba de agente gratuita nos EUA, Canadá, Austrália e Coreia do Sul: resumo matinal, alertas, liga para empresas, espera promoção e paga com o Google Pay (só EUA), com confirmação por voz ou um toque antes de compra ou mensagem; Gemini Live passa ao Gemini 4 Live. Liga ao F-041 (compra delegada); falta dizer quem responde pelo erro.

## Anthropic desmonta operação russa que usou o Claude como "back office" para recrutar estrangeiros para a guerra na Ucrânia com falsas ofertas de emprego
- data_original: 2026-12-15
- fonte: Anthropic — "Disrupting the use of Claude in a deceptive recruitment operation for Russia's war in Ukraine" (https://www.anthropic.com/news/disrupting-deceptive-recruitment-russia)
- validade: 2026-12-22
- resumo: GTG-23003, atribuída "with high confidence" à Skala Technologies (Moscou); ao menos 12 contas; CRM, roteiros em três línguas, app com módulo "Export to FSB"; alvos no Zimbábue, Essuatíni, RDC, Botsuana, Equador e mais 10; ~190 pessoas em setembro, ao menos 15 chegaram à Rússia, uma alistada. Meta e OpenAI acharam o mesmo por conta própria (relatório da OpenAI não lido).

## OpenAI mostra o GPT-6 Cyber adaptando ao vivo um exploit de falha do NGINX que o roteiro fixo não conseguia explorar
- data_original: 2026-12-15
- fonte: OpenAI — "Dynamic Weird Machine Programming", Dave Aitel (https://openai.com/index/dynamic-weird-machine-programming)
- validade: 2026-12-22
- resumo: CVE-2026-123007 (estouro de heap no HTTP/2 do NGINX), achada pela Ikotas Labs com o Codex e corrigida nas versões 1.31.9 e 1.30.7; o exploit fixo falhou em todas as rodadas sob carga, o agente chegou à execução de código em todas as observadas, sem contagem de tentativas; a OpenAI pede para rever notas CVSS com teste assistido por IA. Sem replicação de fora.
