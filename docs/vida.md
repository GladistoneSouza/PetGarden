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
| Ovo | plano |
| Filhote | pronto (são os corpos até a 0.9; Foxy ganhou o dela) |
| Adolescente | pronto; chifres, runas, asas, pernas e cauda crescem aos poucos |
| Adulto | plano; o Brasa adulto precisa caber na porta do vulcão |
| Ancião | plano |

O indivíduo é o `pet_state.gd`; o corpo é só o modelo carregado. Mudar de fase troca o
modelo e mantém nome, memórias, hábitos e diário.

## Família no PetGarden (próximo passo do núcleo)

1. Genes no estado: tom, formato dos chifres, desenho das runas, proporções, temperamento
   de nascença. Cada gene vem de um dos pais, com mutação rara e pequena.
2. Diferença sutil entre machos e fêmeas: galhada, crista, runas. Nunca outra espécie.
3. Casal e um filhote por ilha. Reprodução lenta: maturidade, vínculo e espaço.
4. Ao nascer: escolher o nome ou sortear (o sorteio já existe).
5. Fim da vida sem apagar ninguém: árvore genealógica, diário, objetos e a casa ficam.
   Opção de vida infinita para quem não quiser perder o companheiro.

Limite de desempenho: até três criaturas animadas por ilha no celular, a medir.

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
