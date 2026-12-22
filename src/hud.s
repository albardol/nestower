; HUD (dinheiro, fase-onda) e menus de construção e evolução
.include "common.inc"
.include "palettes.inc"
.import vbuf_start, vbuf_put
.export update_hud

MONEY_ADDR = $2000 + 32*1 + HUD_MONEY_COL
WAVE_ADDR  = $2000 + 32*1 + HUD_WAVE_COL
MENU_ADDR  = $2000 + 32*2 + 4
MENU_LEN   = 24
.assert START_LIVES <= 5, error, "o HUD reserva 5 corações"

.segment "CODE"
; Põe no buffer o que mudou no HUD.
; Altera: A, X, Y, tmp0-tmp2
.proc update_hud
    lda state
    cmp #STATE_PLAY
    bne @done
    lda hud_dirty
    beq @menu
    lda #0
    sta hud_dirty
    jsr put_status
@menu:
    lda menu_dirty
    beq @done
    lda #0
    sta menu_dirty
    jsr put_menu
@done:
    rts
.endproc

.proc put_status
    lda #4
    ldx #>MONEY_ADDR
    ldy #<MONEY_ADDR
    jsr vbuf_start
    lda money
    sta tmp1
    lda money+1
    sta tmp2
    lda #<1000
    ldx #>1000
    jsr put_digit
    lda #100
    ldx #0
    jsr put_digit
    lda #10
    ldx #0
    jsr put_digit
    lda tmp1
    ora #'0'
    jsr vbuf_put

    lda #2
    ldx #>WAVE_ADDR
    ldy #<WAVE_ADDR
    jsr vbuf_start
    ldy wave
    iny                 ; número exibido: 1 a WAVE_COUNT (até 19)
    cpy #10
    bcs @two
    tya
    ora #'0'
    jsr vbuf_put
    lda #' '
    jmp vbuf_put
@two:
    lda #'1'
    jsr vbuf_put
    tya
    sec
    sbc #10
    ora #'0'
    jmp vbuf_put
.endproc

; Escreve um dígito de tmp2:tmp1 por subtrações sucessivas.
; Entrada: X:A = peso
; Saída:   tmp2:tmp1 = resto
; Altera:  A, X, Y, tmp0, tmp3
.proc put_digit
    sta tmp0
    stx tmp3
    ldy #'0'
@loop:
    lda tmp1
    sec
    sbc tmp0
    tax
    lda tmp2
    sbc tmp3
    bcc @done
    sta tmp2
    stx tmp1
    iny
    bne @loop
@done:
    tya
    jmp vbuf_put
.endproc

.assert WAVE_COUNT < 20, error, "o HUD mostra a onda com até dois dígitos, dezena 1"

; Linha do menu e atributos (opção sem dinheiro fica apagada).
; Altera: A, X, Y, tmp1-tmp5
.proc put_menu
    lda #MENU_LEN
    ldx #>MENU_ADDR
    ldy #<MENU_ADDR
    jsr vbuf_start
    lda menu_open
    beq @blank
    cmp #2
    beq @upgrade

    ; construção: uma torre por vez
    ldy menu_sel
    jsr option_palette
    lda menu_sel
    jsr times_menu_len
    lda #MENU_LEN
    sta tmp1
@text:
    lda menu_text, y
    ora tmp5            ; apaga se não houver dinheiro
    jsr vbuf_put
    iny
    dec tmp1
    bne @text
    jmp put_menu_attr

@blank:
    ldy #MENU_LEN
@erase:
    lda #' '
    jsr vbuf_put
    dey
    bne @erase
    sty tmp3            ; Y = 0
    jmp put_menu_attr

@upgrade:
    ldx cursor
    lda tower_level, x
    cmp #TOWER_MAX_LEVEL-1
    beq @max
    clc
    adc #'2'            ; próximo nível
    sta tmp2
    ldy tower_type, x
    dey
    jsr option_palette
    ldx cursor
    lda tower_type, x
    sec
    sbc #1
    jsr times_menu_len
    jmp @copy
@max:
    ldy tower_type, x
    dey
    jsr option_palette
    lda #0
    sta tmp5
    ldy #MENU_LEN*TOWER_COUNT
@copy:
    lda #MENU_LEN
    sta tmp1
@char:
    lda upgrade_text, y
    cmp #'#'
    bne :+
    lda tmp2
:   ora tmp5
    jsr vbuf_put
    iny
    dec tmp1
    bne @char
    jmp put_menu_attr
.endproc

; Entrada: A = índice de 0 a 3
; Saída:   Y = A * MENU_LEN (24)
; Altera:  A, tmp1
.proc times_menu_len
    asl a
    asl a
    asl a               ; A * 8
    sta tmp1
    asl a               ; A * 16
    adc tmp1
    tay
    rts
.endproc

; Entrada: Y = tipo - 1
; Saída:   tmp3 = paleta, tmp5 = DIM sem dinheiro ou 0
; Altera:  A
.proc option_palette
    tya
    lda tower_palette, y
    sta tmp3
    lda #0
    sta tmp5
    lda money+1
    bne @done
    lda money
    cmp tower_price, y
    bcs @done
    lda #DIM
    sta tmp5
@done:
    rts
.endproc

tower_palette:
    .byte PAL_OF_MG, PAL_OF_CANNON, PAL_OF_SNIPER, PAL_OF_FREEZER

; Entrada: tmp3 = paleta da linha do menu
.proc put_menu_attr
    ; bytes de atributo 1 a 6 cobrem a linha do menu
    ldx #1
@half:
    ldy tmp3
    lda attr_shadow, x
    and #$0F            ; preserva a paleta da linha de status
    ora bottom_half, y
    sta attr_shadow, x
    inx
    cpx #7
    bne @half
    lda #6
    ldx #$23
    ldy #$C1
    jsr vbuf_start
    ldy #1
@attr:
    lda attr_shadow, y
    jsr vbuf_put
    iny
    cpy #7
    bne @attr
    rts
.endproc

.segment "RODATA"
; paleta nos quadrantes de baixo (linhas 2 e 3)
bottom_half: .byte $00, $50, $A0, $F0
tower_price:
    .byte TOWER_MG_COST, TOWER_CANNON_COST, TOWER_SNIPER_COST, TOWER_FREEZER_COST

menu_text:
    .byte "< ", TILE_ICON, " METRALHADORA ", .sprintf("$%3d > ", TOWER_MG_COST)
    .byte "< ", TILE_ICON, " CANHAO       ", .sprintf("$%3d > ", TOWER_CANNON_COST)
    .byte "< ", TILE_ICON, " ATIRADORA    ", .sprintf("$%3d > ", TOWER_SNIPER_COST)
    .byte "< ", TILE_ICON, " CONGELADORA  ", .sprintf("$%3d > ", TOWER_FREEZER_COST)
.assert * - menu_text = MENU_LEN*TOWER_COUNT, error, "menu com tamanho errado"

upgrade_text:           ; "#" vira o número do próximo nível
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_MG_COST)
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_CANNON_COST)
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_SNIPER_COST)
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_FREEZER_COST)
    .byte "      NIVEL MAXIMO      "
.assert * - upgrade_text = MENU_LEN*(TOWER_COUNT+1), error, "menu de evolução com tamanho errado"
