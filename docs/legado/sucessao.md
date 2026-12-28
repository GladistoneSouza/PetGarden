# Passagem do bastão

Escrito em 2026-12-25. O estado muda; antes de confiar, confira com os comandos abaixo.

## Primeira hora

1. `git pull` e `git log --oneline -5`. Se houver versão depois da 0.29.0, este texto já envelheceu: siga o `git log`.
2. Leia, nesta ordem: `AGENTS.md`, `README.md`, [arquitetura.md](arquitetura.md), [decisoes.md](decisoes.md). O resto, só quando precisar.
3. `tests/rodar.sh` (cerca de 3 minutos). Esperado: `TOTAL: 1017; tudo passou`.
4. `ferramentas/ver.sh telas.gd 540 1200` e olhe as imagens em `saida/`. Com placa de vídeo leva meio minuto; sem ela, passa de 5 minutos, e aí rode sozinho.
5. Responda à prova no fim desta página.

## Estado exato

| O quê | Estado |
| --- | --- |
| Última versão com código | 0.29.0, primeira com a Pandora na galeria; a pré-versão é a mais nova em Releases |
| Testes | 1017 passam, 75 deles do quintal, 72 da Pandora, 33 da vida dela e 43 da entrada dela no jogo |
| Visto pelo dono no celular | a 0.28.0, em 2026-12-25: 18 telas dos quatro mundos, das ações, de "Jeito de ser" e de "Família", sem comentário. Mostram o save antigo aberto, com nomes, pares e três ovos (Musgo 75%, Lagoa 64%, Vulcão 64%). Isso não é confirmação |
| Ideias no caderno | 240: 65 próximas, 31 parciais, 30 adiadas, 12 em pesquisa, 1 recusada; o resto está no jogo |
| `validado` | nenhuma: falta o dono confirmar |
| Trabalho pela metade | Quintal de Casa: cenário inteiro em `scripts/yard.gd` e `sculpt/quintal.py`; corpo e movimentos da Pandora em `scripts/pandora.gd` e `sculpt/pandora.py`. Na galeria desde a 0.29.0, com petisco, bola, toque, chuva que para no telhado, sons próprios e save. O dono viu a segunda versão dela em 2026-12-26 e a chamou de base aceitável, ainda sem a identidade do conceito; pediu escultura contínua e animações básicas juntas. Da terceira ele disse "gostei", em 2026-12-27; falta a família e o celular. Ela vive sozinha no quintal, com mente própria (`scripts/companion.gd`). Marco 4 feito; do Marco 5 faltam subir no sofá, beber, reagir ao portão e se abrigar da chuva. A planta nova do quintal espera três respostas dele |

**Só o celular do dono responde:** o quintal roda liso (corpo com ossos é novidade no jogo)? Trava ou esquenta com três moradores? A foto aparece na galeria do aparelho? O teclado cobre o campo do nome no livrinho? As letras do aviso dão para ler? Em que momento cinco minutos só olhando ficam chatos?

## O que a 0.28.0 deixou

Livrinho, ações fechadas e avisos com rosto (U01 a U06). Como funciona está no [README](../../README.md#o-livrinho); aqui, só o que não se vê no código:

- **Só parte das falas vira história.** Entram as que valem ser lembradas. Se faltar alguma, troque `say()` por `tell()` naquele lugar; não registre tudo.
- **Origem de quem já existia.** `trace()`, em `collection.gd`, refaz os pais só quando o filhote é o terceiro, tem dois nomes em `parents` e os dois primeiros não têm nenhum. Fora disso, "origem desconhecida". Não invente linhagem.
- **Datas antigas não existem.** Idade não serve para calcular, porque o par copia a do primeiro. A ficha diz "Sem registro do dia".
- **O aviso saiu do lugar do desenho,** de propósito: embaixo, o painel aberto o cobriria. Nas telas do dono, a caixa ficou igual e as frases couberam em duas linhas.
- **O retrato** é tirado com a cortina fechada, ao abrir o mundo. No computador não somou espera: 9,49 s com ele e 9,46 s sem, na primeira abertura sem cache, uma medida de cada. Os materiais só compilam antes. No celular ninguém mediu.
- **O histórico ainda não procura sequências.** Achar "plantou, regou, floriu, a borboleta veio" é V27.

## Primeiro trabalho: Quintal de Casa

Pedido do dono em 2026-12-25, e passa na frente da floresta. Leia [quintal.md](../quintal.md): plano, medidas, o que falta no núcleo e o que é hipótese. O dono pediu uma etapa de direção artística antes do resto ([arte.md](../arte.md), "Linguagem dos lugares", "Como refinar um objeto" e "Como compor um lugar"). Ele aprovou os três primeiros objetos, e a mesma linguagem foi para o lugar inteiro. Em 2026-12-25 ele pediu o corpo dela, com as palavras "segue o visual dela mesmo", sem ser realista. Está na terceira versão e já anda, senta, deita e dorme ([quintal.md](../quintal.md), "O corpo" e "O movimento"); escultura e animação seguem juntas, por pedido dele. Em 2026-12-27 ele disse "gostei", e ela passou a decidir sozinha ([quintal.md](../quintal.md), "A vida dela"). Na 0.29.0 ela entrou na galeria; o que liga um animal doméstico ao núcleo é só `scripts/domestic.gd`. O passo seguinte é o Marco 5 (sofá, água, portão, abrigo da chuva), que também serve com qualquer planta. Os testes dela caíram uma vez, ao liberar a memória no fim, e não voltaram a cair em mais de vinte rodadas; se cair de novo, comece por `dog.free()` em `dog_moves`. O segundo cachorro, o Bandido, já tem a história e a leitura das fotos em [bandido.md](../bandido.md); falta o vídeo. A planta do quintal vai mudar (cômodo e canteiro): não mexa no cenário antes de ela fechar ([quintal.md](../quintal.md), "Planta nova, em aprovação").

## Em seguida: floresta

O dono pediu a floresta depois da interface. Requisitos em [ideias.md](../ideias.md): canteiro (M48), borboletas nas flores (M49), toca (M50), frutos do jardim (M51) e intenção que dura (V26). Antes de programar, meça como o jardim é usado hoje (`ferramentas/ciclo.gd`), para poder dizer o que mudou.

## Depois

| Versão | Tema | Comece por |
| --- | --- | --- |
| 0.30.0 | lagoa: nascimento da tartaruga, recife, peixes com vida; diferença entre irmãs | M55, M56, M57, V25 |
| 0.31.0 | gelo: toca de coelhos, pistas na neve, galeria | M59, M65, M60 |
| 0.32.0 | vulcão: portal, chão que acende, roxo | M66, M70, M68 |

A ordem veio de conversa com o dono, mas ele muda quando quer. Meça a diferença entre irmãos a cada versão grande (V25).

O [atlas](atlas.md) mostra um motivo para ela: a lagoa e o vulcão quase não mudaram de cenário desde a 0.8.0. O que cresceu foi a vida.

## Limites

- Nunca: segredo ou chave no repositório (`assinatura/teste.keystore` é pública e só de teste), dado pessoal do dono, arte de terceiros, push forçado.
- Só com ele: marcar `validado`, tirar algo de `patrimonio.md`, outra espécie além da Pandora e do Bandido, morte, qualquer coleta de dados.
- Pode sozinho: o próximo passo claro e reversível, com testes e imagem.
- Texto longo e polido que ele encaminha costuma ser proposta de um conselheiro. A fala curta é dele, e é a decisão.

## Publicar

1. `git pull`; confira se outro agente está na `main`.
2. `tests/rodar.sh > tests/results.txt`, e `godot --headless --path . --import` se houver script novo: ele cria os `.uid`, que vão no commit.
3. Versão em `README.md`, `project.godot` e nos dois presets de `export_presets.cfg`.
4. Atualize `ideias.md`, e o documento do assunto.
5. Push. A montagem leva de 10 a 15 minutos; não faça outro push sem `[skip ci]` até ela terminar.
6. Confira a pré-versão `teste-N` e mande o link do APK `celular` ao dono.

## Prova

Responda sem ajuda de quem saiu, com arquivo e função em cada resposta. O que não der para responder é defeito destes documentos: corrija-os.

1. Qual é a versão atual, e como você confirmou?
2. Quando o Brasa sobe na montanha, que contas levaram a isso, e o que o jogador consegue ver?
3. Você criou `var cansaco` em `world.gd` para uma criatura. O que falta, e o que acontece se esquecer?
4. Quem são os pais de um filhote num save da 0.27.0, se um deles foi renomeado?
5. Cite algo que parecia uma melhoria e foi recusado, com o número.
6. Repita um experimento de [experimentos.md](experimentos.md) e compare com o resultado escrito.
7. O que nenhum teste daqui prova?
8. Entregue uma melhoria pequena da próxima versão com os testes passando.

A primeira aplicação foi em 2026-12-25, com `cda89ebe`: respondeu às sete só pelo repositório, duas com ressalva, e apontou 15 defeitos destes textos. Foram corrigidos. A 8 foi a própria 0.28.0.

**Critério:** 1 a 7 certas e a 8 publicada em branch, sem perder nenhum teste.
