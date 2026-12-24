# Rastros

0.13.1, 2026-12-24. `scripts/tracks.gd`: o chão guarda por onde a criatura passou.

## Inspiração

- **Estigmergia**: Grassé, estudando cupins em 1959, descreveu a coordenação que passa pelo ambiente: o trabalho já feito estimula o próximo ([história por Theraulaz e Bonabeau](https://apice.unibo.it/xwiki/bin/view/Publication/StigmergyhistoryArtificiallife5)).
- **Trilhas que ninguém projeta**: Helbing, Keltsch e Molnár modelaram como pedestres criam caminhos em parques, porque chão pisado atrai e o tempo apaga ([artigo](https://arxiv.org/pdf/cond-mat/9805158)).

Lidos por resumo e trechos de busca.

## O que ficou no jogo

- O chão cede onde ela anda, e fica até 18% mais rápido de andar ali.
- O tempo apaga; chuva apaga mais depressa, e neve caindo, em poucos minutos.
- No Vale Congelado, patinhas de verdade, uma por passo. No gelo, não.

## O que foi testado e tirado

**Pergunta:** se a criatura preferir o chão já pisado, as trilhas ficam mais marcadas?

| | Passos sobre trilha: segue | não segue | Pares em que seguir marcou mais |
| --- | --- | --- | --- |
| Foxy | 32,6% | 29,2% | 5 de 8 |
| Musgo | 43,0% | 39,2% | 3 de 4 |

**Resposta: não deu para mostrar.** A diferença é pequena e troca de lado entre os pares. A parte que fazia ela seguir o rastro foi removida; o código não vale o que não se provou.

As trilhas que aparecem vêm do mapa e dos lugares preferidos de cada uma. Elas mostram os hábitos, não os criam.

**Por que pode ter falhado:** o modelo dos parques tem muitos pedestres somando marcas; aqui há um só, e ele quase sempre anda em linha reta até um alvo. Vale repetir quando houver várias criaturas no mesmo mundo (M23).
