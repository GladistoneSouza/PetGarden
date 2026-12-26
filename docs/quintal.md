# Quintal de Casa

O quinto lugar do jogo: o quintal da casa da família do dono, e a Pandora, uma cachorra de verdade. É uma homenagem. Ela é um animal doméstico, sem nada de fantasia, e **parecer com ela e com o lugar vale mais do que ter muitas funções**.

Estado: **cenário inteiro pronto e a Pandora parada nele, esperando a família dizer se é ela.** Em 2026-12-25 ele aprovou o carro prateado, o sofá e o piso (este com o tom corrigido para cinza-amarronzado) e mandou levar a mesma linguagem ao resto. As dúvidas de medida continuam sem resposta. Não aparece na galeria nem no save.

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
| Vontades (`behavior.gd`) | sim | uma linha em `TEMPER` e `QUIRKS` |
| Personalidade, humor, hábito, gosto, memória do lugar (`pet_state.gd`) | sim, sem mudança | valores de nascença neutros |
| Livrinho | sim | o título |
| Caminhos e colisão | sim: a volta inteira no quintal passou no teste | nada |
| Câmera | sim | telhado, muros e portão que somem quando tapam: feito na maquete |
| Objetos (`playthings.gd`) | sim | sofá, água e portão como objetos |
| Subir num objeto | **não existe** | altura em cima do sofá; hoje a altura é só a do chão |
| Beber | **não existe** | uma ação nova, no mesmo caminho das outras |
| Dormir | em parte | hoje é dentro de uma casa oca com porta; o dela é o sofá |
| Chuva | em parte | hoje cai em volta da criatura e **atravessaria o telhado** |
| Corpo (`pet_model.gd`) | sim | `pandora.gd` estende e troca só a montagem; falta dobrar joelho e cotovelo ao andar, sentar e deitar |
| Par, ovo, filhote | não se aplica | poder desligar num mundo, sem `if` espalhado |
| Plantio, despensa, tesouros, bichos | a decidir | hoje cada um exige uma linha por mundo |
| Save | sim, a confirmar com teste | `reset()` cria todas as espécies, então um save antigo ganha a Pandora. Um APK antigo que abrir o save novo perde ela |

Os quatro mundos são citados pelo nome em 257 linhas de 23 arquivos, quase sempre em tabelas. É o maior risco: uma tabela sem a linha nova trava o jogo.

## Como ela entra sem mexer nos outros

1. **O lugar responde por função.** `yard.gd` estende `world.gd` e troca só o que é do lugar: `rim`, `inside`, `raw_height`, `ground_color`, `soil`, `tones`, piso, muros. Nenhum `if` com o nome do quintal no núcleo.
2. **A Pandora mora num arquivo só dela,** `pandora.gd`: hoje corpo, olhos e pelo; depois temperamento, manias, frases e sons. O núcleo não conhece o nome dela, e `test_pandora` procura por ele em cada arquivo.
3. **Uma tabela por vez.** Cada tabela do núcleo que precisar aceitar um mundo novo muda sozinha, num commit, com prova de que os quatro continuam iguais. A primeira já foi: céu e barranco, com malhas e cores idênticas antes e depois.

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

![A Pandora de quatro lados](legado/imagens/pandora-corpo.jpg)

| O quê | Decisão | Por quê |
| --- | --- | --- |
| Traço | o do desenho aprovado: olho grande, forma limpa | do dono: a aparência é a dela, mas sem ser 3D realista |
| Anatomia | refeita em 2026-12-26: pescoço 42% mais grosso e cabeça 18% mais perto das costas, peito 13% mais fundo, barriga 49% mais cheia no ponto mais fino, coxa e pernas uns 20% mais grossas, orelha 38% mais baixa | correção que o dono encaminhou: a primeira parecia "uma mistura de cachorro, raposa e girafa". O estilo estava aprovado, a anatomia não. **Espera aprovação** |
| Cabeça e patas | 8% e 6% maiores que o esculpido; o rosto e o focinho não mudam de forma | com o corpo cheio, os 18% e 14% de antes deixaram de ser necessários. `CABECA=1 PATA=1` antes do `esculpir.sh` desliga |
| Contra a foto | na mesma câmera, o que falta do contorno dela caiu de 17% para 8%; o que sobra foi de 23% para 27% | sobra na cabeça, orelhas e patas, que são o traço, e um pouco no pescoço e na barriga |
| Olho | a pálpebra de cima é esculpida e cobre a beira do olho | o olho parecia pousado na pele |
| Onde foto e desenho discordam | a foto: focinho mais comprido, pelo do peito curto | mesma regra do lugar |
| Uma peça só, com 23 ossos | nas outras criaturas o corpo é feito de peças soltas | pelo branco e liso mostra qualquer emenda |
| Pivôs iguais aos das outras | cabeça, pernas, orelhas e cauda; os ossos copiam os pivôs a cada quadro | os movimentos que já existem servem sem mudar o núcleo |
| Altura | 55 cm na cernelha, na régua do quintal (`SCALE`) | estimativa; falta medir a de verdade |
| Peso | 82 mil triângulos, uma malha | sem runa, broto nem casco |

### Os cinco pontos

Critérios que o dono encaminhou em 2026-12-26 para julgar a Pandora parada. Ela precisa ser reconhecível, não fotorrealista. A coluna da direita é a leitura do agente, não aprovação.

| Ponto | O que olhar | Leitura do agente |
| --- | --- | --- |
| Identidade | olhos de cores diferentes, nariz, focinho, orelhas | presentes; quem decide é a família |
| Silhueta | corpo de cachorro, pernas compridas, cauda | a primeira foi reprovada pela anatomia; a corrigida espera o dono |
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
| 3 Pandora parada | corpo, olhos, focinho, orelhas, cauda; depois respirar, andar, sentar, deitar | a família reconhece a Pandora; corpo parado feito em 2026-12-26 e com a anatomia corrigida no mesmo dia |
| 4 Os dois juntos | galeria, movimento, necessidades, save | save antigo abre, e os quatro mundos passam em todos os testes; jeito e velocidade lidos do morador, e não do mundo, por causa do [Bandido](bandido.md) |
| 5 Vida | sofá, água, portão, chuva com telhado, hábitos, livrinho | ela usa o sofá com naturalidade e não atravessa nada |
| 6 Celular | desempenho e APK | o dono confirma no aparelho |

A animação só começa depois que a família reconhecer a Pandora parada.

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
ferramentas/ver.sh pandora.gd 1920 1080                # ela em fundo liso: corpo e rosto
ferramentas/ver.sh turma.gd 1920 900                   # ela ao lado das quatro, e as cinco em silhueta
PASSO=.018 ferramentas/esculpir.sh pandora             # rascunho rápido; sem PASSO, o definitivo
VISTAS=conceito ferramentas/ver.sh quintal.gd 540 960  # o enquadramento do desenho aprovado
VISTAS=celular ferramentas/ver.sh quintal.gd 540 1200  # a câmera do jogo
godot --headless --path . --script res://tests/test_pet.gd -- yard pandora
```

Peso, na câmera do jogo, já com ela: até 68 chamadas de desenho e 570 mil triângulos nas telas fotografadas, contra 165 a 434 e 1,7 a 2 milhões nos quatro mundos com um morador. O quintal ainda não tem bicho, brinquedo nem planta viva, então a conta vai subir. Corpo com ossos é novidade no jogo: falta medir no celular.
