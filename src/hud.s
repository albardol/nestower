; HUD (corações, dinheiro, fase-onda) e menus de construção e evolução
.include "common.inc"
.import vbuf_start, vbuf_put
.export update_hud

LIVES_ADDR = $2000 + 32*1 + HUD_LIVES_COL
MONEY_ADDR = $2000 + 32*1 + HUD_MONEY_COL
WAVE_ADDR  = $2000 + 32*1 + HUD_WAVE_COL
MENU_ADDR  = $2000 + 32*2 + 4
MENU_LEN   = 24
MAX_HEARTS = 5
.assert START_LIVES <= MAX_HEARTS, error, "o HUD tem 5 corações"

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
    lda #MAX_HEARTS
    ldx #>LIVES_ADDR
    ldy #<LIVES_ADDR
    jsr vbuf_start
    ldy #0
@heart:                 ; um coração por vida, o resto em branco
    lda #TILE_HEART
    cpy lives
    bcc :+
    lda #' '
:   jsr vbuf_put
    iny
    cpy #MAX_HEARTS
    bne @heart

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
; Altera: A, X, Y, tmp1-tmp4
.proc put_menu
    lda #MENU_LEN
    ldx #>MENU_ADDR
    ldy #<MENU_ADDR
    jsr vbuf_start
    lda menu_open
    beq @blank
    cmp #2
    beq @upgrade

    ; construção: rápida à esquerda, forte à direita
    ldy #0
@text:
    lda menu_text, y
    cmp #'>'            ; marcador só na opção escolhida
    bne @put
    cpy #0
    beq @first
    lda menu_sel
    bne @marker
    beq @space
@first:
    lda menu_sel
    beq @marker
@space:
    lda #' '
    bne @put
@marker:
    lda #'>'
@put:
    jsr vbuf_put
    iny
    cpy #MENU_LEN
    bne @text
    ldy #0
    jsr option_palette
    sta tmp3
    ldy #1
    jsr option_palette
    sta tmp4
    jmp put_menu_attr

@blank:
    ldy #MENU_LEN
@erase:
    lda #' '
    jsr vbuf_put
    dey
    bne @erase
    sty tmp3            ; Y = 0
    sty tmp4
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
    sta tmp3
    sta tmp4
    ldx cursor
    ldy #0
    lda tower_type, x
    cmp #2
    bne @copy
    ldy #MENU_LEN
    bne @copy
@max:
    lda #0
    sta tmp3
    sta tmp4
    ldy #MENU_LEN*2
@copy:
    lda #MENU_LEN
    sta tmp1
@char:
    lda upgrade_text, y
    cmp #'#'
    bne :+
    lda tmp2
:   jsr vbuf_put
    iny
    dec tmp1
    bne @char
    jmp put_menu_attr
.endproc

; Entrada: Y = 0 rápida, 1 forte
; Saída:   A = paleta da torre, ou 3 (apagada) sem dinheiro
.proc option_palette
    lda money+1
    bne @ok
    lda money
    cmp tower_price, y
    bcs @ok
    lda #3
    rts
@ok:
    iny
    tya
    rts
.endproc

; Entrada: tmp3 = paleta da metade esquerda, tmp4 = da direita
.proc put_menu_attr
    ; metade esquerda: bytes de atributo 1 a 3; direita: 4 a 6
    ldx #1
@half:
    ldy tmp3
    cpx #4
    bcc :+
    ldy tmp4
:   lda attr_shadow, x
    and #$0F            ; preserva a paleta dos corações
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
tower_price: .byte TOWER_RAPID_COST, TOWER_STRONG_COST

menu_text:
    .byte ">", TILE_ICON, " ", .sprintf("RAPIDA%3d", TOWER_RAPID_COST)
    .byte ">", TILE_ICON, " ", .sprintf("FORTE %3d", TOWER_STRONG_COST)
.assert * - menu_text = MENU_LEN, error, "menu com tamanho errado"

upgrade_text:           ; "#" vira o número do próximo nível
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_RAPID_COST)
    .byte ">", TILE_ICON, " EVOLUIR NIVEL # ", .sprintf("$%3d ", TOWER_STRONG_COST)
    .byte "      NIVEL MAXIMO      "
.assert * - upgrade_text = MENU_LEN*3, error, "menu de evolução com tamanho errado"
