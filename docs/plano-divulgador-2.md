# Divulgador 2.0: o que esquenta, por onde chegar e quanto converte

Proposto em 28/11/2026, a pedido do autor: um primeiro "agente de marketing".
Os números de audiência ficam em `privado/`; aqui vai o desenho e o que se
mede. O Divulgador 1.0 ([plano](plano-divulgador.md),
[ADR 0014](decisions/0014-o-divulgador.md)) monta a pauta do post do autor.
O 2.0 é um papel novo, por isso número grande: ele também lê a semana de fora
(o que está quente) e o resultado de cada canal.

**Revisto em 26/12/2026.** O autor deu ao agente uma meta de seguidores para o
fim de março e mudou os canais. O que mudou:

| Antes (28/11) | Agora |
|---|---|
| um post por mês | um post a cada duas semanas |
| nada pago | dois testes pagos, um de cada vez, com teto e regra de parada |
| canal 1: amigos e WhatsApp | sai; começa pelo Instagram do autor |
| YouTube em terceiro | canal do programa, pelo feed, em janeiro |
| comunidades e newsletters | saem; entra o autor como convidado, um podcast por trimestre |
| três perguntas | cinco: entram os concorrentes e as respostas das IAs |

A meta, os valores e a lista de quem o radar acompanha ficam em `privado/`.

## As cinco perguntas

1. **O que está quente e cabe na nossa pauta?** Os temas que chamam atenção
   na semana, dentro do `config/briefing.md`. Não é para correr atrás de
   clique; é para saber que nome as pessoas procuram e que história vale um
   post.
2. **Por onde o programa chega a quem ainda não ouve?** Hoje: os posts do
   autor no LinkedIn e o boca a boca. A pergunta é o que vem depois: amigos e
   WhatsApp, o Instagram do autor, um Instagram do programa, YouTube, Google,
   outros podcasts.
3. **Quanto cada canal converte?** De quem viu para quem ouviu e para quem
   seguiu, por canal e pelo custo do canal: tempo do autor e, um dia,
   dinheiro. É essa métrica que um cliente vai pedir se o programa, ou o
   jeito de fazê-lo, virar produto.
4. **O que os outros fizeram que vale aprender?** Podcasts de IA em português
   e criadores do assunto, toda semana (o radar, abaixo).
5. **As IAs nos recomendam?** Se alguém pergunta a um assistente qual podcast
   ouvir para acompanhar notícias de IA em português, o CampsCast aparece?
   Dez perguntas fixas, uma vez por mês.

## O que já se sabe (detalhe em `privado/audiencia.md`)

- O programa cresce quando o autor posta e quase não cresce sem post.
- O boca a boca aparece nos números, sem rótulo: em 24/11, sem post, os plays
  do dia e os visitantes do site saltaram juntos, quase todos no celular e sem
  origem. O autor tinha falado do programa com o time.
- Mais da metade das impressões no Spotify vem da Busca (ver o
  [Editor 1.5](plano-editor-1-5.md)).
- O site só sabe de onde veio a visita quando ela traz referência, e o link
  aberto no WhatsApp ou num aplicativo não traz.

## Princípios

- **Medir antes de divulgar.** Um canal sem link rastreável não ensina nada.
  A Fase 0 é só medida.
- **Um canal novo por vez**, com o mesmo tipo de link. O YouTube pode andar
  junto, porque os plays de lá não entram na conta do Spotify.
- **Pago, só como teste** (revisto em 26/12): orçamento fixo, um de cada vez,
  depois de um dia sem anúncio para medir o alcance natural, e com um custo por
  seguidor que manda parar. Quem paga e liga é o autor.
- **O agente não publica.** Como no 1.0, ele prepara e o autor decide e
  posta. Nada de automação no LinkedIn (os termos proíbem) nem raspagem de
  rede social.
- **Só contagens.** Nada de dado pessoal de ouvinte; o que é da audiência
  fica em `privado/`.

## O funil e as métricas

| Etapa | O que se mede | De onde vem |
|---|---|---|
| Alcance | impressões no Spotify; visitas ao site; alcance do post | Descobertas no Spotify for Creators; `acessos_site.py`; o autor (LinkedIn, Instagram) |
| Clique | cliques no link do canal | links de compartilhamento do Spotify for Creators; `?de=` no site |
| Play | plays atribuídos ao link; plays por dia | Spotify for Creators |
| Consumo | conclusão média, tempo de consumo | Spotify for Creators |
| Retenção | seguidores, ouvintes recorrentes | Spotify for Creators |

**Os links do Spotify for Creators medem cliques, plays e taxa de conversão**
na seção Compartilhamento das Descobertas. A janela é de 7 dias: o play conta
se vier até 7 dias depois do clique. Só valem os links copiados do próprio
painel (o link copiado do aplicativo não é contado), e não há seguidor por
link ([ajuda do Spotify](https://support.spotify.com/us/creators/article/link-sharing-referral-data/)).
O link é de um episódio publicado: no Spotify for Creators, o ícone de
compartilhar do episódio, e "New link" cria um link com nome, que só o autor
vê. O clique único só conta quando o link abre no aplicativo do Spotify.
**A conferir:** se a seção Compartilhamento separa os números por link (a
ajuda fala só do total do período), o que permitiria um link por canal.
A ajuda também fala em link "for your show or an episode", mas só ensina o
do episódio. E a página do link chama de "Plays" o que o glossário chama de
"Plays (from clicks)"
([glossário](https://support.spotify.com/us/creators/article/analytics-glossary/)).
**Visto pelo autor em 29/11:** o link do programa também ganha nome. Fica em
Início → compartilhar → aba Programa → Novo link, com o destino escolhido
entre o programa e um episódio, e abre a página do programa, com o botão de
seguir. O primeiro, `amigos`, foi criado assim, depois de um primeiro
`amigos` no episódio 58, que não será usado. Os links, com o `si=` que os
identifica, ficam em `privado/divulgacao.md`, fora do repositório.

As conversões que dá para calcular hoje: impressão→play (o painel dá a do
programa), clique→play (por link) e uma aproximação de play→seguidor (novos
seguidores sobre plays da semana). A definição de play do Spotify mudou em
11/06/2026 (30 segundos); a série começa depois disso.

**Para um cliente, um dia**, o painel mensal guardaria, sempre com as mesmas
definições:
- plays por episódio nos primeiros 7 e 30 dias;
- ouvintes no mês, seguidores, recorrentes e conclusão;
- custo por episódio, que já está no registro;
- custo de cada seguidor novo por canal.

## Fase 0: medir, sem modelo e sem custo (a partir de 30/11)

1. **Links rastreáveis.**
   - O autor cria no Spotify for Creators os links de compartilhamento do
     programa e confere se o painel separa por link.
   - No site, `campscast.com.br/?de=whatsapp` (e `linkedin`, `instagram`,
     `amigos`) passa a ser contado pelo `acessos_site.py`. É uma mudança
     pequena, com teste: ler o `cs-uri-query` do registro do CloudFront, só
     o valor de `de`. A página de privacidade ganha uma frase.
   - **Feito em 28/11.** Só vira contagem o canal da lista `canais_site` do
     `config/divulgacao.json`; qualquer outro valor é "(outro)", sem o texto.
     Medido no mesmo dia: o registro do CloudFront não tinha o campo
     `cs-uri-query` (são 11 campos escolhidos em 20/11). O autor acrescenta no
     console, a mudança leva até 12 horas, e um `?de=teste` confere que chega.
     O autor acrescentou em 29/11; o campo aparece no registro das 00:01 e o
     `?de=teste` chegou no das 00:06, com a query inteira.
2. **Termômetro em sombra, como a varredura.** Um script sem modelo,
   `scripts/termometro.py`, grava `logs/termometro-AAAA-MM-DD.md` uma vez por
   semana. Ele não entra em prompt nenhum. Fontes candidatas, todas gratuitas
   e lidas com a biblioteca padrão:
   - **paradas de podcast de tecnologia no Brasil.** Na Apple há um endpoint
     JSON não documentado (`rss.marketingtools.apple.com`, por país; o filtro
     de gênero ainda está **a conferir**), e a página do Spotify Podcast
     Charts. As duas dizem que programas e que episódios de tecnologia em
     português estão subindo, e com que título;
   - **Hacker News:** a API do Algolia dá as histórias de IA com pontos e
     comentários da semana;
   - **Hugging Face:** os modelos em alta, pela API pública;
   - **o nosso próprio painel:** quais episódios tiveram mais impressões, e
     com que título;
   - **a busca do Spotify,** pela API (o mesmo app do [Editor 1.5](plano-editor-1-5.md)):
     se os nomes da semana trazem episódios em português, e quais.

   O Google Trends tem API oficial só em alfa, para testadores aprovados, e
   sem os "Trending Now"
   ([Google](https://developers.google.com/search/apis/trends)). O autor pode
   se inscrever; os endpoints não oficiais quebram e ficam de fora. O X é
   pago, e o Reddit restringe a API.

   **Depois de duas semanas, a pergunta é uma só:** o que o termômetro
   apontou bateu com o que funcionou no nosso painel? Fonte que não ajuda
   sai, como foi feito com a varredura.

   **Feito em 28/11** (`config/termometro.json`). Roda na sexta do relatório,
   depois da publicação, como o tráfego do GitHub; `TERMOMETRO=0` desliga, e
   o ensaio e a sombra o desligam. O que se mediu nas fontes:
   - a Apple responde pelo RSS antigo do iTunes, que ainda filtra por gênero
     (1318, Tecnologia); o endpoint novo não respondeu;
   - o Spotify, pelo JSON da página de paradas (`technology` e
     `top-episodes`, sem documentação). A parada de episódios é a geral do
     Brasil, e só fica o episódio com IA no título: com a descrição entravam
     Bitcoin e economia;
   - dos programas de IA das paradas, o RSS vem pela Apple; os exclusivos do
     Spotify ficam sem episódios e dizem isso;
   - nome de big tech só conta no Hacker News se o título também falar de IA,
     e palavras que também são português ("ia", "meta", "nova") não contam.

   A primeira leitura (21 a 27/11, 6 segundos) já respondeu a uma pergunta do
   autor: a volta do Huang à NVIDIA esteve em quatro episódios de programas
   brasileiros de IA na semana e foi a história de IA com mais pontos no
   Hacker News. O que o título de 24/11 poderia ter puxado estava ali.
3. **Registro semanal padronizado.** Os números de sexta, lidos pela extensão
   do Chrome, passam a ir também para `privado/dados/spotify-semanal.json`,
   com as mesmas chaves toda semana. É a série que o painel comercial vai usar.

## Fase 1: os canais, um por vez

**Ordem de 26/12:** posts do autor no LinkedIn (a cada duas semanas), Instagram
do autor (dois stories por semana, por quatro semanas), YouTube pelo feed, o
autor como convidado. A tabela abaixo é a de 28/11 e fica como registro.

Na ordem do mais barato e mais medível para o mais caro:

| Ordem | Canal | O que o autor faz | O que se mede | Por que nessa ordem |
|---|---|---|---|---|
| 1 | **Amigos, time, WhatsApp** | manda o episódio da semana com o link rastreável | cliques e plays do link | já funciona sem rótulo (24/11); falta medir |
| 2 | **Instagram do autor** (stories) | posta a capa do dia (já sai pronta do `capa.py`) com o link | cliques e plays do link; visualizações do story | custa minutos; testa se a rede pessoal ouve |
| 3 | **YouTube**, pelo RSS | cadastra o feed uma vez no YouTube Studio | visualizações e inscritos no YouTube Studio | trabalho único; outra busca grande. O Brasil está na [lista de países](https://support.google.com/youtube/answer/14106258) (**a conferir** na hora) |
| 4 | **Google**, pelas páginas dos roteiros | verifica o domínio no Search Console (registro DNS) | impressões e cliques no Search Console | as páginas `/estudio/roteiros/` já são texto completo e respondem 200, sem `noindex` (conferido em 28/11); sitemap e `robots.txt` feitos em 29/11 ([site](site.md)) |
| 5 | **Clipes e vídeos curtos no Spotify** | sobe um trecho de 30 a 60 s de um episódio | impressões e plays do episódio | o painel aceita clipe em episódio de RSS e recomenda vídeo curto para a descoberta |
| 6 | **Instagram do programa** | conta nova, posts regulares | seguidores, cliques, plays do link | é o mais caro em tempo; só se o 2 mostrar que Instagram converte |
| 7 | **Outros podcasts e comunidades** | troca de menção com programas de tecnologia em português, newsletters, grupos | link próprio para cada um | depende da rede do autor; vale quando houver números para mostrar |

**Pago, só estudo nesta versão:**
- impulsionar um post no Meta com orçamento fixo e o link rastreável, que daria
  o número mais limpo de custo por play e por seguidor;
- a promoção paga do próprio Spotify, com disponibilidade no Brasil e preço
  **a conferir**;
- o impulsionamento do LinkedIn. Em 28/11 o autor decidiu não usar, porque
  atrapalha a medida do orgânico; **em 26/12 aprovou um teste**, no post do
  episódio 100, que começa um dia depois do post. O LinkedIn permite
  [impulsionar o post do próprio perfil](https://business.linkedin.com/advertise/ads/boosting),
  sem página de empresa.

Nenhum preço entra aqui sem ser lido na fonte.

## O agente (Fase 2, depois que a Fase 0 mostrar o que serve)

O **Divulgador 2.0** continua no sábado e sem web: o que vem de fora chega por
scripts, na sexta. Ele lê o termômetro, o radar, os episódios da semana e o
registro semanal, e entrega ao autor uma página, nesta ordem:

1. **Uma decisão** para tomar.
2. **O placar** contra a meta, e **o que cada canal rendeu**, com o custo por
   seguidor nos pagos.
3. **O kit da semana:** o rascunho do post, semana sim, semana não, e os dois
   stories, com imagem e link.
4. **O que esquentou:** até três temas quentes que cabem no briefing, cada um
   com a evidência (fonte do termômetro, número) e o episódio nosso que fala
   dele, se houver.
5. **O radar:** até três ideias dos outros, cada uma com o link, por que serve
   para nós e uma sugestão (copiar, observar ou ignorar).
6. **As portas:** convites de podcast e a mensagem pronta para o autor mandar.

Ele não publica, não manda mensagem, não inscreve, não cria conta e não gasta.

### O radar

O mesmo método da [varredura](plano-varredura-por-feeds.md), com outra lista:
um script sem modelo lê os feeds toda sexta, na janela de 7 dias, e a fonte que
falha vira uma linha de aviso. Duas semanas em sombra antes de entrar no prompt.

- **Lê sozinho:** podcasts e newsletters, pelo feed. O teste de 26/12 abriu sete
  podcasts e uma newsletter; três programas de listas prontas estavam parados.
- **YouTube, só pela API oficial:** o `robots.txt` deles proíbe a leitura
  automática de `/feeds/videos.xml` (visto em 26/12). Pede uma chave do autor.
- **Instagram e LinkedIn, à mão:** o autor manda o número uma vez por mês. Nada
  de raspagem.
- **Copiar é a ideia ou o formato,** com crédito quando a inspiração for clara.
  Nunca texto, arte ou voz.
- A lista e as leituras têm nome de gente e ficam em `privado/`.

### As respostas das IAs

As páginas do site dizem o que é o programa; quem faz um assistente recomendar
são, sobretudo, páginas de terceiros. O trabalho tem três partes: o site
responder à pergunta com as palavras de quem pergunta, o programa estar nos
catálogos que os assistentes citam, e a medição mensal. O Google diz que não há
arquivo nem marcação especial, e que nada é garantido
([Google](https://developers.google.com/search/docs/appearance/ai-features)).

Como toda versão nova, passa por ensaio contra o 1.0 em semanas passadas
antes de substituir o 1.0. O custo esperado fica perto do atual (uns US$ 0,85
por semana).

## Calendário

| Quando | O quê |
|---|---|
| 28/11 | `?de=` no site e termômetro em sombra, prontos |
| 29/11 | o autor fez as quatro ações da Fase 0: o campo da query no CloudFront (aparece no registro desde 00:01), o link `amigos`, o app do Spotify e o Search Console |
| 30/11 a 11/12 | Fase 0: o campo da query no CloudFront, links, app do Spotify, Search Console; termômetros de 04 e 11/12 |
| 14/12 | primeira leitura do termômetro (duas semanas) e decisão das fontes |
| 21/12 a 03/01 | festas: nenhum canal novo em teste |
| 26/12 | revisão: meta, canais, radar e respostas das IAs |
| a partir de 05/01 | Instagram do autor, quatro semanas; linha de base das IAs |
| 08/01 | primeiro radar automático, em sombra |
| semana de 18/01 | YouTube pelo feed; ensaio do Divulgador 2.0 contra o 1.0 |
| 28/01 | episódio 100, com o post do autor; teste pago a partir do dia seguinte |
| 06/02 | primeiro painel de conversão; decisão do segundo teste pago |

O título (Editor 1.5) e os canais andam juntos sem se misturar: o título mexe
na busca dentro do Spotify, e o canal se mede pelo próprio link.

## O que o autor precisa fazer (contas e consoles são dele)

Feito em 29/11:
- acrescentar o campo `cs-uri-query` ao registro do CloudFront;
- criar os links de compartilhamento no Spotify for Creators (o primeiro,
  `amigos`);
- criar o app no Spotify for Developers e guardar a chave no `.env` (pede
  conta Premium do dono do app desde fevereiro de 2026). A chave do app
  (client credentials) busca episódios no modo de desenvolvimento;
- verificar o domínio no Google Search Console, que pede um registro DNS no
  Route 53. O domínio já tem um registro TXT (SPF e encaminhamento de e-mail):
  o valor do Google entrou como uma linha a mais nele, e fica para sempre.

Falta:
- cadastrar o feed no YouTube Studio, na semana de 18/01;
- criar a chave da API do YouTube, para o radar;
- cadastrar o site no Bing e o programa nos catálogos;
- opcional: pedir acesso ao alfa da API do Google Trends.
