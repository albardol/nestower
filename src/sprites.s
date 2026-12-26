; Montagem da OAM
.include "common.inc"
.export draw_sprites, clear_oam

OAM_STEP  = 17*4     ; espalha os sprites pela OAM
OAM_SHIFT = 23*4     ; muda a prioridade a cada quadro

.segment "ZEROPAGE"
left_edge:   .res 1
top_edge:    .res 1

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

; Bandeiras, estandartes, portão, janelas e lua do título. Com avisos de cheat,
; os do alto (lua e bandeira central) ficam de fora.
; Altera: A, X, Y
.proc draw_title
    ldy #0
    lda cheats
    ora cheats_off
    beq :+
    ldy #TITLE_TOP_SPRITES*4
:   ldx #0
@byte:
    lda title_oam, y
    sta oam, x
    inx
    iny
    cpy #TITLE_SPRITES*4
    bne @byte
    rts
.endproc

.segment "RODATA"
title_oam: .incbin "title.oam"
.assert TITLE_SPRITES <= 64, error, "sprites demais no título"
.segment "CODE"

; Seletor, inimigos e projéteis. A ordem gira para que,
; com mais de 8 por linha, os sprites pisquem em vez de sumir.
; Altera: A, X, Y, tmp0-tmp5
.proc draw_sprites
    jsr clear_oam
    lda state
    cmp #STATE_PLAY
    beq :++
    cmp #STATE_TITLE
    bne :+
    jmp draw_title
:   rts
:   lda oam_start
    clc
    adc #OAM_SHIFT
    sta oam_start
    sta oam_index
    lda #64
    sta oam_free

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

    ; se faltar posição na OAM, quem fica de fora muda a cada quadro
    lda enemy_first
    clc
    adc #5
    and #MAX_ENEMIES-1
    sta enemy_first
.assert MAX_ENEMIES & (MAX_ENEMIES-1) = 0, error, "o rodízio usa uma máscara"
    ldy #MAX_ENEMIES
@enemy:
    tya
    pha
    clc
    adc enemy_first
    and #MAX_ENEMIES-1
    tax
    lda enemy_alive, x
    beq @next_enemy
    jsr draw_enemy
@next_enemy:
    pla
    tay
    dey
    bne @enemy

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
    jmp draw_range      ; por último: se faltar OAM, o anel é o primeiro a sumir
.endproc

; Com um menu aberto, mostra o alcance: da torre escolhida para construir ou da
; que está no espaço. Pontos fora da tela são pulados.
; Altera: A, X, Y, tmp0-tmp5
.proc draw_range
    lda paused
    bne @done
    lda menu_open
    beq @done
    ldx cursor
    cmp #1
    bne @built
    lda menu_sel        ; construção: torre escolhida, no nível 1
    asl a
    adc menu_sel
    jmp @index
@built:
    lda tower_type, x   ; TYPE_* começa em 1
    asl a
    adc tower_type, x
    adc tower_level, x
    sbc #2              ; carry limpo: subtrai 3
@index:                 ; A = (tipo - 1) * 3 + nível
    asl a
    asl a
    sta tmp4
    asl a
    adc tmp4            ; * RING_DOTS
    sta tmp4
    lda #2
    sta tmp3
    lda #RING_DOTS
    sta tmp5
@dot:
    ldy tmp4
    lda ring_dx, y
    bmi @left
    clc
    adc slot_x, x
    bcs @skip           ; passou da borda direita
    bcc @x
@left:
    clc
    adc slot_x, x
    bcc @skip           ; passou da borda esquerda
@x:
    sec
    sbc #4              ; o ponto fica no meio do tile
    bcc @skip
    sta tmp0
    lda ring_dy, y
    bmi @above
    clc
    adc slot_y, x
    bcs @skip
    bcc @y
@above:
    clc
    adc slot_y, x
    bcc @skip
@y:
    sec
    sbc #4
    bcc @skip
    sta tmp1
    lda #SPR_RANGE
    jsr put_sprite
@skip:
    inc tmp4
    dec tmp5
    bne @dot
@done:
    rts
.endproc
.assert RING_DOTS = 12, error, "o índice do anel assume 12 pontos"

; Entrada: X = inimigo
; Altera:  A, Y, tmp0-tmp5
.proc draw_enemy
    lda enemy_x, x
    sec
    sbc #4
    sta tmp0
    lda enemy_y, x
    sec
    sbc #4
    sta tmp1
    ldy enemy_type, x
    lda enemy_drawn, y
    bne @art
    lda enemy_attr, y
    sta tmp3
    lda enemy_slow, x
    beq :+
    lda enemy_slow_tile, y  ; vazado enquanto lento
    bne @tile
:   lda enemy_tile, y
@tile:
    cpy #ENEMY_DRAGON
    beq @dragon
    jmp put_sprite

@dragon:                  ; 16x16 com o mesmo tile nos quatro cantos
    sta tmp4
    lda #0
    sta tmp5            ; não avança o tile
    beq @big
@art:
    lda #0              ; paleta da imagem
    sta tmp3
    lda enemy_slow, x
    beq :+
    lda #2              ; lento: muda de cor
    sta tmp3
:   lda enemy_dist_lo, x
    and #%00000100      ; troca de quadro a cada 4 px andados
    clc
    adc art_tile, y
    sta tmp4
    lda #1
    sta tmp5
    sty tmp2
    ldy enemy_seg, x
    lda segment_dx, y
    bpl :+
    lda tmp3            ; andando para a esquerda: espelha
    ora #$40
    sta tmp3
:   ldy tmp2
    cpy #ENEMY_SLIME    ; 8x8: um sprite só
    bne @big
    lda tmp4
    jmp put_sprite
@big:
    lda tmp0
    sec
    sbc #4
    sta tmp0
    lda tmp1
    sec
    sbc #4
    sta tmp1
    ldy #0              ; 0 a 3: cima-esq., cima-dir., baixo-esq., baixo-dir.
@part:
    tya
    and #1
    bit tmp3
    bvc :+
    eor #1              ; espelhado: troca as colunas
:   asl a
    asl a
    asl a
    clc
    adc tmp0
    pha                 ; x do pedaço
    tya
    and #2
    asl a
    asl a
    clc
    adc tmp1
    pha                 ; y do pedaço
    lda tmp0
    sta left_edge
    lda tmp1
    sta top_edge
    pla
    sta tmp1
    pla
    sta tmp0
    lda tmp5
    beq @same
    tya
@same:
    clc
    adc tmp4
    jsr put_sprite
    lda left_edge
    sta tmp0
    lda top_edge
    sta tmp1
    iny
    cpy #4
    bne @part
    rts
.endproc

; Entrada: A = tile, tmp0 = x, tmp1 = y, tmp3 = atributo
; Altera:  A (preserva X e Y)
.proc put_sprite
    sty tmp2
    ldy oam_free
    beq @full           ; OAM cheia: não sobrescreve
    dec oam_free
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
@full:
    ldy tmp2
    rts
.endproc

.segment "RODATA"
.include "ring.inc"         ; ring_dx, ring_dy: RING_DOTS pontos por torre e nível
; por tipo: esqueleto, morcego, slime, cavaleiro, dragão
enemy_drawn:     .byte IMG_ENEMY_DRAWN   ; 1 = arte da folha, 0 = quadrado
art_tile:
.repeat ENEMY_TYPES, i
    .byte SPR_ART + i * ART_TILES
.endrepeat
; quadrados (só valem para quem não tem desenho)
enemy_tile:      .byte SPR_ENEMY, SPR_ENEMY_2, SPR_ENEMY_3, SPR_ENEMY, SPR_ENEMY_2
enemy_slow_tile: .byte SPR_SLOWED, SPR_SLOWED_2, SPR_SLOWED_3, SPR_SLOWED, SPR_SLOWED_2
enemy_attr:      .byte 0, 2, 2, 1, 1
corner_x:    .byte <-8, 0, <-8, 0
corner_y:    .byte <-8, <-8, 0, 0
corner_attr: .byte $02, $42, $82, $C2
