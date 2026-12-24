; Música e efeitos sonoros. A música toca só durante a partida: recomeça a cada fase ou tentativa,
; silencia na pausa e mantém o andamento em 2x. Roda no NMI, uma vez por quadro,
; então não usa os temporários do loop principal.
;
; O jogo pede um efeito com "sta sfx_req+SFX_*" (valor diferente de 0). O efeito
; toma da música os canais que usa enquanto toca; em cada canal vence o de maior
; número, e uma ação nas torres interrompe outra. Termina mesmo se a tela mudar;
; a pausa o corta.
.include "common.inc"
.export update_music, sfx_req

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
; efeito em cada canal; o triângulo nunca é usado
sfx_req:    .res SFX_COUNT  ; pedidos do jogo
sfx_id:     .res CHANNELS   ; efeito + 1; 0 = canal com a música
sfx_lo:     .res CHANNELS
sfx_hi:     .res CHANNELS
sfx_wait:   .res CHANNELS
sfx_note:   .res CHANNELS
sfx_age:    .res CHANNELS
sfx_part:   .res CHANNELS   ; índice nas tabelas de efeitos

.segment "CODE"
; Um quadro de música.
; Altera: A, X, Y, music_ptr
.proc update_music
    jsr update_sfx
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
    lda sfx_id, x
    bne :+              ; o efeito continua
    jsr write_silence
:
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

    lda sfx_id, x
    bne @done           ; o canal está com um efeito
    lda music_note, x
    beq @done
    jmp set_period
@done:
    rts
.endproc

; Entrada: X = canal (preservado), A = nota (diferente de 0)
; Altera:  A, Y, music_ptr
.proc set_period
    cpx #NOISE
    beq @noise
    tay
    txa
    asl a
    asl a
    sta music_ptr       ; registradores do canal
    lda period_hi-1, y
    pha
    lda period_lo-1, y
    ldy music_ptr
    sta APU+2, y
    pla
    sta APU+3, y        ; também carrega o contador de duração
    rts
@noise:
    sec
    sbc #1
    sta APU+4*NOISE+2
    lda #0
    sta APU+4*NOISE+3
    rts
.endproc

; Aplica o volume do quadro ao canal.
; Entrada: X = canal (preservado)
; Altera:  A, Y
.proc write_volume
    lda music_note, x
    bne :+
    lda sfx_id, x
    bne @owned
    jmp write_silence
@owned:
    rts
:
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
:   pla                 ; o envelope anda mesmo com o canal emprestado
    ldy sfx_id, x
    bne @borrowed
    jmp write_register
@borrowed:
    rts
.endproc

; Entrada: X = canal (preservado), A = valor do primeiro registrador
; Altera:  A, Y
.proc write_register
    pha
    txa
    asl a
    asl a
    tay
    pla
    sta APU, y
    rts
.endproc

; Atende os pedidos e toca um quadro dos efeitos.
; Altera: A, X, Y, music_ptr
.proc update_sfx
    lda state
    cmp #STATE_PLAY
    bne @requests
    lda paused
    beq @requests
    ldx #SFX_COUNT-1    ; pausa: descarta os pedidos e corta o que toca
    lda #0
:   sta sfx_req, x
    dex
    bpl :-
    ldx #CHANNELS-1
@cut:
    lda sfx_id, x
    beq :+
    jsr end_sfx
:   dex
    bpl @cut
    rts

@requests:
    ldy #0              ; do menos ao mais importante
@next:
    lda sfx_req, y
    beq @skip
    lda #0
    sta sfx_req, y
    ldx #CHANNELS-1
@channel:
    stx music_ptr
    tya
    asl a
    asl a
    ora music_ptr       ; parte = efeito * 4 + canal
    jsr start_sfx
    dex
    bpl @channel
@skip:
    iny
    cpy #SFX_COUNT
    bne @next
    ldx #CHANNELS-1
@play:
    jsr play_sfx
    dex
    bpl @play
    rts
.endproc

; Entrada: X = canal, A = parte, Y = efeito (os três preservados em X e Y)
; Altera:  A
.proc start_sfx
    sta music_ptr
    tya
    clc
    adc #1
    cmp sfx_id, x
    bcs @take
    pha                 ; menos importante: só entra no lugar de ação nas torres
    lda sfx_id, x
    cmp #SFX_SELL+2
    pla
    bcs @done           ; o canal está com um efeito mais importante
@take:
    pha
    tya
    pha
    ldy music_ptr
    lda sfx_start_hi, y
    beq @unused
    sta sfx_hi, x
    lda sfx_start_lo, y
    sta sfx_lo, x
    tya
    sta sfx_part, x
    lda #0
    sta sfx_wait, x
    pla
    tay
    pla
    sta sfx_id, x
@done:
    rts
@unused:
    pla
    tay
    pla
    rts
.endproc

; Um quadro do efeito no canal.
; Entrada: X = canal (preservado)
; Altera:  A, Y, music_ptr
.proc play_sfx
    lda sfx_id, x
    bne :+
    rts
:   lda sfx_wait, x
    bne @play
    lda sfx_lo, x
    sta music_ptr
    lda sfx_hi, x
    sta music_ptr+1
    ldy #0
    lda (music_ptr), y
    bne :+
    jmp end_sfx
:   sta sfx_wait, x
    iny
    lda (music_ptr), y
    sta sfx_note, x
    lda #0
    sta sfx_age, x
    lda music_ptr
    clc
    adc #2
    sta sfx_lo, x
    lda music_ptr+1
    adc #0
    sta sfx_hi, x
    lda sfx_note, x
    beq @play
    jsr set_period
@play:
    dec sfx_wait, x
    lda sfx_note, x
    bne :+
    jmp write_silence
:   ldy sfx_part, x
    lda sfx_envelope_start, y
    clc
    adc sfx_age, x
    tay
    lda envelopes, y
    ldy sfx_part, x
    ora sfx_volume_bits, y
    pha
    lda sfx_age, x      ; o último valor do envelope se mantém
    clc
    adc #1
    cmp sfx_envelope_length, y
    bcs :+
    sta sfx_age, x
:   pla
    jmp write_register
.endproc

; Devolve o canal à música, com a nota que ela estaria tocando.
; Entrada: X = canal (preservado)
; Altera:  A, Y, music_ptr
.proc end_sfx
    lda #0
    sta sfx_id, x
    jsr write_silence
    lda music_on
    beq @done
    lda music_note, x
    beq @done
    jmp set_period
@done:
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
