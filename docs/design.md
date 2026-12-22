# nestower — design do jogo

Tower defense simplificado para NES, em uma única tela.

## Fluxo de telas

Título "NESTOWER" → fase 1 → ... → última fase.

- Ao concluir uma fase: "FASE CONCLUIDA"; Start começa a próxima.
- Ao concluir a última fase: "VITORIA"; Start volta ao título.
- Ao perder: "DERROTA"; Start repete a mesma fase.

Os textos na tela não têm acentos. O título só aparece ao ligar o jogo e depois da vitória final; da tela de derrota não se volta a ele sem reiniciar o console.

## Fases

São de 1 a 9 fases, cada uma com um mapa e 10 ondas. A quantidade e a ordem dos mapas vêm de `game.config`; hoje são 2 (`corridor`, `run`).

- As vidas seguem de uma fase para a outra. Ao repetir uma fase, voltam ao valor que tinham na entrada.
- Dinheiro, torres e ondas reiniciam a cada fase.
- A vida dos inimigos cresce a cada fase; velocidade e recompensa não mudam.

Vida dos inimigos conforme a posição da fase:

| Fase | Fraco | Resistente |
|---|---|---|
| 1 | 3 | 20 |
| 2 | 4 | 24 |
| 3 | 4 | 28 |
| 4 | 5 | 32 |
| 5 | 5 | 36 |
| 6 | 6 | 40 |

Para mais de 6 fases, acrescente linhas em `ENEMY_HP_LIST`.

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
- As fases, sua ordem (de 1 a 9) e as imagens usadas (em `sprites`) estão em `game.config`. A vida dos inimigos de cada fase segue a mesma ordem, em `ENEMY_HP_LIST` (`include/balance.inc`), que precisa ter ao menos uma linha por fase.

## Regras

- O objetivo é sobreviver às 10 ondas de cada fase, começando com 5 vidas.
- Cada inimigo que chega à base tira 1 vida.
- Start chama a próxima onda, só quando a anterior terminou. O primeiro inimigo surge na hora.
- A fase termina quando a onda 10 acaba com pelo menos 1 vida. A derrota é imediata ao chegar a 0 vidas.
- O dinheiro inicial é 150; só se ganha dinheiro matando inimigos. Somando tudo, uma fase rende até 2380.
- É possível construir e evoluir a qualquer momento. Não há venda.

## Controles

| Situação | Botão | Ação |
|---|---|---|
| Telas de título e de fim | Start | avança |
| Partida | Direcional | move o seletor para o espaço de torre mais próximo naquela direção |
| Partida | A | em espaço vazio, abre o menu de construção; sobre uma torre, o de evolução |
| Partida | Start | chama a próxima onda |
| Menu de construção | Direcional | percorre as quatro torres |
| Menus | A | confirma e fecha |
| Menus | B | fecha sem comprar |

- O seletor são quatro cantos em volta do espaço.
- Os menus ocupam uma linha do HUD e o jogo não para.
- Opção sem dinheiro suficiente aparece apagada, e A não faz nada.

## Torres

Desenhadas no fundo (não são sprites), a partir de uma imagem escolhida na compilação (`make TOWERS=arquivo.png`; o padrão é `assets/sprites/towers-001.png`), convertida por `tools/gen_towers.py` em `build/towers.chr`: uma grade de 48×64 px em que as linhas são os tipos (metralhadora, canhão, atiradora, congeladora) e as colunas são os níveis 1 a 3. O preto da imagem é o contorno, assim como as áreas transparentes: a torre fica sobre fundo preto; além do preto, cada linha usa até 3 cores. O desenho identifica o nível.

| Torre | Custo | Intervalo | Alvos | Ideal contra |
|---|---|---|---|---|
| Metralhadora | 50 | 0,15 s (9 quadros) | um | inimigos frágeis |
| Canhão | 100 | 2,5 s (150 quadros) | área | grupos |
| Atiradora | 125 | 3 s (180 quadros) | um | inimigos resistentes |
| Congeladora | 75 | 1 s (60 quadros) | área | retardar grupos |

- Todas têm alcance de 40 px.
- A torre mira o inimigo mais avançado no caminho dentro do alcance, medido entre os centros.
- Ela atira assim que há um alvo e o intervalo já passou.
- Canhão e congeladora atingem todos a até 24 px do alvo no momento do impacto, mesmo fora do alcance.
- A congeladora não causa dano. O inimigo atingido anda à metade da velocidade e fica vazado. O efeito não se acumula: um novo tiro só prolonga a lentidão.

## Evolução das torres

Cada torre tem 3 níveis, e cada evolução custa o preço da torre.

| Torre | O que melhora | Nível 1 | Nível 2 | Nível 3 |
|---|---|---|---|---|
| Metralhadora | dano | 1 | 2 | 3 |
| Canhão | dano | 10 | 16 | 24 |
| Atiradora | dano | 30 | 45 | 60 |
| Congeladora | duração da lentidão | 2 s | 3 s | 4 s |

- No nível 3, o menu mostra "NIVEL MAXIMO".
- Vale o nível da torre no momento do impacto.
- As torres e seus níveis são removidos a cada fase.

## Projéteis

- Perseguem o alvo em linha direta, a 240 px/s (4 px por quadro), e sempre acertam.
- Se o alvo morrer antes, o projétil desaparece.
- Há no máximo um projétil por torre.

## Inimigos

Sprites quadrados de 8×8 em duas cores.

| Inimigo | Vida | Velocidade | Recompensa |
|---|---|---|---|
| Fraco | ver Fases | 40 px/s | 5 |
| Resistente | ver Fases | 20 px/s | 15 |

## Ondas

| Onda | Fracos | Resistentes |
|---|---|---|
| 1 | 8 | 0 |
| 2 | 12 | 0 |
| 3 | 8 | 3 |
| 4 | 10 | 6 |
| 5 | 15 | 10 |
| 6 | 15 | 12 |
| 7 | 20 | 12 |
| 8 | 20 | 15 |
| 9 | 25 | 18 |
| 10 | 25 | 20 |

- Surge um inimigo por segundo, com os tipos intercalados nas ondas mistas.
- Há no máximo 12 inimigos vivos; o surgimento espera quando o limite é atingido.
- Inimigo que chega à base não rende dinheiro.

## HUD

- Linha de status: `LIFE: ♥♥♥♥♥  $0150  LEVEL 1-3`, com um coração por vida, o dinheiro e `fase-onda`. Entre ondas, mostra a próxima.
- O coração é arte própria de 8×8, rosa com brilho e sombra, desenhado com sprites.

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
- Os sprites (inimigos, projéteis, seletor e coração) são configurados em `include/palettes.inc`.
- Uma opção sem dinheiro aparece na cor mais escura da torre (cinza, se ela tiver até 2 cores).

## Requisitos técnicos

- Quando houver mais de 8 sprites em uma linha, alternar a prioridade na OAM a cada quadro.
- Manter os valores de balanceamento desta página em um único arquivo de código: `include/balance.inc`.
- Sprites em uso: no máximo 12 inimigos, 10 projéteis, 4 do seletor e 5 corações. Torres, caminho, base e HUD são fundo.
- Limites do código: até 127 inimigos por onda, até 19 ondas (HUD) e vida de inimigo até 255.

## Balanceamento a validar

Os valores são iniciais e ainda precisam ser confirmados jogando:

- Evoluir o canhão e a atiradora soma menos dano que construir outra torre igual pelo mesmo preço.
- O dano real da metralhadora é limitado pelo tempo de voo do projétil, pois há um projétil por torre.
- Não há chefes; a atiradora serve contra os inimigos resistentes.
- As ondas 6 a 10 rendem bastante dinheiro, o que pode deixar o fim das fases fácil.
- Nas últimas posições da ordem, um mapa de caminho curto combina com inimigos resistentes e pode ficar difícil demais.

## Fora do escopo

Pontuação, venda de torres, salvamento, som e pausa.
