; Todas as paletas do jogo. Edite e rode `make`.
; Cores do NES: $00 a $3F (não use $0D). Cada paleta tem 3 cores: 1, 2, 3.
;
; Os nomes IMG_* são gerados a partir das imagens (TOWERS e TILES) e são o
; padrão. Para fixar as cores à mão, troque o nome pelos valores, por exemplo:
;     .define BG_PAL_TOWERS_B   $00,$02,$31

.include "towers.inc"           ; IMG_TOWERS_A, IMG_TOWERS_B, IMG_PAL_OF_*
; IMG_SCENERY vem de level.inc, já incluído por common.inc

.define COLOR_BACKDROP      $0F     ; fundo da tela, comum às 8 paletas

; quadrado onde se constrói (vazio ou com torre) e texto apagado do menu.
; O contorno das torres é o preto de fundo (COLOR_BACKDROP).
.define SLOT_GRAY           $00

; --- fundo ---
.define BG_PAL_TOWERS_A     SLOT_GRAY, IMG_TOWERS_A   ; 0
.define BG_PAL_TOWERS_B     SLOT_GRAY, IMG_TOWERS_B   ; 1
.define BG_PAL_SCENERY      IMG_SCENERY                   ; 2: fundo do mapa e caminho
.define BG_PAL_HUD          SLOT_GRAY,$27,$31 ; 3: espaços vazios, base, texto

; --- sprites ---
.define SPR_PAL_WEAK        $2A,$2A,$2A     ; 0: inimigo fraco
.define SPR_PAL_STRONG      $16,$16,$16     ; 1: inimigo resistente
.define SPR_PAL_SHOT        $30,$30,$30     ; 2: projétil e seletor
.define SPR_PAL_HEART       $25,$15,$30     ; 3: coração (rosa, sombra, brilho)

; --- paleta de cada torre: 0 = BG_PAL_TOWERS_A, 1 = BG_PAL_TOWERS_B ---
.define PAL_OF_MG           IMG_PAL_OF_MG           ; metralhadora
.define PAL_OF_CANNON       IMG_PAL_OF_CANNON       ; canhão
.define PAL_OF_SNIPER       IMG_PAL_OF_SNIPER       ; atiradora
.define PAL_OF_FREEZER      IMG_PAL_OF_FREEZER      ; congeladora
