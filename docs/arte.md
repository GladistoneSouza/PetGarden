# Guia de arte v0.1

Para quem for mexer no visual não reinventar as criaturas a cada versão. Direção aprovada pelo dono em 2026-12-24, em imagens; no celular ainda não foi vista.

## Direção

Criaturas vivas de um mundo de fantasia. Nem massinha, nem fotorrealismo. O relevo fino diz do que cada parte é feita; o rosto continua limpo e fofo. Artes de terceiros são inspiração, nunca cópia.

## Preservar sempre

- Olhos grandes, silhueta e cores de cada uma. Quem viu a versão anterior precisa reconhecer.
- Linguagem dracônica e rúnica comum, com anatomia própria: nunca a mesma fórmula de rosto.
- Foxy branca. Mochi lisa e fofa no rosto. Focinho e barriga da Brasa sem escama marcada.
- Musgo com pernas de cervo.

## Materiais por região

A tabela viva é `SKIN` e `CALM`, em `scripts/pet_model.gd`. As texturas saem de `sculpt/peles.py`.

| Criatura | Corpo | Rosto | Barriga | Chifres e casco | Próximo passo |
|---|---|---|---|---|---|
| Brasa | escama grande | escama leve, focinho quase liso | placas lisas | riscado escuro | chifre de obsidiana, runas que reagem mais ao estado |
| Musgo | pelo | pelo curto | pelo curto | casca | separar musgo nas costas, madeira e folha |
| Foxy | pelo fino | pelo curtinho | pelo fino | gelo riscado | tufos no peito e nas bochechas, gelo translúcido, geada |
| Mochi | escama leve e molhada | pele lisa e acetinada | lisa | coral e casco riscados | manchas naturais, barbatanas translúcidas |

## Fases

Filhote: cabeça grande, formas redondas, sem runas. Adolescente: runas, chifres, asas, pernas e cauda crescem aos poucos. As duas fases usam os mesmos materiais. Adulto e ancião ainda não existem.

## Mundos

| Mundo | Identidade | Próximo passo |
|---|---|---|
| Montanha das Brasas | pedra vulcânica, lava, guardiões talhados | rochas com fraturas e camadas; ruínas |
| Floresta do Musgo | mata densa, bambu | raízes, cascas e nervuras |
| Vale Congelado | neve azulada, lago liso, aurora | gelo com profundidade |
| Lagoa da Mochi | água clara, corais, cogumelos | areia molhada, plantas da água |

Os terrários flutuantes, com a borda à vista, fazem parte da identidade.

## Limites para o celular

- Relevo fino é textura, não geometria. Sem pelo fio a fio.
- Texturas de 512 px, com mipmaps, repetidas sem emenda.
- Objeto que aparece várias vezes: até cerca de 25 mil triângulos (a estátua está nesse teto).
- Ruído em shader com hash de inteiros, nunca `sin`.
- O computador não prova desempenho: só vale o teste no celular do dono.
