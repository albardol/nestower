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
.define BG_PAL_HUD          DIM_COLOR,$27,$31  ; 3: texto e barra de vida do HUD (base só em folhas sem ela)

; --- sprites ---
.define SPR_PAL_ENEMY_ART   IMG_ENEMIES     ; 0: inimigos desenhados (cores da imagem)
.define SPR_PAL_ENEMIES_B   $16,$14,$14     ; 1: cavaleiro, dragão (3ª cor livre)
.define SPR_PAL_SHOT        $30,$2C,$28     ; 2: projétil e seletor, morcego, slime
                                            ;    (e inimigo desenhado lento)
.define SPR_PAL_FREE        IMG_SCENERY     ; 3: sem uso

; --- paleta de cada torre: 0 = BG_PAL_TOWERS_A, 1 = BG_PAL_TOWERS_B ---
.define PAL_OF_ARCHER       IMG_PAL_OF_ARCHER       ; arqueiro
.define PAL_OF_BOMBARD      IMG_PAL_OF_BOMBARD      ; bombarda
.define PAL_OF_BALLISTA     IMG_PAL_OF_BALLISTA     ; balista
.define PAL_OF_FROST_ORB    IMG_PAL_OF_FROST_ORB    ; orbe de gelo
