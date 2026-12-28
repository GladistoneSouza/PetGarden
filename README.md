# Pet Garden — v0.29.0

Galeria de mundinhos vivos em 3D para Godot 4, em português e na vertical. Funciona offline, sem coleta de dados.

## Rodar

Extraia o ZIP, importe `project.godot` no Godot 4 e pressione F5. Testado no Godot 4.8.

## APK de teste

Push em branch roda só os testes. Push na `main` roda os testes, gera dois APKs pelo Gradle (`celular`, arm64, e `pc-waydroid`, x86_64), instala os dois num Android 16 emulado, abre o jogo e publica em [Releases](../../releases), numa pré-versão. A nota de cada versão traz a ficha do APK (tamanho, SHA-256, version code, assinatura) comparada com a última que instalou no celular, anotada em `assinatura/ultimo-instalado.txt`.

`assinatura/teste.keystore` (alias e senha `petgarden`) assina só esses APKs de teste, para um instalar por cima do outro. Para publicar em loja, crie uma chave privada e nunca a coloque no repositório.

## Os mundos

| Criatura | Habitat | O que sabe fazer |
| --- | --- | --- |
| Mochi | Lagoa dos Cogumelos | nada no lago e no rio, mergulha, caça peixinhos, espalha esporos, abre conchas, liga o chafariz, pula em cogumelos, cava tesouros |
| Brasa | Montanha das Brasas | voa, pousa nas montanhas e ruge, atravessa arcos, sopra fogo em estátuas e tochas, esquenta a fonte termal, abre geodos, toca o sino, cava |
| Musgo | Floresta Ancestral | cuida da floresta viva, de flores, horta e trepadeira, pula nas folhas, dança no toco, toca o sino |
| Pandora | Quintal de Casa | cachorra de verdade, sem fantasia: circula, cheira, observa, descansa em cantos, vem quando chamada, busca a bola, come petisco |
| Foxy | Vale Congelado | desliza no lago congelado (às vezes escorrega), caça de focinho nos montes de neve, cava tesouros, toca os cristais, esculpe blocos de gelo com o sopro, sacode a neve do pelo |

Cada um tem nome, necessidades, vínculo, gostos e jardim próprios.

### O mundo que se renova

Eles cavam, acham uma semente, levam na boca, plantam e voltam com o que ela pede: água para a flor, bolha de ar para o coral, neve para a escultura de gelo, brasa para o cristal. O que cresce amadurece, envelhece e deixa outra semente. Toque em um pé para saber quem plantou e quem cuidou. Com o jogo fechado, o jardim cresce e nada morre.

De vez em quando passa alguém: um coelhinho na neve, um ouriço na mata, uma salamandra no vulcão, uma tartaruga que enterra ovos na praia. E as estátuas do Brasa às vezes respondem ao fogo.

### Crescer

Todas falam a mesma língua dracônica e rúnica, cada uma com rosto e anatomia próprios. Filhotes viram adolescentes com cerca de 72 horas de vida; o tempo conta com o jogo fechado e cada experiência inédita vale seis horas, até o teto de um quarto da idade: atenção demais não envelhece ninguém. A mudança de corpo acontece durante o sono. Depois disso, chifres, runas, asas, pernas e cauda continuam crescendo por alguns dias, em ritmo e lugar próprios de cada espécie. É sempre o mesmo indivíduo: só o modelo muda.

As runas são malhas à parte (`*_rune`), com material próprio: brilham à noite, no carinho e ao usar o elemento. Na página "Jeito de ser" do livrinho dá para espiar as duas fases, e o dado ao lado do nome sorteia outro.

Biologia das espécies, família e PetWorld: [docs/vida.md](docs/vida.md). Para outro agente continuar o trabalho: [AGENTS.md](AGENTS.md) e o [legado](docs/legado/README.md), com atlas em imagens, decisões e experimentos. Toda ideia recebida, com estado: [docs/ideias.md](docs/ideias.md).

### Família

Cada mundo tem lugar para três. O par chega quando você entra (se quem mora ali já tem mais de uma hora de vida), com a mesma idade, outra cor, outro nome e jeito próprio. Quando os dois são adolescentes e passam um minuto e meio juntos, um ovo aparece no ninho, perto da casa. Ele abre em 24 horas de verdade, ou em até 12 com carinho, seu e deles. O nascimento espera você estar olhando.

Toque no bichinho, ou no rosto dele no alto da tela, para escolher de quem você cuida: comida, bola, cama, nome e carinho valem para o escolhido. Os outros seguem a própria vida.

A cor do filhote é sorteada no ovo: 62% parecida com a dos pais, 24% incomum e 14% rara. A casca já mostra as escamas e a luz das runas de quem vem. Raro é só aparência, sem vantagem nenhuma.

### Convivência

Os moradores se percebem. Um vai ver o que o outro está fazendo e às vezes tenta imitar a brincadeira dele; senta ao lado para fazer companhia; fica de guarda enquanto o outro dorme; chama para um pega-pega. Se você joga a bola, quem estiver livre corre junto e eles passam a bola um para o outro.

Disso nasce um laço entre cada dois: ainda se conhecendo, amigos, grandes amigos, inseparáveis. Ele não depende do afeto por você, nunca diminui e aparece no livrinho.

Com sono e confiança, dois deles procuram um cantinho para dormir juntos, de preferência ao lado de algo que a família fez crescer. Quando você passa mais de duas horas fora, algo pode ter acontecido: acharam o cantinho, voltaram a ele ou mexeram no jardim. A frase conta, e a cena mostra. Não há missão nem recompensa.

### Hábitos

A espécie diz o que o corpo consegue; a vida diz o que cada um gosta. Toda vez que escolhe algo (passear, caçar, inventar, ficar em casa, brincar com o outro), a experiência pode ser boa ou sem graça, e isso muda a vontade de repetir. A primeira impressão pesa muito, e as seguintes, cada vez menos. Seu carinho logo depois conta como uma experiência ótima, e olhar o outro também passa gosto. Quando nada disso acontece, o quanto agradou é sorteado: numa criatura sozinha, o jeito próprio ainda é mais sorte do que história ([medida](docs/legado/experimentos.md#e13-o-jeito-próprio-vem-do-vivido-ou-da-sorte)). O hábito multiplica a vontade entre um terço e três vezes, então nada some do repertório. O livrinho conta: "Adora dar um passeio longo. Não liga muito para ficar em casa."

Quem imita uma brincadeira e gosta chama o inventor, e os dois fazem juntos, cada um com a sua versão. Tudo isso roda no celular, sem IA generativa.

### A casa conta quem mora nela

De vez em quando alguém acha uma coisa (na neve, na areia, na horta) e leva na boca para casa. Cada espécie tem cinco tipos de achado, e cada objeto guarda quem trouxe, quando, de onde e, se foi presente, para quem. Com a casa aberta, toque num deles para ouvir a história. Quem já trouxe pinhas repara mais em pinhas, então casas que começam iguais ficam com caras diferentes; o que a família mais junta aparece também ao lado da porta. São doze lugares: depois de cheia, a novidade toma o lugar do repetido mais antigo, e presente nunca sai. As regras estão em `keepsakes.gd`.

### Comida

Eles se viram: Musgo colhe abóbora na horta, Mochi colhe cogumelo do jardinzinho e pesca, Brasa assa batata na pedra quente e Foxy acha frutas embaixo da neve. Quem colhe leva para quem está com mais fome (o filhote primeiro), come ou guarda na despensa, à vista dentro da casa, onde cabem seis. Colher tira só o fruto: a planta fica e dá outro quando é cuidada. A sua fruta continua valendo, e às vezes eles ainda vêm pedir. As regras estão em `pantry.gd`.

### Ouvir e chamar

Sino, cristais, chafariz, rugido e brincadeiras barulhentas soltam um som no mundo. Quem está ao alcance ouve, um pouco depois se estiver longe, levanta a orelha e decide: ignora, presta atenção, responde ou vai ver. Não há roteiro entre os dois. Quem chama e é atendido aprende que aquilo traz companhia; som repetido perde a graça; quem dorme não acorda. Com saudade, um vai até algo barulhento chamar o outro. Objeto novo entra na conversa com uma linha em `senses.gd`.

### O livrinho

Cada mundo tem o seu, no botão do livro, com três páginas:

- **Histórico:** o que cada um fez, com dia e hora, do mais novo para o mais antigo. A mesma coisa feita de novo pelo mesmo bichinho, no mesmo dia, vira uma linha só ("tocou o sino 10 vezes"). Chegada, ovo, nascimento, crescimento, descoberta e laço nunca são apagados; das coisas pequenas ficam as 150 últimas. Cada registro guarda quem fez pelo identificador, então trocar o nome troca também no passado.
- **Família:** as gerações, o ovo no ninho e a ficha de cada um. Três origens: chegou de fora, filhote de, ou desconhecida. O que não ficou registrado aparece como não registrado; nada é inventado.
- **Jeito de ser:** o diário de sempre: nome, vínculo, personalidade ao nascer e hoje, gostos, o que marcou, descobertas, invenções e a chance da última escolha.

Quem jogou antes da 0.28.0 começa com o histórico vazio: o jogo não guardava essas datas.

### Só observar

O botão do olho, ou dois toques no cenário, esconde a interface. A câmera passeia sozinha, passa para quem está fazendo algo mais interessante e enquadra os dois quando estão juntos. Um toque mostra a máquina fotográfica; a foto sai sem botões, na pasta PetGarden das suas imagens. Dois toques voltam.

### Elementos

O elemento decide o que a criatura consegue fazer; a personalidade vem do que ela vive. Água e gelo são elementos diferentes, com corpo, habitat e capacidades próprios.

| Elemento | Criatura | Estado |
| --- | --- | --- |
| Água | Mochi | pronta |
| Fogo | Brasa | pronta |
| Natureza | Musgo | pronta |
| Gelo e neve | Foxy, raposa dracônica do Vale Congelado | pronta |
| Trovão | Faísca | nome reservado |

## Controles

- Toque no chão: chama a criatura. Toque nela: carinho. Toque num objeto: ela vai brincar com ele.
- **Ações**, embaixo: começam fechadas toda vez que um mundo abre. Um toque mostra necessidades e botões; ficam abertas até você fechar.
- No alto: o rosto de cada morador (toque para trocar; tocar em quem já está na vez abre o jeito de ser dele), o ovo (toque é carinho), o livrinho e o olho.
- O aviso fica sempre no mesmo lugar e do mesmo tamanho, com o rosto de quem fez.
- Fruta e Bola: toque no botão e depois no cenário, ou arraste do botão até lá.
- Dois toques no cenário: **modo contemplativo**, sem interface, com a câmera passeando sozinha. Dois toques trazem tudo de volta.
- Arraste gira a câmera; pinça ou roda do mouse aproxima.
- O último botão das ações alterna dia, noite e chuva. Voltar fecha o livrinho; sem ele aberto, retorna à galeria.

## Arquitetura

- `scripts/main.gd`: galeria, tela do habitat e toques.
- `scripts/world.gd`: o habitat (relevo, água, cenário, clima, câmera) e a execução das ações.
- `scripts/navigation.gd`: **navegação**, encontra caminhos (A*) e evita obstáculos.
- `scripts/behavior.gd`: **comportamento**, decide o que fazer: descansar, cuidar, brincar, explorar ou passear.
- `scripts/climate.gd`: **calor**, a primeira lei comum aos mundos. `scripts/discovery.gd`: **descoberta**, a criatura aprende o que esquenta ou esfria e usa. Experimento em [docs/descoberta.md](docs/descoberta.md).
- `scripts/tracks.gd`: **rastros**, pegadas e trilhas que o tempo e a neve apagam. Estudo em [docs/rastros.md](docs/rastros.md).
- `scripts/invention.gd`: **criatividade**, inventa brincadeiras, avalia, pratica e aprende com o carinho. Estudo e experimento em [docs/criatividade.md](docs/criatividade.md).
- `scripts/playthings.gd`: **interação**, os objetos vivos. `KINDS` diz a capacidade que cada objeto aceita; `CAN` diz as capacidades de cada criatura; `LAYOUT` diz onde ficam.
- `scripts/companion.gd`: a **mente de um animal doméstico**, em cima de `behavior.gd`: escolhe o que fazer, em que ordem, e leva o corpo andando como bicho. Passo e jeito vêm do morador; cantos, cheiros e vistas, do lugar.
- `scripts/yard.gd`: o Quintal de Casa: muros, telhados, portão e piso são feitos aqui; carros, móveis e plantas saem de `sculpt/quintal.py`, e as texturas, de `sculpt/peles.py`. Plano em [docs/quintal.md](docs/quintal.md).
- `scripts/shoal.gd`: os peixinhos. `scripts/forest.gd`: as árvores que nascem, crescem, envelhecem, secam e renascem.
- `scripts/veil.gd`: o que some quando a câmera chega perto ou quando tapa a criatura.
- `scripts/home.gd`: a casa de cada criatura (vulcão, gruta e cúpula de bambu), a parede que se abre, os tesouros e o bambuzal.
- `scripts/pet_model.gd`: montagem, rosto e animações das criaturas.
- `scripts/pandora.gd`: a Pandora, em cima do `pet_model.gd`: corpo de uma peça com ossos, olhos de duas cores, pelo curto e os movimentos de cachorro (andar, trotar, sentar, deitar, dormir). Escultura em `sculpt/pandora.py`. `WHO` traz nome, petisco, retrato e desejos.
- `scripts/domestic.gd`: quais são os **animais domésticos** e onde moram. O núcleo só conhece este arquivo; par, ovo, fases e elemento não valem para eles.
- `sculpt/`: o escultor. `sculpt.py` define as formas e pinturas, `bake.gd` gera `models/*.res`. Só é preciso rodar para mudar o corpo de uma criatura. `peles.py` gera as texturas de escama, pelo, pedra e chifre (`texturas/`). Direção visual em [docs/arte.md](docs/arte.md).
- `scripts/pet_state.gd`: estado de uma criatura. `scripts/collection.gd`: todas elas, a família de cada mundo, o ovo e o save.
- `scripts/looks.gd`: a aparência de cada indivíduo e o sorteio do raro. `scripts/nest.gd`: o ninho, o ovo e o nascimento. `scripts/company.gd`: o que os moradores fazem uns com os outros, e o laço entre eles.
- Vários moradores num mundo: as variáveis de `OWN`, em `world.gd`, são sempre as de quem está na vez. `live()` roda uma vez para cada um; `of(i, "place")` lê a de outro; `on_behalf(i, ...)` age por ele. Variável nova de criatura entra em `OWN`.
- `scripts/storybook.gd`: **o livrinho por dentro**: o que é um registro, o que se junta, o que nunca sai, a data. O mundo escreve com `tell()` (fala e guarda) ou `note()` (só guarda). `scripts/book.gd`: as três páginas na tela; só lê.
- `scripts/portraits.gd`: o rosto de cada indivíduo, fotografado do próprio corpo numa sala à parte. `scripts/face.gd`: o rosto redondo que aparece na tela.
- `scripts/glyph.gd`: ícones desenhados em código. `ferramentas/ver.sh icones.gd 540 560` mostra todos.

### Corpo e cenário

Cada criatura tem largura (`body`) e alcance do focinho (`front`) em `TRAITS`. Tudo o que é sólido entra em `obstacles` com raio e altura; quem anda desvia, e o dragão voa por cima. Capim, flores e juncos não bloqueiam: o shader de `meadow()` os curva para os lados. Os testes simulam 30 minutos e falham se alguém atravessar algo ou não alcançar algum objeto.

### Casas

Cada criatura tem uma construção oca em `PLANS` (`home.gd`), com porta. Para os outros sistemas ela é um obstáculo comum; `go_home` leva até a porta e, com `indoors` ligado, a criatura anda reto lá dentro. O shader da parede descarta o que fica entre ela e a câmera, sem mexer na simulação. É onde ela dorme, descansa e guarda até 10 tesouros achados em geodos, areia, conchas e folhas.

O Musgo constrói a dele: escolhe um bambu, corta, carrega na boca e trança, em 8 viagens. O bambu cresce de novo, e a forma e as flores são sorteadas uma vez por save (`jeito`). Tocar na casa chama a criatura para lá.

### Noite

`NIGHTS` (`world.gd`) guarda a paleta de cada mundo: violeta e turquesa na lagoa, âmbar e vermelho na montanha, esmeralda e dourado na floresta. O que brilha não usa luz de verdade, que é cara no celular: cogumelos (`shroom_material`), cristais, peixes e água têm emissão ligada a `night`, com discos de clarão no chão (`build_halos`). As flores fecham as pétalas no próprio shader do capim.

### O que a câmera atravessa

Árvore na frente da criatura, e qualquer coisa colada na lente, some inteira e aos poucos (`veil.gd`), sem pontilhado: tronco, galhos e copa são uma coisa só. A sombra continua no chão. `ferramentas/ver.sh sumico.gd 540 900` fotografa isso nos quatro mundos.

### Som

Todo o áudio é sintetizado por `sculpt/sounds.py` (numpy e ffmpeg), sem material de terceiros. O mundo só pede sons pelo nome (`sound` e `voice`), e `scripts/sounds.gd` cuida de volume, variação, ambiente e música. Os balões de emoção escolhem a fala da criatura. O botão na galeria alterna som e música, só sons e mudo.

### Vida própria

`behavior.gd` sorteia a próxima vontade com pesos por criatura (`TEMPER`): brincar, explorar, perseguir borboletas, procurar você, passear ou fazer uma mania (`QUIRKS`). Fome, sono, chuva e noite mudam as escolhas, o vínculo aumenta a vontade de ficar perto, e uma memória curta evita repetição. Os testes medem que cada uma fica parada menos de 35% do tempo. Hoje são cerca de 18%.

As poses curtas (sentar, rolar, espreguiçar, espirrar...) ficam em `do_trick`, no `pet_model.gd`, e os balões em `emotes/`.

### Personalidade em camadas

| Camada | Muda em | Onde |
| --- | --- | --- |
| Emoção | segundos | balões e caretas (`feel`) |
| Humor | minutos | `mood`, some pela metade a cada 5 min |
| Hábitos | horas | `likes`, quanto gosta de cada objeto |
| Personalidade | dias | `nature`: curiosidade, coragem, carinho, brincadeira |

Cada experiência passa por `live_through(motivo, traço, quanto)`. O humor sente na hora; a personalidade recebe um décimo, e a primeira vez de cada coisa vale por 20. `behavior.gd` usa a soma das duas nos pesos do sorteio. A página "Jeito de ser" mostra como nasceu, como está, os motivos de cada mudança e a chance da última escolha. O experimento que levou a isso está em `experimentos/`.

### Criar uma criatura nova

1. `pet_state.gd`: id em `SPECIES` e nome em `DEFAULT_NAMES`.
2. `sculpt/sculpt.py`: esculpir as partes e rodar o escultor.
   `pet_model.gd`: função `build_<id>` e a linha dela em `build`.
3. `world.gd`: entrada em `TRAITS`, relevo em `height`, cores em `ground_color` e função `decorate_<id>`. Os dicionários por espécie (`setup`, `build_ground`, `build_bed`, `build_effects`, `update_sky`, `throw_item`) também precisam da cor ou posição dela.
4. `playthings.gd`: capacidades em `CAN` e objetos em `LAYOUT`.
5. `main.gd`: id em `ORDER`. `book.gd`: nome do livrinho em `TITLES`. `portraits.gd`: fundo em `BACK` e enquadramento em `VIEW`. `looks.gd`: cor dos olhos em `EYES`.

### Desempenho

Se a taxa cair de 40 quadros por segundo por alguns segundos, `main.gd` reduz a qualidade em até três níveis (resolução 3D, suavização e sombras).

O cenário parado de cada ilha é unido em poucas malhas (`bake_static`), a galeria usa fotos paradas (`cards/`, geradas por `sculpt/cards.gd`), e cada mundo só é montado quando você entra. O relevo é pré-calculado numa grade e os obstáculos ficam separados por região.

### Plantas que murcham

Plantas e cogumelos crescidos murcham depois de alguns minutos com o mundo aberto. A criatura percebe, vai até lá e cuida, sem comando. A chuva também resolve. Nada morre nem perde o crescimento.

## Save

`user://pet_garden.json`, versão 2. Saves da 0.1 e da 0.2 são convertidos: o pet antigo vira o dono do habitat da sua espécie. `books` guarda o livrinho de cada mundo, e `origin` diz de onde cada um veio, com os pais pelo identificador. `tests/saves/` tem três saves gerados pela 0.27.0, que precisam continuar abrindo. Não há morte nem punição por ausência.

## Testar

```bash
tests/rodar.sh > tests/results.txt
```

Roda quatorze partes em paralelo, cada uma com um save novo, e soma o resultado. Inclui 30 minutos simulados de vida própria por criatura e quase 12 de cada família. O script só escreve na tela; o `>` guarda o resultado em `tests/results.txt`, que vai no commit da versão.
