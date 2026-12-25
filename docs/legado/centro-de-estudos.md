# Centro de Estudos de Comportamento

**Proposta.** O dono quer que o Pet Garden vire um lugar para estudar comportamento e personalidade. Isto é o mapa do que há para estudar, com o que já se sabe. Não criou agente, área nem experimento.

Fica separado do jogo: uma pergunta daqui não segura uma versão, e uma versão não precisa de experimento para sair.

## O que o laboratório tem de bom, e o que não tem

Uma vida inteira simulada em segundos, sorteio controlado, gêmeos que começam iguais, memória que se desliga, e um mundo em que toda causa está no código. Em troca, são criaturas simples: um sorteio com pesos, contadores e memória de associação. Elas não raciocinam nem sentem. O que se aprende aqui sugere **desenhos de experimento** para outros sistemas, não conclusões sobre eles.

## Áreas

### 1. Personalidade

- **Origem:** duas criaturas iguais que ficam diferentes pelo que vivem (V01).
- **Evidência:** E01 e E13 em [experimentos.md](experimentos.md).
- **Aberto:** com par, filhote e carinho, quanto do jeito próprio deixa de ser sorte? Trocar o sorteio por consequência (V28) muda isso? O jeito dura dias, ou só a hora medida? O jogador percebe a diferença sem ler o diário?
- **Vale como prova:** cada um se parece mais consigo em outra parte da vida do que com o irmão, contra um controle sem hábitos.
- **Limite:** gosto por atividade é só uma fatia do que se chama de personalidade.

### 2. Aprendizado e uso do que se sabe

- **Origem:** "a água esquenta mesmo?", pergunta do dono que virou a lei do calor.
- **Evidência:** E03 a E12.
- **Aberto:** por que quem já nasce sabendo usa só metade do que daria? Ela pode descobrir sozinha que o gelo do lago e o dela são a mesma coisa? O que faz o plano entrar na hora certa?
- **Vale como prova:** gêmeo que esquece, mesmas sementes, critério escrito antes.
- **Limite:** ligar duas descobertas está programado; só as descobertas são dela.

### 3. Criatividade

- **Origem:** o pedido do dono para estudar criatividade.
- **Evidência:** E02.
- **Aberto:** inventar um uso novo para um objeto, e não só brincar ao lado dele. A brincadeira passa de um para outro com erros, e vira costume da família?
- **Vale como prova:** nota de novidade e de agrado contra um grupo que combina ao acaso.
- **Limite:** o carinho do experimento vem toda vez; o de uma pessoa, não.

### 4. Vida em grupo

- **Origem:** o par, o filhote e a convivência.
- **Evidência:** testado que acontece; pouco foi medido. Falta comparar com moradores que não se percebem.
- **Aberto:** o laço muda o que eles fazem, ou só acompanha? O filhote fica mais parecido com quem imita? Quem plantou volta à própria planta (V26)?
- **Vale como prova:** o mesmo mundo com o elo desligado.
- **Limite:** no máximo três por mundo.

### 5. Ecossistema e histórias que ninguém escreveu

- **Origem:** o pedido de objetivos "que eles vão conseguir ficar fazendo direto e variado".
- **Evidência:** E14.
- **Aberto:** o ciclo continua interessante depois de horas (M54)? Aparece a sequência semente, planta, borboleta, brincadeira (V27) mais do que por acaso?
- **Vale como prova:** procurar a sequência no histórico e repetir com um elo desligado.
- **Depende de:** livrinho (U04) e flor que chama borboleta (M49).

### 6. Gerações

- **Origem:** família, legado e PetWorld.
- **Evidência:** nenhuma. Filhote não tem genes: a cor é sorteio.
- **Aberto:** as três perguntas do fim de [vida.md](../vida.md#petworld).
- **Vale como prova:** população simulada sem desenho, com muitas gerações e um grupo sem herança.
- **Depende de:** decisão do dono sobre genes e fim da vida.

### 7. Presença de quem olha

- **Origem:** cinco minutos só olhando precisam ser divertidos (M43).
- **Evidência:** E15.
- **Aberto:** a medida de "interessante" foi inventada por quem programou. Ela concorda com o que o dono sente?
- **Vale como prova:** ele olha cinco minutos e marca quando ficou chato; compara-se com a medida.
- **Limite:** é uma pessoa só, e isso basta para o jogo, não para uma lei.

### 8. Método

- **Origem:** erros de leitura nas outras áreas.
- **Evidência:** a tabela de erros de [historia.md](historia.md).
- **Aberto:** quantas vidas bastam? Uma simulação curta prevê a longa?
- **Vale como prova:** repetir um resultado antigo com sementes novas e contar quantos se sustentam.

Arte e anatomia, e engenharia, são ofícios do jogo e já têm casa em [arte.md](../arte.md) e [arquitetura.md](arquitetura.md).

## Seis estudos que eu faria, nesta ordem

| | Pergunta | Compare | Custo |
| --- | --- | --- | --- |
| 1 | Com par e carinho, o jeito vem do vivido? | `jeito.gd` com companhia: completo e só o vivido | minutos |
| 2 | O jeito dura? | mesma vida, primeira e quinta horas simuladas | minutos |
| 3 | Laço muda comportamento? | casal normal e casal em que um não percebe o outro | minutos |
| 4 | A medida de interesse concorda com o dono? | cinco minutos dele, com marcações | cinco minutos dele |
| 5 | Quem planta volta à sua planta? | antes e depois de V26 | junto da 0.29.0 |
| 6 | Sem U04, dá para achar uma história no texto? | sequência real contra ordem embaralhada | uma tarde |

## Levar para outros projetos

Transferir é testar de novo, nunca copiar a conclusão.

| Achado daqui | Hipótese lá | Teste mínimo | Derruba a hipótese |
| --- | --- | --- | --- |
| quem já nasce sabendo usa pouco o que sabe (E05) | um agente com a memória certa ainda deixa de usá-la | mesma tarefa: sem memória, com memória, com instrução de consultar | as três iguais |
| repetir onde o efeito já existe não é prova contra (E03) | agentes concluem "não funciona" sem registrar o antes | guardar o antes em metade dos casos | mesma taxa de conclusão errada |
| autoavaliação largou o plano que o autor preferia (E12) | escolher pelo resultado guardado vence a preferência escrita | mesmas opções, com e sem registro do resultado | sem diferença |
| resposta que não gera resposta (0.26.0) | agentes que se avisam precisam do mesmo freio | contar mensagens por acontecimento | já não há repetição |
| prêmio fixo grande iguala todos (0.23.0) | preferência reforçada faz agentes convergirem | medir cada um consigo e com o irmão | continuam distintos |

**Limite firme:** mudar a personalidade ou a memória de comportamento de agentes de verdade (SOMIAA, Simon) não se autoriza por aqui. Precisa de decisão do dono, em projeto separado, versionado, auditável e reversível. Nada do que se estuda aqui amplia permissão nem mexe em segurança.

## Especialidades candidatas

**Proposta, nenhuma criada.** São jeitos de olhar, que um agente só pode usar um de cada vez. Virar agente à parte só vale quando houver trabalho que se repete e um critério para dizer que ele ajudou.

| Especialidade | Pergunta que faz | Entrega | Vale a pena quando |
| --- | --- | --- | --- |
| Etólogo | o que ele faz, sem adivinhar por quê? | registro de observação, comparação entre irmãos | houver histórico salvo (U04) |
| Naturalista | o que aqui alimenta, abriga ou muda outra coisa? | elos novos entre os que existem | cada versão de mundo |
| Escultor | reconheço esse indivíduo de longe? | corpo, material, silhueta | mudança de corpo |
| Experimentalista | qual gêmeo falta? | desenho, critério e resultado | toda afirmação de "aprendeu" |
| Cético | como eu derrubaria isto? | tentativa de refutar | antes de um resultado virar documento |
| Espectador | eu continuaria olhando? | minutos observados, com o momento em que cansou | toda versão visível |

Da lista que veio com o pedido, deixei de fora o Geneticista (não há genes) e o Curador (é o que estes documentos fazem), e deixei o Engenheiro no ofício comum. Acrescentei o Cético e o Espectador, porque os dois maiores avanços vieram daí: a crítica de fora que derrubou minha explicação do calor, e os cinco minutos só olhando.
