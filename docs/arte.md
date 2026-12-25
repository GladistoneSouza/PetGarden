# Guia de arte v0.2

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

## Limites para o celular

- Relevo fino é textura, não geometria. Sem pelo fio a fio.
- Texturas de 512 px, com mipmaps, repetidas sem emenda.
- Objeto que aparece várias vezes: até cerca de 25 mil triângulos (a estátua está nesse teto).
- Ruído em shader com hash de inteiros, nunca `sin`.
- O computador não prova desempenho: só vale o teste no celular do dono.
