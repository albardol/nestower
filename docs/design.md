# nestower — design do jogo

Tower defense simplificado para NES, em uma única tela.

## Fluxo de telas

Título "NESTOWER" → fase 1 → ... → última fase.

- Ao concluir uma fase: "LEVEL CLEAR" por 2 s, sem botão, e depois a abertura da próxima.
- Ao concluir a última fase: "VICTORY"; Start volta ao título.
- Ao perder: "GAME OVER"; Start repete a mesma fase.

Todos os textos na tela são em inglês ("PRESS START" no título, na abertura de fase, em "GAME OVER" e em "VICTORY"). O título só aparece ao ligar o jogo e depois da vitória final; da tela de derrota não se volta a ele sem reiniciar o console. A tela de senha é aberta a partir do título. "PRESS START" sempre pisca: 32 quadros aceso e 32 apagado, começando aceso; o Start vale a qualquer momento.

## Tela de título

Castelo à noite, com o nome "NESTOWER" em blocos, nuvens e lua; abaixo, o recorde, "PRESS START" e "SELECT: PASSWORD". São duas imagens de 256×240 em `assets/sprites/`, indicadas em `sprites` no `game.config`:

- `title-background.png` (fundo): até 3 cores além do preto por área de 16×16, 4 combinações no total e 142 tiles diferentes. As linhas 22, 24 e 26 (de 8 px) ficam pretas, para os textos.
- `title-sprites.png` (bandeiras, estandartes, portão, janelas e lua; o resto é transparente): até 64 sprites, 8 por linha, 3 cores por sprite e 61 tiles diferentes.

Com avisos de cheat, eles ocupam o lugar das nuvens, da lua e da bandeira central.

## Fases

São 24 fases, cada uma com um mapa, um multiplicador de vida (`life_percent`) e sua própria lista de ondas, tudo em `game.config` (que aceita de 1 a 25). A 24ª é a última.

- As vidas seguem de uma fase para a outra. Ao repetir uma fase, voltam ao valor que tinham na entrada.
- Concluir uma fase com o dragão (6, 12, 18 e 24) devolve 1 vida perdida, sem passar das vidas iniciais (`start.lives`). Na 24ª, a vida recuperada também entra no bônus de pontos.
- Dinheiro, torres e ondas reiniciam a cada fase.
- `life_percent` multiplica a vida de todos os inimigos, inclusive o dragão; defesa, velocidade e recompensa não mudam.

Ordem atual. A porcentagem compensa o comprimento do caminho e o desenho do mapa, então não cresce de forma regular:

| Fase | Mapa | Caminho | Vida dos inimigos |
|---|---|---|---|
| 1 | `short-s` | 608 px | 135% |
| 2 | `zigzag` | 880 px | 140% |
| 3 | `long-climb` | 928 px | 195% |
| 4 | `watchtower` | 864 px | 140% |
| 5 | `castle` | 1040 px | 160% |
| 6 | `fish-hook` | 816 px | 190% |
| 7 | `columns` | 944 px | 100% |
| 8 | `stairway` | 976 px | 240% |
| 9 | `big-key` | 848 px | 170% |
| 10 | `chimney` | 1040 px | 160% |
| 11 | `swan` | 800 px | 205% |
| 12 | `snail` | 1328 px | 245% |
| 13 | `anchor` | 896 px | 245% |
| 14 | `pipeline` | 832 px | 225% |
| 15 | `trident` | 992 px | 255% |
| 16 | `bridge` | 768 px | 160% |
| 17 | `lighthouse` | 912 px | 265% |
| 18 | `elbow` | 752 px | 230% |
| 19 | `crane` | 880 px | 150% |
| 20 | `bull-horns` | 752 px | 300% |
| 21 | `serpent` | 704 px | 250% |
| 22 | `harbor` | 784 px | 270% |
| 23 | `goblet` | 784 px | 180% |
| 24 | `double-u` | 704 px | 205% |

## Mapas

Cada fase é um arquivo `.map` em `assets/maps/`, com uma grade de 16×12 blocos de 16×16 px abaixo do HUD:

| Símbolo | Significado |
|---|---|
| `#` | caminho |
| `B` | base, no fim do caminho |
| `o` | espaço de torre |
| `.` | área livre |
| `:` | bloco vazio, preto e sem interação |

- O caminho começa no único `#` da borda esquerda e termina em `B`.
- Ele não pode se ramificar, e dois trechos paralelos precisam de pelo menos um bloco entre si.
- São exatamente 10 espaços de torre e no máximo 32 trechos retos.
- As fases, sua ordem (de 1 a 24) e as imagens usadas (em `sprites`) estão em `game.config`.

## Regras

- O objetivo é sobreviver a todas as ondas de cada fase, começando com 5 vidas.
- Cada inimigo que chega à base tira 1 vida. O dragão tira todas: é derrota imediata.
- As ondas começam sozinhas: a primeira 3 s depois do começo da fase, e cada uma das seguintes 3 s depois do fim da anterior (`start.wave_delay` em `game.config`, até 4,25 s).
- A fase termina quando a última onda acaba com pelo menos 1 vida. A derrota é imediata ao chegar a 0 vidas.
- O dinheiro inicial é 225; só se ganha dinheiro matando inimigos. Com a composição atual, uma fase rende de 1825 a 2018, contando o inicial.
- É possível construir e evoluir a qualquer momento. É possível vender uma torre (veja "Venda de torres").

## Abertura de fase

Antes de cada fase, inclusive ao repetir ou entrar por senha, uma tela mostra o número, o nome, "PRESS START" e a senha da fase. A partida e a contagem da primeira onda só começam com o Start. O nome vem do arquivo do mapa: `fish-hook.map` aparece como "FISH HOOK" (até 28 letras, números e hífens).

## Pontuação

- Cada inimigo morto por uma torre dá pontos; o que chega à base não dá. Ao concluir uma fase, cada vida restante vale um bônus, inclusive na última.
- Valores em `score`, no `game.config` (0 a 9999): esqueleto 10, morcego 15, slime 5, cavaleiro 30, dragão 500 e 200 por vida.
- São 6 dígitos, até 999999.
- Ao repetir a fase, a pontuação volta ao valor que tinha na entrada. A senha não a guarda: entrar por senha começa do zero.
- "GAME OVER" e "VICTORY" mostram a pontuação e o recorde; o título mostra o recorde.
- O recorde é atualizado no "GAME OVER" e no "VICTORY", sobrevive ao botão Reset e se perde ao desligar o console.

## Senha

Não há salvamento: a senha permite continuar depois de desligar o console.

- Guarda a fase e as vidas. Dinheiro e torres já reiniciam a cada fase.
- São 4 consoantes (`BCDFGHJKLMNPQRST`). Dois códigos diferem em pelo menos 2 letras, então errar uma não leva a outra fase. Não mudam quando o `game.config` muda.
- A tela de abertura mostra a senha da fase que vai começar, com as vidas atuais. "GAME OVER" não mostra senha; ao repetir, ela aparece na abertura.
- No título, Select abre a tela "ENTER PASSWORD". Cima e baixo trocam a letra, esquerda e direita mudam de posição, Start confirma e B volta ao título.
- Senha inválida mostra "WRONG PASSWORD" e a tela continua aberta.

## Controles

| Situação | Botão | Ação |
|---|---|---|
| Título, "GAME OVER" e "VICTORY" | Start | avança |
| Abertura de fase | Start | começa a partida |
| Título | Select | abre a tela de senha |
| Partida | Direcional | move o seletor para o espaço de torre mais próximo naquela direção |
| Partida | Start | pausa e continua |
| Partida | Select | liga e desliga o 2x |
| Partida | A | em espaço vazio, abre o menu de construção; sobre uma torre, o de evolução e venda |
| Menu de construção | Direcional | percorre as quatro torres |
| Menu da torre | Direcional | alterna entre evoluir e vender |
| Menus | A | confirma e fecha |
| Menus | B | fecha sem comprar nem vender |

- O seletor são quatro cantos em volta do espaço.
- Com um menu aberto, um anel de 12 pontos mostra o alcance: da torre escolhida, no menu de construção, ou da torre do espaço, no nível atual. O raio vem de `towers` em `game.config`; pontos fora da tela não aparecem, e o anel some na pausa.
- Os menus ocupam uma linha do HUD e o jogo não para. Mostram o nome em inglês (ARCHER, BOMBARD, BALLISTA, FROST ORB) e o preço, sem ícone.
- Opção sem dinheiro suficiente aparece apagada, e A não faz nada.

## Pausa

- Start pausa a partida e aperta-se de novo para continuar.
- Pausado, tudo congela e os outros botões não fazem nada: não dá para mover o seletor, construir, evoluir nem vender.
- "PAUSED" aparece na linha do menu. Um menu aberto fica escondido e volta como estava.

## Velocidade 2x

- Select alterna entre 1x e 2x durante a partida, inclusive com um menu aberto; na pausa não faz nada.
- Em 2x, ondas, inimigos, torres e projéteis dão dois passos por quadro. O seletor e os menus não mudam, assim como dano, recompensa e pontuação.
- A escolha vale entre fases e tentativas; um jogo novo, pelo título ou por senha, começa em 1x.
- "2X" aparece no fim da linha do menu.

## Música

- "Castle Siege" (`assets/sounds/castle-siege.txt`) toca em loop só durante a partida e recomeça a cada fase ou tentativa.
- A pausa silencia a música, que continua do mesmo ponto. O 2x não muda o andamento.
- Título, senha, abertura de fase, "LEVEL CLEAR", "GAME OVER" e "VICTORY" são silenciosos.

## Efeitos sonoros

| Evento | Arquivo em `assets/sounds/` |
|---|---|
| Torre construída | `sfx-tower-build.txt` |
| Torre evoluída | `sfx-tower-upgrade.txt` |
| Torre vendida | `sfx-tower-sell.txt` |
| Dragão surge | `sfx-dragon-arrival.txt` |
| Vida perdida | `sfx-life-lost.txt` |
| Tela "VICTORY" | `jingle-victory.txt` |

- Os efeitos usam o pulso 2 e o ruído; a melodia e o baixo não param. O jingle usa os dois pulsos.
- Construir, evoluir e vender soam igual hoje, em arquivos separados para poderem mudar; um interrompe o outro.
- No mesmo canal, a prioridade é: jingle, vida perdida, dragão, ações nas torres.
- O início de onda não tem som, porque cansava.
- O efeito termina mesmo se a tela mudar (a última vida soa em "GAME OVER"). A pausa o corta. O 2x não muda a velocidade dele.
- Efeitos e jingles soam uma oitava acima do nome da nota; o conversor faz esse ajuste, que não se aplica à música.

## Cheats

Códigos secretos digitados na tela de senha. Cada um liga o cheat e, digitado de novo, desliga; a tela volta ao título, que mostra, no alto, "... ON" para os ligados e "... OFF" para o recém-desligado.

| Código | Nome na tela | Efeito |
|---|---|---|
| `GLDD` | ROYAL TREASURE | o ouro fica sempre em 9999 |
| `BLDR` | MASTER BUILDERS | a torre nasce no nível 3 pelo preço de construção e é vendida como nível 1 |
| `NGHT` | NIGHTMARE MODE | todos os inimigos, inclusive o dragão, têm o dobro de vida; os pontos valem 50% a mais |

- Podem ser combinados e valem entre fases e tentativas, até a "VICTORY", o Reset ou o desligamento.
- Com ROYAL TREASURE ou MASTER BUILDERS, o recorde não é atualizado. Só com NIGHTMARE MODE, é.
- Em um simulador fora do emulador, as 24 fases foram vencidas no NIGHTMARE MODE, perdendo 1 vida em cada uma das fases 21, 22 e 24.

## Torres

Desenhadas no fundo (não são sprites), a partir de uma imagem escolhida na compilação (`make TOWERS=arquivo.png`; o padrão é `assets/sprites/towers.png`), convertida por `tools/gen_towers.py` em `build/towers.chr`: uma grade de 48×64 px em que as linhas são os tipos (arqueiro, bombarda, balista, orbe de gelo) e as colunas são os níveis 1 a 3. O preto da imagem é o contorno, assim como as áreas transparentes: a torre fica sobre fundo preto; além do preto, cada linha usa até 3 cores. A arte é de castelo, sobre o tijolo do mapa, e cada nível tem um desenho próprio: arqueiros (vigia de madeira, torreão, torre coberta), bombardas (em carreta, reforçada, de dois canos), bestas (em tripé, com rodas, blindada) e magia (orbe no altar, orbe maior em garras, pináculo). No menu, os tipos aparecem como ARCHER, BOMBARD, BALLISTA e FROST ORB; no `game.config`, como `archer`, `bombard`, `ballista` e `frost_orb`.

| Torre | Custo | Intervalo | Alvos | Ideal contra |
|---|---|---|---|---|
| Arqueiro | 50 | 0,15 s (9 quadros) | um | inimigos frágeis |
| Bombarda | 75 | 2 s (120 quadros) | área | grupos |
| Balista | 100 | 2 s (120 quadros) | um | inimigos resistentes |
| Orbe de gelo | 75 | 1 s (60 quadros) | área | retardar grupos |

- Custo, dano, intervalo, alcance e área vêm de `towers` em `game.config` (`archer`, `bombard`, `ballista`, `frost_orb`, na ordem da tabela). O alcance tem um valor por nível: hoje a balista tem 50, 54 e 58 px e as demais, 40, 44 e 48 px.
- A torre mira o inimigo mais avançado no caminho dentro do alcance, medido entre os centros. A bombarda ignora o morcego, que voa e não é atingido nem pela área; o orbe de gelo ignora o dragão, que é imune à lentidão.
- Ela atira assim que há um alvo e o intervalo já passou.
- Bombarda e orbe de gelo atingem todos a até 24 px do alvo no momento do impacto, mesmo fora do alcance.
- O orbe de gelo não causa dano. O inimigo atingido anda à metade da velocidade e fica vazado. O efeito não se acumula: um novo tiro só prolonga a lentidão.

## Evolução das torres

Cada torre tem 3 níveis, e cada evolução custa o preço da torre.

| Torre | O que melhora | Nível 1 | Nível 2 | Nível 3 |
|---|---|---|---|---|
| Arqueiro | dano | 8 | 12 | 16 |
| Bombarda | dano | 180 | 300 | 450 |
| Balista | dano | 400 | 700 | 1000 |
| Orbe de gelo | duração da lentidão | 2 s | 3 s | 4 s |

- No nível 3, o menu mostra "MAX LEVEL".
- Vale o nível da torre no momento do impacto.
- As torres e seus níveis são removidos a cada fase.

## Venda de torres

- No menu da torre, o direcional alterna entre `UPGRADE LEVEL N` (ou `MAX LEVEL`) e `SELL`, com o valor ao lado. O menu sempre abre na evolução, e A em `SELL` vende sem pedir confirmação.
- O valor é um percentual do total pago (construção e evoluções), arredondado para baixo: `start.sell_percent` em `game.config`, de 0 a 100 (hoje 50).
- O espaço volta a ficar vazio e o projétil em voo daquela torre desaparece.

## Projéteis

- Perseguem o alvo em linha direta, a 240 px/s (4 px por quadro), e sempre acertam.
- Se o alvo morrer antes, o projétil desaparece.
- Há no máximo um projétil por torre.

## Inimigos

Os inimigos vêm de uma folha (`sprites.enemies` em `game.config`) com uma linha por tipo, na ordem da tabela abaixo, e 2 quadros de 16×16 por linha, em qualquer ampliação inteira (32×80 px ou um múltiplo). Esqueleto e morcego são obrigatórios. Nos demais, enquanto o quadro 2 estiver vazio, o jogo ignora a linha e desenha um quadrado colorido: 8×8, e o dragão 16×16.

- O inimigo desenhado alterna os quadros a cada 4 px andados e é espelhado quando anda para a esquerda.
- O slime usa só o 8×8 de cima, à esquerda, de cada quadro (1 sprite); os demais usam 16×16 (4 sprites).
- Todos os desenhados dividem uma paleta: a folha usa no máximo 3 cores, contando o preto. Transparente não conta.

| Inimigo | `game.config` | Cor | Vida | Defesa | Velocidade | Recompensa | Surge a cada |
|---|---|---|---|---|---|---|---|
| Esqueleto | `skeleton` | da imagem | 120 | 10% | 30 px/s | 6 | 1 s |
| Morcego | `bat` | da imagem | 60 | 0% | 60 px/s | 5 | 1 s |
| Slime | `slime` | da imagem | 30 | 0% | 30 px/s | 1 | 0,25 s |
| Cavaleiro | `knight` | da imagem | 350 | 50% | 18 px/s | 16 | 1 s |
| Dragão | `dragon` | roxo | 5000 | 30% | 12 px/s | 130 | 1 s |

- A defesa reduz o dano de cada tiro em porcentagem.
- O inimigo lento muda de cor, se for desenhado, ou fica vazado, se for um quadrado.

## Ondas

Cada fase tem um roteiro próprio, com tamanho e composição que variam de onda para onda: há ondas de um só tipo, mistas, de respiro e de pico. As contagens estão em `game.config`. O dragão aparece só a cada 6 fases.

| Fase | Roteiro | Ondas | Dragão |
|---|---|---|---|
| 1 | Original | 10 |  |
| 2 | Duas frentes | 10 |  |
| 3 | Formigueiro | 10 |  |
| 4 | Muralha | 10 |  |
| 5 | Escalada | 10 |  |
| 6 | Céu fechado | 10 | última onda |
| 7 | Aríete cedo | 10 |  |
| 8 | Marés | 9 |  |
| 9 | Alternância | 10 |  |
| 10 | Cerco longo | 12 |  |
| 11 | Poucas e grandes | 7 |  |
| 12 | Gotejamento | 12 | última onda |
| 13 | Invasão aérea | 10 |  |
| 14 | Infantaria | 10 |  |
| 15 | Praga | 9 |  |
| 16 | Guarda real | 10 |  |
| 17 | Três atos | 9 |  |
| 18 | Surpresas | 10 | última onda |
| 19 | Pinça | 10 |  |
| 20 | Avalanche | 8 |  |
| 21 | Falsa calma | 10 |  |
| 22 | Dois picos | 9 |  |
| 23 | Colossos | 10 |  |
| 24 | Juízo final | 11 | última onda |

- O ouro total de cada fase é parecido; o que muda é a distribuição entre as ondas.
- O slime tem no máximo 40 por onda.
- Cada tipo surge no próprio intervalo, ao mesmo tempo que os outros.
- Há no máximo 16 inimigos vivos; o surgimento espera quando o limite é atingido.
- Inimigo que chega à base não rende dinheiro.

## HUD

- Linha de status: `▮▮▮▮▮  $0150  001250   1-3`, com a barra de vida, o dinheiro, a pontuação e `fase-onda`, sem rótulos. Entre ondas, mostra a próxima.
- A barra tem 5 segmentos de 8×8 desenhados no fundo, um por vida: cheio em laranja e perdido em cinza, na paleta do HUD.

## Cores

O fundo usa as 4 paletas do NES, cada uma com 3 cores além do preto.

| Paleta | Uso | De onde vêm as cores |
|---|---|---|
| 0 e 1 | torres | imagem das torres (`make TOWERS=arquivo.png`), com até 3 cores por torre |
| 2 | fundo do mapa, caminho e base | folha de cenário (`make TILES=arquivo.png`) |
| 3 | HUD e telas de texto | `include/palettes.inc` |

As 8 paletas (4 de fundo e 4 de sprite) e a paleta usada por cada torre estão listadas em `include/palettes.inc`. As que vêm das imagens aparecem como nomes `IMG_*`, que podem ser trocados por valores fixos.

- As cores das imagens são convertidas para os códigos do NES em `tools/nes_colors.py`: algumas têm código escolhido à mão (`OVERRIDES`) e as demais viram a mais parecida.
- A folha de cenário tem blocos de 16×16 lado a lado, na ordem fundo (`.`), caminho (`#`), base (`B`) e espaço de torre (`o`), em qualquer ampliação inteira (64×16 px ou um múltiplo), iguais em todas as fases, com até 3 cores além do preto. Sem o terceiro bloco, a base é desenhada pelo gerador; sem o quarto, o espaço de torre é preto. O padrão é `assets/sprites/tiles.png`.
- Nas torres, o preto da imagem é o contorno e cada torre usa até 3 outras cores. Somando as quatro, há no máximo 2 combinações diferentes.
- O desenho atual das torres já traz o tijolo atrás delas, com as cores do cenário. O espaço de torre vazio usa o quarto bloco da folha; o bloco `:` é preto.
- Os sprites (inimigos, projéteis e seletor) são configurados em `include/palettes.inc`.
- O menu usa a mesma paleta e cor da linha de status; uma opção sem dinheiro aparece em cinza (`DIM_COLOR`).

## Requisitos técnicos

- Quando houver mais de 8 sprites em uma linha, alternar a prioridade na OAM a cada quadro.
- Os valores de balanceamento ficam só em `game.config`; `tools/gen_balance.py` gera deles `balance.inc`, `waves.inc` e `combat.inc` em `build/`.
- Sprites em uso: no máximo 16 inimigos (esqueleto, morcego, cavaleiro e dragão usam 4 sprites cada; o slime, 1; se passar de 64, os excedentes piscam), 10 projéteis, 4 do seletor e 12 do anel de alcance (o primeiro a sumir se faltar espaço). Torres, caminho, base e HUD são fundo.
- Cada fase ocupa na ROM uma grade de 16×12 blocos e os atributos (256 bytes); a tela é montada ao carregar, com a renderização desligada.
- Limites: 1 a 25 fases, 1 a 19 ondas por fase, até 255 inimigos de cada tipo por onda, vida até 65535, velocidade até 60 px/s e dinheiro até 9999.

## Balanceamento a validar

Os valores são iniciais e ainda precisam ser confirmados jogando:

- Os valores foram ajustados com uma simulação fora do emulador, com compras automáticas; falta confirmar jogando.
- Evoluir uma torre soma menos dano que construir outra igual pelo mesmo preço; compensa quando o espaço é bom ou quando faltam espaços.
- Só o arqueiro não deve bastar para vencer. Uma boa mistura de torres ainda vence sem perder vida na simulação.
- Começar só com balista tende a perder nas primeiras ondas.
- O desempenho com muitos inimigos e torres ao mesmo tempo.
- A ordem das fases e o `life_percent` de cada uma.
- A duração: com 7 a 12 ondas por fase, as 24 somam várias horas.

## Fora do escopo

Salvamento (há senha).
