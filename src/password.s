; Senha: guarda a próxima fase e as vidas. Dinheiro e torres reiniciam a cada
; fase, então não precisam entrar. Os códigos vêm de tools/gen_assets.py.
.include "common.inc"
.import load_screen, vbuf_start, vbuf_put, open_intro
.export open_password, update_password, write_password

LETTERS_ADDR = $2000 + 32*PW_ENTRY_ROW + PW_ENTRY_COL
CURSOR_ADDR  = LETTERS_ADDR + 32
WRONG_ADDR   = $2000 + 32*PW_WRONG_ROW + PW_WRONG_COL
CLEAR_ADDR   = $2000 + 32*PW_SHOW_ROW + PW_SHOW_COL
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

; Procura a senha digitada na tabela; se for válida, abre a fase.
.proc check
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

; Escreve a senha na tela de abertura ou de fim de fase, com a renderização
; desligada. Na abertura, leva à fase que vai começar; ao concluir, à próxima.
; Nos dois casos, com as vidas atuais.
; Altera: A, X, Y, ptr, tmp0, tmp1
.proc write_password
    ldx level
    lda #<INTRO_ADDR
    sta tmp1
    ldy #>INTRO_ADDR
    lda state
    cmp #STATE_CLEAR
    bne :+
    inx                 ; a próxima fase
    lda #<CLEAR_ADDR
    sta tmp1
    ldy #>CLEAR_ADDR
:   lda lives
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
    sty PPUADDR         ; Y:tmp1 = endereço (os laços acima não mexem em Y)
    lda tmp1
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
