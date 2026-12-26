# Bandido

O segundo cachorro do [Quintal de Casa](quintal.md), junto com a Pandora. Homenagem à vida dele: **do jeito que a família lembra, descansando, passeando devagar e aprontando.** Sem asa, auréola nem símbolo de despedida.

Estado: **só registro, desde 2026-12-26.** Nada dele foi feito no jogo. As 11 fotos chegaram em 2026-12-26; o vídeo, ainda não. Foto e vídeo ficam fora do repositório, como os da Pandora.

## O que sabemos

Três origens que não se misturam. Vale primeiro o que o dono contou; o vídeo e as fotos corrigem o resto.

| Contado pelo dono | Nas fotos (descrito por um conselheiro e conferido aqui) | Proposto pelo conselheiro para o jogo |
| --- | --- | --- |
| passava quase o dia inteiro deitado | pelo preto, curto e brilhante; mancha branca grande e irregular no peito | os dois no mesmo quintal, cada um com o seu jeito e os seus cantinhos |
| ia até o portão; quase sempre era isso | patas da frente com marcas brancas diferentes uma da outra | esfregar as costas como atividade que se paga sozinha: prazer, sem comida nem prêmio |
| passava as costas nas plantas baixas e em outras coisas, bem devagar, quase parando | robusto, musculoso, cabeça larga, focinho curto | folha que dobra nas costas dele, balança, volta e faz um som discreto |
| ia e voltava no mesmo lugar | orelhas pequenas e pontudas, olhos castanhos, cauda longa e fina | no fim perde o interesse e procura onde deitar |
| | deitava em cima do carro branco, dentro do prateado, na poltrona listrada, na mesa com toalha vermelha e no sofá vermelho; dormia de barriga para cima; sentava para receber carinho | expressão séria e despreocupada; a velocidade do passo faz parte de quem ele é |

### Para esculpir

Leitura das 11 fotos, não medida. Direita e esquerda são as dele.

| Parte | O que se vê |
| --- | --- |
| Silhueta | baixo e largo: peito fundo, ombro grosso, coxa redonda; pernas da frente retas e afastadas |
| Cabeça | quase tão larga quanto o peito, topo chato, sulco no meio da testa, bochechas muito cheias |
| Focinho | curto, largo e quadrado; nariz preto grande; lábio de cima caído dos lados |
| Orelhas | pequenas, triângulo curto em pé, bem separadas, rosadas por dentro; a ponta às vezes dobra; para trás quando deita |
| Olhos | castanho-âmbar, pequenos, afastados; o contorno rosado aparece quando olha de lado |
| Pelo | preto, muito curto e brilhante, com reflexo claro; puxa para marrom nas bochechas, nas coxas e nas pernas |
| Peito | mancha branca que desce da garganta e abre para os dois lados, com borda em pontas; uma faixa branca fina segue pela barriga |
| Patas da frente | **a direita** é branca até o meio do antebraço, e por dentro o branco sobe quase ao cotovelo; **a esquerda** só tem a pata branca |
| Patas de trás | escuras, com branco só na ponta de alguns dedos |
| Queixo | mancha rosa no lábio de baixo, que só aparece com a cabeça erguida |
| Cauda | comprida, lisa, grossa na base e fina na ponta; caída em quase todas, erguida em cima do carro |
| Pele | dobra no pescoço e no ombro quando se enrola; testa franzida quando abaixa a cabeça |
| Jeito | apoia o queixo no que tiver: braço da poltrona, sofá, a própria pata; deita enrolado, com uma pata da frente esticada; encara sem pressa |

### A planta

Uma das imagens parece ser do vídeo: ele sai de dentro de uma folhagem com uma folha ainda deitada no ombro. Não é planta rasteira. É um **arbusto mais alto que ele, de folhas compridas, com galhos que descem até o chão**; ele passa por dentro, e as folhas correm pelas costas. Fica junto de um muro de tijolo aparente, num chão áspero com pedrinhas.

## O que falta saber

- Se o arbusto da foto é o do canteiro ou outro. O dono contou, em 2026-12-26, que ele se esfregava nas plantas do **canteiro perto do portão, na frente do cômodo lateral**: 80 a 90 cm, cebolinha e plantas que caem para fora. Hoje o jogo não tem canteiro; veja "Planta nova" em [quintal.md](quintal.md).
- Do que ele não gostava. Na fala ditada há um "mas olha, ele não gosta" que não deu para entender.
- Se o quintal dele é o mesmo da Pandora. Parece: o piso, a poltrona clara e o sofá vermelho das fotos são muito parecidos com os que já estão no jogo. Falta o dono confirmar.
- O tamanho dele perto da Pandora.

## O que o jogo já tem

| Preciso de | Existe? | O que falta |
| --- | --- | --- |
| Dois moradores no mesmo lugar | sim, até três (`bodies` e `OWN`, em `world.gd`) | desligar par e ovo num lugar de animais domésticos |
| Passo lento só dele | quase: cada morador já tem o seu `traits` | hoje a tabela é uma por mundo; `traits` precisa vir do morador |
| Jeito só dele | **não**: `TEMPER` e `QUIRKS` são um por mundo | perguntar ao morador, e não ao mundo, nas três linhas que leem as tabelas (`behavior.gd` e `company.gd`) |
| Gosto que se forma | sim (`impress` e `fondness`, em `pet_state.gd`) | hoje cada vez é boa ou ruim por sorteio; aqui a sensação é que diz (V28) |
| Folha que reage ao corpo | **não** | o chão já recebe a posição de cada morador (`bodies_at`); a planta passa a usar a mesma. O arbusto precisa deixar passar: o quintal já aceita objeto sem barreira (`solid`, em `yard.gd`) |
| Subir no carro, na mesa, na poltrona | **não** | o mesmo que falta para a Pandora subir no sofá (Q08) |
| Corpo | em parte | ossos, pivôs e pelo curto saem da Pandora; a escultura é outra: robusto, cabeça larga |

**Consequência para agora:** o Marco 4 da Pandora já deve ler jeito e velocidade do morador. Feito por mundo, teria de ser refeito quando ele chegasse.

## Esfregar as costas

Atividade nova, disponível a quem mora onde há planta ou objeto na altura das costas. **Só o Bandido nasce gostando.** Os outros começam neutros e podem nunca ligar.

1. Escolhe algo que alcance as costas, perto do caminho dele: o arbusto de galhos baixos vem primeiro.
2. Chega devagar e encosta de lado.
3. Anda quase parando, sem perder o contato. A folha dobra e balança.
4. Para um pouco, encostado.
5. Vira e volta pelo mesmo lugar. Repete enquanto estiver bom.
6. Cansa da brincadeira e vai deitar, ou segue para o portão.

Velocidade, postura e tempo de pausa saem do vídeo.

## Ordem

1. A Pandora fica pronta primeiro: a família a reconhece parada, e ela aprende a respirar, andar, sentar e deitar. Orientação que o dono encaminhou em 2026-12-26. O Bandido usa os mesmos ossos, então nada se perde.
2. Só então o corpo dele parado, pelas fotos, para a família reconhecer. As fotos já chegaram, e a leitura delas está em "Para esculpir".
3. Chega o vídeo: o passo e o esfregar as costas.
4. Os dois no quintal, cada um no seu ritmo. Prova: só pela silhueta andando, dá para saber quem é quem (Q36).
