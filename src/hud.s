; HUD (vida, dinheiro, pontos, fase-onda) e menus de construção e evolução
.include "common.inc"
.import vbuf_start, vbuf_put, sell_index, put_score
.export update_hud

LIFE_ADDR  = $2000 + 32*1 + HUD_LIFE_COL
LIFE_SLOTS = 5
MONEY_ADDR = $2000 + 32*1 + HUD_MONEY_COL
WAVE_ADDR  = $2000 + 32*1 + HUD_WAVE_COL
MENU_ADDR  = $2000 + 32*2 + 4
MENU_LEN   = 24
SPEED_ADDR = MENU_ADDR + MENU_LEN   ; 2 colunas livres no fim da linha
.assert START_LIVES <= LIFE_SLOTS, error, "a barra de vida tem 5 segmentos"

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
    jsr put_score
@menu:
    lda menu_dirty
    beq @done
    lda #0
    sta menu_dirty
    jsr put_menu
    jsr put_speed
@done:
    rts
.endproc

.proc put_status
    lda #LIFE_SLOTS
    ldx #>LIFE_ADDR
    ldy #<LIFE_ADDR
    jsr vbuf_start
    ldy #0              ; um segmento por vida possível
@life:
    lda #TILE_LIFE
    cpy lives
    bcc :+
    lda #TILE_LOST
:   jsr vbuf_put
    iny
    cpy #LIFE_SLOTS
    bne @life

    lda #4
    ldx #>MONEY_ADDR
    ldy #<MONEY_ADDR
    jsr vbuf_start
    lda money
    sta tmp1
    lda money+1
    sta tmp2
    lda #<1000
    ldx #>1000
    jsr put_digit
    lda #100
    ldx #0
    jsr put_digit
    lda #10
    ldx #0
    jsr put_digit
    lda tmp1
    ora #'0'
    jsr vbuf_put

    lda #2
    ldx #>WAVE_ADDR
    ldy #<WAVE_ADDR
    jsr vbuf_start
    ldy wave
    iny                 ; número exibido: 1 a 19
    cpy #10
    bcs @two
    tya
    ora #'0'
    jsr vbuf_put
    lda #' '
    jmp vbuf_put
@two:
    lda #'1'
    jsr vbuf_put
    tya
    sec
    sbc #10
    ora #'0'
    jmp vbuf_put
.endproc

; Escreve um dígito de tmp2:tmp1 por subtrações sucessivas.
; Entrada: X:A = peso
; Saída:   tmp2:tmp1 = resto
; Altera:  A, X, Y, tmp0, tmp3
.proc put_digit
    sta tmp0
    stx tmp3
    ldy #'0'
@loop:
    lda tmp1
    sec
    sbc tmp0
    tax
    lda tmp2
    sbc tmp3
    bcc @done
    sta tmp2
    stx tmp1
    iny
    bne @loop
@done:
    tya
    jmp vbuf_put
.endproc

; "2X" enquanto a partida estiver acelerada.
; Altera: A, X, Y, tmp0
.proc put_speed
    lda #2
    ldx #>SPEED_ADDR
    ldy #<SPEED_ADDR
    jsr vbuf_start
    lda fast
    beq @off
    lda #'2'
    jsr vbuf_put
    lda #'X'
    jmp vbuf_put
@off:
    lda #' '
    jsr vbuf_put
    jmp vbuf_put
.endproc

; Linha do menu, na paleta do HUD (opção sem dinheiro fica apagada).
; Altera: A, X, Y, tmp0-tmp5
.proc put_menu
    lda #MENU_LEN
    ldx #>MENU_ADDR
    ldy #<MENU_ADDR
    jsr vbuf_start
    lda paused
    bne @paused         ; cobre o menu, que continua aberto
    lda menu_open
    beq @blank
    cmp #2
    beq @upgrade

    ; construção: uma torre por vez
    ldy menu_sel
    jsr check_money
    lda menu_sel
    jsr times_menu_len
    lda #MENU_LEN
    sta tmp1
@text:
    lda menu_text, y
    ora tmp5            ; apaga se não houver dinheiro
    jsr vbuf_put
    iny
    dec tmp1
    bne @text
    rts

@paused:
    ldy #0
:   lda paused_text, y
    jsr vbuf_put
    iny
    cpy #MENU_LEN
    bne :-
    rts

@blank:
    ldy #MENU_LEN
@erase:
    lda #' '
    jsr vbuf_put
    dey
    bne @erase
    rts

@upgrade:
    lda menu_sel
    bne @sell
    ldx cursor
    lda tower_level, x
    cmp #TOWER_MAX_LEVEL-1
    beq @max
    clc
    adc #'2'            ; próximo nível
    sta tmp2
    ldy tower_type, x
    dey
    jsr check_money
    ldx cursor
    lda tower_type, x
    sec
    sbc #1
    jsr times_menu_len
    jmp @copy
@max:
    lda #0
    sta tmp5
    ldy #MENU_LEN*TOWER_COUNT
@copy:
    lda #MENU_LEN
    sta tmp1
@char:
    lda upgrade_text, y
    cmp #'#'
    bne :+
    lda tmp2
:   ora tmp5
    jsr vbuf_put
    iny
    dec tmp1
    bne @char
    rts

@sell:                  ; texto fixo com o valor desta torre no meio
    ldy #0
:   lda sell_text, y
    jsr vbuf_put
    iny
    cpy #SELL_PREFIX
    bne :-
    ldx cursor
    jsr sell_index
    tya
    asl a
    asl a               ; 4 letras por valor
    tay
    lda #4
    sta tmp1
:   lda sell_price, y
    jsr vbuf_put
    iny
    dec tmp1
    bne :-
    ldy #SELL_PREFIX
:   lda sell_text, y
    jsr vbuf_put
    iny
    cpy #MENU_LEN-4
    bne :-
    rts
.endproc

; Entrada: A = índice de 0 a 3
; Saída:   Y = A * MENU_LEN (24)
; Altera:  A, tmp1
.proc times_menu_len
    asl a
    asl a
    asl a               ; A * 8
    sta tmp1
    asl a               ; A * 16
    adc tmp1
    tay
    rts
.endproc

; Entrada: Y = tipo - 1 (preservado)
; Saída:   tmp5 = DIM sem dinheiro ou 0
; Altera:  A
.proc check_money
    lda #0
    sta tmp5
    lda money+1
    bne @done
    lda money
    cmp tower_price, y
    bcs @done
    lda #DIM
    sta tmp5
@done:
    rts
.endproc

.segment "RODATA"
tower_price:
    .byte TOWER_ARCHER_COST, TOWER_BOMBARD_COST, TOWER_BALLISTA_COST, TOWER_FROST_ORB_COST

paused_text:
    .byte "         PAUSED         "
.assert * - paused_text = MENU_LEN, error, "texto de pausa com tamanho errado"

menu_text:
    .byte "< ARCHER         ", .sprintf("$%3d > ", TOWER_ARCHER_COST)
    .byte "< BOMBARD        ", .sprintf("$%3d > ", TOWER_BOMBARD_COST)
    .byte "< BALLISTA       ", .sprintf("$%3d > ", TOWER_BALLISTA_COST)
    .byte "< FROST ORB      ", .sprintf("$%3d > ", TOWER_FROST_ORB_COST)
.assert * - menu_text = MENU_LEN*TOWER_COUNT, error, "menu com tamanho errado"

upgrade_text:           ; "#" vira o número do próximo nível
    .byte "< UPGRADE LEVEL # ", .sprintf("$%3d >", TOWER_ARCHER_COST)
    .byte "< UPGRADE LEVEL # ", .sprintf("$%3d >", TOWER_BOMBARD_COST)
    .byte "< UPGRADE LEVEL # ", .sprintf("$%3d >", TOWER_BALLISTA_COST)
    .byte "< UPGRADE LEVEL # ", .sprintf("$%3d >", TOWER_FROST_ORB_COST)
    .byte "< MAX LEVEL           > "
.assert * - upgrade_text = MENU_LEN*(TOWER_COUNT+1), error, "menu de evolução com tamanho errado"

SELL_PREFIX = 17
sell_text:              ; o valor entra depois do prefixo
    .byte "< SELL           ", " > "
.assert * - sell_text = MENU_LEN-4, error, "menu de venda com tamanho errado"
sell_price:             ; 3 níveis por torre
    .byte .sprintf("$%3d", SELL_ARCHER_1), .sprintf("$%3d", SELL_ARCHER_2), .sprintf("$%3d", SELL_ARCHER_3)
    .byte .sprintf("$%3d", SELL_BOMBARD_1), .sprintf("$%3d", SELL_BOMBARD_2), .sprintf("$%3d", SELL_BOMBARD_3)
    .byte .sprintf("$%3d", SELL_BALLISTA_1), .sprintf("$%3d", SELL_BALLISTA_2), .sprintf("$%3d", SELL_BALLISTA_3)
    .byte .sprintf("$%3d", SELL_FROST_ORB_1), .sprintf("$%3d", SELL_FROST_ORB_2), .sprintf("$%3d", SELL_FROST_ORB_3)
