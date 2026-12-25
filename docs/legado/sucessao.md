# Passagem do bastão

Escrito em 2026-12-25. O estado muda; antes de confiar, confira com os comandos abaixo.

## Primeira hora

1. `git pull` e `git log --oneline -5`. Se houver versão depois da 0.27.0, este texto já envelheceu: siga o `git log`.
2. Leia, nesta ordem: `AGENTS.md`, `README.md`, [arquitetura.md](arquitetura.md), [decisoes.md](decisoes.md). O resto, só quando precisar.
3. `tests/rodar.sh` (cerca de 2 minutos). Esperado: `TOTAL: 607; tudo passou`.
4. `ferramentas/ver.sh telas.gd 540 1200` e olhe as imagens em `saida/`.
5. Responda à prova no fim desta página.

## Estado exato

| O quê | Estado |
| --- | --- |
| Última versão com código | 0.27.0, `632b5fd`, pré-versão `teste-38` |
| Testes | 607 passaram no computador e no GitHub; o APK instalou e abriu no Android emulado |
| Visto pelo dono no celular | versões até a 0.18.0, e depois, já com família, o ovo do Musgo com a Oliva em 4%. Nada disso virou confirmação |
| Ideias no caderno | 181: 53 próximas, 25 parciais, 22 adiadas, 8 em pesquisa, 1 recusada; o resto está no jogo |
| `validado` | nenhuma: falta o dono confirmar |
| Trabalho pela metade | nenhum no código; o desenho da 0.28.0 está pronto e não foi programado |

**Só o celular do dono responde:** trava ou esquenta com três moradores? Saves, nomes e ovo sobreviveram à atualização? A foto aparece na galeria do aparelho? Em que momento cinco minutos só olhando ficam chatos?

## Primeiro trabalho: 0.28.0, interface e livrinho

As telas estão em [docs/telas/fotos](../telas/fotos), com o HTML em [docs/telas/boards](../telas/boards). Requisitos: linhas U01 a U06 de [ideias.md](../ideias.md).

| Parte | Hoje | Vai ser |
| --- | --- | --- |
| Ações (U01, U02) | medidores e quatro botões sempre à vista, em `build_habitat()` | fechadas ao entrar; um toque abre e ficam assim até outro toque |
| Mensagens (U03) | `on_happened()` troca o texto; a largura pula para 430 quando a frase é longa | sempre a mesma largura e posição, com o rosto de quem fez |
| Livrinho (U04) | não existe; `happened` só leva texto | registro com `soul` de quem fez, tipo, objeto e hora; repetição seguida se junta |
| Família (U05) | `hatch()` guarda em `parents` os nomes dos dois primeiros | guardar os `soul`; mostrar pais, geração, ovo e origem |
| Diário (U06) | `show_diary()` | página "Jeito de ser", com tudo o que já mostra |

O que descobri lendo o código, e que poupa um erro:

- Moradores nunca saem nem mudam de ordem, só há um casal por mundo, e só há ovo com exatamente dois moradores. Então os pais de quem já nasceu são sempre `pets[id]` e `kin[id][0]`, e dá para refazer a ligação dos saves antigos.
- Para qualquer dúvida, mostre "origem desconhecida". Não invente linhagem.
- O histórico precisa de teto. Nascimento e descoberta nunca são apagados.

**Pronto quando:** abrem intactos três saves da 0.27.0 (casal, ovo pela metade, filhote), cada um com teste; renomear um pai não quebra a árvore; as três origens têm teste; `test_heritage` passa; as telas foram olhadas em 540 x 1200; as mensagens ocupam sempre o mesmo lugar.

## Depois

| Versão | Tema | Comece por |
| --- | --- | --- |
| 0.29.0 | floresta: canteiro, borboletas nas flores, toca, frutos do jardim | M48, M49, M50, M51, V26 |
| 0.30.0 | lagoa: nascimento da tartaruga, recife, peixes com vida; diferença entre irmãs | M55, M56, M57, V25 |
| 0.31.0 | gelo: toca de coelhos, pistas na neve, galeria | M59, M65, M60 |
| 0.32.0 | vulcão: portal, chão que acende, roxo | M66, M70, M68 |

A ordem veio de conversa com o dono, mas ele muda quando quer. Meça a diferença entre irmãos a cada versão grande (V25).

O [atlas](atlas.md) mostra um motivo para ela: a lagoa e o vulcão quase não mudaram de cenário desde a 0.8.0. O que cresceu foi a vida.

## Limites

- Nunca: segredo ou chave no repositório (`assinatura/teste.keystore` é pública e só de teste), dado pessoal do dono, arte de terceiros, push forçado.
- Só com ele: marcar `validado`, tirar algo de `patrimonio.md`, quinta espécie, morte, qualquer coleta de dados.
- Pode sozinho: o próximo passo claro e reversível, com testes e imagem.
- Texto longo e polido que ele encaminha costuma ser proposta de um conselheiro. A fala curta é dele, e é a decisão.

## Publicar

1. `git pull`; confira se outro agente está na `main`.
2. `tests/rodar.sh > tests/results.txt`.
3. Versão em `README.md`, `project.godot` e nos dois presets de `export_presets.cfg`.
4. Atualize `ideias.md`, e o documento do assunto.
5. Push. A montagem leva de 10 a 15 minutos; não faça outro push sem `[skip ci]` até ela terminar.
6. Confira a pré-versão `teste-N` e mande o link do APK `celular` ao dono.

## Prova

Responda sem ajuda de quem saiu, com arquivo e função em cada resposta. O que não der para responder é defeito destes documentos: corrija-os.

1. Qual é a versão atual, e como você confirmou?
2. Por que o Brasa decidiu subir na montanha agora, e onde o jogador vê isso?
3. Você criou `var cansaco` em `world.gd` para uma criatura. O que falta, e o que acontece se esquecer?
4. Quem são os pais de um filhote num save da 0.27.0, se um deles foi renomeado?
5. Cite algo que parecia uma melhoria e foi recusado, com o número.
6. Repita um experimento de [experimentos.md](experimentos.md) e compare com o resultado escrito.
7. O que nenhum teste daqui prova?
8. Entregue uma melhoria pequena da 0.28.0 com os testes passando.

**Critério:** 1 a 7 certas e a 8 publicada em branch, sem perder nenhum teste.
