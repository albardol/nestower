; Montagem da OAM
.include "common.inc"
.export draw_sprites, clear_oam

OAM_STEP  = 17*4     ; espalha os sprites pela OAM
OAM_SHIFT = 23*4     ; muda a prioridade a cada quadro

.segment "CODE"
; Esconde todos os sprites.
; Altera: A, X
.proc clear_oam
    ldx #0
    lda #$FF
@loop:
    sta oam, x
    inx
    inx
    inx
    inx
    bne @loop
    rts
.endproc

; Corações, seletor, inimigos e projéteis. A ordem gira para que,
; com mais de 8 por linha, os sprites pisquem em vez de sumir.
; Altera: A, X, Y, tmp0-tmp3
.proc draw_sprites
    jsr clear_oam
    lda state
    cmp #STATE_PLAY
    beq :+
    rts
:   lda oam_start
    clc
    adc #OAM_SHIFT
    sta oam_start
    sta oam_index

    ldx lives           ; um coração por vida, no HUD
    beq @cursor
    lda #HEART_X
    sta tmp0
    lda #8
    sta tmp1
    lda #3
    sta tmp3
@heart:
    lda #SPR_HEART
    jsr put_sprite
    lda tmp0
    clc
    adc #8
    sta tmp0
    dex
    bne @heart

@cursor:
    ldx cursor
    ldy #3
@corner:
    lda slot_x, x
    clc
    adc corner_x, y
    sta tmp0
    lda slot_y, x
    clc
    adc corner_y, y
    sta tmp1
    lda corner_attr, y
    sta tmp3
    lda #SPR_CURSOR
    jsr put_sprite
    dey
    bpl @corner

    ldx #MAX_ENEMIES-1
@enemy:
    lda enemy_alive, x
    beq @next_enemy
    lda enemy_x, x
    sec
    sbc #4
    sta tmp0
    lda enemy_y, x
    sec
    sbc #4
    sta tmp1
    lda enemy_type, x
    sta tmp3            ; paleta = tipo
    lda enemy_slow, x
    beq :+
    lda #SPR_SLOWED     ; vazado enquanto lento
    bne @draw
:   lda #SPR_ENEMY
@draw:
    jsr put_sprite
@next_enemy:
    dex
    bpl @enemy

    ldx #SLOT_COUNT-1
@shot:
    lda shot_active, x
    beq @next_shot
    lda shot_x, x
    sec
    sbc #4
    sta tmp0
    lda shot_y, x
    sec
    sbc #4
    sta tmp1
    lda #2
    sta tmp3
    lda #SPR_SHOT
    jsr put_sprite
@next_shot:
    dex
    bpl @shot
    rts
.endproc

; Entrada: A = tile, tmp0 = x, tmp1 = y, tmp3 = atributo
; Altera:  A (preserva X e Y)
.proc put_sprite
    sty tmp2
    ldy oam_index
    sta oam+1, y
    lda tmp1
    sec
    sbc #1              ; a PPU desenha sprites uma linha abaixo
    sta oam, y
    lda tmp3
    sta oam+2, y
    lda tmp0
    sta oam+3, y
    tya
    clc
    adc #OAM_STEP
    sta oam_index
    ldy tmp2
    rts
.endproc

.segment "RODATA"
corner_x:    .byte <-8, 0, <-8, 0
corner_y:    .byte <-8, <-8, 0, 0
corner_attr: .byte $02, $42, $82, $C2
