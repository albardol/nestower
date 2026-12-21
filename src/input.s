.include "common.inc"
.export read_pad1

.segment "CODE"
; Lê o controle 1.
; Saída:  pad1 = botões, pad1_new = apertados neste quadro
; Altera: A, X
.proc read_pad1
    lda pad1
    sta pad1_prev
    lda #1
    sta JOY1
    sta pad1            ; o bit 1 marca o fim da leitura
    lsr a
    sta JOY1
@bit:
    lda JOY1
    lsr a
    rol pad1
    bcc @bit
    lda pad1_prev
    eor #$FF
    and pad1
    sta pad1_new
    rts
.endproc
