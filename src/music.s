; Música de fundo. Toca só durante a partida: recomeça a cada fase ou tentativa,
; silencia na pausa e mantém o andamento em 2x. Roda no NMI, uma vez por quadro,
; então não usa os temporários do loop principal.
.include "common.inc"
.export update_music

APU       = $4000       ; 4 registradores por canal: pulso 1 e 2, triângulo, ruído
SQ1SWEEP  = $4001
SQ2SWEEP  = $4005
CHANNELS  = 4
TRIANGLE  = 2
NOISE     = 3

.segment "ZEROPAGE"
music_ptr:  .res 2

.segment "BSS"
music_on:   .res 1
music_lo:   .res CHANNELS   ; próximo evento de cada canal
music_hi:   .res CHANNELS
music_wait: .res CHANNELS   ; quadros que faltam no evento atual
music_note: .res CHANNELS   ; 0 = silêncio
music_age:  .res CHANNELS   ; posição no envelope de volume

.segment "CODE"
; Um quadro de música.
; Altera: A, X, Y, music_ptr
.proc update_music
    lda state
    cmp #STATE_PLAY
    bne stop
    lda music_on
    bne :+
    jsr start
:   lda paused
    bne mute
    ldx #CHANNELS-1
@channel:
    lda music_wait, x
    bne @play
    jsr next_event
@play:
    dec music_wait, x
    jsr write_volume
    dex
    bpl @channel
    rts

stop:
    lda music_on
    beq @done           ; já em silêncio
    lda #0
    sta music_on
    jmp mute
@done:
    rts

; Zera o volume sem perder a posição.
mute:
    ldx #CHANNELS-1
@channel:
    jsr write_silence
    dex
    bpl @channel
    rts
.endproc

; Põe os canais no começo da música.
; Altera: A, X
.proc start
    lda #$0F
    sta APUSTATUS
    lda #$08            ; sweep desligado sem cortar as notas graves
    sta SQ1SWEEP
    sta SQ2SWEEP
    ldx #CHANNELS-1
@channel:
    lda song_start_lo, x
    sta music_lo, x
    lda song_start_hi, x
    sta music_hi, x
    lda #0
    sta music_wait, x
    dex
    bpl @channel
    lda #1
    sta music_on
    rts
.endproc

; Lê o próximo par (quadros, nota) e dispara a nota.
; Entrada: X = canal (preservado)
; Altera:  A, Y, music_ptr
.proc next_event
    lda music_lo, x
    sta music_ptr
    lda music_hi, x
    sta music_ptr+1
    ldy #0
    lda (music_ptr), y
    bne @read
    lda song_start_lo, x    ; fim: volta ao começo
    sta music_ptr
    lda song_start_hi, x
    sta music_ptr+1
    lda (music_ptr), y
@read:
    sta music_wait, x
    iny
    lda (music_ptr), y
    sta music_note, x
    lda #0
    sta music_age, x
    lda music_ptr
    clc
    adc #2
    sta music_lo, x
    lda music_ptr+1
    adc #0
    sta music_hi, x

    lda music_note, x
    beq @done
    txa
    asl a
    asl a
    tay                 ; Y = registradores do canal
    cpx #NOISE
    beq @noise
    sty music_ptr
    ldy music_note, x
    lda period_lo-1, y
    pha
    lda period_hi-1, y
    ldy music_ptr
    sta music_ptr
    pla
    sta APU+2, y
    lda music_ptr
    sta APU+3, y        ; também carrega o contador de duração
@done:
    rts
@noise:
    lda music_note, x
    sec
    sbc #1
    sta APU+2, y
    lda #0
    sta APU+3, y
    rts
.endproc

; Aplica o volume do quadro ao canal.
; Entrada: X = canal (preservado)
; Altera:  A, Y
.proc write_volume
    lda music_note, x
    beq write_silence
    cpx #TRIANGLE
    bne @envelope
    lda #$FF            ; o triângulo não tem volume
    sta APU+4*TRIANGLE
    rts
@envelope:
    lda envelope_start, x
    clc
    adc music_age, x
    tay
    lda envelopes, y
    ora volume_bits, x
    pha
    ldy music_age, x    ; o último valor do envelope se mantém
    iny
    tya
    cmp envelope_length, x
    bcs :+
    sta music_age, x
:   txa
    asl a
    asl a
    tay
    pla
    sta APU, y
    rts
.endproc

; Entrada: X = canal (preservado)
; Altera:  A, Y
.proc write_silence
    txa
    asl a
    asl a
    tay
    lda #$30
    cpx #TRIANGLE
    bne :+
    lda #$80
:   sta APU, y
    rts
.endproc

.segment "RODATA"
.include "music.inc"    ; gerado por tools/gen_music.py
