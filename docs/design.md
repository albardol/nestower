# nestower — design do jogo

Tower defense simplificado para NES, em uma única tela.

## Fluxo de telas

Título "NESTOWER" → fase 1 → ... → última fase.

- Ao concluir uma fase: "LEVEL CLEAR"; Start começa a próxima.
- Ao concluir a última fase: "VICTORY"; Start volta ao título.
- Ao perder: "GAME OVER"; Start repete a mesma fase.

Todos os textos na tela são em inglês ("PRESS START" nas telas de título e de fim). O título só aparece ao ligar o jogo e depois da vitória final; da tela de derrota não se volta a ele sem reiniciar o console.

## Fases

São de 1 a 9 fases, cada uma com um mapa, um multiplicador de vida (`life_percent`) e sua própria lista de ondas, tudo em `game.config`. Hoje são 2: `run` (100%) e `corridor` (130%).

- As vidas seguem de uma fase para a outra. Ao repetir uma fase, voltam ao valor que tinham na entrada.
- Dinheiro, torres e ondas reiniciam a cada fase.
- `life_percent` multiplica a vida de todos os inimigos, inclusive o chefe; defesa, velocidade e recompensa não mudam.

Mapas disponíveis em `assets/maps/`:

| Mapa | Formato | Comprimento do caminho |
|---|---|---|
| `spiral.map` | caracol horário | 1408 px |
| `snail.map` | caracol anti-horário | 1328 px |
| `vertical-corridor.map` | zigue-zague vertical | 944 px |
| `corridor.map` | zigue-zague horizontal | 880 px |
| `w-level.map` | U duplo | 704 px |
| `run.map` | S curto | 608 px |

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
- As fases, sua ordem (de 1 a 9) e as imagens usadas (em `sprites`) estão em `game.config`.

## Regras

- O objetivo é sobreviver a todas as ondas de cada fase, começando com 5 vidas.
- Cada inimigo que chega à base tira 1 vida. O chefe tira todas: é derrota imediata.
- As ondas começam sozinhas: a primeira 3 s depois do começo da fase, e cada uma das seguintes 3 s depois do fim da anterior (`start.wave_delay` em `game.config`, até 4,25 s).
- A fase termina quando a última onda acaba com pelo menos 1 vida. A derrota é imediata ao chegar a 0 vidas.
- O dinheiro inicial é 150; só se ganha dinheiro matando inimigos. Com a composição atual, uma fase rende até 2568.
- É possível construir e evoluir a qualquer momento. É possível vender uma torre (veja "Venda de torres").

## Controles

| Situação | Botão | Ação |
|---|---|---|
| Telas de título e de fim | Start | avança |
| Partida | Direcional | move o seletor para o espaço de torre mais próximo naquela direção |
| Partida | A | em espaço vazio, abre o menu de construção; sobre uma torre, o de evolução e venda |
| Menu de construção | Direcional | percorre as quatro torres |
| Menu da torre | Direcional | alterna entre evoluir e vender |
| Menus | A | confirma e fecha |
| Menus | B | fecha sem comprar nem vender |

- O seletor são quatro cantos em volta do espaço.
- Os menus ocupam uma linha do HUD e o jogo não para. Mostram o nome em inglês (GATLING, CANNON, SNIPER, FROST) e o preço, sem ícone.
- Opção sem dinheiro suficiente aparece apagada, e A não faz nada.

## Torres

Desenhadas no fundo (não são sprites), a partir de uma imagem escolhida na compilação (`make TOWERS=arquivo.png`; o padrão é `assets/sprites/towers-001.png`), convertida por `tools/gen_towers.py` em `build/towers.chr`: uma grade de 48×64 px em que as linhas são os tipos (metralhadora, canhão, atiradora, congeladora) e as colunas são os níveis 1 a 3. O preto da imagem é o contorno, assim como as áreas transparentes: a torre fica sobre fundo preto; além do preto, cada linha usa até 3 cores. O desenho identifica o nível.

| Torre | Custo | Intervalo | Alvos | Ideal contra |
|---|---|---|---|---|
| Metralhadora | 50 | 0,15 s (9 quadros) | um | inimigos frágeis |
| Canhão | 100 | 2,5 s (150 quadros) | área | grupos |
| Atiradora | 125 | 3 s (180 quadros) | um | inimigos resistentes |
| Congeladora | 75 | 1 s (60 quadros) | área | retardar grupos |

- Custo, dano, intervalo, alcance e área vêm de `towers` em `game.config` (`gatling`, `cannon`, `sniper`, `frost`, na ordem da tabela). Hoje todas têm alcance de 40 px.
- A torre mira o inimigo mais avançado no caminho dentro do alcance, medido entre os centros. O canhão ignora o drone, que voa e não é atingido nem pela área; a congeladora ignora o chefe, que é imune à lentidão.
- Ela atira assim que há um alvo e o intervalo já passou.
- Canhão e congeladora atingem todos a até 24 px do alvo no momento do impacto, mesmo fora do alcance.
- A congeladora não causa dano. O inimigo atingido anda à metade da velocidade e fica vazado. O efeito não se acumula: um novo tiro só prolonga a lentidão.

## Evolução das torres

Cada torre tem 3 níveis, e cada evolução custa o preço da torre.

| Torre | O que melhora | Nível 1 | Nível 2 | Nível 3 |
|---|---|---|---|---|
| Metralhadora | dano | 10 | 20 | 30 |
| Canhão | dano | 100 | 160 | 240 |
| Atiradora | dano | 300 | 450 | 600 |
| Congeladora | duração da lentidão | 2 s | 3 s | 4 s |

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

Os inimigos vêm de uma folha (`sprites.enemies` em `game.config`) com uma linha por tipo, na ordem da tabela abaixo, e 2 quadros de 16×16 por linha, em qualquer ampliação inteira (32×80 px ou um múltiplo). Soldado e drone são obrigatórios. Nos demais, enquanto o quadro 2 estiver vazio, o jogo ignora a linha e desenha um quadrado colorido: 8×8, e o chefe 16×16.

- O inimigo desenhado alterna os quadros a cada 4 px andados e é espelhado quando anda para a esquerda.
- O enxame usa só o 8×8 de cima, à esquerda, de cada quadro (1 sprite); os demais usam 16×16 (4 sprites).
- Todos os desenhados dividem uma paleta: a folha usa no máximo 3 cores, contando o preto. Transparente não conta.

| Inimigo | `game.config` | Cor | Vida | Defesa | Velocidade | Recompensa | Surge a cada |
|---|---|---|---|---|---|---|---|
| Soldado | `soldier` | da imagem | 120 | 10% | 30 px/s | 10 | 1 s |
| Drone | `drone` | da imagem | 60 | 0% | 60 px/s | 8 | 1 s |
| Enxame | `swarm` | da imagem | 30 | 0% | 30 px/s | 2 | 0,25 s |
| Blindado | `armored` | da imagem | 350 | 50% | 18 px/s | 25 | 1 s |
| Chefe | `boss` | roxo | 3000 | 30% | 12 px/s | 200 | 1 s |

- A defesa reduz o dano de cada tiro em porcentagem.
- O inimigo lento muda de cor, se for desenhado, ou fica vazado, se for um quadrado.

## Ondas

Composição atual, igual nas duas fases:

| Onda | Soldado | Drone | Enxame | Blindado | Chefe |
|---|---|---|---|---|---|
| 1 | 8 | | | | |
| 2 | 12 | | | | |
| 3 | 8 | 4 | | | |
| 4 | 6 | | 16 | | |
| 5 | 10 | | | 3 | |
| 6 | 10 | 8 | | 3 | |
| 7 | 8 | | 30 | 4 | |
| 8 | 15 | 10 | | 6 | |
| 9 | 15 | 10 | 30 | 8 | |
| 10 | 10 | | 20 | 6 | 1 |

- Cada tipo surge no próprio intervalo, ao mesmo tempo que os outros.
- Há no máximo 16 inimigos vivos; o surgimento espera quando o limite é atingido.
- Inimigo que chega à base não rende dinheiro.

## HUD

- Linha de status: `LIFE: ▮▮▮▮▮  $0150  LEVEL 1-3`, com a barra de vida, o dinheiro e `fase-onda`. Entre ondas, mostra a próxima.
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
- A folha de cenário tem blocos de 16×16 lado a lado, na ordem fundo (`.`), caminho (`#`), base (`B`) e espaço de torre (`o`), em qualquer ampliação inteira (64×16 px ou um múltiplo), iguais em todas as fases, com até 3 cores além do preto. Sem o terceiro bloco, a base é desenhada pelo gerador; sem o quarto, o espaço de torre é preto. O padrão é `assets/sprites/tiles-003.png`.
- Nas torres, o preto da imagem é o contorno e cada torre usa até 3 outras cores. Somando as quatro, há no máximo 2 combinações diferentes.
- O desenho atual das torres já traz o tijolo atrás delas, com as cores do cenário. O espaço de torre vazio usa o quarto bloco da folha; o bloco `:` é preto.
- Os sprites (inimigos, projéteis e seletor) são configurados em `include/palettes.inc`.
- O menu usa a mesma paleta e cor do "LIFE"; uma opção sem dinheiro aparece em cinza (`DIM_COLOR`).

## Requisitos técnicos

- Quando houver mais de 8 sprites em uma linha, alternar a prioridade na OAM a cada quadro.
- Os valores de balanceamento ficam só em `game.config`; `tools/gen_balance.py` gera deles `balance.inc`, `waves.inc` e `combat.inc` em `build/`.
- Sprites em uso: no máximo 16 inimigos (soldado, drone, blindado e chefe usam 4 sprites cada; o enxame, 1; se passar de 64, os excedentes piscam), 10 projéteis e 4 do seletor. Torres, caminho, base e HUD são fundo.
- Limites: 1 a 19 ondas por fase, até 255 inimigos de cada tipo por onda, vida até 65535, velocidade até 60 px/s e dinheiro até 9999.

## Balanceamento a validar

Os valores são iniciais e ainda precisam ser confirmados jogando:

- Evoluir o canhão e a atiradora soma menos dano que construir outra torre igual pelo mesmo preço.
- O dano real da metralhadora é limitado pelo tempo de voo do projétil, pois há um projétil por torre.
- A vida do chefe contra o dano possível até o fim do caminho.
- O desempenho com muitos inimigos e torres ao mesmo tempo.
- As ondas 6 a 10 rendem bastante dinheiro, o que pode deixar o fim das fases fácil.
- Nas últimas posições da ordem, um mapa de caminho curto combina com inimigos resistentes e pode ficar difícil demais.

## Fora do escopo

Pontuação, salvamento, som e pausa.
