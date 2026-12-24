; Pontuação e recorde. Os números ficam como 6 dígitos (0 a 9), do mais alto
; para o mais baixo: somar e mostrar não exige divisão.
.include "common.inc"
.import vbuf_start, vbuf_put
.export init_hi_score, clear_score, save_score, restore_score
.export add_score, update_hi_score, put_score, write_scores

SCORE_ADDR      = $2000 + 32*1 + HUD_SCORE_COL
END_SCORE_ADDR  = $2000 + 32*SCORE_ROW + SCORE_COL
END_HI_ADDR     = $2000 + 32*HI_ROW + SCORE_COL
TITLE_HI_ADDR   = $2000 + 32*TITLE_HI_ROW + SCORE_COL

.segment "BSS"
score:       .res SCORE_DIGITS
score_start: .res SCORE_DIGITS  ; ao entrar na fase, para repetir
score_index: .res 1             ; não usa tmp*: add_score roda no meio da mira

; fora da limpeza do reset: o recorde só se perde ao desligar
.segment "KEEP"
hi_score:    .res SCORE_DIGITS
hi_magic:    .res 4             ; diz se o recorde acima é válido

.segment "CODE"
; Zera o recorde se a memória tem lixo (console recém-ligado).
; Altera: A, X
.proc init_hi_score
    ldx #3
@check:
    lda hi_magic, x
    cmp magic, x
    bne @reset
    dex
    bpl @check
    rts
@reset:
    ldx #SCORE_DIGITS-1
    lda #0
@zero:
    sta hi_score, x
    dex
    bpl @zero
    ldx #3
@mark:
    lda magic, x
    sta hi_magic, x
    dex
    bpl @mark
    rts
.endproc

; Altera: A, X
.proc clear_score
    ldx #SCORE_DIGITS-1
    lda #0
@digit:
    sta score, x
    dex
    bpl @digit
    rts
.endproc

; Altera: A, X
.proc save_score
    ldx #SCORE_DIGITS-1
@digit:
    lda score, x
    sta score_start, x
    dex
    bpl @digit
    rts
.endproc

; Altera: A, X
.proc restore_score
    ldx #SCORE_DIGITS-1
@digit:
    lda score_start, x
    sta score, x
    dex
    bpl @digit
    rts
.endproc

; Soma uma linha de score_points; para em 999999.
; Entrada: A = tipo de inimigo, ou SCORE_LIFE (bônus por vida)
; Altera:  A, Y (preserva X)
.proc add_score
    asl a
    sta score_index
    asl a
    adc score_index     ; índice * 6
    adc #SCORE_DIGITS-1
    tay                 ; último dígito da linha
    lda cheats
    and #CHEAT_NIGHT
    beq :+
    tya                 ; segunda metade da tabela: 50% a mais
    clc
    adc #(SCORE_LIFE+1)*SCORE_DIGITS
    tay
:   txa
    pha
    ldx #SCORE_DIGITS-1
    clc
@digit:
    lda score, x
    adc score_points, y
    cmp #10
    bcc :+
    sbc #10             ; o carry continua ligado: vai um
:   sta score, x
    dey
    dex
    bpl @digit
    bcc @done
    ldx #SCORE_DIGITS-1
    lda #9
@max:
    sta score, x
    dex
    bpl @max
@done:
    pla
    tax
    rts
.endproc
.assert SCORE_DIGITS = 6, error, "add_score assume 6 dígitos"

; Guarda a pontuação atual se ela passar o recorde.
; Altera: A, X
.proc update_hi_score
    lda cheats
    and #CHEAT_GOLD|CHEAT_BUILD     ; o pesadelo só dificulta: vale recorde
    bne @done
    ldx #0
@compare:
    lda score, x
    cmp hi_score, x
    bcc @done
    bne @copy
    inx
    cpx #SCORE_DIGITS
    bne @compare
@done:
    rts
@copy:
    lda score, x
    sta hi_score, x
    inx
    cpx #SCORE_DIGITS
    bne @copy
    rts
.endproc

; Põe a pontuação no buffer do HUD.
; Altera: A, X, Y, tmp0
.proc put_score
    lda #SCORE_DIGITS
    ldx #>SCORE_ADDR
    ldy #<SCORE_ADDR
    jsr vbuf_start
    ldy #0
@digit:
    lda score, y
    ora #'0'
    jsr vbuf_put
    iny
    cpy #SCORE_DIGITS
    bne @digit
    rts
.endproc

; Escreve a pontuação e o recorde nas telas de fim, e o recorde no título, com
; a renderização desligada. Nas outras telas não faz nada.
; Altera: A, X
.proc write_scores
    lda state
    cmp #STATE_TITLE
    beq @title
    cmp #STATE_WIN
    beq @end
    cmp #STATE_LOSE
    beq @end
    rts
@title:
    ldx #>TITLE_HI_ADDR
    lda #<TITLE_HI_ADDR
    jmp @hi
@end:
    bit PPUSTATUS
    lda #>END_SCORE_ADDR
    sta PPUADDR
    lda #<END_SCORE_ADDR
    sta PPUADDR
    ldx #0
@score:
    lda score, x
    ora #'0'
    sta PPUDATA
    inx
    cpx #SCORE_DIGITS
    bne @score
    ldx #>END_HI_ADDR
    lda #<END_HI_ADDR
@hi:                    ; recorde no endereço X:A
    bit PPUSTATUS
    stx PPUADDR
    sta PPUADDR
    ldx #0
@digit:
    lda hi_score, x
    ora #'0'
    sta PPUDATA
    inx
    cpx #SCORE_DIGITS
    bne @digit
    rts
.endproc

.segment "RODATA"
magic:  .byte "NEST"
.include "score.inc"    ; score_points: 6 dígitos por tipo de inimigo e por vida
