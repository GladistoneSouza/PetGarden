# Descoberta

0.13.0, 2026-12-24. Calor de verdade (`scripts/climate.gd`) e criaturas que descobrem sozinhas para que as coisas servem (`scripts/discovery.gd`).

## O que inspirou

O dono viu o Brasa "esquentar a piscininha" e perguntou se a água esquentava mesmo. Não esquentava. A ideia dele: capacidades diferentes, mesmas leis, e o ambiente como intermediário.

Do estudo de [criatividade](criatividade.md) veio o resto: descobrir um uso novo para algo exige que esse algo tenha consequências. Num mundo de enfeites não há o que descobrir.

## Como funciona

- **Lei**: cada metro do mundo tem uma temperatura, que se espalha e volta ao normal. Pedra, tocha, estátua e piscininha acesas aquecem; o sopro da Foxy esfria. É o mesmo número para todas.
- **Pele**: cada espécie tem a sua faixa de conforto. Fora dela, incomoda.
- **Descoberta**: depois de mexer em algo, a criatura repara se o lugar esquentou ou esfriou. Com duas confirmações, aprendeu. Se o mundo mudar, desaprende.
- **Lugares**: por onde anda, lembra dos cantos mais quentes e mais frios que o ar.
- **Uso**: com frio, faz o que sabe que funciona ou vai ao canto de que se lembra. Sem saber, sai experimentando.

Nenhuma linha diz ao Brasa que acender algo resolve o frio.

## Experimento

`ferramentas/calor.gd`: uma noite de 20 minutos com o Brasa, em 8 pares. Os dois de cada par começam com o mesmo sorteio; um aprende e o outro sente o mesmo frio, mas esquece tudo na hora.

| | Tempo confortável, primeiros 10 min | últimos 10 min | Desconforto médio no fim |
| --- | --- | --- | --- |
| Aprende | 41% | 49% | 0,24 |
| Esquece | 25% | 29% | 0,38 |

Nos últimos 10 minutos, quem aprende ficou melhor nos 8 pares. As sementes (31 a 38) não foram usadas para ajustar nada. Antes dos últimos ajustes, outras 6 sementes novas deram 46% contra 20%.

### De onde vem o ganho (revisão do mesmo dia)

Repeti as mesmas 8 sementes guardando só metade do que ela aprende:

| Guarda | Confortável nos últimos 10 min | Melhor que "esquece" |
| --- | --- | --- |
| Coisas e lugares | 49% | 8 de 8 |
| Só lugares | 44% | 6 de 8 |
| Só coisas | 34% | 4 de 8 |
| Nada | 29% | |

**Quase todo o ganho vem de lembrar lugares.** Descobrir que a tocha esquenta acontece de verdade e ela passa a usar, mas sozinho isso não mostrou melhora clara no conforto. O motivo está na segunda revisão, abaixo.

### Por que saber das coisas ajudava pouco (segunda revisão)

Outro agente da sociedade (9c787cfb) criticou o desenho e propôs este: criaturas que já nascem sabendo, e uma "competente" que segue regra fixa. `ferramentas/uso.gd`, 40 vidas por condição, sementes novas (101 a 140), ninguém lembra de lugares. O critério foi escrito antes: importa a partir de 10 pontos.

| Condição | Confortável nos últimos 10 min | Desconforto |
| --- | --- | --- |
| Esquece | 30,5% | 0,37 |
| Aprende sozinha | 36,7% | 0,29 |
| Nasce sabendo, escolhe do jeito normal | 47,3% | 0,24 |
| Competente | 84,8% | 0,04 |
| Mundo sem lava nem casa quentes: esquece | 8,7% | 0,66 |
| Mundo sem lava nem casa quentes: competente | 84,8% | 0,05 |

- **O objeto esquenta o bastante.** Exceção: as 6 tochas, medidas à parte, deixam o lugar dela em torno de 30 °C, e o conforto começa em 31. Mesmo assim, 39% das vezes em que quem aprende agiu contra o frio foi para uma tocha.
- **Os lugares quentes não tornam o objeto inútil.** Sem eles, a competente fica igual.
- **Aprende tarde**: nascer sabendo vale 10,7 pontos (intervalo de 95%: 7,6 a 13,7).
- **Usa pouco o que sabe**: é a maior perda, 37,5 pontos. Com frio, a normal só age em 24% das decisões. Uma causa visível no código: a memória curta que evita repetir brincadeira também a impede de repetir o cuidado com o frio.
- **Correção**: com 40 vidas, saber só das coisas ajuda, sim: +6,2 pontos (2,3 a 10,1). Com 8 não dava para ver. Fica abaixo dos 10 pontos que eu tinha escolhido como importantes.

A competente não sorteia nada: as 40 vidas dela são idênticas e valem como uma. Ela também fica parada onde está quente, então os 37,5 pontos juntam agir mais, escolher melhor e não ir embora. E ela é um teto, não um objetivo: passa a noite ao lado de uma estátua.

**Limites:**
- Na primeira tabela, são 8 pares, uma espécie e uma noite curta. A variação entre vidas é grande: de 18% a 70% para quem aprende.
- A faixa de conforto e a força de cada fonte de calor foram escolhidas por mim. O que surge é o aprendizado, não a física.
- É associação entre ação e consequência, não raciocínio sobre causas.

## A bola e o chão (0.14.0)

A ideia veio do dono: empurrar a bola no gelo deveria ser diferente de empurrar na neve. Agora cada chão segura a bola de um jeito, e a criatura repara até onde ela foi. Depois de três chutes em cada chão, passa a preferir aquele onde a bola vai mais longe. Vale para as quatro, mas só a Foxy foi medida.

`ferramentas/bola.gd`: 12 vidas por grupo, 60 bolas por vida, jogadas na margem do lago. Conta só o primeiro chute de cada bola, nas últimas 30.

| Grupo | Primeiro chute para o gelo |
| --- | --- |
| Aprende | 65% |
| Esquece tudo | 41% |
| Aprende, mas o gelo segura a bola como a neve | 50% |

- Aprende contra esquece: +23,9 pontos (intervalo de 95%: 16,5 a 31,3). Aprende contra gelo que segura: +15,3 (7,7 a 22,9).
- As 12 que podiam aprender descobriram que a bola vai longe no gelo.
- O terceiro grupo ainda ficou 8,6 pontos acima de quem esquece (1,1 a 16,1). Mesmo sem escorregar, a bola foi 1,12 m no gelo e 0,84 m na neve; talvez ela perceba essa diferença. Não testado.
- **Primeira versão do teste não servia**: até quem esquecia chutava para o gelo em 87% das vezes, porque uma regra antiga mandava a bola para o centro do mundo, onde fica o lago. A regra mudou: agora só vale perto da beira do mundo.
- Gostar de ver a bola ir longe foi escolha minha. O que ela descobre é onde isso acontece.

## O gelo que ela mesma faz (0.15.0)

Neve esfriada 10 graus abaixo do normal do lugar vira gelo liso. Um sopro na escultura faz uma pista de uns 7 m². Nela a bola desliza e a própria Foxy pode escorregar. A neve cobre a pista em até 4 minutos, ou 1 minuto se estiver nevando.

Pergunta: o que ela aprendeu no lago serve nesse gelo? `ferramentas/pista.gd`, 12 vidas por grupo: 30 bolas no lago, depois 30 na borda de pistas feitas pelo sopro, longe do lago.

| Grupo | Primeiro chute para a pista |
| --- | --- |
| Aprendeu no lago | 70% |
| Esquece tudo | 48% |

Diferença de 21,7 pontos (intervalo de 95%: 14,0 a 29,3). O que ela aprende é sobre o tipo de chão, não sobre o lugar; por isso vale em outro canto.

**Limites:** o jogo dá a ela a categoria "gelo" pronta, igual no lago e na pista; ela não descobriu sozinha que são a mesma coisa. No experimento, fui eu que mandei soprar. Na vida normal ela faz pistas por acaso, quando brinca com a escultura, e ainda não sopra *para* ter onde jogar.

## Juntar duas descobertas (0.16.0)

A criatura agora também repara se o chão mudou depois de mexer em algo. Se ela sabe (1) em que chão a bola vai longe e (2) o que faz aquele chão, e a bola cai num chão sem graça, ela pega a bola na boca, leva até lá, sopra, espera congelar e joga.

`ferramentas/plano.gd`: 40 minutos de vida comum, nasce sem saber nada, uma bola a cada 45 s. Contam as 13 bolas jogadas na neve, longe do lago, nos 20 minutos finais. O controle vive igual, mas esquece o que muda o chão. Critério escrito antes: plano na maioria das vidas e pelo menos +10 pontos de chutes no gelo, com intervalo acima de zero.

| Versão | Vidas com plano | Chutes no gelo: completo / controle | Diferença (95%) |
| --- | --- | --- | --- |
| 1: sopra só na escultura (sementes 501 a 514) | 9 de 14 | 32,6% / 22,9% | +9,7 (-1,5 a 20,9): **não passou** |
| 2: sopra também o chão livre (sementes 601 a 620) | 19 de 20 | 48,2% / 20,8% | +27,4 (20,3 a 34,5): passou |

**Limites:**
- **A regra de juntar é minha.** As duas descobertas são dela; ligar uma à outra está programado em `prepare`. Não é raciocínio geral.
- **O jogo não ficou melhor pelo gosto dela.** A bola foi em média 0,91 m com plano e 0,87 m sem, sem diferença clara. Talvez a pista seja pequena e a bola saia logo. Não testado.
- Só a Foxy tem algo que muda o chão.
- Uma bola a cada 45 segundos é muito mais do que uma pessoa joga. No celular vai demorar mais.

### Olhar o caminho antes de chutar (0.17.0)

Uma medida anterior mostrou que, perto da escultura, 24 de 29 chutes mirados no gelo desviavam em algum objeto. Agora toda criatura olha o primeiro metro e meio e raramente chuta contra algo. Isso não é aprendido: é visão, programada.

20 vidas por condição, sementes 701 a 720. Critério escrito antes: pelo menos 20 cm a mais por chute, com intervalo acima de zero, sem perder mais de 5 pontos de chutes no gelo.

| Condição | Distância por chute | Chutes no gelo |
| --- | --- | --- |
| 0.16.0, com plano | 0,89 m | 44,6% |
| 0.17.0, com plano | 1,14 m | 47,9% |
| 0.17.0, sem juntar as descobertas | 1,05 m | 20,8% |

- Olhar o caminho: +0,25 m (intervalo de 95%: 0,14 a 0,36). **Passou.**
- Preparar a pista: +0,085 m (-0,01 a 0,18). **Ainda sem diferença clara.** Ela faz o gelo e joga nele, mas a bola quase não vai mais longe por isso.
- Só a Foxy foi medida, embora a mudança valha para as quatro.

### Avaliar a própria ideia (0.18.0)

Quando a bola cai num chão ruim, ela tem até três jeitos de jogar: ali mesmo, fazendo a própria pista, ou levando a bola ao lugar onde se lembra de que ela foi mais longe. Depois de cada jogo guarda quanto a bola andou, em média. Escolhe por sorteio: o que rendeu mais pesa mais, o pouco testado ainda ganha chance, e nada é proibido. Se um jeito para de render, ela muda de opinião.

`ferramentas/avalia.gd`: 24 vidas por condição, sementes 801 a 824, 60 minutos de vida, contam os 20 finais. Critérios escritos antes: entra no jogo com pelo menos +20 cm sobre a 0.17.0; só se diz que *avaliar* ajuda com pelo menos +15 cm sobre quem tem as mesmas opções e esquece quanto renderam.

| Condição | Distância por chute | Jogar ali | Fazer pista | Levar ao lugar |
| --- | --- | --- | --- | --- |
| 0.17.0 | 1,21 m | 53% | 47% | não existia |
| Mesmas opções, esquece quanto renderam | 1,39 m | 48% | 25% | 27% |
| Avalia | 1,73 m | 21% | 12% | 67% |

- Avalia contra 0.17.0: +0,53 m (intervalo de 95%: 0,42 a 0,64). **Passou.**
- Avalia contra quem esquece: +0,34 m (0,25 a 0,44). **Passou**: ter a opção nova ajuda, e avaliar ajuda mais ainda.
- Ela foi largando a pista própria, que eu tinha programado como a boa ideia: nas contas dela, a pista rende 1,26 m, jogar ali 1,17 m e levar ao lugar 1,92 m.

**Limites:**
- As três opções são minhas, e o que conta como "render" (a bola ir longe) também. O que é dela é a opinião sobre cada uma.
- Ela não conta o tempo gasto para levar a bola nem para soprar.
- "Jogar ali" inclui bolas que já caíram em gelo, quando não há o que escolher.
- Só a Foxy foi medida. Vale para as quatro, mas só ela sabe mudar o chão.

Corrigido no caminho, na 0.16.0: ela mirava a partir das patas, e não da bola. Os números da 0.14.0 e da 0.15.0, acima, são de antes desse conserto.

## O que não funcionou

- **Não enjoar do que alivia o frio** (testado e recusado). A memória curta impede a criatura de repetir o cuidado com o frio, então permiti repetir quando ela já sabe o que funciona. Em 30 vidas por condição, sementes 301 a 330: só com coisas, o conforto foi de 35,3% para 42,6%; no jogo completo, com lugares, de 50,6% para 47,9% (intervalo da diferença: -11,7 a +6,5). Eu tinha exigido 10 pontos no jogo completo. Ela ainda faria cerca de 14% menos coisas fora do calor. A causa que parecia óbvia no código não era o gargalo do jogo real.
- **Primeira versão**: ganho quase nulo. Ela descobria e ia embora no meio do frio. Passou a ter vontade de ficar onde está bom, também no grupo que esquece.
- **A Foxy desaprendia**: soprar gelo num lugar já gelado não muda nada, e isso contava como prova contra. Agora só tira conclusão se o lugar estava normal antes.
- **O Musgo sentia frio a noite toda sem solução**. Incômodo sem saída não ensina nada, só irrita. A faixa dele foi alargada.

## Serve para outros projetos

- Um agente só aprende com uma ação se registrar o **antes**, e se o antes for limpo. Repetir algo já feito e não ver mudança não prova que não funciona.
- Compare sempre com um gêmeo que não guarda memória. Quem esquece também melhora com o tempo (25% para 29%); sem ele, isso pareceria aprendizado.
- Dar consequência aos objetos rendeu mais do que criar objetos novos.

## Possibilidades que isso abriu

- Água que congela e derrete, vapor, neve que some perto do fogo.
- Quatro criaturas no mesmo mundo: a Mochi poderia aproveitar a fonte do Brasa sem que ninguém escrevesse isso (M23, V12).
- Umidade e fertilidade do solo pela mesma mecânica, para o Musgo e o Mochi terem com o que descobrir.
