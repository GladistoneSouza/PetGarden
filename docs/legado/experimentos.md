# Livro de experimentos

Um resultado por linha, com o que ele **não** mostra. O texto completo, com intervalos e limites, está no documento de cada um. "p.p." são pontos percentuais; entre parênteses, o intervalo de 95%.

| | Pergunta | Resposta | Vidas | Situação | Ferramenta e texto |
| --- | --- | --- | --- | --- | --- |
| E01 | A experiência pode mexer direto na personalidade? | não: coragem foi de 0,45 a 0,83 em 30 min; com camadas, 0,47 | 1 | corrigido | `test_pet.gd`; [plasticidade](../../experimentos/2026-12-23-plasticidade.md) |
| E02 | Carinho muda o que ela inventa? | sim: cambalhota de 32% a 90% do repertório; sem carinho, a diferença entre indivíduos fica perto do acaso | 200 por grupo | no jogo | `criatividade.gd`; [criatividade](../criatividade.md) |
| E03 | Lembrar consequências melhora a vida no frio? | sim: 49% do tempo confortável contra 29% | 8 pares | no jogo | `calor.gd`; [descoberta](../descoberta.md#experimento) |
| E04 | O ganho vem das coisas ou dos lugares? | quase todo dos lugares: 44% contra 34% | 8 pares | corrige E03 | `calor.gd` |
| E05 | Por que saber das coisas ajuda pouco? | aprende tarde (10,7 p.p.) e usa pouco o que sabe (37,5 p.p.) | 40 | aberto | `uso.gd` |
| E06 | Permitir repetir o que alivia o frio? | **não ajudou** no jogo completo: 50,6% para 47,9% | 30 | recusado | [descoberta](../descoberta.md#o-que-não-funcionou) |
| E07 | Preferir chão pisado marca mais as trilhas? | **não deu para mostrar**: 5 de 8 e 3 de 4 pares | 12 pares | retirado | [rastros](../rastros.md) |
| E08 | Ela descobre onde a bola vai longe? | sim: 65% dos chutes para o gelo, contra 41% | 12 por grupo | no jogo | `bola.gd` |
| E09 | O que aprendeu no lago serve em outro gelo? | sim: 70% contra 48% | 12 por grupo | no jogo | `pista.gd` |
| E10 | Ela junta duas descobertas num plano? | a primeira versão **não passou** (+9,7 p.p., -1,5 a 20,9); a segunda, sim (+27,4) | 14 e 20 | no jogo | `plano.gd` |
| E11 | Por que o chute ia curto? | 24 de 29 batiam em algo; olhar o caminho deu +0,25 m (0,14 a 0,36), e a pista sozinha ainda **não rende** | 20 | no jogo | [contato](../../experimentos/2026-12-24-contato-da-bola) |
| E12 | Avaliar a própria ideia ajuda? | sim: +0,34 m (0,25 a 0,44) sobre quem tem as mesmas opções e esquece; ela largou o plano que eu tinha programado como bom | 24 | no jogo | `avalia.gd` |
| E13 | Irmãos iguais ficam com jeito próprio? | sim, e o hábito é a causa (+0,082 contra -0,014 sem ele); mas, numa criatura sozinha, vem do **sorteio**, não do vivido | 24 por condição | no jogo, com ressalva | `jeito.gd`; abaixo |
| E14 | O ciclo do jardim se sustenta sozinho? | por uma hora, sim: 8 a 10 plantios, 23 a 29 cuidados e 5 ciclos completos por mundo; na maior parte do tempo com o jardim no teto de cinco pés | 4 casais | aberto além de uma hora | `ciclo.gd` |
| E15 | Cinco minutos só olhando são bons? | há algo interessante em 35 a 43% do tempo; a maior espera caiu de cerca de 390 s para 155 a 186 s | 4 casais | falta a opinião do dono | `observa.gd` |
| E16 | O casal passa fome sem o jogador? | não: saciedade média de 65 a 87; a mais baixa foi 34, na floresta | 8 casais | no jogo | `fome.gd` |
| E17 | Quanto o livrinho escreve por hora, e juntar repetições resolve? | juntar só com a linha vizinha, não: de 197 a 288 linhas por hora, porque três moradores se intercalam; juntando por quem fez, de 74 a 92 | 4 famílias de três | no jogo | `livrinho.gd` |

### Versão e sementes

O jogo mudou desde quase todos eles. Número diferente na versão de hoje não é regressão por si: compare a conclusão, ou rode no commit da época ([historia.md](historia.md)).

| | Medido na | Sementes |
| --- | --- | --- |
| E01 | antes da 0.7.0 | fixa, não anotada |
| E02 | 0.12.0 | fixas no arquivo |
| E03 | 0.13.0 | 31 a 38 |
| E04 | 0.13.1 | 31 a 38 |
| E05 | 0.13.1 | 101 a 140 |
| E06 | 0.13.1 | 301 a 330 |
| E07 | 0.13.1 | não anotadas |
| E08 | 0.14.0 | não anotadas |
| E09 | 0.15.0 | não anotadas |
| E10 | 0.16.0 | 501 a 514; 601 a 620 |
| E11 | 0.17.0 | 701 a 720 |
| E12 | 0.18.0 | 801 a 824 |
| E13 | 0.27.0 | 1 a 6 por mundo |
| E14 | 0.27.0 | 2 |
| E15 | 0.26.0 | 7 |
| E16 | 0.25.0 | 7 e 8 |
| E17 | 0.28.0 | 11 |

E06: 30 vidas em cada uma de quatro condições, 120 no total. E16 foi repetido por `cda89ebe` na 0.27.0, com as mesmas sementes: a conclusão se manteve, com saciedade média de 62 a 86, mínima de 46 e 13 pedidos em vez de 8.

## E13: o jeito próprio vem do vivido ou da sorte?

Refeito em 2026-12-25, ao escrever este legado, porque faltava um controle. `decide()` faz duas coisas ao formar um hábito: sorteia o quanto aquela vez agradou, e soma o que aconteceu de fato (carinho seu, caça que deu certo, companhia do outro). O README dizia que o hábito "nasce do vivido". Quanto disso era sorte?

45 minutos simulados, uma criatura sozinha, sementes 1 a 6 em cada mundo, as mesmas nas três condições. "Diferença" é a distância ao irmão menos a distância entre as duas metades da própria vida: perto de zero, não há jeito próprio.

| Condição | Diferença, 24 vidas |
| --- | --- |
| Completo | +0,082 (0,056 a 0,108) |
| Hábito desligado | -0,014 (-0,031 a 0,000) |
| Só o vivido, sem a impressão sorteada | -0,012 (-0,030 a 0,005) |

Critérios escritos antes de rodar:

1. O gosto cria jeito próprio se o completo ficar pelo menos 0,04 acima do desligado. **Passou:** 0,096.
2. O jeito vem mais do vivido que da sorte se "só o vivido" guardar mais da metade dessa diferença. **Não passou:** guardou quase nada.

**O que isso quer dizer:** o mecanismo funciona, e cada um fica com um jeito que se mantém. Mas numa criatura sozinha e sem carinho esse jeito é uma sorte que ficou, não uma história.

**Limites:** fora da lagoa, uma criatura sozinha não tem nenhum acontecimento que ensine gosto, então as condições 2 e 3 são iguais por construção nesses três mundos. No jogo há par, filhote e o seu carinho, que somam experiência de verdade; quanto pesam, **não foi medido**. Seis vidas por mundo são poucas para comparar mundos: na floresta, o intervalo ainda toca o zero.

**Próximo passo (V28):** trocar o sorteio por consequência. A brincadeira foi boa porque a bola foi longe, porque achou algo, porque estava confortável. Depois, rodar `jeito.gd` de novo: "só o vivido" precisa se aproximar do completo.

## Como fazer um que preste

1. Escreva antes a pergunta, o número que importa e o que derrubaria a ideia.
2. Faça um gêmeo que vive igual, sem o mecanismo. Quem esquece também melhora com o tempo.
3. Use sementes novas para confirmar. As que serviram para ajustar não valem.
4. Meça no jogo completo, não só na versão simplificada.
5. Conte vidas, não ações: 500 chutes da mesma criatura são uma vida.
6. Publique o que não passou, aqui, com o número.

## O que nenhum deles mostra

- Que uma pessoa percebe a diferença. Nenhum foi conferido com alguém jogando.
- Desempenho ou calor no celular.
- Que elas entendem, sentem ou raciocinam.
- Que valha para as quatro: quase toda a parte de aprendizado foi medida em uma só espécie.
- Resultado revisto por fora: só E04 e E05 responderam a críticas de outros agentes, e só E16 foi repetido por outro agente.
