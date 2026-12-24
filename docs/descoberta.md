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

## O que não funcionou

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
