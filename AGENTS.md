# Para quem for continuar o Pet Garden

Chegando agora? Comece por [docs/legado/sucessao.md](docs/legado/sucessao.md): estado exato, primeiro trabalho e a prova de que os documentos bastam.

Leia nesta ordem: `README.md` (como tudo funciona), `docs/vida.md` (biologia e planos),
`docs/ideias.md` (toda ideia recebida, com estado), `docs/arte.md` (direção visual), `docs/patrimonio.md` (o que não pode se perder), `docs/criatividade.md`, `docs/descoberta.md` e `docs/rastros.md` (estudos e experimentos, com o que falhou).

## Combinados com o dono

- Português do Brasil, respostas curtas. Ele testa pelo celular, com os APKs de Releases.
- Toda ideia recebida entra em `docs/ideias.md` com estado. Adiar pode; esquecer calado, não.
- `validado` só quando ele confirmar no celular.
- Criatura nova: primeiro como ela vive, depois o corpo. Mesma linguagem dracônica e
  rúnica, nunca a mesma fórmula de rosto e anatomia.
- Brasa é o dragão de fogo; Faísca está guardado para a criatura de trovão. Água e gelo
  são elementos diferentes. O elemento decide o que ela faz; a personalidade vem do vivido.
- Em 2026-12-24 o dono liberou iniciativa e criatividade neste projeto, com escrita direta na `main`. Continuam valendo os testes antes de publicar e o `validado` só dele.
- Evolução sem regressão (dono, 2026-12-25): mexer no visual não tira, troca nem simplifica nada do que as criaturas já fazem. Veja `docs/patrimonio.md`.
- As referências de brinquedos e artes de terceiros são inspiração, nunca cópia.
- Próximos passos: observar a Foxy e o Vale Congelado, desempenho com a família no celular, a convivência, os hábitos e a coleção da casa e a comida própria, o chamado pelo som e o modo de observar com foto e os ciclos do mundo com visitas de bichinhos (0.22.0 a 0.27.0) vistos por ele; nada de quinta espécie agora, PetWorld.

## Antes de publicar

1. Testes: `tests/rodar.sh` (tudo, em paralelo) ou só uma parte, como mostra o cabeçalho de `run` em `tests/test_pet.gd`.
   Todos precisam passar. Copie a saída para `tests/results.txt`.
2. Mudou algo visível: gere imagens com `ferramentas/ver.sh` e olhe.
3. Mudou um corpo: `ferramentas/esculpir.sh`, depois `godot --headless --path . --import`
   e refaça as fotos da galeria com `sculpt/cards.gd` (o cabeçalho dele diz como).
4. Versão nova em `README.md`, `project.godot` e nos dois presets de `export_presets.cfg`.
5. Trabalhe em branch: o push dela roda só os testes. Push na `main` gera a pré-versão `teste-N`. Só documentação: `[skip ci]` no commit.

Um agente por vez na `main`: faça `git pull` antes de começar.

## Armadilhas já encontradas

- Ruído nos shaders usa hash de inteiros; com `sin`, aparecem quadrados no celular.
- No modo Compatibility, material transparente não faz sombra: árvores têm um gêmeo só de sombra.
- `vertex_color_is_srgb` não tem efeito aqui.
- Use sempre um `XDG_DATA_HOME` novo nos testes, senão o save anterior interfere.
- `assinatura/teste.keystore` é pública e serve só para teste. A chave da loja nunca entra aqui.
- O corpo troca por fase; o indivíduo é o `pet_state.gd`. Não crie outro estado ao crescer.
- Variável nova de criatura em `world.gd` entra em `OWN`; senão os três moradores dividem a mesma.
- Saves precisam continuar abrindo: todo campo novo tem valor padrão em `restore`.
- `GODOT` no GitHub é a versão ("4.8"), não o programa. Os scripts usam `GODOT_BIN` para o caminho.
