; HUD (vidas, dinheiro, onda) e menu de construção
.include "common.inc"
.import vbuf_start, vbuf_put
.export update_hud

LIVES_ADDR = $2000 + 32*1 + HUD_LIVES_COL
MONEY_ADDR = $2000 + 32*1 + HUD_MONEY_COL
WAVE_ADDR  = $2000 + 32*1 + HUD_WAVE_COL
MENU_ADDR  = $2000 + 32*2 + 4
MENU_LEN   = 24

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
    lda #1
    ldx #>LIVES_ADDR
    ldy #<LIVES_ADDR
    jsr vbuf_start
    lda lives
    ora #'0'
    jsr vbuf_put

    lda #3
    ldx #>MONEY_ADDR
    ldy #<MONEY_ADDR
    jsr vbuf_start
    lda money
    sta tmp1
    lda money+1
    sta tmp2
    lda #100
    jsr put_digit
    lda #10
    jsr put_digit
    lda tmp1
    ora #'0'
    jsr vbuf_put

    lda #1
    ldx #>WAVE_ADDR
    ldy #<WAVE_ADDR
    jsr vbuf_start
    lda wave
    clc
    adc #'1'
    jmp vbuf_put
.endproc

; Escreve um dígito de tmp2:tmp1 por subtrações sucessivas.
; Entrada: A = peso (100 ou 10)
; Saída:   tmp2:tmp1 = resto
.proc put_digit
    sta tmp0
    ldy #'0'
@loop:
    lda tmp1
    sec
    sbc tmp0
    tax
    lda tmp2
    sbc #0
    bcc @done
    sta tmp2
    stx tmp1
    iny
    bne @loop
@done:
    tya
    jmp vbuf_put
.endproc

; Linha do menu e atributos (opção sem dinheiro fica apagada).
.proc put_menu
    lda #MENU_LEN
    ldx #>MENU_ADDR
    ldy #<MENU_ADDR
    jsr vbuf_start
    ldy #0
@text:
    lda menu_open
    beq @blank
    lda menu_text, y
    cmp #'>'            ; marcador só na opção escolhida
    bne @put
    cpy #0
    beq @first
    lda menu_sel
    bne @marker
    beq @blank
@first:
    lda menu_sel
    beq @marker
@blank:
    lda #' '
    bne @put
@marker:
    lda #'>'
@put:
    jsr vbuf_put
    iny
    cpy #MENU_LEN
    bne @text

    ; opção rápida: bytes de atributo 1 a 3; forte: 4 a 6
    lda money+1
    bne @rapid_ok
    lda money
    cmp #TOWER_RAPID_COST
    bcs @rapid_ok
    ldy #3
    bne @rapid_set
@rapid_ok:
    ldy #1
@rapid_set:
    lda money+1
    bne @strong_ok
    lda money
    cmp #TOWER_STRONG_COST
    bcs @strong_ok
    lda #3
    bne @strong_set
@strong_ok:
    lda #2
@strong_set:
    sta tmp2
    lda menu_open
    bne @open
    ldy #0
    sty tmp2
@open:
    lda bottom_half, y
    sta attr_shadow+1
    sta attr_shadow+2
    sta attr_shadow+3
    ldy tmp2
    lda bottom_half, y
    sta attr_shadow+4
    sta attr_shadow+5
    sta attr_shadow+6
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

menu_text:
    .byte ">", TILE_ICON, " ", .sprintf("RAPIDA%3d", TOWER_RAPID_COST)
    .byte ">", TILE_ICON, " ", .sprintf("FORTE %3d", TOWER_STRONG_COST)
.assert * - menu_text = MENU_LEN, error, "menu com tamanho errado"
