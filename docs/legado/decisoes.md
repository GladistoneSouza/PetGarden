# Decisões e motivos

Só as que ainda valem e que alguém poderia desfazer sem saber por quê. Ideia sem decisão fica em [ideias.md](../ideias.md).

## Do dono

Só ele muda.

| Decisão | Motivo | Onde |
| --- | --- | --- |
| Evolução sem regressão: mexer no visual não tira, troca nem simplifica o que elas fazem | refinar a aparência não pode custar comportamento | [patrimonio.md](../patrimonio.md), `test_heritage` |
| Primeiro como a criatura vive, depois o corpo | corpo sem vida vira enfeite | [vida.md](../vida.md) |
| Linguagem dracônica e rúnica comum, nunca a mesma fórmula de rosto | parentes, não cópias | [arte.md](../arte.md) |
| Toda ideia recebida entra em `ideias.md` com estado; adiar pode, esquecer calado não | ele tem muitas ideias, e nenhuma pode sumir sem ele saber | `AGENTS.md` |
| Só ele promove a `validado`, depois de ver no celular | imagem no computador não prova o jogo | `AGENTS.md` |
| Escrita direta na `main` e iniciativa liberadas | ele não quer ser babá de agente | 2026-12-24 |
| Família em etapas pequenas; raro é só aparência | carinho com os detalhes, sem corrida por poder | [vida.md](../vida.md) |
| Menos espécies, mais profundidade: nada de quinta criatura agora | proposta que ele encaminhou e que passou a valer | X11 |
| Exceção: a Pandora, cachorra de verdade, no Quintal de Casa. Fidelidade a ela e ao lugar vale mais que quantidade de função; primeiro a geometria, depois o corpo, por fim os dois juntos | homenagem da família | [quintal.md](../quintal.md) |
| Objetivos que eles conseguem repetir sem fim e com variação | o mundo tem de continuar interessante | `cycles.gd` |
| Botões fechados por padrão; ficam abertos até novo toque; livrinho com histórico e família | a interface ficou poluída | U01 a U06 |
| Referências de terceiros são inspiração, nunca cópia | direito e identidade própria | `AGENTS.md` |

## Técnicas

Escolhas de quem cuidou do código. Mude quando tiver motivo e medida.

| Decisão | Por que não a alternativa | Fonte |
| --- | --- | --- |
| Um mecanismo e uma tabela por mundo (`cycles`, `pantry`, `keepsakes`, `senses`) | quatro sistemas separados envelhecem de jeitos diferentes | [vida.md](../vida.md#ecossistemas-vivos) |
| Vários moradores trocando a vez, em vez de reescrever `world.gd` em classes | com um só, nada muda, e os testes antigos provam isso; reescrever 4 mil linhas não tinha essa prova | `15159fc` |
| Mundo novo estende `world.gd` e responde por função (`rim`, `inside`, `soil`, `tones`) | mais um nome em cada tabela do núcleo espalharia o quintal por 23 arquivos | `yard.gd` |
| Telhado e muro somem inteiros ao tapar a criatura | abrir só um buraco em volta dela deixava bordas borradas em cima dos carros | `yard.gd` |
| O que some vira um fantasma em duas demãos só enquanto some; inteiro, é opaco e comum | tudo translúcido o tempo todo mostrava as peças de dentro e não faz sombra; a passagem não muda um ponto de cor | `veil.gd` |
| Vontade por sorteio com pesos, e não por regra fixa ou IA generativa | roda no celular, dá para explicar cada escolha e para medir | `behavior.gd` |
| A experiência mexe muito no humor e só um décimo na personalidade | na primeira versão, 30 minutos levaram a coragem de 0,45 a 0,83 | [plasticidade](../../experimentos/2026-12-23-plasticidade.md) |
| O hábito vai de um terço a três vezes, nunca a zero | gosto não pode apagar repertório | `fondness()` |
| Sem morte, perda ou punição por ausência | é companhia, não obrigação | README |
| Autonomia com motivo para o encontro: eles se alimentam, mas às vezes ainda pedem | na primeira versão ninguém mais procurava o jogador | `3537e73` |
| Casa cheia: sai o repetido mais antigo, e presente nunca sai | reforço sem descarte fazia cada casa virar depósito de uma coisa só | `15359a1` |
| Resposta a um som não gera outro som | evita conversa sem fim | `senses.gd` |
| Relevo por textura, não por geometria | o ar de massinha vinha do material liso, e triângulo custa caro no celular | [arte.md](../arte.md) |
| Critério numérico escrito antes de rodar o experimento | duas melhorias "óbvias" não passaram | [experimentos.md](experimentos.md) |
| Origem na árvore da família: "chegou de fora", "cria de", "origem desconhecida" | não inventar linhagem para save antigo | U05 |
| Animal doméstico tem mente própria (`companion.gd`), que não cita nome de ninguém; o jeito é do morador e o que há para fazer é do lugar | o Bandido precisa de outro ritmo no mesmo quintal, e o núcleo dos quatro mundos não muda: mesma vida, conta por conta, antes e depois | Q32, Q42 |
| Uma porta só entre os animais domésticos e o núcleo: `domestic.gd` | perguntar "é o quintal?" em cada tela repetiria os 23 arquivos; o núcleo pergunta `is_pet` | `test_guest`, `test_doorstep` |
| O quintal entrou na galeria com a planta antiga | a trava era do agente; o dono pediu APK para a família avaliar, e comida, vida e save servem com qualquer planta | 0.29.0 |

## Recusadas ou desfeitas

| O quê | Por quê |
| --- | --- |
| Não enjoar do que alivia o frio (V21) | ajudava na versão simplificada e não no jogo completo: 50,6% para 47,9% |
| Seguir o próprio rastro (V19) | não deu para mostrar efeito; volta com várias criaturas |
| Textura igual no corpo todo | tirou a fofura da Mochi; o rosto ficou liso |
| Colisão rígida entre moradores | prendia um de frente para o outro; agora cedem passagem |
| Coisas pontilhadas ao sumir da câmera | viravam ruído no celular; as árvores mudaram antes, e pedras, cristais e arcos na 0.28.1 |
| Tronco e copa sumindo cada um pela sua conta | nas telas do dono sobravam troncos sem copa, com as peças de dentro aparecendo |
