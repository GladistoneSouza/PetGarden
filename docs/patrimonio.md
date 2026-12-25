# Patrimônio: evolução sem regressão

Regra do dono, em 2026-12-25: **refinar o visual não autoriza remover, trocar ou simplificar o que as criaturas já fazem.** Vale para todas.

## Como a regra é cobrada

`test_heritage`, em `tests/test_pet.gd`, guarda a lista de capacidades, objetos e manias de cada uma. Se algo sumir, o teste falha e a versão não sai. A lista só cresce; nada sai dela sem o dono pedir.

## O que não pode se perder

| Criatura | Capacidades | Manias e jeitos |
|---|---|---|
| Foxy | cavar, mergulhar de focinho na neve, escorregar, tocar os cristais, soprar gelo e preparar a própria pista para a bola | rolar na neve, saltitar, correr atrás da cauda, sacudir a neve, dormir enrolada |
| Brasa | voar, soprar fogo, cavar, usar as garras, tocar o sino, atravessar arcos | rugir do alto, espirrar faísca, ficar de guarda |
| Musgo | fazer crescer, pular, tocar, dançar no toco, trançar a própria casa de bambu | ouvir a floresta, rolar na grama, cheirar flores |
| Mochi | nadar, espalhar esporos, pular nos cogumelos, cavar na praia | cambalhota, dançar sozinha |

Juntos, em todas as espécies: pega-pega, bola em dupla, companhia, guarda do sono, imitar o outro, brincar em dupla do que inventaram e dormir no cantinho deles e dar presentes (`test_company`).

Vale também para o par e o filhote: eles fazem tudo o que a espécie sabe, com o mesmo código (`test_family`).

Em todas: personalidade que vem do vivido, memória de lugares e pessoas, brincadeiras inventadas, descobertas de calor e de chão, rastros, vínculo, nome e saves antigos abrindo.

## Quem cuida de quê

- Aparência: `pet_model.gd` e `sculpt/`. Não decide nada.
- Vontades e hábitos: `behavior.gd`, `invention.gd`, `discovery.gd`.
- O que fazem uns com os outros: `company.gd`.
- O indivíduo, com idade, memória e personalidade: `pet_state.gd`. Trocar o corpo não mexe nele.
- A coleção da casa e a história de cada objeto: `keepsakes.gd`.
- Mundo e objetos: `world.gd`, `playthings.gd`, `climate.gd`, `home.gd`.
