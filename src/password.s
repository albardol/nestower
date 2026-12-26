; Senha: guarda a próxima fase e as vidas. Dinheiro e torres reiniciam a cada
; fase, então não precisam entrar. Os códigos vêm de tools/gen_assets.py.
.include "common.inc"
.import load_screen, vbuf_start, vbuf_put, open_intro, clear_score
.export open_password, update_password, write_password, write_cheats

LETTERS_ADDR = $2000 + 32*PW_ENTRY_ROW + PW_ENTRY_COL
CURSOR_ADDR  = LETTERS_ADDR + 32
WRONG_ADDR   = $2000 + 32*PW_WRONG_ROW + PW_WRONG_COL
INTRO_ADDR   = $2000 + 32*INTRO_PW_ROW + PW_SHOW_COL
FIELD_LEN    = PW_LENGTH*2 - 1      ; letras separadas por um espaço

.segment "BSS"
pw_letter:  .res PW_LENGTH  ; posição de cada letra no alfabeto
pw_pos:     .res 1
pw_wrong:   .res 1

.segment "CODE"
; Abre a tela de senha com os campos no começo (a tela já vem desenhada assim).
; Altera: A, X, Y, ptr
.proc open_password
    ldx #PW_LENGTH-1
    lda #0
@clear:
    sta pw_letter, x
    dex
    bpl @clear
    sta pw_pos
    sta pw_wrong
    lda #STATE_PASSWORD
    jmp load_screen
.endproc

; Um quadro da tela de senha.
; Altera: A, X, Y, ptr, tmp0-tmp2
.proc update_password
    lda pad1_new
    bne :+
    rts
:   and #PAD_B
    beq :+
    lda #STATE_TITLE
    jmp load_screen
:   lda pad1_new
    and #PAD_START
    beq :+
    jmp check
:   ldx pw_pos
    lda pad1_new
    and #PAD_UP
    beq :+
    inc pw_letter, x
:   lda pad1_new
    and #PAD_DOWN
    beq :+
    dec pw_letter, x
:   lda pw_letter, x
    and #PW_LETTERS-1
    sta pw_letter, x
    lda pad1_new
    and #PAD_LEFT
    beq :+
    dex
:   lda pad1_new
    and #PAD_RIGHT
    beq :+
    inx
:   txa
    and #PW_LENGTH-1
    sta pw_pos
    lda #0
    sta pw_wrong
    jmp draw_fields
.endproc

; Procura a senha digitada na tabela; se for válida, abre a fase. Um código de
; cheat liga ou desliga o cheat e volta ao título.
.proc check
    ldx #0              ; X percorre os códigos, tmp0 é o bit do cheat
    lda #CHEAT_GOLD
    sta tmp0
@cheat:
    ldy #0
@compare:
    lda cheat_codes, x
    cmp pw_letter, y
    bne @other
    inx
    iny
    cpy #PW_LENGTH
    bne @compare
    lda cheats
    eor tmp0
    sta cheats
    eor #$FF            ; se apagou o bit, o título avisa "OFF"
    and tmp0
    sta cheats_off
    lda #STATE_TITLE
    jmp load_screen
@other:
    inx                 ; vai ao começo do código seguinte
    iny
    cpy #PW_LENGTH
    bne @other
    asl tmp0
    cpx #CHEAT_COUNT*PW_LENGTH
    bne @cheat

    lda #<password_codes
    sta ptr
    lda #>password_codes
    sta ptr+1
    lda #0
    sta tmp0            ; fase
    sta tmp1            ; vidas - 1
@code:
    ldy #PW_LENGTH-1
@letter:
    lda (ptr), y
    cmp pw_letter, y
    bne @next
    dey
    bpl @letter
    lda tmp0
    sta level
    ldx tmp1
    inx
    stx lives
    lda #0
    sta fast            ; jogo novo começa em 1x
    jsr clear_score     ; a senha não guarda a pontuação
    jmp open_intro
@next:
    lda ptr
    clc
    adc #PW_LENGTH
    sta ptr
    bcc :+
    inc ptr+1
:   inc tmp1
    lda tmp1
    cmp #PW_LIVES
    bne @code
    lda #0
    sta tmp1
    inc tmp0
    lda tmp0
    cmp #LEVEL_COUNT    ; códigos de fases que não existem são recusados
    bne @code
    lda #1
    sta pw_wrong
    jmp draw_fields
.endproc

; Apaga as nuvens e o alto da tela do título, onde vão os avisos de cheat.
; Altera: A, X, Y
.proc clear_sky
    ldx #SKY_BLOCKS-1
@block:
    bit PPUSTATUS
    lda sky_hi, x
    sta PPUADDR
    lda sky_lo, x
    sta PPUADDR
    ldy sky_len, x
    lda #' '
@tile:
    sta PPUDATA
    dey
    bne @tile
    dex
    bpl @block
    rts
.endproc

; Escreve no título os cheats ligados (e o recém-desligado). Só com a
; renderização desligada.
; Altera: A, X, Y, tmp0-tmp1
.proc write_cheats
    lda cheats
    ora cheats_off
    beq @none
    jsr clear_sky
@none:
    ldx #0              ; cheat
    lda #CHEAT_GOLD
    sta tmp0            ; bit
@cheat:
    lda cheats
    and tmp0
    bne @on
    lda cheats_off
    and tmp0
    beq @next
    lda #CHEAT_TEXT_LEN
    bne @write          ; a segunda metade da linha diz "OFF"
@on:
    lda #0
@write:
    clc
    adc cheat_row, x
    sta tmp1
    bit PPUSTATUS
    lda cheat_addr_hi, x
    sta PPUADDR
    lda cheat_addr_lo, x
    sta PPUADDR
    ldy tmp1
    lda #CHEAT_TEXT_LEN
    sta tmp1
@char:
    lda cheat_text, y
    sta PPUDATA
    iny
    dec tmp1
    bne @char
@next:
    asl tmp0
    inx
    cpx #CHEAT_COUNT
    bne @cheat
    rts
.endproc

; Redesenha as letras, o cursor e a mensagem de erro pelo buffer de VRAM.
.proc draw_fields
    lda #FIELD_LEN
    ldx #>LETTERS_ADDR
    ldy #<LETTERS_ADDR
    jsr vbuf_start
    ldy #0
@letter:
    ldx pw_letter, y
    lda alphabet, x
    jsr vbuf_put
    iny
    cpy #PW_LENGTH
    beq @cursor
    lda #' '
    jsr vbuf_put
    jmp @letter
@cursor:
    lda #FIELD_LEN
    ldx #>CURSOR_ADDR
    ldy #<CURSOR_ADDR
    jsr vbuf_start
    lda pw_pos
    asl a
    sta tmp1
    ldy #0
@mark:
    lda #' '
    cpy tmp1
    bne :+
    lda #'-'
:   jsr vbuf_put
    iny
    cpy #FIELD_LEN
    bne @mark

    lda #PW_WRONG_LEN
    ldx #>WRONG_ADDR
    ldy #<WRONG_ADDR
    jsr vbuf_start
    ldy #0
@wrong:
    lda #' '
    ldx pw_wrong
    beq :+
    lda wrong_text, y
:   jsr vbuf_put
    iny
    cpy #PW_WRONG_LEN
    bne @wrong
    rts
.endproc

; Escreve na tela de abertura a senha da fase que vai começar, com as vidas
; atuais. Só com a renderização desligada.
; Altera: A, X, Y, ptr, tmp0
.proc write_password
    ldx level
    lda lives
    sta tmp0
    lda #<(password_codes - PW_LENGTH)  ; vidas começam em 1
    sta ptr
    lda #>(password_codes - PW_LENGTH)
    sta ptr+1
    cpx #0
    beq @lives
@level:
    lda ptr
    clc
    adc #PW_LIVES*PW_LENGTH
    sta ptr
    bcc :+
    inc ptr+1
:   dex
    bne @level
@lives:
    lda ptr
    clc
    adc #PW_LENGTH
    sta ptr
    bcc :+
    inc ptr+1
:   dec tmp0
    bne @lives

    bit PPUSTATUS
    lda #>INTRO_ADDR
    sta PPUADDR
    lda #<INTRO_ADDR
    sta PPUADDR
    ldy #0
@letter:
    lda (ptr), y
    tax
    lda alphabet, x
    sta PPUDATA
    iny
    cpy #PW_LENGTH
    bne @letter
    rts
.endproc

.assert PW_LENGTH = 4 && PW_LETTERS = 16, error, "os índices usam máscaras"

.segment "RODATA"
alphabet:       .byte PW_ALPHABET
wrong_text:     .byte "WRONG PASSWORD"
.assert * - wrong_text = PW_WRONG_LEN, error, "mensagem com tamanho errado"
password_codes: .incbin "password.bin"
cheat_codes:    .incbin "cheats.bin"
CHEAT_TEXT_LEN = 20
CHEAT_COL      = (32 - CHEAT_TEXT_LEN) / 2
cheat_row:      ; começo de cada cheat em cheat_text ("ON"; "OFF" vem em seguida)
.repeat CHEAT_COUNT, i
    .byte i * CHEAT_TEXT_LEN * 2
.endrepeat
cheat_addr_lo:
.repeat CHEAT_COUNT, i
    .byte <($2000 + 32*(TITLE_CHEAT_ROW + i) + CHEAT_COL)
.endrepeat
cheat_addr_hi:
.repeat CHEAT_COUNT, i
    .byte >($2000 + 32*(TITLE_CHEAT_ROW + i) + CHEAT_COL)
.endrepeat
SKY_BLOCKS = 7
sky_hi:         .byte $20, $21, $21, $21, $21, $21, $21
sky_lo:         .byte $C0, $20, $36, $40, $56, $60, $76
sky_len:        .byte 96, 10, 10, 10, 10, 10, 10
cheat_text:
    .byte " ROYAL TREASURE ON  "
    .byte " ROYAL TREASURE OFF "
    .byte " MASTER BUILDERS ON "
    .byte "MASTER BUILDERS OFF "
    .byte " NIGHTMARE MODE ON  "
    .byte " NIGHTMARE MODE OFF "
.assert * - cheat_text = CHEAT_COUNT*CHEAT_TEXT_LEN*2, error, "mensagens de cheat com tamanho errado"
