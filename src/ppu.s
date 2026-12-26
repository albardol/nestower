; Acesso à PPU e buffer de VRAM
.include "common.inc"
.include "palettes.inc"
.import write_password, write_scores, write_cheats

LEVEL_COLS  = 16
LEVEL_ROWS  = 12
LAYOUT_SIZE = LEVEL_COLS*LEVEL_ROWS + 64   ; grade e atributos
PROMPT_ADDR = $2000 + 32*PROMPT_ROW + PROMPT_COL
TITLE_PROMPT_ADDR = $2000 + 32*TITLE_PROMPT_ROW + PROMPT_COL
.export load_screen, wait_frame, vram_flush, vbuf_start, vbuf_put, blink_prompt

.segment "CODE"
; Espera o NMI consumir o quadro (frame_ready deve estar em 1).
; Altera: A
.proc wait_frame
@wait:
    lda frame_ready
    bne @wait
    rts
.endproc

; Envia as 32 cores apontadas por ptr. Só com a renderização desligada.
; Altera: A, Y
.proc load_palettes
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    tay
@loop:
    lda (ptr), y
    sta PPUDATA
    iny
    cpy #32
    bne @loop
    rts
.endproc

; Troca de tela: desliga a renderização e escreve a nametable inteira.
; Entrada: A = novo estado
; Altera:  A, X, Y, ptr
.proc load_screen
    sta state
    ldx #PPUCTRL_ON
    cmp #STATE_TITLE
    bne :+
    ldx #PPUCTRL_TITLE
:   stx ctrl_shadow     ; entra junto com a tela apagada
    lda #0
    sta mask_shadow
    sta vbuf_len
    sta vbuf
    sta blink_timer     ; a tela nova começa com o texto aceso
    lda #1
    sta frame_ready
    jsr wait_frame      ; o NMI aplica a máscara desligada

    ldx #<palettes      ; o título tem paletas próprias, tiradas das imagens
    ldy #>palettes
    lda state
    cmp #STATE_TITLE
    bne :+
    ldx #<title_palettes
    ldy #>title_palettes
:   stx ptr
    sty ptr+1
    jsr load_palettes

    lda state
    cmp #STATE_PLAY     ; a partida é montada a partir da grade da fase
    bne @fixed
    jsr draw_level
    jmp @done
@fixed:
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
    jsr write_scores
    lda state
    cmp #STATE_TITLE
    bne :+
    jsr write_cheats
:   lda state
    cmp #STATE_INTRO
    bne :+
    jsr write_intro
    jsr write_password
:
@done:
    lda #PPUMASK_ON     ; ligada pelo próximo NMI
    sta mask_shadow
    rts
.endproc

; Pisca o "PRESS START" nas telas que o têm. Só escreve na troca, pelo buffer.
; Altera: A, X, Y, tmp0
.proc blink_prompt
    lda state
    cmp #STATE_TITLE
    beq @count
    cmp #STATE_WIN
    beq @count
    cmp #STATE_LOSE
    beq @count
    cmp #STATE_INTRO
    bne @done
@count:
    inc blink_timer
    lda blink_timer
    and #BLINK_FRAMES-1
    bne @done
    ldx #>PROMPT_ADDR
    ldy #<PROMPT_ADDR
    lda state
    cmp #STATE_TITLE    ; no título o texto fica mais embaixo, sob o castelo
    bne :+
    ldx #>TITLE_PROMPT_ADDR
    ldy #<TITLE_PROMPT_ADDR
:   lda #PROMPT_LEN
    jsr vbuf_start
    ldy #0
@char:
    lda blink_timer
    and #BLINK_FRAMES   ; metade do ciclo apagada
    beq @lit
    lda #' '
    bne @put
@lit:
    lda prompt_text, y
@put:
    jsr vbuf_put
    iny
    cpy #PROMPT_LEN
    bne @char
@done:
    rts
.endproc

; Monta a tela da fase "level" na VRAM. Só com a renderização desligada.
; Altera: A, X, Y, ptr, tmp0-tmp3
.proc draw_level
    lda level
    asl a
    tax
    lda level_layouts, x
    sta ptr
    lda level_layouts+1, x
    sta ptr+1

    lda #' '            ; tmp1 = dezena, tmp2 = unidade do número da fase
    sta tmp1
    ldx level
    inx
    txa
@tens:
    cmp #10
    bcc @units
    sbc #10
    pha
    lda tmp1
    cmp #' '
    bne :+
    lda #'0'
:   clc
    adc #1
    sta tmp1
    pla
    bne @tens
    lda #0
@units:
    ora #'0'
    sta tmp2

    bit PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    jsr @blank_row
    ldx #0              ; linha de status
@hud:
    lda hud_row, x
    cpx #HUD_LEVEL_COL
    bne :+
    lda tmp1
:   cpx #HUD_LEVEL_COL+1
    bne :+
    lda tmp2
:   sta PPUDATA
    inx
    cpx #32
    bne @hud
    jsr @blank_row
    jsr @blank_row

    lda #0
    sta tmp0            ; linha de blocos: 0 a 12 (a 12 é só fundo)
@row:
    lda #0
    jsr @half
    lda #2
    jsr @half
    lda ptr
    clc
    adc #LEVEL_COLS
    sta ptr
    bcc :+
    inc ptr+1
:   inc tmp0
    lda tmp0
    cmp #LEVEL_ROWS+1
    bne @row

    ; atributos: depois da grade; ptr já andou uma linha além dela
    lda ptr
    sec
    sbc #LEVEL_COLS
    sta ptr
    bcs :+
    dec ptr+1
:   bit PPUSTATUS
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    ldy #0
@attr:
    lda (ptr), y
    sta PPUDATA
    sta attr_shadow, y
    iny
    cpy #64
    bne @attr
    rts

; uma linha de 32 tiles em branco
@blank_row:
    ldx #32
    lda #' '
:   sta PPUDATA
    dex
    bne :-
    rts

; metade de uma linha de blocos; A = 0 (de cima) ou 2 (de baixo)
@half:
    sta tmp3
    ldy #0
@block:
    lda tmp0
    cmp #LEVEL_ROWS
    lda #0              ; depois do mapa, só fundo
    bcs :+
    lda (ptr), y
:   asl a
    asl a
    adc tmp3
    tax
    lda block_tiles, x
    sta PPUDATA
    lda block_tiles+1, x
    sta PPUDATA
    iny
    cpy #LEVEL_COLS
    bne @block
    rts
.endproc

; Escreve o número e o nome da fase "level" na tela de abertura, com a
; renderização desligada.
; Altera: A, X, Y, ptr
.proc write_intro
    lda level           ; ptr = intro_text + level * 64
    lsr a
    lsr a
    sta ptr+1
    lda level
    and #3
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc #<intro_text
    sta ptr
    lda ptr+1
    adc #>intro_text
    sta ptr+1

    ldy #0
    ldx #>($2000 + 32*INTRO_NUMBER_ROW)
    lda #<($2000 + 32*INTRO_NUMBER_ROW)
    jsr @row
    ldx #>($2000 + 32*INTRO_NAME_ROW)
    lda #<($2000 + 32*INTRO_NAME_ROW)
@row:                   ; 32 tiles de (ptr),y no endereço X:A
    bit PPUSTATUS
    stx PPUADDR
    sta PPUADDR
    ldx #32
:   lda (ptr), y
    sta PPUDATA
    iny
    dex
    bne :-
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
    .word screen_title, 0, screen_win, screen_lose, screen_clear, screen_password, screen_intro
level_layouts:
.repeat LEVEL_COUNT, i
    .word screen_levels + i*LAYOUT_SIZE
.endrepeat

palettes:               ; cores em include/palettes.inc
    ; fundo
    .byte COLOR_BACKDROP, BG_PAL_TOWERS_A
    .byte COLOR_BACKDROP, BG_PAL_TOWERS_B
    .byte COLOR_BACKDROP, BG_PAL_SCENERY
    .byte COLOR_BACKDROP, BG_PAL_HUD
    ; sprites
    .byte COLOR_BACKDROP, SPR_PAL_ENEMY_ART
    .byte COLOR_BACKDROP, SPR_PAL_ENEMIES_B
    .byte COLOR_BACKDROP, SPR_PAL_SHOT
    .byte COLOR_BACKDROP, SPR_PAL_FREE

prompt_text:  .byte "PRESS START"
.assert * - prompt_text = PROMPT_LEN, error, "texto com tamanho errado"
screen_title: .incbin "title.nam"
title_palettes: .incbin "title.pal"
screen_win:   .incbin "win.nam"
screen_lose:  .incbin "lose.nam"
screen_clear: .incbin "clear.nam"
screen_password: .incbin "password.nam"
screen_intro: .incbin "intro.nam"
intro_text:   .incbin "intro.txt"
screen_levels: .incbin "levels.map"
hud_row:       .incbin "hud.row"
; 4 tiles por tipo de bloco, na ordem de BLOCK_CODE em tools/gen_assets.py
block_tiles:
    .repeat 4, i
    .byte TILE_GROUND+i
    .endrepeat
    .repeat 4, i
    .byte TILE_PATH+i
    .endrepeat
    .repeat 4, i
    .byte TILE_BASE+i
    .endrepeat
    .repeat 4, i
    .byte TILE_SLOT+i
    .endrepeat
    .repeat 4
    .byte TILE_EMPTY
    .endrepeat
