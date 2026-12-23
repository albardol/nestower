; Todas as paletas do jogo. Edite e rode `make`.
; Cores do NES: $00 a $3F (não use $0D). Cada paleta tem 3 cores: 1, 2, 3.
;
; Os nomes IMG_* são gerados a partir das imagens (TOWERS e TILES) e são o
; padrão. Para fixar as cores à mão, troque o nome pelos valores, por exemplo:
;     .define BG_PAL_TOWERS_B   $00,$02,$31

.include "towers.inc"           ; IMG_TOWERS_A, IMG_TOWERS_B, IMG_PAL_OF_*
; IMG_SCENERY vem de level.inc, já incluído por common.inc

.define COLOR_BACKDROP      $0F     ; fundo da tela, comum às 8 paletas

; texto do menu sem dinheiro. O preto das torres é o COLOR_BACKDROP.
.define DIM_COLOR           $00

; --- fundo ---
.define BG_PAL_TOWERS_A     IMG_TOWERS_A   ; 0
.define BG_PAL_TOWERS_B     IMG_TOWERS_B   ; 1
.define BG_PAL_SCENERY      IMG_SCENERY                   ; 2: fundo do mapa, caminho e base
.define BG_PAL_HUD          DIM_COLOR,$27,$31  ; 3: texto do HUD e menus (base só em folhas sem ela)

; --- sprites ---
.define SPR_PAL_ENEMY_ART   IMG_ENEMIES     ; 0: inimigos desenhados (cores da imagem)
.define SPR_PAL_ENEMIES_B   $16,$14,$14     ; 1: blindado, chefe (3ª cor livre)
.define SPR_PAL_SHOT        $30,$2C,$28     ; 2: projétil e seletor, drone, enxame
                                            ;    (e inimigo desenhado lento)
.define SPR_PAL_HEART       IMG_SCENERY     ; 3: coração, com as cores do cenário
                                            ;    (sombra, corpo, brilho)

; --- paleta de cada torre: 0 = BG_PAL_TOWERS_A, 1 = BG_PAL_TOWERS_B ---
.define PAL_OF_MG           IMG_PAL_OF_MG           ; metralhadora
.define PAL_OF_CANNON       IMG_PAL_OF_CANNON       ; canhão
.define PAL_OF_SNIPER       IMG_PAL_OF_SNIPER       ; atiradora
.define PAL_OF_FREEZER      IMG_PAL_OF_FREEZER      ; congeladora
