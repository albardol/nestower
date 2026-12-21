; Acesso à PPU e buffer de VRAM
.include "common.inc"
.export ppu_init, load_screen, wait_frame, vram_flush, vbuf_start, vbuf_put

.segment "CODE"
; Espera o NMI consumir o quadro (frame_ready deve estar em 1).
; Altera: A
.proc wait_frame
@wait:
    lda frame_ready
    bne @wait
    rts
.endproc

; Envia as paletas. Só com a renderização desligada.
; Altera: A, X
.proc ppu_init
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    tax
@loop:
    lda palettes, x
    sta PPUDATA
    inx
    cpx #32
    bne @loop
    rts
.endproc

; Troca de tela: desliga a renderização e escreve a nametable inteira.
; Entrada: A = novo estado
; Altera:  A, X, Y, ptr
.proc load_screen
    sta state
    lda #0
    sta mask_shadow
    sta vbuf_len
    sta vbuf
    lda #1
    sta frame_ready
    jsr wait_frame      ; o NMI aplica a máscara desligada

    lda state
    asl a
    tax
    lda screens, x
    sta ptr
    lda screens+1, x
    sta ptr+1
    bit PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #4              ; 4 páginas = nametable e atributos
    ldy #0
@copy:
    lda (ptr), y
    sta PPUDATA
    iny
    bne @copy
    inc ptr+1
    dex
    bne @copy

    ldx #63             ; guarda os atributos da tela nova
    dec ptr+1
@attr:
    txa
    clc
    adc #$C0
    tay
    lda (ptr), y
    sta attr_shadow, x
    dex
    bpl @attr
    lda #PPUMASK_ON     ; ligada pelo próximo NMI
    sta mask_shadow
    rts
.endproc

; Abre um bloco no buffer de VRAM.
; Entrada: A = tamanho (1 a 32), X = endereço alto, Y = endereço baixo
; Altera:  A, X
.proc vbuf_start
    stx tmp0
    ldx vbuf_len
    sta vbuf, x
    lda tmp0
    sta vbuf+1, x
    tya
    sta vbuf+2, x
    inx
    inx
    inx
    stx vbuf_len
    lda #0
    sta vbuf, x         ; terminador
    rts
.endproc

; Acrescenta um byte ao bloco aberto.
; Entrada: A = byte
; Altera:  X
.proc vbuf_put
    ldx vbuf_len
    sta vbuf, x
    inx
    stx vbuf_len
    pha
    lda #0
    sta vbuf, x
    pla
    rts
.endproc

; Descarrega o buffer na VRAM. Chamada só pelo NMI.
; Altera: A, X, Y
.proc vram_flush
    ldx #0
@block:
    ldy vbuf, x
    beq @done
    bit PPUSTATUS
    lda vbuf+1, x
    sta PPUADDR
    lda vbuf+2, x
    sta PPUADDR
    inx
    inx
    inx
@byte:
    lda vbuf, x
    sta PPUDATA
    inx
    dey
    bne @byte
    beq @block
@done:
    sty vbuf_len        ; Y = 0
    sty vbuf
    rts
.endproc

.segment "RODATA"
screens:
    .word screen_title, screen_game, screen_win, screen_lose

palettes:
    ; fundo: caminho e texto, torre rápida, torre forte, apagado
    .byte $0F,$17,$27,$30,  $0F,$00,$2C,$30,  $0F,$00,$15,$30,  $0F,$00,$00,$00
    ; sprites: fraco, resistente, projétil, seletor
    .byte $0F,$2A,$2A,$2A,  $0F,$16,$16,$16,  $0F,$30,$30,$30,  $0F,$38,$38,$38

screen_title: .incbin "title.nam"
screen_game:  .incbin "game.nam"
screen_win:   .incbin "win.nam"
screen_lose:  .incbin "lose.nam"
