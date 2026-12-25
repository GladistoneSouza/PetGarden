# Biologia, gerações e PetWorld

Registro das decisões e das ideias. O que existe diz "pronto"; o resto é plano.

## Regra para criaturas novas

Primeiro definimos como ela vive. Depois desenhamos o corpo que permite viver assim.
O que une todas é a linguagem dracônica e rúnica; anatomia, rosto e runas são próprios.

| Criatura | Como vive | Por isso o corpo é assim | O que cresce mais |
|---|---|---|---|
| Mochi, água | nada, mergulha, descansa na gruta | casco baixo e arredondado, nadadeiras largas, orelhas-barbatana | nadadeiras e casco |
| Brasa, fogo | plana no ar quente do vulcão, pisa em rocha | placas grossas, asas largas, garras escuras | asas |
| Musgo, natureza | atravessa mato alto, some entre as plantas | pernas altas, casca só na canela, dorso de folhas, orelhas grandes | pernas e galhada |
| Foxy, gelo | dorme no frio, anda sobre neve fofa | patas largas, corpo compacto, cauda que serve de cobertor | cauda |

Futuras: Faísca (trovão) e a de pedra (com espinhos). Definir a vida antes do desenho.

Coisas que não se misturam:

- **Idade, maturidade, experiência, personalidade e genética** são medidas separadas.
  Experiência adianta o corpo em no máximo um quarto da idade.
- **Crescimento**: muda ao longo da vida, igual para todos da espécie. Pronto para duas fases.
- **Plasticidade**: o ambiente muda o indivíduo, dentro de limites. Hoje só na personalidade.
- **Evolução**: a população muda entre gerações, por herança. Depende da genética.

## Fases

| Fase | Estado |
|---|---|
| Ovo | pronto (0.21.0): 24 horas, ou até 12 com carinho |
| Filhote | pronto (são os corpos até a 0.9; Foxy ganhou o dela) |
| Adolescente | pronto; chifres, runas, asas, pernas e cauda crescem aos poucos |
| Adulto | plano; o Brasa adulto precisa caber na porta do vulcão |
| Ancião | plano |

O indivíduo é o `pet_state.gd`; o corpo é só o modelo carregado. Mudar de fase troca o
modelo e mantém nome, memórias, hábitos e diário.

## Família no PetGarden

Combinado com o dono em 2026-12-25: em etapas pequenas, com calma na biologia.

| Etapa | O que é | Estado |
|---|---|---|
| 1. Famílias | par, ovo, nascimento, filhote que cresce; cada um com nome, cor, jeito e progresso | pronto na 0.21.0, a confirmar no celular |
| 2. Filhotes raros | sorteio no ovo; só aparência | pronto na 0.21.0, a confirmar no celular |
| 3. Convivência | brincar juntos, dormir perto por vontade, fazer companhia, aprender olhando, laço entre eles, acontecimentos na sua ausência | pronto na 0.22.0, a confirmar no celular; hábitos pessoais e brincadeira em dupla na 0.23.0; presentes e coleção na 0.24.0; falta disputar brinquedo |
| 4. Biologia | genes dominantes e recessivos, herança, linhagens, adaptação, evolução entre gerações, fim da vida | guardado |

Decisões da etapa 1:

- **Espécie não é indivíduo.** Todo morador tem o próprio `pet_state.gd`, com aparência, sexo, jeito de nascença (`cradle`) e pais.
- Quem já morava ali não muda em nada: cor, nome, memória e save continuam.
- O ovo não sai de ninguém: o mundo o deixa no ninho quando há dois crescidos para cuidar dele.
- Fêmea e macho diferem pouco: chifres e tamanho. Nunca outra espécie.
- O filhote comum puxa a cor de um dos pais, com um tom entre os dois. Não é genética, é um sorteio.
- Raro não dá vantagem. O valor é ser único.
- Casa, plantas e tesouros são do mundo, guardados no primeiro morador.
- Fim da vida, quando vier, não apaga ninguém: árvore, diário, objetos e casa ficam. Vida infinita será opção.

Limite de desempenho: até três criaturas animadas por ilha no celular, a medir.

## Ecossistemas vivos

O mundo muda os bichinhos, eles mudam o mundo, e o mundo mudado oferece outra coisa para fazer.
Regras que valem para qualquer ciclo novo:

- Um mecanismo, quatro caras. `cycles.gd` só conhece achar, levar, pôr, cuidar e crescer.
- O mundo oferece, ninguém manda: a vontade depende do que existe agora (pé com sede,
  semente à vista, terra livre) e da curiosidade de cada um. Com fome, comer vem antes.
- Sempre há um teto: 5 pés, 2 sementes soltas, um visitante ou uma ninhada por vez.
- Todo fim é um começo: o pé velho deixa a semente da geração seguinte.
- Ausência não castiga: fora do jogo o jardim só cresce, por conta simples, sem simular.

Medido em simulação (casal, sem jogador): em uma hora, 8 a 10 plantios, 22 a 30 cuidados e
3 a 5 ciclos completos por mundo, ocupando de 3% a 16% do tempo deles.

## PetWorld

Quatro biomas ligados por uma região neutra; três casais de cada espécie, 24 fundadores.
Você observa; eles se viram sozinhos.

Simular e desenhar são coisas separadas. A população existe como dados e roda sem tela,
então o experimento pode rodar acelerado no GitHub Actions, sem PC potente, e o celular
desenha apenas quem está sendo observado.

Ordem: núcleo com genes, simulação sem tela com 24 indivíduos, relatório (população,
linhagens, traços por geração), e só depois o mundo em 3D.

Perguntas do primeiro experimento: a população se mantém sem explodir nem sumir? Os
traços mudam por seleção ou por sorte? Hábitos passam dos pais para os filhos?
