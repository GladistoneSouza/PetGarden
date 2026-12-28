# Guia de arte v0.3

Para quem for mexer no visual não reinventar as criaturas a cada versão. Direção aprovada pelo dono em 2026-12-24, em imagens; no celular ainda não foi vista.

## Direção

Criaturas vivas de um mundo de fantasia. Nem massinha, nem fotorrealismo. O relevo fino diz do que cada parte é feita; o rosto continua limpo e fofo. Artes de terceiros são inspiração, nunca cópia.

## Preservar sempre

- Olhos grandes, silhueta e cores de cada uma. Quem viu a versão anterior precisa reconhecer.
- Linguagem dracônica e rúnica comum, com anatomia própria: nunca a mesma fórmula de rosto.
- Foxy branca. Mochi lisa e fofa no rosto. Focinho e barriga da Brasa sem escama marcada.
- Musgo com pernas de cervo.

## Materiais por região

As tabelas vivas são `SKIN`, `CALM` e `SPROUTS`, em `scripts/pet_model.gd`. As texturas saem de `sculpt/peles.py`.

Todas têm **escama por baixo**: são da mesma família. Por cima, em manchas, vem o material do lugar onde vivem.

| Criatura | Base | Por cima | Rosto e barriga | Chifres e casco | Brota com a idade | Próximo passo |
|---|---|---|---|---|---|---|
| Brasa | escama, maior nas pernas | rocha vulcânica com fendas acesas, que toma o corpo com a idade | focinho quase liso, barriga de placas | obsidiana | lascas de rocha | runas que reagem mais ao estado |
| Musgo | escama verde | pelo | pelo curto | galhada de casca | ramos com flores | musgo separado do pelo |
| Foxy | escama fina azulada | pelo | pelo curtinho, sempre branca | gelo riscado | cristais | geada, gelo mais translúcido |
| Mochi | escama bem marcada | pele lisa e molhada, com manchas de anfíbio | pele lisa | casco de tartaruga com anéis e runas grandes | cogumelos, de brotinho a cogumelão | barbatanas translúcidas |

## Fases

Filhote: cabeça grande, formas redondas, sem runas. Adolescente: runas, chifres, asas, pernas e cauda crescem aos poucos. As duas fases usam os mesmos materiais. O que brota (`SPROUTS`) nunca encolhe nem some na troca de corpo. Adulto e ancião ainda não existem.

## Mundos

| Mundo | Identidade | Próximo passo |
|---|---|---|
| Montanha das Brasas | pedra vulcânica, lava, guardiões talhados | rochas com fraturas e camadas; ruínas |
| Floresta do Musgo | mata densa, bambu | raízes, cascas e nervuras |
| Vale Congelado | neve azulada, lago liso, aurora | gelo com profundidade |
| Lagoa da Mochi | água clara, corais, cogumelos | areia molhada, plantas da água |

Os terrários flutuantes, com a borda à vista, fazem parte da identidade.

## Linguagem dos lugares

Estudo dos quatro mundos em 2026-12-25, pedido pelo dono para o Quintal não parecer importado de outro jogo.

**Coerência artística, não uniformidade ambiental** (orientação que o dono encaminhou em 2026-12-25). O jeito de desenhar é o mesmo em todo lugar; o que existe no lugar é dele. A floresta tem mato, o vulcão tem lava, e o quintal tem concreto, cerâmica, parede e carro.

| É de todos | É de cada lugar |
|---|---|
| forma, proporção, acabamento, luz e sombra, nível de detalhe, câmera | paleta, plantas, objetos, do que as coisas são feitas, quanto há de cinza |

Objeto novo precisa de origem: uma foto, o desenho aprovado ou o que a família contou. "Os outros mundos têm" não é origem, e "melhora o número" também não.

| Aspecto | O que os quatro têm em comum | Erro que já cometemos |
|---|---|---|
| Formas | arredondadas, afiladas, com pequenas irregularidades; quina viva só em cristal | a maquete feita de caixas |
| Proporções | peças grossas, um pouco gordinhas | tubo e pneu na medida real somem de longe |
| Cores | uma dominante, uma vizinha e pontinhos de cor viva; quais são, o lugar decide | tudo num tom só, sem dominante |
| Materiais | quase tudo fosco; brilho só em cristal, gelo e água | prata clara que vira branco no sol |
| Texturas | manchas largas e suaves; detalhe fino é raro | mármore com contraste alto parece camuflagem |
| Luz | topo claro, base escura, sombra puxada para o roxo, dobra escurecida na malha | objeto sem sombra de contato parece flutuar |
| Detalhe | a criatura é a mais detalhada; o cenário fica um degrau abaixo | |
| Objetos | cada um conta algo do lugar | querer pôr folha e tufo no cimento porque os outros mundos têm |
| Câmera | perto da criatura, de cima, com a borda da ilha à vista; toda borda é orgânica | ilha retangular |

### Medidas: diagnóstico, não meta

Métrica visual ajuda a achar onde olhar. Não substitui o julgamento estético, e nenhuma linha abaixo é alvo: chegar aos 2% da floresta descaracterizaria a casa. Nenhum teste automático cobra cor. Medida na câmera do jogo, de dia, por `ferramentas/cores.py`. Cinza é o que tem croma abaixo de 12.

| Lugar | Tela cinza | Croma | Luz | Cores que mais cobrem |
|---|---|---|---|---|
| Floresta | 2% | 48 | 53 | `#64a73c` `#315422` `#4f8b34` |
| Lagoa | 4% | 36 | 68 | `#4db0cd` `#6bae51` `#b0dcde` |
| Montanha | 4% | 50 | 57 | `#e8943e` `#94552f` `#70393c` |
| Vale | 11% | 22 | 76 | `#b6d1f7` `#dff3fd` `#596781` |
| Quintal, maquete | 74% | 14 | 47 | `#5b4a41` `#8b7c6d` `#b8aa9b` |
| Quintal, três objetos | 27% | 16 | 55 | `#896a62` `#a59285` `#5a4c49` |
| Quintal, cenário inteiro | 43% | 16 | 64 | `#9b887a` `#b59f8d` `#7d645c` |

Os 74% ajudaram a achar o problema da maquete: um tom só, sem luz nem acabamento. Depois o cinza subiu de 27% para 43%, porque o piso passou a seguir as fotos, e a imagem melhorou. Por isso não é meta: quem diz se ficou bonito é o olho do dono.

## Como refinar um objeto

1. **Referência.** O desenho aprovado dá a qualidade; a foto dá a verdade. Foto da família fica fora do repositório.
2. **Antes.** Fotografe com `ferramentas/atelie.gd` e guarde as imagens noutra pasta.
3. **Forma, depois cor, depois detalhe.** Esculpa em `sculpt/`, dentro da caixa de colisão que já existe. O acabamento não muda a planta.
4. **Depois.** Mesma câmera, mesma luz, mesmo clima. Mudou a luz? É outra comparação.
5. **Rode os testes.** Se a imagem incomodar e você não souber por quê, meça com `cores.py`: serve para entender, não para aprovar.
6. **Mostre** os dois lados ao dono, com o que ainda não está bom. Ele aprova antes de a linguagem ir para o resto.

Exemplo aprovado pelo dono em 2026-12-25: [carro](legado/imagens/quintal-carro.jpg), [sofá](legado/imagens/quintal-sofa.jpg) e [piso](legado/imagens/quintal-piso.jpg), antes e depois. O lugar inteiro, à espera do parecer dele: [vistas gerais](legado/imagens/quintal-cenario.jpg) e [câmera do celular](legado/imagens/quintal-cenario-celular.jpg).

Está pronto quando: não sobra placa reta; a peça se reconhece no tamanho do celular; topo claro e base escura; encosta no chão com sombra; de dia e de noite; cabe na caixa e no teto de triângulos; sem marca, placa nem endereço; e, ao lado de um objeto de outro mundo, parece do mesmo jogo.

## Como compor um lugar

O que o quintal ensinou, em 2026-12-25, e serve para a floresta, a lagoa, a montanha, o vale e os próximos. O código está em `scripts/yard.gd`.

O método é um laço: **referência, execução, comparação, avaliação, correção.** Compare sempre nos mesmos ângulos da primeira versão, e uma vez no enquadramento do desenho aprovado (`VISTAS=conceito`). Peça bonita sozinha não garante lugar bonito.

| Problema na imagem | O que resolve | Onde |
|---|---|---|
| Sombra marrom e pesada embaixo de telhado | luz redonda, fraca e sem sombra, no meio da área coberta, como o sol que bate no chão e volta; e clarear um pouco as cores ali | `build_light`, `glow_indoors` |
| Telha, coluna e muro apagados na sombra | mais luz refletida por material: a telha vista por baixo acende em laranja, muro e móvel clareiam, o cimento coberto clareia menos para o sol lá fora continuar mais forte | `coat`, `build_floor`, `sculpted` |
| Área coberta e aberta parecem a mesma | sol só na aberta; na coberta, sombra clara e quente | idem |
| Noite fria | uma fonte de luz com motivo (a janela), que pega nos móveis e na criatura | `lamp` |
| Coisa que parece flutuar | mapa de sombra de contato, calculado uma vez a partir das caixas de colisão | `press` |
| Parede lisa, de plástico | manchas largas quase invisíveis, grão fino, pé mais sujo, penumbra encostada no telhado | `COAT` |
| Parede grande e vazia | sol filtrado por folhas: anima sem pôr objeto | `COAT` |
| Mármore que vira camuflagem | aproximar os dois tons, diminuir o desenho e deixar o contraste para o risco fino | piso |
| Telhado que parece papelão | perfil de verdade, fiada que cai sobre a outra, cada telha num tom e a beirada escura | `tiled` |
| Peça reta que parece caixa | quina quebrada em tudo: viga, pilar, moldura, grade | `beam` |
| Sombra serrilhada de telha ondulada | a sombra sai de uma chapa lisa, à parte | `flat_shade` |
| Fundo ensolarado onde devia haver sombra | alcance da sombra do sol cobrindo o lugar inteiro | `_process` |
| Copa que atravessa parede | árvore mais alta ou mais longe | `build_outside` |

Regras que ficaram:

- **Um material para a casa inteira.** O acabamento de cada peça vai no alfa da cor do vértice; o shader escolhe reboco, telha, madeira, metal ou vidro. A casa toda são poucas chamadas de desenho.
- **Textura é máscara, não pintura.** Um canal por ideia (mancha, risco, grão), e a cor fica no shader. Trocar o tom do piso não exigiu refazer imagem.
- **Claridade se acerta ao lado do desenho.** Recorte a mesma parte nos dois, compare a olho e só então meça. No quintal, a telha estava em L 25 e o desenho em L 32; o olho viu primeiro.
- **Cor aprovada é a da tela.** A luz quente empurra tudo para o rosa. Para sair cinza-amarronzado, a tinta precisa ser mais cinza do que se quer ver. Julgue na foto, de dia e na chuva.
- **Foto diz o que a coisa é; desenho diz onde fica e o clima.** Anote quando os dois discordarem.
- **Prove que só a aparência mudou:** caixas, relevo e caminhos iguais, comparados por número, antes e depois.

## Como esculpir pelo claro

O que a Pandora ensinou, com o que falhou.

| Problema | O que resolveu | Onde está |
| --- | --- | --- |
| Emenda entre peças no pelo branco | corpo numa peça só, com ossos; o peso de cada osso sai da distância até as formas dele | `Dog.bones`, em `sculpt/pandora.py` |
| Sombra das dobras parecendo sujeira | calcular a sombra quase sem contar as mechas | `Dog.air` |
| Mecha esculpida vira babado, rachadura, pena ou lagarta | pelo curto não tem mecha: volume liso, risco comprido e raso, e só a ponta da cauda em pincel | `tail` |
| Tufo dentro da orelha parecendo espinho | pintar os pelos em pontas, sem relevo | `ear` |
| Borda da orelha serrilhada | grossura constante, com a borda redonda | `ear` |
| Corpo de pelúcia, com cara de bolas encaixadas | casco: seções de cima a baixo, com largura, ligadas numa superfície só. Tronco, pescoço, focinho, perna e cauda são um casco cada; músculo é detalhe raso por cima | `Dog.loft` |
| Rugas no casco, na testa e no peito | procurar o ponto mais perto da linha do meio deslizando por ela; parar no índice mais próximo deixa degraus | `Dog.loft` |
| Vinco atrás da coxa | a linha do meio do casco dobrava fechado, e o lado de dentro da curva vira vinco: endireitar a linha e pôr o volume que faltar em outra forma | `body` |
| Crânio e focinho com um casco só | rachadura no stop. O crânio é um ovo, e o focinho nasce dentro dele | `body` |
| Dobra que amassa ou vira ponta quando ela se mexe | o peso dos ossos escorre pela pele: faixa larga em junta grossa (pescoço, ombro, coxa), estreita em junta fina. A prega do flanco segue a coxa, não o quadril | `Dog.bones` |
| Dedos apontando para cima quando ela deita | osso próprio para os dedos: a perna gira e a pata continua plana | `toe` e `pad` |
| Olho pousado na pele | o ponto do olho sai da própria superfície, entre a testa e a bochecha; pálpebra de cima fina, que some dentro da pele nas pontas. Grossa, parece cansaço; a de baixo vira olheira | `lids` |
| Pelo escorregando quando o corpo mexe | posição e normal de repouso guardadas na malha | `rig`, em `bake.gd` |
| Proporção de foto destoando do elenco | crescer a cabeça pelo peso dos ossos depois de esculpir: o rosto não muda de forma e a medida volta com um número | `style`, em `sculpt/pandora.py` |
| Branco cinza na sombra e estourado no sol | tinta menos branca, e o lugar devolve luz a ela na sombra | `lift`, em `pandora.gd` |

- **Julgue em três lugares:** fundo liso mostra a forma; só o lugar dela mostra se o branco parece branco; só ao lado do elenco se vê se é do mesmo jogo (`ferramentas/turma.gd`).
- **Foto de cima engana.** Encurta perna e focinho. Compare de frente, de lado e no ângulo da foto.
- **Estilizar um animal é simplificar e enfatizar suas características reconhecíveis, não deformar arbitrariamente sua anatomia.** Lição que o dono encaminhou em 2026-12-26, depois de a primeira Pandora sair "cachorro, raposa e girafa". Primeiro o animal certo, com costela, ombro, coxa e pescoço no lugar; só depois o traço.
- **Palavra não é medida.** "Esguia" virou magra demais. Ponha o modelo na câmera e na pose da foto, sobreponha os contornos e olhe separado o que falta e o que sobra: um número só esconde os dois.
- **Folha de modelo sem perspectiva** (`ferramentas/pandora.gd`): frente, lado, costas e três quartos, luz neutra. Pescoço comprido aparece na hora.
- **Cinza neutro** (`CINZA=1`): sem tinta, olho nem boca, a escultura não tem onde se esconder. Defeito de forma não se resolve com textura.
- **Primeiro os volumes grandes, depois as articulações, por último o detalhe.** Encaminhado pelo dono em 2026-12-26. Consertar olho em cima de crânio errado é trabalho jogado fora.
- **Folha gerada por IA é conceito, não planta.** Serve para medir seções e bate com o desenho aprovado, mas a fonte é a foto: seguir só a folha deixou a Pandora magra no lombo, na coxa e na cauda.
- **Anterior e nova sempre lado a lado**, com a mesma câmera, escala, pose e luz, em cor e em cinza.
- **Mexer revela escultura.** Peso errado, prega solta e dedo torto só apareceram quando ela sentou.

### Movimento de quatro patas

- **A pata manda, a perna obedece.** Dê um lugar no chão a cada pata e calcule as juntas até lá. Girar a perna pelo ombro faz a pata patinar e furar o piso.
- **O passo é contado pela distância andada**, não pelo relógio: qualquer velocidade fica presa ao chão. Girar também é andar: conte o arco que a pata percorre.
- **Pisou, ficou.** No apoio, guarde o ponto do chão e desconte a cada quadro o que o corpo andou e girou. Fórmula que recalcula a passada com a pata já no chão escorrega sempre que a velocidade muda.
- **Um filme com roteiro esconde defeito.** Ela só andava reto, e o giro escorregava quinze vezes mais que a reta. Solte a criatura e meça a vida dela, não a cena que você escolheu.
- **Meça o que o olho não pega:** altura da pata no apoio, escorregão por quadro, giro de cada osso entre dois quadros. O teste achou a pata da frente pousando atrasada em quadros que pareciam bons.
- **Todo começo e todo fim tem rampa.** Carinho e cavar mudavam o alvo de uma vez, e a cauda saltava 48 graus num quadro.

## Limites para o celular

- Relevo fino é textura, não geometria. Sem pelo fio a fio.
- Texturas de 512 px, com mipmaps, repetidas sem emenda.
- Objeto que aparece várias vezes: até cerca de 25 mil triângulos (a estátua está nesse teto).
- Ruído em shader com hash de inteiros, nunca `sin`.
- O computador não prova desempenho: só vale o teste no celular do dono.
