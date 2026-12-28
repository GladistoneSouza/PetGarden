# Para quem for continuar o Pet Garden

Chegando agora? Comece por [docs/legado/sucessao.md](docs/legado/sucessao.md): estado exato, primeiro trabalho e a prova de que os documentos bastam.

Leia nesta ordem: `docs/legado/sucessao.md`, `README.md` (como tudo funciona), `docs/legado/arquitetura.md` (onde mexer) e `docs/legado/decisoes.md` (por que é assim).

O resto, quando o assunto pedir: `docs/ideias.md` (toda ideia recebida, com estado), `docs/patrimonio.md` (o que não pode se perder), `docs/vida.md` (biologia e planos), `docs/arte.md` (direção visual), `docs/criatividade.md`, `docs/descoberta.md` e `docs/rastros.md` (estudos, com o que falhou).

## Combinados com o dono

- Português do Brasil, respostas curtas. Ele testa pelo celular, com os APKs de Releases.
- Toda ideia recebida entra em `docs/ideias.md` com estado. Adiar pode; esquecer calado, não.
- `validado` só quando ele confirmar no celular.
- Criatura nova: primeiro como ela vive, depois o corpo. Mesma linguagem dracônica e
  rúnica, nunca a mesma fórmula de rosto e anatomia. Exceção: animal doméstico (a Pandora) não tem nada de fantasia.
- Brasa é o dragão de fogo; Faísca está guardado para a criatura de trovão. Água e gelo
  são elementos diferentes. O elemento decide o que ela faz; a personalidade vem do vivido.
- Em 2026-12-24 o dono liberou iniciativa e criatividade neste projeto, com escrita direta na `main`. Continuam valendo os testes antes de publicar e o `validado` só dele.
- Evolução sem regressão (dono, 2026-12-25): mexer no visual não tira, troca nem simplifica nada do que as criaturas já fazem. Veja `docs/patrimonio.md`.
- As referências de brinquedos e artes de terceiros são inspiração, nunca cópia.
- Próximos passos: o **Quintal de Casa**, com a Pandora, pedido por ele em 2026-12-25 ([docs/quintal.md](docs/quintal.md)). Está na galeria desde a 0.29.0, com a planta antiga ([docs/arte.md](docs/arte.md)). Em 2026-12-26 ele aceitou a segunda versão do corpo como base e liberou escultura e animação juntas; da terceira ele disse "gostei", em 2026-12-27, e desde então ela vive sozinha no quintal (`scripts/companion.gd`). Falta a família dizer se é ela. Não refaça o quintal antes de ele fechar a planta nova. Ele mandou 18 telas da 0.28.0 no celular, sem comentar; ainda falta ele dizer o que achou, e o desempenho com três moradores. Depois a floresta e os outros mundos, na ordem de `docs/legado/sucessao.md`. Fora a Pandora e, depois dela, o Bandido ([docs/bandido.md](docs/bandido.md)), nada de espécie nova; PetWorld só mais tarde.
- O repositório é público: foto da casa, da Pandora ou do Bandido, placa, marca e endereço nunca entram aqui.

## Antes de publicar

1. Testes: `tests/rodar.sh` (tudo, em paralelo) ou só uma parte, como mostra o cabeçalho de `run` em `tests/test_pet.gd`.
   Todos precisam passar. Na versão, rode `tests/rodar.sh > tests/results.txt`: o script não grava sozinho.
2. Mudou algo visível: gere imagens com `ferramentas/ver.sh` e olhe. As telas: `ferramentas/ver.sh telas.gd 540 1200`.
3. Mudou um corpo: `ferramentas/esculpir.sh`, depois `godot --headless --path . --import`
   e refaça as fotos da galeria com `sculpt/cards.gd` (o cabeçalho dele diz como).
4. Versão nova em `README.md`, `project.godot` e nos dois presets de `export_presets.cfg`.
5. Trabalhe em branch: o push dela roda só os testes. Push na `main` gera a pré-versão `teste-N`. Só documentação: `[skip ci]` no commit.

Um agente por vez na `main`: faça `git pull` antes de começar.

## Armadilhas já encontradas

- Ruído nos shaders usa hash de inteiros; com `sin`, aparecem quadrados no celular.
- No modo Compatibility, material transparente não faz sombra: enquanto algo some, a peça original fica só com a sombra (`veil.gd`).
- Peça solta do cenário que pode ficar na frente da câmera passa por `clear_view`; nunca `distance_fade`, que vira pontinhos no celular.
- `vertex_color_is_srgb` não tem efeito aqui.
- Use sempre um `XDG_DATA_HOME` novo nos testes, senão o save anterior interfere.
- `assinatura/teste.keystore` é pública e serve só para teste. A chave da loja nunca entra aqui.
- O corpo troca por fase; o indivíduo é o `pet_state.gd`. Não crie outro estado ao crescer.
- Variável nova de criatura em `world.gd` entra em `OWN`; senão os três moradores dividem a mesma.
- Saves precisam continuar abrindo: todo campo novo tem valor padrão em `restore`, e os três de `tests/saves/` abrem intactos.
- Aconteceu algo que vale história? `tell()` ou `note()`, em `world.gd`, com quem fez. `say()` sozinho não vai para o livrinho.
- Medida de tela em teste sem janela sai larga demais; ponha `root.size` na proporção do celular antes.
- `GODOT` no GitHub é a versão ("4.8"), não o programa. Os scripts usam `GODOT_BIN` para o caminho.
