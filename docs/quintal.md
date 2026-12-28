# Quintal de Casa

O quinto lugar do jogo: o quintal da casa da família do dono, e a Pandora, uma cachorra de verdade. É uma homenagem. Ela é um animal doméstico, sem nada de fantasia, e **parecer com ela e com o lugar vale mais do que ter muitas funções**.

Estado: **na galeria desde a 0.29.0, com a Pandora vivendo nele: come, brinca, dorme e fica salva. Falta a família dizer se é ela, e o celular.** O cenário ainda é o da planta antiga. Em 2026-12-25 ele aprovou o carro prateado, o sofá e o piso (este com o tom corrigido para cinza-amarronzado) e mandou levar a mesma linguagem ao resto. As dúvidas de medida continuam sem resposta.

Ele ia ficar fora da galeria até o cenário ser aprovado. Essa trava era do agente, não do dono, que pediu desde o começo um APK para a família avaliar. Ela saiu em 2026-12-27: vida, comida e save servem com qualquer planta.

As fotos de referência ficam só no computador do dono. Este repositório é público: aqui não entram foto, placa, marca nem endereço.

## A regra do telhado

Da casa para a rua: cerâmica com telhado de barro, cobertura de metal, área aberta, portão. **O metal vai de um muro ao outro e não chega ao portão.** Foi o ponto que mais mudou até a versão 4 do desenho; `test_yard` guarda.

Em 2026-12-26 a regra mudou no papel: há um cômodo ao lado do metal, então o metal vai **do cômodo ao outro muro**. O jogo e o `test_yard` continuam com a regra antiga até a planta nova fechar.

## Planta nova, em aprovação

Encaminhada pelo dono em 2026-12-26. **Não reconstruir nada antes de a planta fechar:** primeiro a planta baixa, depois um conceito novo em 3D, só então o jogo.

| Parte | Como fica | Origem |
| --- | --- | --- |
| Cômodo lateral | ao lado da cobertura de metal, entre o telhado de barro e o canteiro | esboço que o dono confirmou |
| Passagem | embaixo do metal, entre o cômodo e o outro muro | o mesmo esboço |
| Canteiro | na frente do cômodo, perto do portão; 80 a 90 cm; cebolinha e vários tipos de planta, algumas caindo para fora | contado pelo dono; a caixa de tijolo é interpretação do conselheiro |
| Resto da casa | fora por enquanto; não fechar a porta para crescer depois | contado pelo dono |

Falta responder:

1. **De que lado fica o cômodo.** O esboço, com o portão no alto, põe do lado do sofá; "esquerdo, olhando do portão para a casa" seria o lado da mesa.
2. **Como ficavam os carros.** Lado a lado, como hoje, o canteiro só cabe com o quintal uns 1,4 m mais largo (7,6 m). Um atrás do outro cabe em 6,2 m, com um carro embaixo do metal.
3. **Os 80 a 90 cm são da caixa ou da ponta das plantas.**

São palpites do agente: tamanho do canteiro, cômodo de 3 m de fundo, lugar da porta dele.

## Medidas da maquete

Em metros, em `scripts/yard.gd`. Trocar o número lá muda também colisão, caminhos e telhados.

| O quê | Medida | De onde veio |
| --- | --- | --- |
| Largura entre os muros | 6,2 | estimativa: dois carros compactos e três passagens |
| Da casa ao portão | 11,8 | estimativa |
| Cerâmica / metal / área aberta | 3,9 / 2,4 / 5,5 | proporção do esquema visto de cima |
| Telhado de barro, da casa ao beiral | 3,60 a 2,78 de altura | estimativa |
| Cobertura de metal | 2,62 a 2,28 de altura | estimativa |
| Muros baixos e portão | 1,85 e 2,05 | proporção do desenho aprovado |
| Parede da casa, porta, janela | invenção | não aparece em nenhuma imagem |
| Degrau entre cerâmica e concreto | 5 cm, com mureta de 6 cm | hipótese |

Onde a foto e o desenho aprovado discordam, a regra é: **a foto decide o que a coisa é; o desenho decide onde ela fica e o clima.**

| Peça | Seguiu | O outro mostrava |
| --- | --- | --- |
| Poltrona | foto: redonda, de couro claro, com costura | plástico, no desenho |
| Toalha da mesa | foto: cinza, com ondas turquesa e linha escura | azul com ondas claras |
| Panela em cima da mesa, rodapé de cerâmica, balde laranja | foto | nada |
| Cor do piso | foto: cinza-amarronzado, rejunte claro | mais arroxeado |
| Bicicleta | desenho: embaixo do metal | encostada sobre a cerâmica |
| Vaso pendurado, trepadeira de flor vermelha, manchas de sol na parede | desenho | não aparecem |

## O que já existe e serve

| Sistema | Serve? | O que falta para a Pandora |
| --- | --- | --- |
| Vontades (`behavior.gd`) | em parte | feito: animal doméstico tem mente própria, `companion.gd`, em cima dela |
| Personalidade, humor, hábito, gosto, memória do lugar (`pet_state.gd`) | sim | feito: nasce neutra |
| Livrinho | sim | feito: título próprio, e "Ficha" no lugar de "Família" |
| Caminhos e colisão | sim: a volta inteira no quintal passou no teste | nada |
| Câmera | sim | telhado, muros e portão que somem quando tapam: feito na maquete |
| Objetos (`playthings.gd`) | sim | sofá, água e portão como objetos |
| Subir num objeto | **não existe** | altura em cima do sofá; hoje a altura é só a do chão |
| Beber | **não existe** | uma ação nova, no mesmo caminho das outras |
| Dormir | em parte | hoje é dentro de uma casa oca com porta; o dela é o sofá |
| Chuva | sim | feito: no quintal ela é do lugar, não da criatura, e para nas telhas. Faltam poça e pelo molhado |
| Corpo (`pet_model.gd`) | sim | feito: `pandora.gd` estende e troca a montagem e os movimentos |
| Par, ovo, filhote, fase | não se aplica | feito: quem é doméstico está em `domestic.gd`, e o núcleo só pergunta `is_pet` |
| Plantio, despensa, tesouros, bichos | não entram | `yard.gd` tem vida própria e não os chama |
| Save | sim, com teste nos três saves antigos | `reset()` cria todas as espécies, então um save antigo ganha a Pandora. Um APK antigo que abrir o save novo perde ela |

Os quatro mundos são citados pelo nome em 257 linhas de 23 arquivos, quase sempre em tabelas. É o maior risco: uma tabela sem a linha nova trava o jogo.

## Como ela entra sem mexer nos outros

1. **O lugar responde por função.** `yard.gd` estende `world.gd` e troca só o que é do lugar: `rim`, `inside`, `raw_height`, `ground_color`, `soil`, `tones`, piso, muros. Nenhum `if` com o nome do quintal no núcleo.
2. **A Pandora mora num arquivo só dela,** `pandora.gd`: hoje corpo, olhos e pelo; depois temperamento, manias, frases e sons. O núcleo não conhece o nome dela, e `test_pandora` procura por ele em cada arquivo.
3. **Uma porta só.** `scripts/domestic.gd` diz quais são os animais domésticos e o lugar de cada um. É o único arquivo do núcleo que cita a Pandora, numa linha, e o teste conta. Nome, sexo, petisco, retrato e desejos vêm de `WHO`, em `pandora.gd`.
4. **Uma tabela por vez.** Cada tabela do núcleo que precisar aceitar um mundo novo muda sozinha, num commit, com prova de que os quatro continuam iguais. A primeira já foi: céu e barranco, com malhas e cores idênticas antes e depois.

## O que sabemos dela

Três colunas que não se misturam. Uma observação solta não vira preferência fixa: no jogo ela começa neutra e o gosto vem do que viver, como os outros.

| Visto ou contado da Pandora real | Proposto para o jogo | Hipótese, sem confirmação |
| --- | --- | --- |
| olho esquerdo azul-claro com aro escuro, direito castanho; os dois amendoados, com contorno marrom-rosado (fotos) | começar com vontade de circular e de observar | gosta mais do sofá do que do chão |
| pelo branco e curto, creme na cabeça e nas pernas (fotos) | ir ao portão quando algo passa na rua | late ou se agita no portão |
| orelhas grandes em pé, rosadas; focinho longo, nariz marrom-rosado (fotos) | água, sofá e portão como objetos | brinca com a mangueira |
| cauda ora caída, ora curvada para cima (fotos) | cauda para cima ligada ao humor | o que cada posição quer dizer nela |
| descansa com as patas da frente esticadas; inclina a cabeça olhando alguém (fotos) | as duas como poses próprias | |
| circula pelo quintal, fica fora na chuva, observa em volta, dorme enrolada no sofá vermelho (contado) | na chuva, escolher entre ficar e se abrigar | gosta da chuva, ou só não se incomoda |

### Para esculpir

Tirado das oito fotos dela que o dono mandou até 2026-12-25 (três são novas). Todas foram feitas de cima, o que encurta as pernas. A primeira leitura exagerou a palavra "esguia" e deu um corpo de raposa com pescoço de girafa; a tabela já traz a correção, medida na foto de corpo inteiro.

| Parte | O que se vê |
| --- | --- |
| Silhueta | cachorro médio e forte: corpo mais comprido que alto, costela funda, barriga que sobe só um pouco, garupa e coxa cheias, pernas longas com osso largo. Pescoço curto e grosso, que nasce do peito |
| Cabeça | crânio largo, testa lisa, bochecha cheia, focinho longo que nasce largo e afina pouco |
| Orelhas | grandes, em pé, triângulo de base larga e ponta arredondada, um pouco abertas para fora; rosa por dentro, com pelos brancos na base; borda creme |
| Nariz e boca | nariz grande, marrom-avermelhado; lábio marrom fino, que às vezes parece um sorriso |
| Cauda | cheia, mais peluda que o corpo, até perto do calcanhar; ora caída, ora esticada, ora para cima |
| Patas | dedos bem separados, unhas marrom-rosadas |
| Pelo | curto e liso no rosto e nas pernas, mais denso no pescoço; branco, com creme na testa, nas orelhas e na cauda |
| Jeito | inclina a cabeça para o lado e encara; senta com as patas da frente juntas |

Em duas fotos as orelhas são bem maiores em relação à cabeça, como em cachorro mais novo. O dono não disse qual idade o jogo homenageia; o agente fez adulta.

### O corpo

![Anterior e refinada, na mesma câmera, escala, pose e luz](legado/imagens/pandora-antes-depois.jpg)

Terceira versão, de 2026-12-26. A primeira era "cachorro, raposa e girafa"; a segunda acertou as proporções, mas ficou "com um pescoço de pelúcia". O dono aceitou a segunda como base, sem ser a definitiva, e pediu para seguir com escultura e animação juntas. Da terceira, em 2026-12-27, ele disse "gostei", do corpo e dos movimentos. Falta a família dizer se é ela, e ver no celular.

| O quê | Decisão | Por quê |
| --- | --- | --- |
| Traço | o do desenho aprovado: olho grande, forma limpa | do dono: a aparência é a dela, mas sem ser 3D realista |
| Volumes | tronco, pescoço, focinho, pernas e cauda são cascos feitos de seções, medidas numa folha de quatro lados; antes eram bolas somadas | bola somada em bola parece peça encaixada |
| Folha e foto | a folha, gerada por IA, deu as seções; a foto de corpo inteiro corrigiu lombo, flanco, frente do peito e cauda, que tinham saído magros | a folha é conceito; quem manda é a foto |
| Contra a foto | na mesma câmera e com a mesma pose, o que sobra do contorno dela caiu de 21% para 12%; o que falta subiu de 8% para 11%. Coincidência total: de 0,77 para 0,79 | o contorno sozinho não mostra o ganho maior, que é a continuidade; para isso, a malha cinza |
| Olho | encaixado entre a testa e a bochecha, com a pálpebra de cima esculpida; fechado, é um risco deitado na pele | o olho parecia pousado, e fechado parecia um cordão |
| Cabeça | 8% maior que o esculpido (`CABECA=1` antes do `esculpir.sh` desliga) | no celular o rosto precisa ser lido de longe |
| Uma peça só, com 27 ossos | nas outras criaturas o corpo é feito de peças soltas | pelo branco e liso mostra qualquer emenda |
| Altura | 55 cm na cernelha, na régua do quintal (`SCALE`) | estimativa; falta medir a de verdade |
| Peso | 74 mil triângulos, uma malha | eram 82 mil |

![A mesma comparação em cinza neutro, sem pintura](legado/imagens/pandora-cinza.jpg)

### O movimento

![Seis movimentos, quadro a quadro](legado/imagens/pandora-movimentos.jpg)

Filme com roteiro: [pandora-viva.mp4](legado/imagens/pandora-viva.mp4). Sem roteiro, ela decidindo: [pandora-solta.mp4](legado/imagens/pandora-solta.mp4), explicado em "A vida dela".

O `pet_model.gd` continua decidindo **o que** ela faz. O **como** é dela, em `scripts/pandora.gd`:

| Movimento | Como funciona |
| --- | --- |
| Respirar | a costela abre e a barriga acompanha; mais depressa depois de andar, mais fundo e devagar dormindo |
| Andar | quatro tempos, uma pata por vez: trás, frente do mesmo lado, e o outro lado. O passo é contado pelo chão que passou, então a pata não patina |
| Trotar | acima de certa velocidade, patas opostas juntas |
| Girar | cruza as patas e pisa, sem rodar feito pião; cabeça e garupa se dobram para o lado de dentro da curva |
| Farejar | o ombro desce, o focinho chega a uns 10 cm do chão e varre de um lado para o outro, parada ou andando |
| Pisar | a pata apoiada fica presa ao ponto do chão até levantar. Ao parar, dá um passinho a mais e recolhe as patas |
| Sentar e deitar | duas alturas, `fore` e `rear`, de 0 em pé a 1 no chão. Só atrás, senta; as duas, deita; só na frente, é o convite para brincar. Deita sentando antes e levanta pela frente |
| Pernas | cada pata tem um lugar no chão, e ombro, cotovelo, coxa, joelho e jarrete se dobram até lá; a escápula desliza para a pata da frente alcançar mais longe |
| Orelhas | cada uma escuta por si; juntas, para a frente na atenção, para trás no carinho e no sono |
| Cabeça | de vez em quando inclina e encara. O pescoço desfaz a inclinação do corpo, e o olhar fica no horizonte |
| Cauda | cada osso segue o anterior com atraso; no chão, desce até encostar e se deita para o lado |

Falta: galope, dormir enrolada (contado dela) e o jeito dela de andar, que depende do vídeo e da família.

### A vida dela

![Seis momentos de duas vidas sem roteiro](legado/imagens/pandora-solta.jpg)

Desde 2026-12-27 ela decide sozinha no quintal. Três partes que não se misturam:

| Parte | Onde | O que tem |
| --- | --- | --- |
| A mente | `scripts/companion.gd` | o que dá vontade, em que ordem faz e como leva o corpo até lá. Vale para qualquer animal em qualquer lugar: não cita nome de ninguém, com teste |
| O jeito | `WAYS`, em `scripts/pandora.gd` | passo, peso de cada vontade, manias |
| O que o lugar oferece | `scripts/yard.gd`, junto da planta | `CORNERS` (onde deitar), `SIGHTS` (o que olhar), `ROUNDS` (voltas) e `smells()` (de onde o focinho alcança cada coisa) |

O que ela faz: dá voltas, cheira uma coisa de perto, observa o portão, a porta ou o muro, descansa num canto depois de girar em torno de si, vem para perto de você, passeia, se espreguiça e se sacode. Com sono, dorme deitada; ao acordar, estica o corpo.

- **De nascença, só o que a família contou:** circula e observa. Nenhum canto nem coisa é preferido. Cada descanso num canto pesa um pouco mais na próxima escolha. Leva tempo: em dez minutos ela usa de dois a cinco cantos, e nenhum virou preferido ainda.
- **O que você faz:** carinho a faz parar e aproveitar, e deitada ela continua deitada; chamada, vem trotando, senta e encara; mandada dormir, espera você acordá-la.
- **Petisco e bola:** com fome, ela vem pedir, sem adoecer nem cobrar. O petisco come ali mesmo. A bola ela traz quando dá vontade, e às vezes só cheira. Tocar num objeto manda ela ir ver.
- **Ausência:** quem volta a encontra descansando num canto. Nada foi perdido.
- **Voz:** choramingo, bocejo, ronco, cheirada e outros seis sons, todos sintetizados (`yard()`, em `sculpt/sounds.py`). Latido, nenhum: ninguém contou como é o dela.
- **Medido em doze vidas de dez minutos:** nenhuma desistência no caminho. Em seis delas, de 37 a 57 quadrados de 1 m visitados, andando de 36% a 60% do tempo. O que ainda encosta: o focinho entra até 6 cm num móvel ao girar (10 cm uma vez), e a ponta da cauda, até 15 cm, por instantes.
- **Se a planta mudar,** mudam `THINGS`, `CORNERS`, `SIGHTS` e `ROUNDS`, no mesmo arquivo. A mente não.

Ainda não: subir no sofá, beber, reagir a quem passa na rua, se abrigar da chuva (Marco 5).

### Os cinco pontos

Critérios que o dono encaminhou em 2026-12-26 para julgar a Pandora. Ela precisa ser reconhecível, não fotorrealista. A coluna da direita é a leitura do agente, não aprovação.

| Ponto | O que olhar | Leitura do agente |
| --- | --- | --- |
| Identidade | olhos de cores diferentes, nariz, focinho, orelhas | presentes; quem decide é a família |
| Silhueta | corpo de cachorro, pernas compridas, cauda | a primeira foi reprovada, a segunda virou base aceitável; da terceira, o dono gostou |
| Expressividade | olhar e inclinação da cabeça | boa de perto; na câmera do celular o rosto fica pequeno |
| Integração artística | mesmo universo de Foxy, Brasa, Musgo e Mochi | a mais fraca: mesma luz e acabamento, proporções mais naturais e corpo bem menor |
| Integração ambiental | tamanho perto dos carros e do sofá | boa, sobre a altura estimada de 55 cm |

![A Pandora ao lado das quatro](legado/imagens/pandora-turma.jpg)

Uma foto nova mostra cerâmica e cimento se encontrando sem mureta, talvez noutro canto da casa. A mureta do jogo continua hipótese.

## Marcos

| Marco | Entrega | Termina quando |
| --- | --- | --- |
| 0 Diagnóstico | este documento | feito |
| 1 Maquete | geometria, colisão, câmera, imagens | o dono e a família reconhecem o lugar |
| 1b Direção artística | estudo dos quatro mundos ([arte.md](arte.md)); carro prateado, sofá e piso, com antes e depois | aprovado pelo dono em 2026-12-25 |
| 2 Cenário | materiais, plantas e objetos esculpidos, luz, dia, noite e chuva | feito; o dono viu, pediu a parte coberta mais clara e passou ao corpo dela |
| 3 Pandora | corpo, olhos, focinho, orelhas, cauda; respirar, andar, sentar, deitar | a família reconhece a Pandora; o dono gostou da terceira versão e dos movimentos em 2026-12-27; falta a família |
| 4 Os dois juntos | galeria, movimento, necessidades, save | save antigo abre, e os quatro mundos passam em todos os testes; jeito e velocidade lidos do morador, e não do mundo, por causa do [Bandido](bandido.md). Feito em 2026-12-27, na 0.29.0 |
| 5 Vida | sofá, água, portão, chuva com telhado, hábitos, livrinho | ela usa o sofá com naturalidade e não atravessa nada. Feitos: chuva com telhado, hábito de canto e livrinho |
| 6 Celular | desempenho e APK | o dono confirma no aparelho |

A animação ia esperar a família reconhecer a Pandora parada. Em 2026-12-26 o dono liberou as duas juntas: a expressão dela também depende de como se move.

## Depois dos três objetos

Do dono, em 2026-12-25. Critério de aceitação: **aconchego, identidade familiar e coerência com os outros mundos.** Geometria funcional, testes, colisão e navegação ficam como estão: caixas, relevo e caminhos saíram idênticos aos da maquete.

| Elemento | O que ele pediu | Como ficou |
| --- | --- | --- |
| Piso | cinza-amarronzado, sem excesso de rosa, marmorizado evidente | tom das fotos, rejunte claro, cada peça um pedaço diferente do mármore |
| Carro branco | a mesma carroceria, com o capô aberto | motor simples à mostra, vareta, avesso do capô |
| Bicicleta, poltrona, mesa | a mesma linguagem | esculpidas das fotos, dentro das caixas de antes |
| Muros | textura suave de reboco, com variações discretas | reboco quente, pé mais sujo, telhas em cima, sol entre folhas no da esquerda |
| Portão | travessas diagonais, estrutura parecida com a real | duas folhas com moldura, grade, diagonais, dobradiça e ferrolho |
| Telhados | curvatura das telhas, detalhe nas vigas, acabamento | telha de capa e canal, caibro e ripa; chapa ondulada com viga clara |
| Luz | sombra de contato, luz indireta, contraste entre coberto e aberto | sombra clara e quente embaixo dos telhados, reforçada a pedido dele até chegar perto do desenho; à noite, a janela da casa acende |
| Ilha | borda orgânica, como a dos outros mundos | feita |

As quatro árvores de fora ficaram mais altas: a copa atravessava o muro.

O aconchego vem de **luz, material, acabamento e forma**, não de objeto a mais (orientação que o dono encaminhou em 2026-12-25). O chão continua limpo, como no desenho aprovado. Planta, só as que estão nele: o vaso pendurado na parede da esquerda e a trepadeira florida no muro. Folha caída, tufo e flor no cimento saíram do plano. A porcentagem de cinza não é meta: concreto é cinza, e a casa tem concreto.

Proporção entre móvel e criatura: os móveis estão na medida real entre si, e 1 metro vale 1,42 unidade do jogo. A Foxy, que é grande, fica maior que a poltrona. A Pandora terá a altura dela na mesma régua; a comparação de verdade só existe com o corpo dela.

O que ainda é invenção: porta, janela e parede da casa, e o desenho exato do portão. Ninguém fotografou.

## Animal doméstico novo: o caminho

Rascunho, para fechar no Marco 5 com o que a Pandora ensinar.

1. Fotos fora do repositório. Uma lista do que se vê, do que contam e do que é palpite.
2. O corpo sai das fotos, sem elemento, runa nem fase, com a proporção real e na régua do lugar. Copie `sculpt/pandora.py` e `scripts/pandora.gd`: ossos, pivôs e pelo curto já estão resolvidos.
3. Um arquivo de dados do animal. Nada dele no núcleo.
4. Um lugar próprio ou um que já existe.
5. Quem conhece o animal aprova parado, antes de qualquer animação.

## Fora deste trabalho

- **Bandido**, o segundo cachorro da família: vai morar aqui também, depois da Pandora. Tudo em [bandido.md](bandido.md).
- Par, ovo, elemento ou evolução para a Pandora.
- Punição por ausência do jogador: não existe no jogo e não entra aqui.

## Ver e testar

```bash
ferramentas/ver.sh quintal.gd 1100 825                 # de vários lados
ferramentas/ver.sh atelie.gd 900 900                   # cada objeto, sempre na mesma câmera e luz
ferramentas/ver.sh pandora.gd 1920 1080                # ela em fundo liso: corpo e rosto; CINZA=1 mostra só a escultura
ferramentas/ver.sh pandora_move.gd 960 720             # cada movimento em doze quadros; FILME=andar grava
ferramentas/ver.sh pandora_filme.gd 540 960 pandora.avi  # ela viva no quintal, 20 s
SORTE=4 ferramentas/ver.sh pandora_vive.gd 540 960 vive.avi   # sem roteiro: ela decide; outra SORTE, outra vida
ferramentas/ver.sh turma.gd 1920 900                   # ela ao lado das quatro, e as cinco em silhueta
ferramentas/ver.sh telas_quintal.gd 540 1200           # as telas do jogo, da galeria ao livrinho; METADE=1 ou 2 faz metade
PASSO=.0121 ferramentas/esculpir.sh pandora            # rascunho em 10 s; sem PASSO, o definitivo, em 40 s
VISTAS=conceito ferramentas/ver.sh quintal.gd 540 960  # o enquadramento do desenho aprovado
VISTAS=celular ferramentas/ver.sh quintal.gd 540 1200  # a câmera do jogo
godot --headless --path . --script res://tests/test_pet.gd -- yard pandora companion domestic
```

Peso, na câmera do jogo, um morador, no mesmo computador, em 2026-12-27. A coluna do quadro só serve para comparar; o celular ninguém mediu, e corpo com ossos é novidade no jogo.

| Mundo | Quadro | Desenhos | Triângulos |
| --- | --- | --- | --- |
| Quintal | 7 ms | 40 | 0,5 milhão |
| Vale | 11 ms | 161 | 1,6 milhão |
| Vulcão | 23 ms | 248 | 1,7 milhão |
| Lagoa | 27 ms | 451 | 2,0 milhões |
| Floresta | 39 ms | 529 | 2,2 milhões |
