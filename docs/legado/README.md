# Legado do Pet Garden

Para quem chega sem ter lido conversa nenhuma. Escrito em 2026-12-25 sobre a versão 0.27.0 (`632b5fd`), por quem cuidou da `main` da 0.10.2 até ali. Quem assumiu mantém em dia.

**Vai continuar o jogo?** Comece por [sucessao.md](sucessao.md): estado exato, primeiro trabalho e a prova de que você entendeu.

| Quero saber | Leia |
| --- | --- |
| como assumir, o que está em andamento, como conferir | [sucessao.md](sucessao.md) |
| como o código pensa e onde mexer | [arquitetura.md](arquitetura.md), depois do [README](../../README.md) |
| por que é assim, e quem decidiu | [decisoes.md](decisoes.md) |
| o que foi testado, o que falhou e como repetir | [experimentos.md](experimentos.md) |
| como cada criatura e cada mundo mudou, em imagens | [atlas.md](atlas.md) |
| versões, erros cometidos e o que ficou aprendido | [historia.md](historia.md) |
| perguntas abertas sobre comportamento, para pesquisar | [centro-de-estudos.md](centro-de-estudos.md) |

Os documentos que já existiam continuam sendo a fonte do assunto deles, e aqui só há links: [vida.md](../vida.md) (biologia, família, PetWorld), [arte.md](../arte.md), [patrimonio.md](../patrimonio.md) (o que não pode se perder), [ideias.md](../ideias.md) (todo o backlog, com estado), [descoberta.md](../descoberta.md), [criatividade.md](../criatividade.md), [rastros.md](../rastros.md).

## Como ler uma afirmação daqui

| Marca | Quer dizer |
| --- | --- |
| **medido** | há número, ferramenta e sementes para repetir |
| **testado** | há teste automático em `tests/test_pet.gd` |
| **visto** | conferido em imagem no computador, sem teste |
| **hipótese** | explicação que ninguém testou |
| **dono** | decisão dele; só ele muda |
| **minha escolha** | decisão técnica ou de gosto de quem escreveu; mude com motivo |
| **proposta** | ninguém aprovou |

Nada daqui está **validado no celular**, a não ser onde estiver dito. É o maior buraco do projeto.

Divergência entre este texto e o código: vale o código. Corrija o texto no mesmo commit.
