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

Os 74% ajudaram a achar o problema da maquete: um tom só, sem luz nem acabamento. Os 27% não provam que ficou bonito. Quem diz isso é o olho do dono, na imagem.

## Como refinar um objeto

1. **Referência.** O desenho aprovado dá a qualidade; a foto dá a verdade. Foto da família fica fora do repositório.
2. **Antes.** Fotografe com `ferramentas/atelie.gd` e guarde as imagens noutra pasta.
3. **Forma, depois cor, depois detalhe.** Esculpa em `sculpt/`, dentro da caixa de colisão que já existe. O acabamento não muda a planta.
4. **Depois.** Mesma câmera, mesma luz, mesmo clima. Mudou a luz? É outra comparação.
5. **Rode os testes.** Se a imagem incomodar e você não souber por quê, meça com `cores.py`: serve para entender, não para aprovar.
6. **Mostre** os dois lados ao dono, com o que ainda não está bom. Ele aprova antes de a linguagem ir para o resto.

Exemplo, à espera do parecer do dono: [carro](legado/imagens/quintal-carro.jpg), [sofá](legado/imagens/quintal-sofa.jpg) e [piso](legado/imagens/quintal-piso.jpg), antes e depois.

Está pronto quando: não sobra placa reta; a peça se reconhece no tamanho do celular; topo claro e base escura; encosta no chão com sombra; de dia e de noite; cabe na caixa e no teto de triângulos; sem marca, placa nem endereço; e, ao lado de um objeto de outro mundo, parece do mesmo jogo.

## Limites para o celular

- Relevo fino é textura, não geometria. Sem pelo fio a fio.
- Texturas de 512 px, com mipmaps, repetidas sem emenda.
- Objeto que aparece várias vezes: até cerca de 25 mil triângulos (a estátua está nesse teto).
- Ruído em shader com hash de inteiros, nunca `sin`.
- O computador não prova desempenho: só vale o teste no celular do dono.
