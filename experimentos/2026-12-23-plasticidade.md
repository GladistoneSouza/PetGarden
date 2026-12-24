# Mochi, 30 minutos: plasticidade excessiva

Registro da primeira versão da personalidade que muda (0.7 em desenvolvimento).
Simulação sem ninguém jogando, 30 minutos de vida própria, sorteio fixo.

| Traço | Nasceu | Depois de 30 min | Com as camadas separadas |
|---|---|---|---|
| Curiosidade | 0,600 | 0,764 | 0,606 |
| Coragem | 0,450 | 0,830 | 0,470 |
| Carinho | 0,500 | 0,510 | 0,520 |
| Brincadeira | 0,500 | 0,785 | 0,512 |

**O que houve:** cada experiência mexia direto na personalidade, e as que ele
mesmo escolhe se reforçam (caçar dá coragem, coragem faz caçar mais).

**O que mudou:** a experiência agora vai para o humor, que some pela metade a
cada 5 minutos, e só um décimo dela chega à personalidade. A primeira vez de
cada coisa vale 20 repetições, então uma experiência excepcional ainda marca.

**Limites:** uma simulação só, não uma medida de criaturas diferentes. Os
números vêm da simulação de `tests/test_pet.gd`.
