# Como o código pensa

A lista de arquivos e o que cada um faz está no [README](../../README.md#arquitetura). Aqui está o que não se vê lendo um arquivo só.

## O caminho de uma ação

```mermaid
flowchart TD
  A["main.gd<br>toques e tela"] -->|toque, comida, bola| W["world.gd: step()"]
  W -->|uma vez por morador| L["live()<br>as variáveis de OWN são as dele"]
  L -->|parado e sem espera| T["think()"]
  T -->|está levando algo?| C["termina o que começou<br>home, pantry, cycles"]
  T -->|livre| D["behavior.gd: decide()"]
  D -->|necessidade| N["dormir, cuidar, comer, frio ou calor"]
  D -->|vontade sorteada| P["pesos: espécie x personalidade x hábito x memória curta"]
  N --> G["go_and(lugar, plano)"]
  P --> G
  G -->|chegou| E["perform(): objeto, truque, som"]
  E --> X["live_through() muda humor e personalidade<br>impress() muda o hábito"]
  X --> S["pet_state.gd<br>vai para o save"]
  E -->|happened| A
  S --> P
```

## Os pesos da vontade

Em `decide()`, cada vontade começa com o peso da espécie (`TEMPER`) e é multiplicada por:

- situação: ovo no ninho, planta com sede, chuva, fome;
- personalidade mais humor: `0.4 + 1.2 × now_feels(traço)`, com o traço de `LEANING`;
- convivência: `company.wishes()` acrescenta vontades quando há mais de um morador;
- hábito: `fondness()`, de um terço a três vezes;
- memória curta: o que está entre as quatro últimas coisas vale 0,35.

Depois há um sorteio. `mind.chances` guarda as chances da última escolha sorteada, e a página "Jeito de ser" mostra a dela. Isso diz **quanto era provável**, não os motivos: para saber por quê, é preciso refazer a conta acima. Soneca, cuidado, chuva, frio e colheita não passam pelo sorteio, e nelas a página continua mostrando a escolha anterior.

## Regras que o código não explica sozinho

- **A vez.** `world.gd` foi escrito para uma criatura e hoje atende três. As variáveis listadas em `OWN` são sempre as de quem está na vez (`now`). Para ler as de outro, `of(i, &"place")`; para agir por outro, `on_behalf(i, func)`. Variável nova de criatura fora de `OWN` faz os três dividirem a mesma, sem erro nenhum na tela.
- **Quem é o escolhido.** `chosen` é de quem o jogador cuida. `aside` é verdadeiro quando roda a vez dos outros: clima, objetos e relógio só andam na vez do escolhido, uma vez por passo.
- **De quem é o jardim.** Casa, plantas, tesouros e despensa são do mundo e ficam guardados no primeiro morador (`elder`).
- **Fala é evento.** `say()` emite `happened(texto)`. O texto some; o que fica é o registro de `note()`, com `soul` de quem fez, tipo, objeto e hora (`storybook.gd`), guardado em `collection.books`. `tell()` faz os dois. `teller` diz de quem é a última fala, para a tela pôr o rosto; fala de ovo, estátua ou bichinho de passagem passa `null`. São mais de cem falas, e só as que valem história viram registro.
- **Identidade.** `soul` é o identificador permanente do indivíduo. Nome muda. `origin` guarda de onde ele veio, com o `soul` dos pais e a hora; `parents` ficou com os nomes de quando nasceu, para o caso de um pai não estar mais lá. `trace()` refaz a origem de saves antigos só quando não há dúvida.
- **Tempo.** `step(0.1)` simula sem desenhar. Todo experimento usa isso: horas de vida em segundos. Idade e ovo usam o relógio de verdade.
- **Aleatório.** Use `world.rng`, nunca `randf()` solto, senão o experimento não se repete. Acrescentar um sorteio muda todos os seguintes: um teste que falha só por isso se compara em vários sorteios antes de culpar o código.
- **Coisa sólida nova** entra em `obstacles` antes de montar o mapa de caminhos, ou cede a quem passa (como `cycles.push()`).
- **Closures do GDScript** capturam número por valor. Para contar dentro de uma função anônima, use um dicionário.

## Onde mexer

| Quero | Mexa em | E não esqueça |
| --- | --- | --- |
| uma vontade nova | `TEMPER` ou `wishes()`, um ramo no `match` de `decide()` e outro em `think()` | `HABITS`, se puder virar gosto; `LEANING`, se depende da personalidade |
| um objeto novo | `KINDS`, `CAN` e `LAYOUT` em `playthings.gd` | `HERITAGE` no teste; `senses.gd` se faz som |
| uma comida, um achado, um cultivo | `pantry.gd`, `keepsakes.gd`, `cycles.gd` | uma linha por mundo: os quatro ou nenhum |
| um campo salvo | `snapshot()` e `restore()` em `pet_state.gd` ou `collection.gd` | valor padrão, limite e um teste com save antigo |
| um lugar novo | um arquivo que estende `world.gd` e troca as funções do lugar, como `yard.gd` | tabela do núcleo que ainda usa o nome do mundo vira função, com prova de que os outros não mudaram |
| um animal doméstico | um corpo que estende `pet_model.gd` e traz `WAYS` (passo, pesos, manias); a mente já existe, `companion.gd` | duas linhas em `domestic.gd`, a única porta com o núcleo; `WHO` no corpo (nome, petisco, retrato, desejos); o lugar oferece `corners`, `sights`, `rounds`, `smells()` e `push_out()` |
| um corpo | `sculpt/`, `pet_model.gd` | refazer as fotos da galeria |
| a tela | `main.gd`; o livrinho, `book.gd` | `ferramentas/ver.sh telas.gd 540 1200`; o desenho que guiou está em [docs/telas](../telas) |
| uma história no livrinho | `tell()` ou `note()` no lugar em que acontece; tipo novo em `KINDS`, de `storybook.gd` | quem fez; `FOREVER`, se nunca pode sair |

## O save

`user://pet_garden.json`, versão 2, montado em `collection.gd`:

```
version, pets{espécie: indivíduo}, kin{espécie: [par, filhote]}, eggs{espécie: ovo}, visited{espécie: hora}, books{espécie: [registro]}
```

Cada indivíduo é o `snapshot()` de `pet_state.gd`: nome, `soul`, aparência, sexo, pais, origem, idade, necessidades, vínculo, personalidade, humor, diário, hábitos, gostos, laços, brincadeiras inventadas, descobertas, lugares, coleção e jardim. Save antigo abre porque todo campo ausente ganha um padrão em `restore()` (testado).

## Testes e versões

`tests/rodar.sh` roda 14 partes em processos separados, cerca de 2 minutos no total. Cada parte de espécie simula 30 minutos de vida e falha se alguém atravessar um objeto, ficar preso ou parado demais. `test_heritage` guarda o que nenhuma versão pode perder.

Push em branch: só testes. Push na `main`: testes, dois APKs, instalação num Android emulado e pré-versão `teste-N`. Um push novo na `main` sem `[skip ci]` cancela a montagem que estiver em curso.
