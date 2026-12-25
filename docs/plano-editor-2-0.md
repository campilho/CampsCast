# Editor 2.0: o Claude Opus 5.6

Proposto em 25/12/2026. Modelo novo leva número grande. O pedido do autor é
abrir 2027 com ele, no episódio 82, de 04/01, e dizer no ar que é o maior
período já pesquisado e que o modelo é novo.

## O que já se sabe

- **Preço igual ao do 5.5**: US$ 4 na entrada, 20 na saída e 0,20 no cache
  lido. O contexto também: 1 milhão de tokens.
- **O Claude Code da produção (2.1.326) roda o 5.6.** Ele avisa que não
  reconhece o nome, mas acerta o contexto, a saída máxima e o preço, e respeita
  o esforço: na mesma pergunta, pensou uns 50 tokens em `low`, 115 em `high` e
  400 em `max` (25/12, duas vezes cada). Dá para trocar só o modelo e deixar a
  versão do CLI para depois: uma mudança por vez.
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
| `scripts/precos.py` | o preço do 5.6 |
| `config/novidades.json` | o anúncio de 04/01 (abaixo) |
| `tests/smoke_test.sh` | o teste que confere o modelo pedido |

O prompt não muda. O Verificador e o Divulgador ficam no 5.5: trocar a régua
junto com o medido não deixaria comparar.

## Ensaios

Um depois do outro, nunca juntos, numa cópia fora do repositório e sem ir ao ar.
A variante é o commit acima, já pronto, por cima do código de hoje: o que se
ensaia é o que vai ao ar.

| Quando | O quê | Para quê |
|---|---|---|
| até 27/12 | 25/11 com o 5.6 | o dia em que o filtro cortou tudo: o que acontece se cortar de novo |
| até 27/12 | 17, 21 e 23/12 com o 5.6 | um dia pesado (20 min, US$ 9,43), um de janela de três dias e um leve; os três já foram ao ar com o 5.5 e têm a conta do Verificador |
| até 27/12 | 21/12 de novo com o 5.5 | quanto muda só por rodar outra vez, com a web de agora |
| 30/12 | `--data 2026-12-31`, com o 5.6 | janela de oito dias com notícia de verdade: tempo e tamanho |
| 03/01, 20:30 | `--data 2027-01-04`, com o 5.6 | o episódio quase inteiro: 12 dias, com o anúncio |

O primeiro bloco são cinco execuções e quatro conferências, umas duas horas.
O modelo sai do limite do Max (cada execução gasta de 3% a 9% da janela de cinco
horas); a conferência usa a API, cerca de US$ 1 por roteiro. **A chave dela
vence em 31/12 às 23:00**: sem renovar, o ensaio de 03/01 fica sem conferência.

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
- **O autor leu dois roteiros** e não prefere os do 5.5.

Se passar do tempo ou do custo, o mesmo dia roda em `medium` antes de desistir.
Se o filtro ou o CLI atrapalhar, a saída é ensaiar com o Claude Code 2.1.358, que
já conhece o 5.6: é um download de 340 MB, e aí são duas mudanças juntas.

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
3. Vai: commit da troca, suíte, e o episódio sai às 05:00.
4. Não vai: fica o 5.5, com o anúncio só da volta e dos 12 dias.

**Voltar atrás** depois de no ar é reverter esse commit: modelo, ficha e
anúncio mudam juntos, para o programa nunca dizer no ar um modelo que não é o
dele.

## Depois

- A versão do Claude Code, que completa 30 dias em 30/12, fica para depois de
  uma semana de 5.6 na produção.
- O Fable 5.2, previsto para janeiro, passa a ser comparado com o 5.6.
