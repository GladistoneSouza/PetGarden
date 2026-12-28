# Registro de ideias

Regra: nem toda ideia é implementada agora, mas toda ideia recebida entra aqui com um estado.
Adiar pode. Esquecer calado, não.

| Estado | Quer dizer |
|---|---|
| validado | você usou no celular e confirmou |
| testado | está na versão publicada e tem teste automático |
| integrado | está na versão publicada, conferido só em imagem |
| produzido | pronto no repositório, mas ainda não aparece no jogo |
| parcial | uma parte existe; a nota diz o que falta |
| próxima | entra em uma das próximas versões |
| adiada | tem motivo e uma condição para voltar |
| recusada | tem motivo técnico |
| pesquisa | ainda não sabemos como fazer |

Uma ideia por linha, com código fixo que nunca é reaproveitado. As etiquetas são
minúsculas e separadas por espaço, para outro programa (Simon, SOMIAA) ler a tabela.
Conferido linha por linha no código em 2026-12-23, versão 0.13.1; família e vida fora do jogo revistas em 2026-12-25, versão 0.27.0. Só o dono do projeto promove a validado.

## Corpo e fases

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| C01 | Linguagem dracônica e rúnica comum, com anatomia própria | integrado | corpo runas | 0.10 |
| C02 | Runas em material separado, controlando o brilho | integrado | corpo runas | acendem à noite, no carinho e ao usar fogo |
| C03 | Corpos antigos viram filhotes | testado | corpo fases | nenhum modelo descartado |
| C04 | Mesmo indivíduo em todas as fases | testado | nucleo fases | só o modelo muda |
| C05 | Fase intermediária e transição gradual | parcial | corpo fases | chifres, runas, asas, pernas e cauda crescem aos poucos; espinhos ainda não, e a troca filhote-adolescente é de uma vez, no sono; chifres do Brasa e do Musgo não encolhem mais na troca (0.10.2); os cogumelos do Mochi ainda somem de uma vez |
| C06 | Cada espécie cresce de um jeito | testado | corpo biologia | |
| C07 | Tamanho proporcional ao cenário | integrado | corpo fases | filhote bem menor que o adolescente |
| C08 | Musgo com pernas de cervo, sem cara de corgi | integrado | corpo musgo | focinho e escamas mantidos |
| C09 | Sobrancelhas do Brasa suaves e expressão ligada à emoção | parcial | corpo brasa emocao | Brasa tem sobrancelhas móveis; nos outros só o olhar muda |
| C10 | Contraste da pelagem da Foxy | integrado | corpo foxy | neve azulada para a pelagem branca se destacar; visual aprovado pelo dono em imagens em 2026-12-24, falta ver no celular |
| C11 | Foxy filhote | testado | corpo foxy | nasce filhote na 0.11.0, inclusive em saves antigos |
| C12 | Movimento conforme a maturidade | parcial | animacao fases | filhote ginga e tropeça; o do adulto espera o corpo adulto |
| C13 | Ovo e recém-nascido | testado | fases familia | feito na 0.21.0; detalhes em F13; o dono viu o ovo do Musgo e da Oliva no celular em 2026-12-25, falta ver nascer |
| C14 | Adultos majestosos | adiada | corpo fases | volta depois da família; o Brasa precisa caber no vulcão |
| C15 | Ancião e transmissão de conhecimento | adiada | fases familia | volta com três gerações rodando |
| C16 | Experiências influenciam o corpo | parcial | biologia plasticidade | adiantam o crescimento, com teto; ainda não mudam a forma |
| C17 | Variedades do Musgo: rasteiro, selvagem, arbóreo | adiada | biologia evolucao musgo | volta quando houver genes |
| C18 | Primeiro a vida, depois o desenho | integrado | biologia processo | regra em `vida.md` |
| C19 | Trovão (Faísca) e pedra com espinhos | adiada | corpo elementos | volta depois da Foxy |
| C20 | Vento, terra e luz (Brisa, Seixo, Lúmen) | adiada | elementos | nomes guardados; volta quando Foxy, Faísca e a de pedra estiverem no jogo |
| C21 | Idade, maturidade, experiência, personalidade e genética separadas | parcial | nucleo biologia | experiência adianta no máximo um quarto da idade (0.10.1); falta a genética, em F02 |
| C22 | Cogumelos do Mochi crescem com a idade: quase nenhum no filhote, cogumelões no crescido | testado | corpo mochi fases | pedido do dono em 2026-12-25; 0.20.0; o filhote agora tem casco próprio no lugar dos chapéus grandes |
| C23 | Foxy sacode a neve da pelagem | testado | animacao foxy | junta neve quando neva ou cava, e sacode |
| C24 | Foxy se enrola na cauda para dormir | testado | animacao foxy | a cauda vem de trás até o focinho, nas duas fases |
| C25 | Cada espécie tem algo que brota com a idade: cogumelos, rochas, ramos floridos, cristais | testado | corpo fases biologia | 0.20.0, `SPROUTS` em `pet_model.gd`; dá para ver a idade sem barra |
| C26 | Mochi mais tartaruga: casco com anéis, runas grandes, vida na água e na terra | parcial | corpo mochi comportamento | casco e runas na 0.20.0; ela já nada, mergulha e anda na praia; falta comportamento próprio em cada lado, como tomar sol |
| C27 | Patas no chão: o corpo acompanha a ladeira e a cabeça fica nivelada | testado | corpo animacao | 0.22.0; 150 lugares sorteados, os mesmos antes e depois: em 9 de cada 10, a pata mais solta fica a até 0,06 do chão na Mochi (era 0,51), 0,09 no Musgo (0,36) e 0,03 na Foxy (0,10) |
| C28 | Sono vivo: respiração lenta, tremeliques de sonho e virar de lado | integrado | animacao | 0.22.0 |

## Família e gerações

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| F01 | Sortear nome para quem não quer escolher | testado | familia nome | dado ao lado do nome |
| F02 | Genes: tom, chifres, runas, olhos, proporções, temperamento | parcial | nucleo genetica | 0.21.0: cor, runas, olhos, chifres, tamanho e temperamento por indivíduo, por sorteio; herança de verdade fica para depois, por decisão do dono em 2026-12-25 |
| F03 | Casal e um filhote na mesma ilha | testado | familia | 0.21.0: par e filhote nos quatro mundos; falta sentir o desempenho no celular |
| F04 | Reprodução lenta, por maturidade, vínculo e espaço | parcial | familia populacao | 0.21.0: um ovo por mundo, só com dois adolescentes e com vaga; faltam vínculo e novas gerações |
| F05 | Diferença sutil entre machos e fêmeas | integrado | corpo genetica | 0.21.0: chifres e tamanho |
| F06 | Reconhecer cada um pela aparência | integrado | corpo genetica | 0.21.0: cada um com a sua cor e os seus olhos |
| F07 | Tela "Nasceu um filhotinho!" com nome | testado | familia nome | 0.21.0: painel com nome sorteado, que dá para trocar |
| F08 | Pais morrem e a família continua | adiada | familia legado | volta quando houver duas gerações |
| F09 | Legado: árvore, fotos, diário, objetos, construções | adiada | familia legado | árvore e diário já existem no livrinho (0.28.0, U04 e U05), sem morte nenhuma; o resto junto com F08, nunca depois |
| F10 | Vida infinita opcional | adiada | familia legado | junto com F08 |
| F11 | Filhotes aprendem hábitos dos pais | parcial | familia memoria | 0.22.0: olha o outro brincar e tenta imitar, às vezes mudando um passo; hábitos inteiros dos pais ficam para depois |
| F12 | Vínculo entre duas criaturas e formação de casal | parcial | familia comportamento | 0.22.0: laço entre cada dois, em quatro degraus, separado do afeto por você (`company.gd`); formação de casal por vontade fica para as novas gerações |
| F13 | Ovo no ninho, incubação e nascimento | testado | familia fases | 0.21.0: 24 horas, ou até 12 com carinho; a casca dá pista de quem vem |
| F14 | Irmãos diferentes: mutação rara e predisposições que a vida muda | parcial | genetica personalidade somiaa | 0.21.0: filhote incomum (24%) e raro (14%), só na aparência; o dono amou a ideia em 2026-12-25; faltam irmãos e predisposições |
| F15 | Brasa é um indivíduo, não a espécie: cada nascido tem nome, aparência e história próprios | testado | nucleo familia | 0.21.0: `OWN` em `world.gd` e `looks.gd` |
| F16 | Brincar, dormir junto, disputar brinquedo, cuidar e aprender olhando uns aos outros | parcial | familia comportamento | 0.22.0: pega-pega, bola em dupla com passe, companhia, guarda do sono, dormir junto e aprender olhando; falta disputar brinquedo |
| F17 | Genes recessivos, herança e evolução das características com o tempo | adiada | genetica | etapa 4; "ir com calma nesses detalhes" (dono, 2026-12-25) |
| F18 | Raro com chifre, cristal, cogumelo ou padrão de escama de outro formato | próxima | corpo genetica | hoje muda cor, luz, olhos e pintas; a forma é a mesma |
| F19 | Ambientes de referência: vulcão com ruínas, vale com torres e ponte, lagoa com píer e cogumelões, cabana de palha | próxima | mundo casas | imagens que o dono mandou em 2026-12-25; junto com M27 e M30 |
| F20 | Dormir juntos num cantinho que eles acham sozinhos, fora de casa | testado | familia comportamento mundo | 0.22.0; prefere o que a família fez crescer: cogumelos, flores, escultura; chuva acorda |
| F21 | "Enquanto você estava fora...": um acontecimento sem missão nem recompensa | testado | familia memoria identidade | 0.22.0; depois de 2 horas fora; o que a frase conta está à vista e fica salvo; "você participa da vida deles, não controla" |
| F22 | Os dois transformam o jardim juntos | testado | familia mundo | 0.22.0; cada um já cultivava com o mesmo jardim; agora também acontece na sua ausência |
| F23 | Gêmeos de nascença criam hábitos diferentes pelo que vivem | testado | personalidade comportamento somiaa | 0.23.0, `habits` em `pet_state.gd`; antes só o brinquedo favorito era pessoal; em 45 minutos simulados, a distância entre irmãos passou de 0,12 para 0,32 no vulcão, com 0,14 consigo mesmo; na lagoa, 0,27 contra 0,14 |
| F24 | Quem imitou e gostou brinca junto com quem inventou, cada um com o seu passo | testado | familia criatividade | 0.23.0, `start_duet` em `company.gd` |

## PetWorld

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| P01 | Dois projetos, um núcleo | próxima | nucleo petworld | `pet_state.gd` já não depende de tela; falta separar os genes |
| P02 | Três casais por espécie, 24 fundadores | próxima | petworld populacao | primeiro sem tela, só dados |
| P03 | Simular sem desenhar, longe do celular | próxima | petworld infra | cabe no GitHub Actions ou no VPS, sem placa de vídeo |
| P04 | Ilha grande com quatro biomas e centro neutro | adiada | petworld mundo | volta quando a simulação der resultado |
| P05 | Você observa, eles se viram | adiada | petworld | com P04 |
| P06 | Amizade, imitação, território, cooperação, cuidado parental | pesquisa | petworld coletivo | medir em P02, uma por vez |
| P07 | Influência emocional coletiva | pesquisa | petworld coletivo emocao | |
| P08 | RTX 3090 do trabalho para modelos de IA | adiada | infra | só com autorização; a simulação não precisa dela |

## Mundos

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| M01 | Casa própria: vulcão, bambu trançado, praia com gruta | testado | mundo casa | falta o dono olhar as casas no celular |
| M02 | Uma noite por mundo e modo contemplativo | testado | mundo noite camera | 0.26.0: botão próprio, câmera que segue quem está fazendo algo e foto sem interface; falta confirmar a foto na galeria do celular |
| M03 | Árvores que somem suavemente | integrado | mundo camera | |
| M04 | Vale Congelado da Foxy, com aurora e geleira | testado | mundo foxy | 0.11.0: vale, lago, geleira, pedras rúnicas e aurora; visual aprovado pelo dono em imagens em 2026-12-24, falta ver no celular |
| M05 | Neve acumulada, lago que congela, esculturas, nevasca, pegadas | parcial | mundo foxy elementos | esculturas de gelo e pegadas (0.13.1) prontas; faltam neve que acumula no cenário, nevasca e lago que racha |
| M06 | Lago fundo com câmera que mergulha | adiada | mundo mochi camera | volta depois da Foxy |
| M07 | Marcas que ficam no mundo | testado | mundo memoria | jardim, casa e coleção ficam (M35); trilhas e pegadas aparecem e o tempo apaga (0.13.1) |
| M08 | Raízes e plantas crescendo onde descansa | parcial | mundo musgo | flores na cama e cobertor de folhas; raízes não |
| M09 | Árvore ancestral oca e plataformas altas | adiada | mundo musgo | volta com caminhos em mais de um andar |
| M10 | Visitas entre mundos | adiada | mundo social | vira parte de P04 |
| M11 | Elementos que interagem entre si | adiada | elementos mundo | depende de M10 |
| M12 | Escorregar no lago congelado | testado | mundo foxy | atravessa o lago deslizando e escorrega de vez em quando |
| M13 | Cavar e mergulhar na neve fofa | testado | mundo foxy | salto de raposa nos montes de neve, e cava tesouros |
| M14 | Vegetação resistente ao frio: pinheiros nevados e arbustos secos | testado | mundo foxy | pinheiros nevados, arbustos com frutinhas e capim gelado |
| M15 | Menos branco nos reflexos do gelo | próxima | mundo foxy grafico | 0.12.1 |
| M16 | Respiração visível no frio | integrado | mundo foxy animacao | 0.13.0; aparece abaixo de 6 graus, em qualquer mundo |
| M17 | Transição gradual entre dia, entardecer e noite | próxima | mundo luz | |
| M18 | Esconder as bordas do terreno, visíveis na noite do Musgo | adiada | mundo grafico | o dono viu as ilhas de longe e gostou: são terrários flutuantes, e a borda faz parte da identidade; volta só se algum trecho parecer defeito |
| M19 | Foxy mais bem enquadrada no cartão da galeria | próxima | tela foxy | 0.12.1; a faixa do nome cobre as patas do filhote |
| M20 | Efeitos ambientais mais próprios de cada habitat | adiada | mundo | volta depois de M21, para nascerem das propriedades |
| M21 | Elementos com propriedades: atrito, neve deformável, vento, água, aroma, abrigo, luz | parcial | mundo elementos nucleo | calor pronto (M22); faltam neve deformável, vento, água, aroma e luz |
| M22 | Temperatura de verdade em cada ponto do mundo, a primeira propriedade de M21 | testado | mundo elementos nucleo | 0.13.0, `climate.gd`; Brasa aquece e Foxy esfria o mesmo número |
| M23 | Quinto habitat, neutro e compartilhado pelas quatro | adiada | mundo social petworld | é o centro neutro de P04 em escala menor; volta quando M22, V04 e V06 estiverem prontos |
| M24 | Fogo, sopro, bola e bambu saem da boca de verdade, e o bambu é levado até a casa | testado | animacao grafico | 0.18.1, pedido do dono ao ver no celular: o fogo saía do peito e o bambu flutuava e sumia; as varas da casa também passaram a tocar o chão |
| M25 | Tirar a cara de massinha das criaturas: escama, pelo e chifre com relevo fino | testado | corpo grafico | 0.19.0; direção aprovada pelo dono em imagens; rosto e barriga ficam calmos; Mochi com escama leve só no corpo; falta ver visual e peso no celular |
| M26 | Detalhar os objetos do cenário, a começar pelas estátuas de dragão da Brasa | parcial | mundo grafico | 0.19.0: estátua nova; faltam rochas com fraturas, cascas e raízes, cogumelos, gelo com profundidade |
| M27 | Ruínas de uma civilização antiga na montanha da Brasa, contadas pelas estátuas | próxima | mundo historia | veio de conversa do dono em 2026-12-24 |
| M28 | Escama por baixo em todas, e por cima o material do habitat: rocha com fendas na Brasa, pelo e folhas no Musgo, pelo e cristais na Foxy, pele de anfíbio na Mochi | testado | corpo grafico | pedido do dono em 2026-12-25; 0.20.0, `SKIN` em `pet_model.gd`; faltam geada, membranas translúcidas e musgo separado do pelo |
| M29 | Corpo que reage ao mundo: pelo ao vento, água escorrendo, reflexos involuntários | próxima | corpo animacao elementos | pegadas na neve e sacudir já existem; vento depende de M21 |
| M30 | Cenários mais interativos, também para pais e filhotes usarem juntos | próxima | mundo familia | pedido do dono em 2026-12-25; por mundo: ruínas e pedras quentes, abrigos e frutos, rampas e cavernas de gelo, praias e cavernas na água |
| M31 | Câmera que não atravessa pedra nem parede | testado | camera grafico | 0.22.0; sobe, chega perto ou dá um passo de lado; com o dedo na tela, só sobe e chega perto |
| M32 | Ondas e respingos ao entrar, sair e mergulhar | integrado | grafico agua | 0.22.0 |
| M33 | Vapor mais suave nas fontes, lava iluminando o que está perto, rochas com fissuras acesas, brasas soltas da cauda | próxima | grafico vulcao | proposta de 2026-12-25; o vapor simples já existe; espera saber se o celular aguenta a família sem travar |
| M34 | Asas diferentes ao decolar, planar e pousar; cara própria ao rugir e ao brincar | próxima | animacao brasa | proposta de 2026-12-25; não pesa no celular |
| M35 | A casa conta quem mora nela: achados com dono, dia, lugar e presente, e gosto que se forma | testado | mundo casa memoria personalidade | 0.24.0, `keepsakes.gd`; proposta que o dono encaminhou em 2026-12-25; antes a coleção era só um número, igual em todas as casas; em 24 casas simuladas, a diferença entre duas é 0,43, contra 0,27 no acaso, com 4,8 tipos em cada |
| M36 | Sombra de contato embaixo do corpo | integrado | grafico | 0.24.0; no shader do chão e do gelo, sem objeto novo na cena; falta ver no celular |
| M37 | Miniaturas do brinquedo favorito dentro de casa | adiada | mundo casa memoria | parte da proposta de 2026-12-25 que ficou de fora; volta se a coleção agradar no celular |
| M38 | Cada mundo dá a própria comida: colher, comer, levar para quem tem fome e guardar em casa | testado | mundo familia comportamento | 0.25.0, `pantry.gd`; antes a abóbora crescia e ninguém comia; em meia hora simulada sem você, a saciedade média do casal foi de 42 para 69 no vulcão, no gelo e na floresta, e os pedidos de comida de 18 a 34 para 0 a 5 |
| M39 | Regra: cada bioma tem comida, locomoção, transformação do lugar, achados, brinquedos e abrigo próprios | testado | mundo processo | quadro em `patrimonio.md`, cobrado por `test_heritage` |
| M40 | Plantar sementes em lugar novo e achar flores raras | testado | mundo musgo | 0.27.0; virou o ciclo dos quatro mundos (M44); a forma rara sai em 6% das sementes |
| M41 | Objetos como oportunidades: chamar com o sino, responder, ir ver, aprender a tocar | testado | mundo comportamento percepcao | 0.26.0; o som é um acontecimento e cada um decide; quem é atendido passa a gostar mais do que usou |
| M42 | Pontes naturais de pedra ou tronco sobre os riachos; beber, subir em pedra, equilibrar no tronco, colher e dar flor | próxima | mundo musgo | da proposta de 2026-12-25; junto com M30 |
| M43 | Cinco minutos só olhando precisam ser divertidos | parcial | processo comportamento | medido em 30 minutos simulados por mundo: a maior espera sem nada acontecer caiu de cerca de 390 para 170 segundos, com soneca mais curta; o resto é a soneca do casal; falta a opinião do dono |
| M44 | Ciclo sem fim: cavar, achar semente, levar na boca, plantar, buscar o cuidado, crescer, envelhecer e virar outra semente | testado | mundo comportamento | do dono, 2026-12-25; 0.27.0, `cycles.gd`; um mecanismo com quatro caras: flor (água), coral (bolha de ar), escultura de bicho no gelo (neve) e cristal (brasa); até 5 por mundo; ausente, nada morre |
| M45 | Bichinhos de passagem: coelhinho na neve, ouriço, salamandra e tartaruga que põe ovos, com filhotes que correm para a água | testado | mundo fauna | do dono, 2026-12-25; 0.27.0, `wildlife.gd`; quem mora ali corre atrás ou para e assiste |
| M46 | Estátuas que respondem: rugido, coluna de luz, outra estátua acende, nasce um cristal, cai um raio, ou nada | testado | mundo brasa | do dono, 2026-12-25; 0.27.0; se os dois acendem estátuas diferentes em 40 segundos, o raio é certo |
| M47 | Resto dos ecossistemas vivos: peixes que se reproduzem, caranguejos, conchas na margem, borboletas nas flores plantadas, frutos do jardim como comida, ossinhos na neve, rastros do coelho, lava que esfria e vira rocha, gêiseres | próxima | mundo fauna | da proposta de 2026-12-25; um ciclo de cada vez, depois de o dono ver a 0.27.0 |
| M48 | Canteiro: o que eles plantam fica junto num lugar que se forma aos poucos, com cerquinha de galhos, estacas e plantas variadas, em vez de pés espalhados | próxima | mundo musgo | das imagens que o dono mandou em 2026-12-25 (só inspiração); cada mundo pode ter o seu: recife, galeria de esculturas, jardim de cristais |
| M49 | Planta recém-regada brilha um pouco, e borboletas pousam nas flores prontas | próxima | mundo musgo grafico | das mesmas imagens; as borboletas já existem, falta terem motivo para ir a um lugar |
| M50 | Tronco oco como toca: bichinhos moram ali, espiam para fora e aparecem em família | próxima | mundo fauna | das mesmas imagens; hoje o ouriço só passa, sem morar em lugar nenhum |
| M51 | O jardim plantado também dá comida: a macieirinha dá maçã, que vai para a despensa | próxima | mundo musgo | do desenho do ciclo (frutos, dispersão); liga M44 com M38 |
| M52 | Luz de abrigo à noite: lanterninhas ou cogumelos acesos no caminho e no jardim, raios de sol entre as árvores de dia | próxima | grafico musgo | das imagens do dono, 2026-12-25; poucas luzes de verdade por causa do celular, o resto brilho próprio |
| M53 | Caminho de pedras que aparece onde eles mais passam | próxima | mundo musgo | das imagens do dono, 2026-12-25; as trilhas pelo uso já existem, a pedra seria a etapa seguinte |
| M54 | Medir a variedade: quanto do que acontece é rotina, variação, incomum e raro (referência 65, 19, 11 e 5%) | próxima | processo comportamento | da proposta de 2026-12-25; os números são ilustrativos, servem de comparação e não de meta; junto, várias horas simuladas por mundo para ver se o ciclo se sustenta sem repetir demais (a 0.27.0 foi vista em uma hora por mundo) |
| M55 | Nascimento da tartaruga à vista: o ovo racha, a cabecinha aparece, a casca fica na areia; filhote com olho grande e carinha própria | próxima | mundo fauna mochi | das imagens do dono, 2026-12-25; hoje os cinco filhotes já saem andando do ninho |
| M56 | Recife: corais juntos num lugar que cresce, com coral-cérebro que brilha, estrela-do-mar e anêmona que se mexe | próxima | mundo mochi | das imagens do dono, 2026-12-25; é o canteiro (M48) da lagoa |
| M57 | Peixes com vida: listrados e coloridos, morando perto da anêmona, ovinhos no coral-copo, filhotes que crescem, com teto de quantidade | próxima | mundo fauna mochi | das imagens do dono, 2026-12-25; quem o Mochi come volta por nascimento, e não do nada |
| M58 | Câmera que mergulha junto com o Mochi: raios de luz, bolhas e o recife visto por dentro | pesquisa | grafico mochi | quase todas as imagens da água são de dentro dela, e o jogo só mostra de cima; ver a profundidade da lagoa e o peso no celular |
| M59 | Toca de coelhos na neve: montinho com a entrada forrada de palha, o coelho espia de dentro e às vezes a família inteira aparece junta | próxima | mundo fauna foxy | das imagens do dono, 2026-12-25 (cinco delas são isso); mesmo mecanismo da toca da floresta (M50); uma das imagens tem a toca na raiz da árvore com luz dourada por dentro; hoje o coelhinho só passa |
| M60 | Galeria de esculturas: as esculturas de gelo ficam juntas num lugar, com facetas que brilham como cristal | próxima | mundo grafico foxy | das imagens do dono, 2026-12-25; é o canteiro (M48) do gelo |
| M61 | Foquinhas que aparecem no gelo, deslizam de barriga e brincam com quem estiver por perto | próxima | mundo fauna foxy | das imagens do dono, 2026-12-25; visitante novo do M45, aproveita a pista de gelo |
| M62 | Flor congelada: bloco de gelo com uma flor cor-de-rosa dentro, que eles descobrem cavando e que se abre com cuidado | próxima | mundo foxy | das imagens do dono, 2026-12-25; dá cor quente ao mundo mais azul; pode ser a forma rara do ciclo do gelo |
| M63 | Arco de gelo com um cristal no meio, que acende quando a aurora aparece | próxima | mundo grafico foxy | das imagens do dono, 2026-12-25; desenho próprio, sem copiar o da imagem; é o marco do gelo, como as estátuas são do vulcão |
| M64 | Toco com capa de neve e arbusto de frutinhas vermelhas, que serve de comida no frio e de mirante | próxima | mundo foxy | das imagens do dono, 2026-12-25; liga com a despensa (M38) |
| M65 | A neve esconde coisas e dá pista: um brilho ou um barulhinho embaixo dela, eles escutam, param e vão cavar ossinho, estrela ou cristal | próxima | mundo comportamento foxy | do dono e da proposta de 2026-12-25; usa os sons percebidos da 0.26.0 |
| M66 | Portal de pedra entre duas estátuas de dragão: acende em roxo quando as duas estão acesas, e é nele que o raio cai | próxima | mundo brasa grafico | das imagens do dono, 2026-12-25 (raio, portal e estátuas em par aparecem em três); completa a M46, em que dois acendendo juntos já garantem o raio |
| M67 | Cabeça de dragão esculpida na rocha, com uma cascata de lava saindo da boca | próxima | mundo brasa historia | das imagens do dono, 2026-12-25; marco das ruínas (M27); desenho próprio |
| M68 | Roxo como segunda cor do vulcão: cristais, faíscas e céu do anoitecer, em contraste com o laranja da lava | próxima | grafico brasa | está em quase todas as imagens de vulcão do dono, 2026-12-25; conferir se o bicho continua destacado do fundo |
| M69 | Vulcão que acorda de vez em quando: treme, solta fumaça e lança um jato de brasas, sem machucar ninguém; eles param para olhar, e as brasas que caem viram sementes de cristal | próxima | mundo brasa comportamento | das imagens do dono, 2026-12-25; evento raro, liga com o ciclo (M44) |
| M70 | Chão que responde ao passo: rachaduras acendem onde o dragão pisa e esfriam devagar | próxima | mundo brasa grafico | do dono, 2026-12-25 ("interação com o solo vulcânico"); medir o peso no celular; junto com M33 |
| M71 | Plantas de fogo: folhas com a ponta em brasa e arbustos que parecem coral, no jardim de cristais | próxima | mundo brasa | das imagens do dono, 2026-12-25; é o canteiro (M48) do vulcão |
| M72 | Sopro em dupla: os dois dragões sopram ao mesmo tempo, os fogos se encontram no ar e viram faíscas roxas | próxima | comportamento brasa familia | das imagens do dono, 2026-12-25; brincadeira de casal, nunca briga |
| M73 | Paisagem das ilhas: casa dentro da raiz da árvore com porta acesa, cachoeira e riacho em volta, escada e trilha de pedra; na lagoa, cogumelo grande com porta; no gelo, degraus de rocha e arcos; no vulcão, rios de lava que se ligam | próxima | mundo grafico casas | das imagens que o dono mandou em 2026-12-25; junta com F19, M42, M50, M52 e M53, um mundo por versão |
| X11 | Menos espécies, mais profundidade: nada de quinta criatura por enquanto | integrado | processo | proposta que o dono encaminhou em 2026-12-25; no mesmo dia ele abriu uma exceção, a Pandora (Q01) |

## Quintal de Casa

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| Q01 | Quinto lugar: Quintal de Casa, com a Pandora, uma cachorra de verdade; homenagem, sem fantasia | testado | mundos pandora | 0.29.0; pedido do dono em 2026-12-25, que abre exceção à regra X11; plano em `quintal.md`; falta a família dizer se é ela e a planta nova fechar |
| Q02 | Da casa para a rua: cerâmica com telhado de barro e vigas à mostra, cobertura de metal, área aberta de concreto, portão | testado | mundos pandora cenario | 0.29.0; o metal vai de muro a muro e não chega ao portão, com teste; a planta nova muda isso |
| Q03 | Sofá vermelho, poltrona branca, bicicleta preta e azul, mesa com toalha azul, água, balde laranja, mangueira vermelha | testado | mundos pandora cenario | 0.29.0; lugar, tamanho e colisão com teste; acabamento esculpido das fotos |
| Q04 | Dois carros compactos, prata e branco, o branco de capô aberto, sem placa e sem marca | testado | mundos pandora cenario | 0.29.0; a posição dos dois espera a planta nova |
| Q05 | Telhado, muros e portão somem quando tapam a criatura e voltam depois | testado | camera pandora | 0.29.0; a criatura ficou à vista em 120 de 120 ângulos medidos |
| Q06 | Corpo da Pandora: branca, forte sem ser gorda, pernas longas, focinho comprido, orelhas grandes rosadas, cauda flexível, um olho azul e um castanho | integrado | corpo pandora | dono, 2026-12-25: "segue o visual dela mesmo", sem ser realista; parada, adulta por escolha do agente; na 0.29.0; falta a família dizer se é ela; em 2026-12-26 o estilo foi aprovado e a anatomia reprovada; a segunda versão virou "base aceitável", ainda "com um pescoço de pelúcia"; da terceira, de volumes contínuos, ele disse "gostei" em 2026-12-27 |
| Q07 | Animações dela: respirar, andar, correr, sentar, deitar, dormir enrolada, inclinar a cabeça, mexer orelhas e cauda, receber carinho | parcial | animacao pandora | o dono liberou em 2026-12-26, junto com a escultura; prontos: respirar, andar, trotar, sentar, deitar, dormir, inclinar a cabeça, orelhas independentes, cauda, carinho; girar pisando e farejar; em 2026-12-27 o dono disse "gostei"; faltam galope e dormir enrolada |
| Q08 | Subir, descansar, dormir e descer do sofá | próxima | comportamento pandora | Marco 5; o jogo ainda não sabe pôr uma criatura em cima de um objeto |
| Q09 | Beber água no quintal | próxima | comportamento pandora | Marco 5; beber não existe hoje |
| Q10 | Observar a rua pelo portão e reagir ao que passa | próxima | comportamento pandora | Marco 5 |
| Q11 | Chuva que respeita o telhado: seco embaixo, poça e pegada molhada no aberto, pelo molhado, sacudir | parcial | clima pandora | 0.29.0: a chuva para no telhado e fica seco embaixo, com teste; faltam poça, pegada molhada, pelo molhado e sacudir |
| Q12 | Ela pode escolher ficar na chuva, sem ser regra fixa | próxima | comportamento pandora | contado da Pandora real; no jogo o gosto vem do que ela viver |
| Q13 | Separar o visto na Pandora real, o proposto para o jogo e a hipótese | integrado | processo pandora | tabela em `quintal.md` |
| Q14 | Mangueira como brincadeira, com o jogador junto | adiada | comportamento pandora | volta depois de sofá, água e portão funcionarem |
| Q15 | Sons do quintal e acontecimentos enquanto o jogador não está, sem punir a ausência | parcial | som pandora | 0.29.0: dia de quintal ao fundo, música própria e dez vozes de cachorro; ao voltar, ela está descansando num canto, sem fome nem cobrança; faltam carro na rua, portão e vizinhança |
| Q16 | Personalizar o quintal | adiada | interface pandora | volta depois do Marco 5 |
| Q17 | Caminho escrito para criar outros animais domésticos | parcial | processo pandora | rascunho em `quintal.md`; fecha com o que a Pandora ensinar |
| Q18 | Bandido, outro animal da família: segunda homenagem | próxima | bandido familia | do dono; em 2026-12-26 ele contou como o Bandido era; tudo em `bandido.md`; Q27 a Q36 |
| Q19 | Kombi azul de brinquedo que aparece nas fotos | pesquisa | mundos pandora | não está na lista do dono; perguntar se entra |
| Q20 | Direção artística como disciplina escrita: critérios, referências, comparação antes e depois | integrado | processo arte | pedido do dono em 2026-12-25; em `arte.md`, com `atelie.gd` e `cores.py` |
| Q21 | Carro prateado, sofá vermelho e piso cerâmico refinados, com antes e depois na mesma luz e câmera | integrado | mundos pandora arte | ele aprovou pelas imagens em 2026-12-25, com o piso mais cinza-amarronzado, já corrigido; sem marca nem placa; na 0.29.0 |
| Q22 | Resto do quintal na mesma linguagem: carro branco, muros, portão com diagonais, telhado, luz, borda orgânica | integrado | mundos pandora arte | ele viu e pediu a parte coberta mais clara, como no desenho; feito; ele viu e passou ao corpo dela, sem comentar; tabela em `quintal.md`; na 0.29.0 |
| Q23 | Plantas do desenho aprovado: vaso pendurado na parede e trepadeira florida no muro | integrado | mundos pandora arte | espera ele ver; a primeira versão punha também folhas no chão, e saiu: o quintal não copia os outros mundos; na 0.29.0 |
| Q24 | Coerência artística, não uniformidade ambiental; medida de cor é diagnóstico, não meta | integrado | processo arte | orientação que o dono encaminhou em 2026-12-25; em `arte.md` |
| Q25 | O que o quintal ensinou de luz, material e composição beneficia os outros mundos e os próximos agentes | parcial | processo arte mundos | pedido do dono em 2026-12-25; o guia está em `arte.md`, "Como compor um lugar"; falta rever os quatro mundos com ele, sem tirar nada do que fazem |
| Q26 | Câmera mais perto no quintal: no tamanho certo ao lado do sofá, a Pandora fica pequena na tela do celular | integrado | camera pandora | 0.29.0: abre a 6,6 em vez de 8,6, e mais baixa; visto só em imagem do tamanho do celular |
| Q27 | Corpo do Bandido: preto, curto e brilhante, mancha branca no peito, patas da frente com marcas diferentes, robusto, cabeça larga, focinho curto, orelhas pequenas e pontudas, cauda fina | próxima | corpo bandido | do dono, 2026-12-26; fotos lidas em `bandido.md`; o corpo espera a Pandora ficar pronta |
| Q28 | Os cantinhos dele: em cima do carro branco, dentro do prateado, sofá vermelho, poltrona, mesa, de barriga para cima, sentado recebendo carinho | próxima | comportamento bandido | visto nas fotos; depende de subir em objeto (Q08) |
| Q29 | Esfregar as costas nas plantas baixas e nas coisas, quase parando, indo e voltando | próxima | animacao bandido | contado pelo dono; o vídeo decide velocidade e postura; passo a passo em `bandido.md` |
| Q30 | Prazer sensorial: fazer algo só porque a sensação é boa, sem comida nem prêmio | próxima | comportamento personalidade | proposta que o dono encaminhou em 2026-12-26; caso direto de V28 |
| Q31 | Folha que dobra nas costas de quem passa, balança, volta ao lugar e faz som discreto | próxima | mundo som bandido | idem; nas fotos é um arbusto mais alto que ele, de galhos baixos; serve depois às plantas dos outros mundos |
| Q32 | O ritmo como parte da personalidade: passo lento e pouca energia são do Bandido, não de todo cachorro | parcial | personalidade bandido | contado pelo dono; no quintal, desde 2026-12-27, passo e jeito vêm do morador (`WAYS`), com teste de um morador lento; faltam os números dele, que o vídeo dirá |
| Q33 | A rotina dele: ir até o portão, voltar e deitar | próxima | comportamento bandido | contado pelo dono; junto com Q10 |
| Q34 | Pandora e Bandido no mesmo quintal, cada um com o seu jeito e os seus cantinhos | próxima | familia pandora bandido | encaminhado pelo dono em 2026-12-26 |
| Q35 | O Bandido aparece como era no dia a dia: sem asa, auréola nem símbolo de despedida | integrado | processo bandido | encaminhado pelo dono em 2026-12-26; regra em `bandido.md` |
| Q36 | Reconhecer a Pandora e o Bandido só pelo jeito de andar, sem ver as cores | próxima | movimento personalidade pandora bandido | encaminhado pelo dono em 2026-12-26; prova: os dois andando em silhueta, como em `ferramentas/turma.gd` |
| Q37 | Canteiro na frente do cômodo, perto do portão: 80 a 90 cm, cebolinha, folhas que caem para fora, passagem ao lado para os cachorros | próxima | mundo bandido | contado pelo dono em 2026-12-26; é onde o Bandido se esfregava; espera a planta fechar |
| Q38 | Cômodo lateral e mais profundidade no quintal | próxima | mundo | encaminhado pelo dono em 2026-12-26; planta nova em `quintal.md` |
| Q39 | Continuar a casa depois do telhado de barro | adiada | mundo | do dono, em 2026-12-26: "por enquanto deixa baixo" |
| Q40 | Anterior e nova lado a lado, com a mesma câmera, escala, pose e luz, em cor e em cinza neutro | integrado | processo arte pandora | encaminhado pelo dono em 2026-12-26; `CINZA=1 ferramentas/ver.sh pandora.gd` |
| Q41 | Refinar a aparência e animar ao mesmo tempo, sem esperar a escultura perfeita | integrado | processo pandora | encaminhado pelo dono em 2026-12-26: a expressão dela também depende de como se move |
| Q42 | Ela vive sozinha no quintal: dá voltas, cheira, observa, deita num canto, vem para perto de você, dorme e acorda; o canto preferido nasce do que viveu | testado | comportamento pandora | 0.29.0; `companion.gd` e "A vida dela", em `quintal.md` |
| Q43 | Petisco em forma de osso no lugar da comida de planta: corre, cheira e come ali mesmo; com fome, vem pedir perto de você | testado | comportamento pandora | do agente, 0.29.0; no menu o botão chama "Petisco" |
| Q44 | Bola: corre atrás, e traz de volta quando dá vontade; às vezes só cheira e deixa ali. Carinho logo depois de trazer ensina que é bom | testado | comportamento personalidade pandora | do agente, 0.29.0; a vontade vem do jeito e do que ela viveu com a bola |
| Q45 | Tocar num objeto do quintal manda ela ir ver | testado | interface pandora | do agente, 0.29.0; o dedo acerta a primeira coisa no caminho |
| Q46 | O canto onde ela mais descansou vira o preferido, e isso entra no livrinho | testado | personalidade livrinho pandora | do agente, 0.29.0; não nasce escolhido |

## Comportamento e vida artificial

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| V01 | Duas criaturas iguais que ficam diferentes pelo que vivem | parcial | comportamento personalidade | medido em 2026-12-24 com quatro Foxys, quase 5 horas simuladas cada: os objetos preferidos divergem, os traços quase não; quem ganhou carinho a cada poucos minutos foi de 0,45 para 0,53 em sociável |
| V02 | Sorteio diferente a cada abertura do mundo | integrado | comportamento nucleo | 0.12.0; o cenário continua com a semente fixa |
| V03 | Preferência também por lugares e fenômenos: aurora, neve, companhia, solidão | parcial | comportamento memoria | 0.13.0: lembra cantos quentes e frios; falta gostar de aurora, companhia e solidão |
| V04 | Percepção de verdade: vento, sons e luz provocam a reação | parcial | comportamento percepcao | 0.26.0: sons, em `senses.gd`; faltam vento e luz, que dependem de M21 |
| V05 | Orelhas e cauda reagem ao vento e aos sons | parcial | animacao percepcao | 0.26.0: orelhas de Musgo e Foxy sobem ao ouvir; falta vento e cauda |
| V06 | O mundo continua vivendo quando você sai | parcial | nucleo simulacao | 0.22.0 e 0.27.0: depois de um tempo fora, um acontecimento e o crescimento do jardim são calculados na volta; de resto, fora dele, só as necessidades e a idade andam; com o jogo fechado, só a idade; falta decidir e lembrar sem desenhar |
| V07 | Ao voltar, contar o que ela fez enquanto você não estava | parcial | comportamento memoria | 0.22.0: conta um acontecimento, F21; o livrinho (0.28.0, U04) guarda cada um; ainda é um acontecimento por ausência |
| V08 | Visita a outro habitat: Brasa na neve, Foxy na lagoa | adiada | social mundo | junto com M10; volta quando V03 e M21 estiverem prontos |
| V09 | PetGarden como laboratório de vida artificial para o SOMIAA | pesquisa | somiaa comportamento | medir antes de afirmar: repetir o experimento de V01 a cada mudança |
| V10 | Criatura muda o ambiente, e o ambiente muda a criatura | testado | comportamento elementos | plantas e, na 0.13.0, calor |
| V11 | Capacidades diferentes, mesmas leis: Brasa aquece, Foxy resfria, Musgo faz crescer, Mochi move água | parcial | comportamento elementos nucleo | Brasa aquece e Foxy esfria; faltam Musgo e Mochi |
| V12 | Sete dias sem interferência com as quatro juntas | pesquisa | somiaa comportamento coletivo | roda sem tela; medir regiões preferidas, conforto, cooperação e conflito, comparando com um mundo em que ninguém altera nada |
| V13 | Vida sem LLM: necessidades, percepção, memória, aprendizado simples e acaso com pesos | integrado | comportamento somiaa | já é assim; programar as condições, não os acontecimentos |
| V14 | Inventar brincadeiras: combinar, avaliar, praticar, variar e aprender com o carinho | testado | comportamento criatividade | 0.12.0; estudo, experimento e limites em `criatividade.md` |
| V15 | Descobrir um uso novo para um objeto, não só brincar ao lado dele | testado | comportamento criatividade elementos | 0.13.0: descobre e usa; a revisão mostrou que o ganho de conforto vem quase todo de lembrar lugares, veja `descoberta.md` |
| V16 | Imitar a invenção de outra criatura, com erros: começo de cultura | testado | comportamento criatividade coletivo | 0.22.0: `Invention.imitate`; em 40% das vezes um movimento muda no jeito de quem copia |
| V17 | Umidade e solo fértil, para Musgo e Mochi também terem o que descobrir | próxima | comportamento elementos | mesma mecânica do calor |
| V18 | Água que congela e derrete, vapor, neve que some perto do fogo | parcial | mundo elementos | 0.15.0: o sopro da Foxy transforma neve em gelo liso, e a neve o cobre de novo; faltam água, vapor e fogo |
| V19 | Seguir o próprio rastro, para as trilhas se reforçarem | adiada | comportamento elementos coletivo | testado na 0.13.1 sem efeito claro e retirado; volta com várias criaturas no mesmo mundo, em M23 |
| V20 | Mesma ação, resultado diferente conforme o chão: a bola desliza no gelo e para na neve, e a criatura descobre a diferença | testado | comportamento criatividade elementos | 0.14.0; experimento em `descoberta.md`; outra criatura copiar é V16 |
| V21 | Não enjoar do que alivia o frio | recusada | comportamento elementos | testado em 120 vidas: não melhorou o jogo completo; veja `descoberta.md` |
| V22 | Fazer o próprio gelo de propósito, para ter onde jogar a bola | testado | comportamento criatividade elementos | 0.16.0; junta duas descobertas dela; experimento e limites em `descoberta.md` |
| V23 | Notar que o plano não rendeu e tentar outro: pista maior, ou levar a bola ao lago | testado | comportamento criatividade | 0.18.0: compara três jeitos de jogar e largou quase sempre a pista própria; veja `descoberta.md`; a pista maior não foi feita |
| V24 | Olhar se o caminho está livre antes de chutar a bola | testado | comportamento | 0.17.0: a bola vai 25 cm mais longe; veja `descoberta.md` |
| V25 | Hábitos que se igualam: medir de novo a cada versão grande e corrigir a lagoa, onde caçar e passear são as duas atividades principais de quase todas | próxima | comportamento personalidade somiaa | medido na 0.27.0 com a mesma régua da 0.23.0 e seis irmãos por mundo (45 minutos simulados), distância consigo mesmo e com o irmão: vulcão 0,15 e 0,27; gelo 0,17 e 0,26; floresta 0,34 e 0,40, com poucas escolhas na conta; lagoa 0,17 e 0,22; nas seis irmãs da lagoa a caça ficou entre as duas primeiras (18 a 31% das escolhas) e o passeio foi a primeira em quatro; suspeita, ainda sem teste: pesos iniciais altos dessas duas, mais a fome, já que o gosto pela caça varia de 0 a 1 entre elas; corrigir junto com os peixes (M57) |
| V26 | Intenção que dura: começar algo, parar para comer, dormir ou brincar, e horas depois lembrar e voltar | próxima | comportamento memoria personalidade | da proposta de 2026-12-25; hoje a planta guarda quem a plantou, mas cada um cuida da que estiver mais perto, sem preferir a sua; começar pelo canteiro (M48), salvo no próprio bichinho; medir se quem plantou volta mais do que voltaria por acaso; aparece no livrinho (U04) como história, nunca como lista de tarefas para o jogador |
| V27 | História que ninguém escreveu: achar semente, plantar, outro regar, florir, atrair borboleta, filhote perseguir, outro entrar na brincadeira, nascer semente nova | pesquisa | comportamento coletivo somiaa | da conversa de 2026-12-25; o elo que falta com certeza é a flor chamar a borboleta (M49); com o livrinho (U04) dá para procurar a sequência no histórico e comparar com um mundo em que esse elo está desligado; nunca programar a história inteira |
| V28 | Gosto que vem de consequência: a vez foi boa porque a bola foi longe, porque achou algo ou estava confortável, e não por sorteio | próxima | comportamento personalidade | medido em 2026-12-25: sem companhia nem carinho, o jeito próprio vem todo do sorteio em `decide()`; repetir `jeito.gd` depois, e "só o vivido" precisa se aproximar do completo; veja E13 em `legado/experimentos.md` |

## Interface

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| U01 | Ações minimizadas sempre que abre o mundo; um toque abre, e ficam abertas até outro toque | testado | interface | 0.28.0; do dono, 2026-12-25 |
| U02 | Botões de fruta, bola, dormir e tempo redesenhados | testado | interface grafico | do dono, 2026-12-25: "tá zoado"; 0.28.0: maçã, bola de praia, lua e sol em botões redondos; acordar é o sol nascendo e a noite é a lua dourada, para não repetir desenho; se ficou bonito, só ele diz |
| U03 | Mensagens sempre do mesmo tamanho e no mesmo lugar, com o rosto de quem fez; comum some sozinha, especial vai para o livrinho, nascimento abre um cartão | testado | interface | do dono ("tortas") e da proposta de 2026-12-25; 0.28.0: a caixa é uma só, embaixo da barra de cima, e a letra cede para a frase longa; no desenho ela ficava embaixo e encolhia com o texto, mas ali o painel aberto a cobriria, e a regra dele é o mesmo lugar sempre |
| U04 | Livrinho: histórico salvo do que cada um fez, com dia e hora, começando simples | testado | interface dados | 0.28.0; do dono, 2026-12-25; as repetições pequenas têm limite, nascimentos e descobertas nunca são apagados; repetição seguida vira um registro só ("tocou o sino 10 vezes"); a autoria é guardada pelo identificador (`soul`), então o texto usa sempre o nome atual; um desenho pequeno mostra o tipo do acontecimento; os três saves da 0.27.0 (casal, ovo pela metade, filhote) abrem intactos e ficaram em `tests/saves`; quem já jogava começa com o histórico vazio, porque as datas não existiam; a repetição se junta por quem fez, no mesmo dia e em até seis horas, senão três moradores enchiam o livro em 20 minutos (E17) |
| U05 | Árvore da família e ficha: pais, geração, nascimento, cor, olhos e o que o distingue | testado | interface familia dados | 0.28.0; do dono, 2026-12-25; inclui o ovo que está no ninho; o filhote guarda o identificador (`soul`) dos pais, então renomear não quebra; foram refeitos os que já nasceram, cujos pais são os dois primeiros do mundo; três origens, sem inventar: "chegou de fora" (os dois primeiros), "cria de" (só com o registro de nascimento no save e os dois primeiros presentes) e "origem desconhecida" para qualquer dúvida; cada uma com teste |
| U06 | O diário de hoje vira a página "Jeito de ser" do livrinho, sem perder nada | testado | interface personalidade | 0.28.0; nome, dado e vínculo saíram da barra de cima e moram nessa página; o dado e o nome continuam no cartão de nascimento |
| U07 | Modo laboratório escondido: ação atual, próximo objetivo, eventos, quadros por segundo e objetos ativos | próxima | interface processo | da proposta de 2026-12-25; depois do livrinho; no celular, medir tempo por quadro, CPU e GPU quando disponíveis; os quadros amostrados dos vídeos não dão essas medidas |
| U08 | Câmera livre no modo de observar | próxima | interface camera | da proposta de 2026-12-25; o modo sem interface já existe (0.26.0); preservar a observação quando houver humanos no habitat |
| U09 | O que fica na frente da câmera some inteiro e liso: árvore com a copa, pedra, cristal e arco; casa aberta com beirada limpa | testado | interface camera grafico | 0.28.1; visto nas telas do dono de 2026-12-25: troncos sem copa, pedras e arco pontilhados, borda serrilhada no vulcão; `veil.gd`; a beirada da casa foi conferida só em imagem |
| U10 | Ovo desenhado com a cor da casca da espécie, e não sempre verde | testado | interface familia | 0.28.1; das mesmas telas; vale na barra de cima, no aviso, no histórico e na árvore da família |

## Processo

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| X01 | Ficha de cada APK comparada com a última instalada | integrado | processo apk | |
| X02 | Registrar e classificar toda ideia | integrado | processo | este arquivo |
| X03 | Ideias entrando sozinhas no VPS, pelo Simon | pesquisa | processo simon infra | o formato daqui já serve; falta ver o repositório do Simon |
| X04 | Etiquetas para banco de grafos ou vetorial | pesquisa | processo somiaa dados | |
| X05 | Testar e observar antes de novos mecanismos | próxima | processo | a 0.10 fica em observação no celular |
| X06 | Separar produzido, integrado, testado e validado | integrado | processo | este arquivo |
| X07 | Continuar o projeto por outro agente (Traycer) | integrado | processo infra | `AGENTS.md` e `ferramentas/` |
| X08 | Guia de arte para qualquer agente seguir a mesma direção | integrado | processo grafico | `docs/arte.md`, v0.1 |
| X09 | Ordem: materiais, desempenho no celular, crescimento, dois por espécie, vínculos, ovos, genes, família | integrado | processo familia | entregas pequenas; não pular a medição no celular |
| X10 | Evolução sem regressão: mudar o visual não tira nada do que já fazem | testado | processo | regra do dono em 2026-12-25; `patrimonio.md` e `test_heritage` |
| X12 | Legado: arquitetura, decisões, experimentos, atlas visual, protocolo de sucessão e centro de estudos de comportamento, com fonte em cada afirmação | integrado | processo legado somiaa | do dono, 2026-12-25; escrito em `legado/`; a prova é a 0.28.0, feita por quem não leu a conversa; especialidades e personas ficam como proposta |

## Moradores humanos e comportamento

Propostas recebidas em 2026-12-28. Começar com um morador local. A segunda pessoa no mesmo habitat é uma etapa posterior.

| Código | Ideia | Estado | Etiquetas | Nota |
|---|---|---|---|---|
| H01 | Um ou dois humanos moram numa casinha do habitat e têm rotina própria | adiada | humanos mundo | começar por uma casa e um morador depois da avaliação da Pandora. Pensar em dormir, cuidar da horta, sentar no riacho e acompanhar nascimentos. Os bichos podem visitar ou descansar por perto |
| H02 | Assumir um morador e devolver o controle à rotina | adiada | humanos interface | primeiro ensaio local com andar, sentar, acariciar, alimentar e brincar. Ao soltar, a pessoa retoma a rotina a partir de onde ficou. Pegar no colo fica para depois |
| H03 | Cada animal reconhece cada pessoa e guarda o que viveu com ela | pesquisa | humanos memoria personalidade | verificar se passa a procurar espontaneamente quem costuma lhe dar atenção, inclusive depois de reabrir o jogo. Registrar acontecimentos importantes no livrinho |
| H04 | Visita privada para duas pessoas, cada uma no próprio celular | adiada | humanos rede dados | retomar depois do ensaio local. Sincronizar posições e ações com um responsável pela simulação e pelo save. Ao sair, o morador volta à rotina. Com os dois aparelhos fechados, considerar o tempo passado ao reabrir |
| H05 | Experimentar o mesmo motor de decisão no habitat e no futuro companheiro físico | pesquisa | comportamento simon somiaa | separar percepção, memória e escolha da animação. Comparar a mesma decisão em simulação sem gráficos e no jogo. Sensores, voz e movimento físico entram numa etapa futura |
| H06 | Investigar a câmera quando o enquadramento revela o lado de fora do cenário | próxima | camera mundos | reproduzir o ângulo dos vídeos e conferir no celular |
| H07 | Verificar os caminhos da Pandora entre carros, paredes e plantas | próxima | pandora movimento | observar o corpo inteiro nas curvas e passagens estreitas, inclusive ao buscar a bola |
| H08 | Suavizar a passagem entre andar, parar, observar e interagir | próxima | pandora animacao | comparar a sequência inteira com atenção às patas apoiadas e à direção do olhar |
| H09 | Um servidor mantém a simulação e o save de um único mundo familiar | adiada | mundos rede dados | depois do ensaio local, mover a simulação antes de abrir convites (H04). O celular desenha a cena. Ao criar ou cuidar juntos de um bicho, ambos veem o mesmo indivíduo e a mesma história |
| H10 | Outro familiar pode ter seu próprio mundo privado | adiada | mundos rede dados | voltar depois de medir o primeiro mundo com duas pessoas. Mesmo aplicativo, outros convites, bichos e save. Pode compartilhar a máquina do primeiro mundo ou rodar em outra |
| H11 | Reduzir o trabalho da simulação quando o mundo fica vazio | pesquisa | comportamento desempenho rede | experimentar avanços de tempo maiores e preservar sono, lembranças e acontecimentos do diário. Medir CPU e memória com o mundo ocupado e vazio |
