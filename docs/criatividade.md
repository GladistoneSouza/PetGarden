# Criatividade

Estudo de 2026-12-24 e o que virou mecanismo na 0.12.0 (`scripts/invention.gd`).
As fontes foram lidas por resumo e trechos de busca, não na íntegra.

## O que a pesquisa diz, e o que fizemos com isso

| Ideia | Fonte | No jogo |
| --- | --- | --- |
| Criar é fazer algo novo, surpreendente e com valor | [Franceschelli e Musolesi, sobre Boden](https://arxiv.org/pdf/2104.02726) | nota da brincadeira: novidade, surpresa, energia que combina com ela e gosto |
| Três jeitos: combinar o conhecido, explorar um espaço, mudar as regras dele | [Boden](https://ijcai.org/proceedings/1997/229) | combinar e variar já existem; mudar as regras, ainda não |
| A curiosidade procura onde ainda dá para melhorar | [Oudeyer e Kaplan](https://www.cs.swarthmore.edu/~meeden/DevelopmentalRobotics/oudeyer06.pdf) | repete o que agrada e ainda não domina; dominada, perde a graça e pede variação |
| Procurar novidade, com um mínimo de exigência, leva a coisas mais complexas do que perseguir um objetivo | [Lehman e Stanley](https://www.cs.swarthmore.edu/~meeden/cs81/f17/papers/lehman_ecj11.pdf) | não há objetivo; o que não agrada o bastante é esquecido |
| Em animais, é melhor medir coisas menores, como reação à novidade e aprendizado, do que "criatividade" | [filosofia da ciência](https://link.springer.com/content/pdf/10.1007/s13194-020-00323-8.pdf), [cacatuas](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12604780/) | o experimento mede repertório, variação e efeito do carinho |

## Como ela inventa

1. **Imagina**: dois movimentos que já sabe, perto de algo do mundo dela. Se domina uma brincadeira, pode partir dela: acrescentar um passo, trocar um, mudar o lugar.
2. **Experimenta e avalia** pelo próprio gosto. O que não agrada é esquecido.
3. **Pratica**: no começo é lenta e se atrapalha; com a repetição, sai limpa.
4. **Aprende com você**: carinho até 9 segundos depois aumenta o gosto por aquela brincadeira e pelos movimentos dela. Até uma ideia que ia ser esquecida pode ser salva assim.

Guarda até cinco. O diário mostra as três preferidas.

## Experimento

`godot --headless --path . --script res://ferramentas/criatividade.gd`: 200 vidas por grupo, iguais no começo, com 400 momentos de brincar cada uma.

| Grupo | Repertório com cambalhota | com pose | Passos por brincadeira | Nasceram de outra | Igual entre duas vidas |
| --- | --- | --- | --- | --- | --- |
| Sozinha | 32% | 23% | 2,34 | 44% | 1,4% |
| Carinho quando há cambalhota | 90% | 30% | 3,04 | 72% | 0,4% |
| Carinho quando há pose | 34% | 93% | 3,23 | 77% | 0,5% |
| Acaso, sem avaliar nem lembrar | 25% | 21% | 2,00 | 0% | 1,9% |

**O que mostra:** o carinho muda o que elas inventam, e só naquilo que foi elogiado. As invenções se apoiam umas nas outras e ficam mais longas.

**O que não mostra:**
- Sozinhas, elas se diferenciam quase tanto quanto o puro acaso (1,4% contra 1,9%). A diferença que vem da história aparece com o carinho.
- O carinho do experimento vem todas as vezes. Uma pessoa de verdade elogia menos, e o efeito deve ser menor.
- O grupo do acaso só faz brincadeiras de dois passos, por construção; o tamanho não serve para comparar com ele.
- Nada disso prova que a criatura entende o que faz. É recombinação com avaliação e memória.

## Próximos passos

- **Mudar as regras**: descobrir um uso novo para um objeto, não só brincar ao lado dele. Depende de propriedades de verdade, como a temperatura (M21 e M22).
- **Imitar**: uma criatura vê a invenção da outra e copia com erros. É o começo de uma cultura (F11, P06).
- **Criar com o ambiente**: a mesma brincadeira muda se neva, venta ou escurece.
