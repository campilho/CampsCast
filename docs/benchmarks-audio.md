# Benchmarks de gravação

Medições comparáveis entre salas, aparelhos e distâncias. Servem para decidir
onde e como gravar, e para justificar (ou desmentir) a compra de equipamento
com número, não com impressão.

Todas as medições vêm de:

```bash
python3 scripts/check_recording.py arquivo.m4a --markdown
```

A tabela sai com as colunas alinhadas: é markdown válido no GitHub e legível
direto no terminal, sem precisar renderizar.

Outras saídas:

```bash
python3 scripts/check_recording.py bloco.m4a            # avaliação compacta
python3 scripts/check_recording.py silencio.m4a --sala  # só o ambiente
python3 scripts/check_recording.py bloco.m4a --detalhe  # perfil linha a linha
```

O modo compacto resume o perfil de nível numa linha só, com blocos de altura
variável. Foi assim que a TV do cômodo ao lado apareceu — o traço sobe da
esquerda para a direita ao longo de trinta segundos:

```
  ▂▃▃▂▂▁▁▃▂▁▃▄▅▄▃▃▃▄▂▂▂▃▂▃▃▄▃▃▄▃▄▅▄▄▅▄▄▅▅▅▅▅▄▄▅▆▆▆▆▇▆▆▅▅▅▅
  0s                                                   31s
```

---

## O que cada métrica significa

| Métrica | O que é | O que buscar |
|---|---|---|
| **Fala** | nível médio dos trechos falados | −26 a −14 dBFS |
| **Ruído** | nível do silêncio sustentado | ≤ −60 dBFS |
| **S/R** | distância entre voz e ruído | ≥ 40 dB bom, ≥ 30 aceitável |
| **Reverb** | decaimento estimado da sala | ≤ 0,4 s (só vale com S/R ≥ 35 dB) |
| **Crista** | pico menos média — quanto de dinâmica sobrou | 15–22 dB |
| **Codec** | taxa de bits da origem | sem perdas para clonagem |

**S/R é a métrica que mais importa** para clonagem: mede quanto da gravação é
voz e quanto é ambiente. Reverb vem em segundo — eco é a única coisa que
nenhum processamento remove depois.

**Crista** revela compressão: valor muito baixo (abaixo de ~12 dB) indica ganho
automático achatando a expressividade, que é o que fones Bluetooth fazem.

Um asterisco no ruído significa que a gravação não tinha silêncio sustentado
para medir — o valor é limite superior, e o ruído real é menor.

---

## Resultados

Quarto com cama, travesseiros, cobertor e cortina de sacada. Porta fechada,
sala ao lado com TV. Setembro de 2026.

### Aparelho e distância

| Cenário | Fala | Ruído | S/R | Reverb | Crista | Codec |
|---|---|---|---|---|---|---|
| iPhone 16, ~20 cm | −23,6 dBFS | −61,6 dBFS | **38 dB** | 0,48 s | 20 dB | 1234 kbps |
| MacBook Pro M3, ~1 m | −38,9 dBFS | −55,9 dBFS | **17 dB** | — | 19 dB | 62 kbps |

**Conclusão:** 21 dB de diferença na relação sinal/ruído. A causa dominante é
distância, não qualidade do microfone — 15,3 dB de diferença no nível da fala
correspondem, pela lei do inverso do quadrado, a estar cerca de cinco vezes
mais longe.

Gravar sem perdas no Mac não mudaria o veredito: o nível da fala depende da
distância, e o piso medido ainda **subiria**, porque o codec com perdas estava
limpando o silêncio artificialmente.

### Ambiente: TV ligada no cômodo ao lado

| Cenário | Ruído | Espectro | Desvio no tempo |
|---|---|---|---|
| Quarto silencioso | −61,6 dBFS | — | — |
| Quarto, TV na sala | −50,6 dBFS | 89% abaixo de 120 Hz | 4,3 dB |

**Conclusão:** 11 dB de degradação, com a energia concentrada abaixo de 120 Hz.
Grave atravessa porta e parede; agudo não. Por isso o morador não escuta
conscientemente e o microfone pega.

O desvio no tempo distingue a fonte: **abaixo de 1,5 dB** é aparelho ligado
(constante), **acima** é conteúdo — TV, voz, trânsito passando.

### Codec: com perdas engana a medição

| Cenário | Ruído | S/R | Codec |
|---|---|---|---|
| iPhone 16, AAC | −70,8 dBFS | 48 dB | 129 kbps |
| iPhone 16, ALAC | −66,3 dBFS | 43 dB | 1234 kbps |

Mesma sala, um minuto de diferença. O arquivo comprimido **mede melhor** porque
o encoder descarta o que é baixo demais para o ouvido — que é justamente o
ruído. O sem perdas é o bom: mostra o ruído real e entrega o detalhe completo.

**Nunca compare arquivos de codificação diferente.** O script avisa quando você
tenta.

### Dois cômodos, dois aparelhos, ao mesmo tempo

Apartamento em Moema, São Paulo, sob a rota de Congonhas. Segunda-feira feriado,
16h, sem avião passando durante as tomadas. Sala e quarto têm sacada com cortina
fechada, e a distância até a porta era praticamente a mesma nas duas.

| Cômodo | Vidro da sacada | Outra fonte |
|---|---|---|
| Sala | duplo, do piso ao teto | adega com motor, do outro lado |
| Quarto | só na parte de cima; embaixo, entrada de ar aberta | — |

Cada par foi gravado **simultaneamente**, começando e terminando nos mesmos
segundos, o que permite comparar aparelhos sem que a sala mude no meio.

| Cenário | Ruído | Espectro | Desvio no tempo |
|---|---|---|---|
| MacBook, quarto | −60,2 dBFS | 80% sub, 14% grave | 2,3 dB |
| MacBook, sala | −61,4 dBFS | 67% sub, 21% grave | 3,1 dB |
| iPhone 16, quarto | −54,9 dBFS | 52% sub, 34% grave | 2,8 dB |
| iPhone 16, sala | −50,0 dBFS | 28% sub, 55% médio-grave | 2,3 dB |

**Estes números não comparam aparelhos.** dBFS é relativo ao fundo de escala de
cada aparelho, e ganhos diferentes tornam a comparação sem sentido. Ver
[aprendizados](aprendizados.md#dbfs-não-atravessa-aparelhos).

Que as gravações são do mesmo ambiente foi verificado correlacionando os
envelopes de nível das tomadas simultâneas: **r = 0,86** no quarto. Ainda assim
o desvio entre aparelhos foi de **+5,3 dB no quarto e +11,4 dB na sala** — se
fosse só ganho fixo seria igual nos dois, então havia mais alguma coisa na sala.

### A fonte tonal: 239,56 Hz

A banda médio-grave da sala destoava (55% da energia, contra 11% no quarto).
Refinando a resolução espectral para 0,67 Hz, apareceu um tom único:

| Cenário | 239,56 Hz | Destaque sobre o piso local |
|---|---|---|
| iPhone, sala | −57,8 dBFS | +32 dB |
| MacBook, sala | −77,3 dBFS | +25 dB |
| iPhone, quarto | −75,9 dBFS | +18 dB |
| MacBook, quarto | −87,7 dBFS | +16 dB |

**Mesma frequência exata nos quatro arquivos** — fonte única no apartamento,
audível no quarto através da parede. 239,56 Hz é 4× a frequência da rede
elétrica brasileira (59,89 Hz), assinatura de motor de indução: a adega.

É som no ar, não interferência elétrica. Interferência daria o mesmo nível para
o mesmo aparelho nos dois cômodos; o MacBook lê **10,4 dB a menos no quarto**,
o que só acontece por distância acústica.

**Conclusão que inverte a intuição.** Pelo nível médio os dois cômodos empatam
no MacBook (−61,4 contra −60,2, dentro da margem), e a sala tem vidro melhor
contra o aeroporto. Mas a sala tem um tom fixo dentro da banda da voz, e tom
fixo é pior que ronco largo para clonagem: o modelo aprende como se fosse
timbre. A diferença decisiva é que **o defeito da sala se desliga na tomada e o
do quarto não** — a fresta de ventilação é permanente, e o feriado silencioso
foi o melhor caso, não o normal.

### Um transiente que parece bip e não é

As tomadas simultâneas registraram picos no fim de cada gravação:

| Momento | iPhone | MacBook | Diferença |
|---|---|---|---|
| Sala, 22,6 s | −24,5 dBFS (+25 dB) | −51,6 dBFS (+10 dB) | 15 dB |
| Quarto, 31,8 s | −33,0 dBFS (+22 dB) | −49,3 dBFS (+13 dB) | 9 dB |

Nenhum aparelho gravou o bip do outro. Aparece nos dois porque é som real, mas
é muito mais forte no aparelho tocado: é **contato mecânico no corpo**, o dedo
encerrando a gravação. Deixe três segundos de folga antes e depois de falar.

### Tamanho de arquivo não é qualidade

Os arquivos do iPhone saíram **12× maiores** que os do MacBook, ambos ALAC sem
perdas, mesma sala e duração:

| | Canais | Profundidade | Bitrate | Compressão do ALAC |
|---|---|---|---|---|
| MacBook | 1 | 16 bits | ~90 kbps | 8,5× |
| iPhone 16 | 2 | 24 bits | ~1071 kbps | 2,1× |

Estéreo dobra e 24 bits multiplicam por 1,5: 3× de dado bruto. Os outros 4×
vêm da compressão. O ALAC comprime mal os 24 bits porque os 8 bits extras estão
abaixo do piso de ruído do cômodo — capturam aleatoriedade, e aleatoriedade não
comprime.

**Nada disso vira qualidade aqui.** O `prep_voice_samples.py` converte para
mono antes de subir, e bits abaixo do ruído da sala não carregam voz.

### A adega desligada: o teste que fecha o caso

Mesma sala, mesmo par de aparelhos, adega desligada na tomada:

| | 239,56 Hz com adega | Sem adega | Queda |
|---|---|---|---|
| iPhone 16 | −57,8 dBFS | −96,6 dBFS | **38,8 dB** |
| MacBook | −77,3 dBFS | −103,5 dBFS | **26,2 dB** |

O tom desapareceu abaixo do piso nos dois. Restou um resíduo em 120 Hz a
−85 dBFS, presente em todos os cômodos e em ambos os aparelhos: zumbido da rede
do prédio, 30 dB abaixo do que a adega era e 65 dB abaixo da voz. Irrelevante.

Efeito no ruído total do cômodo:

| | Com adega | Sem adega | Ganho |
|---|---|---|---|
| MacBook, sala | −61,4 dBFS | −62,3 dBFS | 0,9 dB |
| iPhone, sala | −50,0 dBFS | −59,4 dBFS | **9,4 dB** |

A energia em médio-grave do iPhone caiu de 55% para 15%. O MacBook mal registra
a diferença porque, no ganho dele, o tom já estava 16 dB abaixo do piso largo —
**o aparelho que menos amplifica é o que menos enxerga o problema.**

Com a adega desligada, os dois aparelhos concordam que a sala é o melhor cômodo:
2,1 dB mais silenciosa que o quarto pelo MacBook, 4,5 dB pelo iPhone. E é a sala
que tem o vidro duplo contra a rota de Congonhas.

### Aparelho contra aparelho, com a mesma fala

Um minuto no quarto, porta fechada, 20 s de silêncio e 40 s de voz, gravado
**simultaneamente** nos dois aparelhos posicionados à mesma distância.

| Aparelho | Ruído | Fala | S/R | Reverb |
|---|---|---|---|---|
| MacBook Pro M3 | −50,3 dBFS | −35,1 dBFS | **15,2 dB** | — |
| iPhone 16 | −46,5 dBFS | −29,5 dBFS | **17,0 dB** | 0,73 s |

O posicionamento foi confirmado pelos números: o desvio no nível da fala foi de
+5,5 dB e o desvio de ganho medido antes, só com silêncio, era +5,3 dB. Batem,
então a diferença é do aparelho, não da distância.

**Os aparelhos empatam: 1,8 dB de S/R.** Combinado com os 21 dB que a distância
produziu no teste anterior, o veredito é que o microfone quase não importa
nesta faixa de equipamento.

### O custo de igualar a distância

| Cenário | Fala | S/R | Reverb |
|---|---|---|---|
| iPhone a ~20 cm | −23,6 dBFS | **38 dB** | 0,48 s |
| iPhone com distância igualada ao Mac | −29,5 dBFS | **17 dB** | 0,73 s |

**Vinte e um decibéis perdidos** para tornar a comparação justa. Os 5,9 dB a
menos de fala correspondem a cerca do dobro da distância, e o eco subiu junto,
porque afastar aumenta o peso do som refletido sobre o direto. O ruído da sala
não mudou; só o sinal caiu.

O experimento respondeu a pergunta e, no mesmo ato, produziu material
inaproveitável. **Comparação e produção pedem posições diferentes** — decida o
aparelho num teste dedicado e grave de perto.

### Sala sem adega, com voz, em duas distâncias

Um minuto cada, 20 s de silêncio e 40 s de fala, pares gravados
simultaneamente. A distância de 20 cm foi medida com régua, da boca até a grade
inferior do alto-falante esquerdo do MacBook e até a porta de carga do iPhone.

| Aparelho | Distância | Fala | Ruído | S/R | Reverb |
|---|---|---|---|---|---|
| MacBook | ~28 cm | −38,0 dBFS | −63,6 dBFS | 25,6 dB | — |
| iPhone 16 | ~28 cm | −32,6 dBFS | −60,4 dBFS | 27,8 dB | 0,73 s ? |
| MacBook | **20 cm** | −35,0 dBFS | −65,3 dBFS | **30,3 dB** | — |
| iPhone 16 | **20 cm** | −30,1 dBFS | −63,7 dBFS | **33,6 dB** | 0,71 s |

Contra o quarto com a porta fechada (S/R 15–17 dB), a sala sem a adega rende
**13 a 17 dB a mais**. Os aparelhos seguem empatados dentro de 3 dB.

A distância declarada se confirma na física: de ~28 cm para 20 cm o nível subiu
3,0 dB no MacBook e 2,5 dB no iPhone, e 2,75 dB correspondem a uma razão de
1,37 — ou seja, a cadeira estava a cerca de 27 cm, ponta baixa da estimativa de
30 a 40 cm feita a olho.

### A reverberação medida é enviesada pelo ruído

Somando **só ruído branco** à mesma gravação, sem tocar na sala:

| S/R resultante | Reverberação medida |
|---|---|
| 39,0 dB | **0,48 s** |
| 34,4 dB | 0,53 s |
| 29,5 dB | 0,61 s |
| 24,6 dB | 0,63 s |
| 19,6 dB | 0,73 s |
| 14,1 dB | **0,95 s** |

O decaimento afunda no piso de ruído antes de terminar, o rabo achata, e
achatamento lê como eco longo. A estimativa dobra sem que nada acústico mude.

Por isso `check_recording.py` passou a marcar a reverberação como não confiável
abaixo de **30 dB de S/R**, e a não reprovar a gravação por ela nesse regime.
As leituras de 0,73 s no quarto, com S/R de 17 dB, eram explicadas inteiramente
pelo ruído — não havia evidência de que o quarto tivesse piorado.

**Nunca compare reverberação entre gravações de S/R diferente.** Vale a mesma
disciplina já estabelecida para codec e para dBFS entre aparelhos.

### Mais perto não é melhor: 10 cm perdeu para 20 cm

Mesma sala, mesmo aparelho, mesma tarde, adega desligada:

| Distância | Fala | Ruído | S/R | Pico | Crista |
|---|---|---|---|---|---|
| 20 cm | −30,1 dBFS | −63,7 dBFS | **33,6 dB** | −15,0 dBFS | 18,6 dB |
| 10 cm | −29,5 dBFS | −58,7 dBFS | **29,3 dB** | −6,9 dBFS | **26,3 dB** |

Metade da distância deveria render +6 dB de sinal. Rendeu **0,6 dB**, e custou
5 dB no piso de ruído. Dois efeitos aparecem juntos a 10 cm:

- **Plosivas.** Quatro estouros acima de 12 dB da mediana no arquivo de 10 cm,
  nenhum nos de 20 cm. O pico subiu 8 dB sem que a fala subisse, e é por isso
  que o fator de crista saltou de 18,6 para 26,3 dB.
- **O microfone passa a ouvir você, não só sua voz.** O piso subiu 5 dB e mudou
  de perfil: de 74% em sub (ronco da sala) para 56% em grave, 60–120 Hz, faixa
  de corpo e respiração. A tentativa de confirmar respiração por periodicidade
  foi inconclusiva, então a origem exata fica em aberto.

**Fator de crista é o indicador barato de plosiva:** 18–20 dB é fala firme,
acima de 25 dB são estouros isolados sobre fala baixa.

### O que separava a melhor gravação do projeto

| | Fala | Ruído | S/R | Pico | Crista |
|---|---|---|---|---|---|
| Melhor arquivo (quarto) | **−23,6 dBFS** | −62,5 dBFS | **38,9 dB** | −7,8 dBFS | 19,7 dB |
| Sala, 10 cm | −29,5 dBFS | −58,7 dBFS | 29,3 dB | −6,9 dBFS | 26,3 dB |
| Sala, 20 cm | −30,1 dBFS | −63,7 dBFS | 33,6 dB | −15,0 dBFS | 18,6 dB |

O melhor arquivo e o de 10 cm têm **o mesmo pico** (−7,8 contra −6,9 dBFS) e
**5,9 dB de diferença na fala média**. Mesmo pico, média muito mais alta: no
melhor arquivo a voz era alta e constante; no de 10 cm era baixa com estouros.

A distância já estava igualada e a diferença permaneceu. **O que faltava não era
proximidade, era projeção de voz** — a variável que não aparece em nenhuma
especificação de equipamento e que valeu mais que sala, aparelho e distância
somados.

### Apoiar o aparelho injeta vibração pelo móvel

Ruído por banda, em nível absoluto, mesma sala e mesma tarde:

| | sub | grave | médio-grave | médio | agudo |
|---|---|---|---|---|---|
| **20 cm, na mão** | **−75,6** | **−75,6** | −73,9 | −77,0 | −85,6 |
| 10 cm, em apoio | −68,0 | −67,1 | −72,4 | −76,3 | −84,1 |
| 20 cm, em suporte na mesa | −66,0 | −66,9 | −71,8 | −76,5 | −85,1 |

Acima de 120 Hz os três são iguais dentro de 3 dB; abaixo, as apoiadas perdem
**8 a 9 dB**. Ruído do ar subiria em todas as bandas — subir só nas graves é
assinatura de **som estrutural**, vibração entrando pelo móvel e pelo suporte.

Segurar na mão resolve, mas cansa e traz ruído de manuseio em quinze minutos de
gravação. A alternativa é desacoplar o suporte do tampo com algo macio.

### Falar de lado custa mais do que projetar rende

Nível **mediano** da fala, mais robusto que a média dos trechos altos:

| Cenário | Fala mediana |
|---|---|
| Melhor arquivo do projeto | **−27,0 dBFS** |
| 20 cm, na mão | −31,8 dBFS |
| 10 cm, em apoio | −32,5 dBFS |
| 20 cm, em suporte, falando mais alto e de lado | **−33,6 dBFS** |

A tentativa de falar mais alto de lado saiu com o **menor** nível mediano de
todas. O pico subiu 6 dB e a dinâmica foi de 10,4 para 15,4 dB — a projeção
aconteceu —, mas o desvio do eixo tirou mais do que ela pôs. O microfone do
iPhone fica na borda de baixo, junto ao conector.

Apontando essa borda para a boca, um pouco abaixo da linha do lábio, e sem
capa, a fala subiu para −27,5 dBFS: o melhor da sala até aqui.

### A capa do celular é um amortecedor

Tirar a capa para "desobstruir o microfone" parece óbvio e sai caro. Ruído por
banda, com e sem capa, nos dois cômodos:

| | sub | grave | médio-grave | médio |
|---|---|---|---|---|
| Quarto, com capa | −71,2 | −75,2 | −77,1 | −80,4 |
| Quarto, sem capa | −64,1 | −62,9 | −69,9 | −76,5 |
| Sala, com capa | −75,6 | −75,6 | −73,9 | −77,0 |
| Sala, sem capa | −68,7 | −67,2 | −69,2 | −72,9 |

| Efeito de tirar a capa | sub | grave | médio-grave | médio |
|---|---|---|---|---|
| Quarto | +7,1 | **+12,4** | +7,3 | +3,8 |
| Sala | +7,0 | **+8,4** | +4,7 | +4,1 |

Reproduz nos dois cômodos, com a concentração nas graves típica de ruído de
contato. Segurando o aparelho nu, pele, aperto e micromovimento da mão entram
direto no corpo do telefone; a capa amortece esse caminho.

A fala de fato sobe sem capa — foi assim que se chegou a −26,1 dBFS —, mas o
ruído sobe mais, e o S/R piora: na sala, de 33,6 para 30,8 dB.

### O piso do quarto é instável; o da sala não

| Cômodo | Medição | Piso |
|---|---|---|
| Quarto | domingo à tarde | −62,5 dBFS |
| Quarto | feriado, 15h42 | −54,9 dBFS |
| Quarto | feriado, 17h | −54,7 dBFS |
| Sala (sem adega) | feriado, 16h21 | **−63,7 dBFS** |

Quase 8 dB de variação no quarto entre dois dias, com o mesmo aparelho e a
mesma capa. É o preço da porta de sacada com entrada de ar aberta: o cômodo
depende da rua na hora da gravação. A sala, com vidro duplo do piso ao teto e a
adega desligada, entrega o mesmo piso de forma repetível.

**Para material de clonagem, piso repetível vale mais que piso ocasionalmente
melhor** — quinze minutos de gravação atravessam várias condições de rua.

### O perfil da rua: quanto tempo o cômodo fica utilizável

Quarto sob a rota de Congonhas, noite de feriado, TV da sala com fone de ouvido.
Dois trechos de 30 s de silêncio, um com avião se aproximando e outro com uma
moto passando:

| Trecho | Médio | Mínimo | Máximo | Espectro |
|---|---|---|---|---|
| Avião ainda longe | −56,9 dBFS | −63,1 | −49,0 | 47% sub, 50% grave |
| Moto passando | **−49,2 dBFS** | −60,8 | −39,2 | 15% sub, **82% grave** |

**A moto foi 7,7 dB pior que o avião se aproximando**, ao contrário do que o
ouvido de quem gravou registrou. Fonte grave e sustentada é subestimada na
escuta e domina na medição.

Distribuição do nível ao longo dos 62 s:

```
abaixo de -62 dBFS:   1% do tempo
abaixo de -60 dBFS:   6% do tempo
abaixo de -58 dBFS:  18% do tempo
abaixo de -56 dBFS:  35% do tempo
abaixo de -54 dBFS:  48% do tempo
```

O piso com a rua vazia é **−59,5 dBFS**, praticamente o mesmo −60,4 medido às
17h. Ou seja: o cômodo não se degradou ao longo da noite; ele oscila. As
tomadas que mediram −53 pegaram trânsito, e as que mediram −58 pegaram janela
limpa.

**Consequência de planejamento: não espere silêncio.** Abaixo de −60 dBFS são
6% do tempo, e um bloco de dois minutos quase sempre atravessa alguma coisa.
Grave mais blocos e deixe a medição escolher, em vez de tentar acertar a janela.

### Blocos de gravação da sessão

Mesma técnica em todos: quarto, iPhone na mão com capa, borda inferior apontada
logo abaixo do lábio, ~20 cm.

| Bloco | Fala | Ruído | S/R |
|---|---|---|---|
| 1 | −21,4 dBFS | −54,6 dBFS | 33,2 dB |
| 2 | −22,6 dBFS | −53,2 dBFS | 30,6 dB |
| 3 | −22,1 dBFS | — | não verificável |
| 4 | −23,8 dBFS | −58,2 dBFS | **34,4 dB** |
| 5 | −23,6 dBFS | −57,5 dBFS | **33,9 dB** |

O nível de fala variou **2,4 dB em cinco blocos**, e a variação de S/R vem toda
do ruído, isto é, da rua no momento de cada tomada. Consistência entre blocos
vale mais que perfeição em um deles: o clone aprende a média, e média de
material consistente sai mais limpa que média de material desigual.

### Referência de comparação

| Cenário | S/R |
|---|---|
| Saída da ElevenLabs (voz sintética, episódio publicado) | 41 dB |

Gravação caseira que chegue perto disso está excelente. É o teto prático.

---

---

### Microfone USB dinâmico: Shure MV7+

18/10, mesmo quarto dos blocos de 07/09, microfone num braço articulado, uns
8 cm combinados (não medidos), mesmo texto de uns 40 s em todas as tomadas, WAV
48 kHz Float32 pelo MOTIV Mix. Ganho manual de +20,5 dB, limitador ligado,
Popper Stopper ligado, compressor, reverberação, tom e passa-alta neutros. Modo
de microfone do macOS em "Padrão" — com o Isolamento de Voz ligado, o
silêncio virou zero digital e a medição perdeu o sentido (ver aprendizados).

| Tomada | Fala | Ruído | S/R | Reverb | Pico | Voz: grave / médio-grave / médio |
|---|---|---|---|---|---|---|
| A1, configuração crua | −27,1 dBFS | −81,0 dBFS | **54 dB** | 0,52 s | −9,4 | 27% / 43% / 26% |
| B, removedor de ruído ligado | −25,8 dBFS | −103,9 dBFS | 78 dB | 0,52 s | −9,3 | 26% / 49% / 18% |
| C, nível automático | −25,3 dBFS | −81,0 dBFS | 56 dB | 0,50 s | −5,8 | 34% / 47% / 17% |
| iPhone, bloco 4 de 07/09 | −23,8 dBFS | −58,2 dBFS | 34 dB | 0,61 s | −7,0 | 29% / 41% / 22% |
| iPhone, bloco 5 de 07/09 | −23,6 dBFS | −57,5 dBFS | 34 dB | 0,57 s | −7,8 | 28% / 38% / 25% |

**Vinte decibéis a mais de relação sinal/ruído**, com o mesmo quarto. O
microfone dinâmico de perto rejeita a sala que o iPhone captava inteira: o
ruído do iPhone, no bloco 4, era 94% grave e sub-grave, a rua e a TV atravessando a parede.
Passa também dos 41 dB da saída da ElevenLabs, o teto prático da tabela de
referência.

O removedor de ruído (B) não melhora o que importa: o silêncio desce para
−104 dBFS, mas a voz perde médios. O nível automático (C) sobe os picos e
também desloca o timbre para o grave. Fica a tomada crua, com uns 4 dB a mais
de ganho para a fala chegar perto de −23 dBFS.

Um teste pelo QuickTime, direto no microfone (AAC, então o piso sai otimista),
deu os mesmos 54 dB: o MOTIV Mix não acrescenta processamento quando o modo do
macOS está em "Padrão".

## Referências sonoras

As medições acima descrevem áudio; estes dois arquivos **são** o áudio. Mesmo
roteiro, mesma voz, mesmo modelo de síntese — só muda a qualidade do material
com que cada clone foi treinado.

| | Ouvir | Piso nas pausas | Reverb | Treinado com |
|---|---|---|---|---|
| Clone **Instant** | [MP3](https://campscast.com.br/referencias/2026-09-04-instant.mp3) | **−90,4 dBFS** | 0,42 s | 2–3 min, amostra curta e limpa |
| Clone **Professional** | [MP3](https://campscast.com.br/referencias/2026-09-04-professional-quarto-com-tv.mp3) | **−52,2 dBFS** | 0,64 s | 15 min, quarto com TV ligada na sala |

**Trinta e oito decibéis de diferença, e o pior é o que teve mais material.**
Ouça as pausas entre frases: o Instant entrega silêncio quase digital, o
Professional entrega o quarto onde foi gravado — inclusive a reverberação, que
subiu de 0,42 para 0,64 s.

Para reproduzir a medição:

```bash
python3 scripts/check_recording.py --sintetico arquivo.mp3
```

O `--sintetico` existe porque voz gerada não faz pausa de dois segundos. Medir
com a régua de gravação humana achata a diferença de 38 para 26 dB — ver
[aprendizados](aprendizados.md).

## Cenários ainda não medidos

- Quarto em dia útil, hora do rush, para medir o custo da fresta de ventilação
- iPhone 17 Pro Max, mesma distância e sala
- Sala tratada, ou gravação dentro do closet
- Distância de 10 cm contra 20 cm contra 40 cm, mesmo aparelho

Contribuições são bem-vindas: rode com `--markdown` e abra um pull request
acrescentando a linha, descrevendo sala, aparelho e distância.

## A melhor voz em inglês não é a melhor em português (19/12/2026)

O gráfico mais visto da Artificial Analysis, a Provider Voice Arena, pôs o
Qwen-Audio-3.1-TTS-Plus, da Alibaba, à frente do Eleven v4 (1360 a 1342). Mas
ela ouve vozes de catálogo em inglês. A que se parece com o nosso caso é a
Controlled Voice Arena, com vozes clonadas e filtro por idioma:

| Modelo | Inglês | Português |
|---|---|---|
| Eleven v4 | 1159 (11º) | **1412 (1º)** |
| Eleven v4 Turbo | 1159 (12º) | 1394 (2º) |
| Simba 3.5 | 1184 (8º) | 1310 (3º) |
| Qwen-Audio-3.0-TTS-Plus | 1130 (15º) | 1232 (13º) |
| Qwen-Audio-3.1-TTS-Plus | 1217 (3º) | ainda sem nota |

As duas colunas são escalas separadas: compare a posição, não o número. Os dois
primeiros do português estão empatados na margem (±22), e o terceiro fica uns 100
pontos abaixo. São duas vozes, votadas por falantes nativos; a página não diz se
é português do Brasil, nem se o clone da ElevenLabs ali é o Professional.

**Nota de voz em inglês não decide voz em português.** Antes de testar um modelo
novo, olhar a [lista com o filtro do idioma](https://artificialanalysis.ai/text-to-speech/leaderboard/controlled-voice?accent=pt).
