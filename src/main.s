; Reset, NMI, loop principal e máquina de estados
.include "common.inc"
.import read_pad1, ppu_init, load_screen, wait_frame, vram_flush
.import start_phase, update_play, update_hud, draw_sprites, clear_oam
.import open_password, update_password, blink_prompt
.import update_music
.import init_hi_score, clear_score, restore_score
.export open_intro

.segment "HEADER"
    .byte "NES", $1A
    .byte 2             ; 32 KB de PRG-ROM
    .byte 1             ; 8 KB de CHR-ROM
    .byte 0, 0          ; mapper 0, espelhamento horizontal
    .res 8, 0

.segment "CODE"
KEEP_START = $E0        ; início de KEEPRAM na página 7 (nrom.cfg)

.proc reset
    sei
    cld
    ldx #$40
    stx APUFRAME        ; desliga a IRQ do contador de quadros
    ldx #$FF
    txs
    inx
    stx PPUCTRL
    stx PPUMASK
    stx DMCFREQ
    stx APUSTATUS
    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS
    bpl @vblank1
    txa
@clear:
    sta $0000, x
    sta $0100, x
    sta $0200, x
    sta $0300, x
    sta $0400, x
    sta $0500, x
    sta $0600, x
    cpx #KEEP_START     ; o fim da RAM guarda o recorde
    bcs :+
    sta $0700, x
:   inx
    bne @clear
    jsr clear_oam
@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    jsr init_hi_score
    jsr ppu_init
    lda #PPUCTRL_ON
    sta PPUCTRL
    lda #STATE_TITLE
    jsr load_screen
.endproc
; segue para o loop principal

.proc main_loop
    lda #1
    sta frame_ready
    jsr wait_frame
    jsr read_pad1
    jsr update_state
    jsr blink_prompt
    jsr update_hud
    jsr draw_sprites
    jmp main_loop
.endproc

; Executa a rotina do estado atual.
; Altera: A, X, Y
.proc update_state
    lda state
    asl a
    tax
    lda table+1, x
    pha
    lda table, x
    pha
    rts                 ; salto pela tabela
.segment "RODATA"
table:
    .word update_title-1, update_play-1, update_win-1, update_lose-1, update_clear-1, update_password-1, update_intro-1
.segment "CODE"
.endproc

; Saída: Z = 0 se Start foi apertado neste quadro
.proc start_pressed
    lda pad1_new
    and #PAD_START
    rts
.endproc

.proc update_title
    lda pad1_new
    and #PAD_SELECT
    beq :+
    jmp open_password
:   jsr start_pressed
    beq @done
    lda #0
    sta level
    sta fast
    lda #START_LIVES
    sta lives
    jsr clear_score
    jsr open_intro
@done:
    rts
.endproc

.proc update_win
    jsr start_pressed
    beq @done
    lda #STATE_TITLE
    jsr load_screen
@done:
    rts
.endproc

; Repete a fase com as vidas que o jogador tinha ao entrar nela.
.proc update_lose
    jsr start_pressed
    beq @done
    lda lives_start
    sta lives
    jsr restore_score
    jsr open_intro
@done:
    rts
.endproc

; Passa sozinha depois de CLEAR_FRAMES. As vidas seguem para a próxima fase.
.proc update_clear
    dec wave_timer
    bne @done
    inc level
    jsr open_intro
@done:
    rts
.endproc

; Mostra o número e o nome da fase "level"; a partida só começa no Start.
; Altera: A, X, Y, ptr
.proc open_intro
    lda #STATE_INTRO
    jmp load_screen
.endproc

.proc update_intro
    jsr start_pressed
    beq @done
    jsr start_phase
@done:
    rts
.endproc

.proc nmi
    pha
    txa
    pha
    tya
    pha
    lda frame_ready
    beq @done           ; quadro atrasado: não envia nada incompleto
    lda #0
    sta OAMADDR
    lda #>oam
    sta OAMDMA
    jsr vram_flush
    lda #PPUCTRL_ON     ; restaura nametable e scroll
    sta PPUCTRL
    bit PPUSTATUS
    lda #0
    sta PPUSCROLL
    sta PPUSCROLL
    lda mask_shadow
    sta PPUMASK
    lda #0
    sta frame_ready
@done:
    jsr update_music    ; depois da PPU; toca mesmo em quadro atrasado
    pla
    tay
    pla
    tax
    pla
    rti
.endproc

.proc irq
    rti
.endproc

.segment "VECTORS"
    .word nmi, reset, irq
