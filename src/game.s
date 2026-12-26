; Partida: fases, ondas e inimigos
.include "common.inc"
.import load_screen, update_build, update_towers, update_shots
.import save_score, add_score, update_hi_score
.export start_phase, update_play, kill_enemy

.segment "CODE"
; Começa a fase "level" com as vidas atuais e mostra o mapa.
; Altera: A, X, Y, ptr
.proc start_phase
    lda lives
    sta lives_start
    jsr save_score
    jsr load_level
    ldx #MAX_ENEMIES-1
    lda #0
@enemies:
    sta enemy_alive, x
    dex
    bpl @enemies
    ldx #SLOT_COUNT-1
@towers:
    sta tower_type, x
    sta tower_level, x
    sta tower_cooldown, x
    sta shot_active, x
    dex
    bpl @towers
    sta wave
    sta wave_active
    sta alive_count
    sta cursor
    sta menu_open
    sta menu_sel
    sta paused
    lda #WAVE_DELAY
    sta wave_timer
    lda #<START_MONEY
    sta money
    lda #>START_MONEY
    sta money+1
    jsr keep_gold
    lda #STATE_PLAY
    jsr load_screen
    lda #1
    sta hud_dirty
    sta menu_dirty      ; a tela nova vem sem o "2X"
    rts
.endproc

; Copia os dados da fase da ROM para a RAM.
; Altera: A, X, Y, ptr
.proc load_level
    lda level
    asl a
    tax
    lda level_data, x
    sta ptr
    lda level_data+1, x
    sta ptr+1
    ldy #0
@copy:
    lda (ptr), y
    sta level_ram, y
    iny
    cpy #<LEVEL_SIZE
    bne @copy
    rts
.endproc

; Um quadro da partida. Start pausa e continua; pausado, nada anda nem responde.
; Select liga e desliga o 2x, que simula dois passos por quadro.
; Altera: A, X, Y, ptr, tmp0-tmp5
.proc update_play
    lda pad1_new
    and #PAD_START
    beq :+
    lda paused
    eor #1
    sta paused
    lda #1
    sta menu_dirty      ; a linha do menu mostra "PAUSED" ou volta ao que era
:   lda paused
    beq :+
    rts
:   lda pad1_new
    and #PAD_SELECT
    beq :+
    lda fast
    eor #1
    sta fast
    lda #1
    sta menu_dirty
:   jsr update_build    ; seletor e menus não aceleram
    jsr step
    lda fast
    beq @done
    lda state           ; o primeiro passo pode ter encerrado a partida
    cmp #STATE_PLAY
    bne @done
    jsr step
@done:
    jmp keep_gold
.endproc

; Tesouro real: repõe o ouro antes de o HUD ser desenhado.
; Altera: A
.proc keep_gold
    lda cheats
    and #CHEAT_GOLD
    beq @done
    lda #<9999
    sta money
    lda #>9999
    sta money+1
@done:
    rts
.endproc

; Um passo da simulação: ondas, inimigos, torres e projéteis.
; Altera: A, X, Y, ptr, tmp0-tmp5
.proc step
    jsr call_wave
    jsr spawn
    jsr move_enemies
    lda lives
    bne @alive
    jsr update_hi_score
    lda #STATE_LOSE
    jmp load_screen
@alive:
    jsr update_towers
    jsr update_shots
    jmp end_wave
.endproc

; A próxima onda começa sozinha, WAVE_DELAY quadros depois do fim da anterior
; (ou do começo da fase).
.proc call_wave
    lda wave_active
    bne @done
    dec wave_timer
    bne @done
    lda level
    asl a
    tax
    lda level_waves, x
    sta ptr
    lda level_waves+1, x
    sta ptr+1
    lda wave
    asl a
    asl a
    adc wave            ; onda * ENEMY_TYPES
    tay
    ldx #0
@type:
    lda (ptr), y
    sta pending, x
    lda stagger, x
    sta spawn_timer, x
    iny
    inx
    cpx #ENEMY_TYPES
    bne @type
    lda #1
    sta wave_active
@done:
    rts
.endproc

.assert ENEMY_TYPES = 5, error, "call_wave e spawn assumem 5 tipos"

; Cada tipo surge no próprio intervalo.
; Altera: A, X, Y, tmp0-tmp1
.proc spawn
    lda wave_active
    beq @done
    ldy #ENEMY_TYPES-1
@type:
    lda pending, y
    beq @next
    lda spawn_timer, y
    cmp #1
    beq @ready
    sec
    sbc #1
    sta spawn_timer, y
    bne @next
@ready:
    ldx #MAX_ENEMIES-1
@find:
    lda enemy_alive, x
    beq @free
    dex
    bpl @find
    bmi @next           ; limite de inimigos: tenta no próximo quadro
@free:
    jsr create_enemy
@next:
    dey
    bpl @type
@done:
    rts
.endproc

; Entrada: X = vaga, Y = tipo (preservados)
; Altera:  A, tmp0-tmp1
.proc create_enemy
    tya
    sta enemy_type, x
    sty tmp0
    lda level           ; índice = (fase * ENEMY_TYPES + tipo) * 2
    asl a
    sta tmp1
    asl a
    asl a
    adc tmp1            ; fase * 10
    adc tmp0
    adc tmp0
    tay
    lda level_hp, y
    sta enemy_hp, x
    lda level_hp+1, y
    sta enemy_hp_hi, x
    lda cheats
    and #CHEAT_NIGHT
    beq @life
    asl enemy_hp, x     ; o dobro de vida, até 65535
    rol enemy_hp_hi, x
    bcc @life
    lda #$FF
    sta enemy_hp, x
    sta enemy_hp_hi, x
@life:
    ldy tmp0
    lda enemy_spawn, y
    sta spawn_timer, y
    lda pending, y
    sec
    sbc #1
    sta pending, y
    lda #1
    sta enemy_alive, x
    lda start_x
    sta enemy_x, x
    lda start_y
    sta enemy_y, x
    lda #0
    sta enemy_frac, x
    sta enemy_slow, x
    sta enemy_seg, x
    sta enemy_dist_lo, x
    sta enemy_dist_hi, x
    lda segment_length
    sta enemy_left, x
    inc alive_count
    cpy #ENEMY_DRAGON     ; o dragão chega rugindo
    bne @quiet
    lda #1
    sta sfx_req+SFX_DRAGON
@quiet:
    rts
.endproc

; Anda no máximo 1 px por quadro ao longo dos trechos.
.proc move_enemies
    ldx #MAX_ENEMIES-1
@next:
    lda enemy_alive, x
    beq @skip
    ldy enemy_type, x
    lda enemy_speed, y
    ldy enemy_slow, x
    beq :+
    dec enemy_slow, x
    lsr a               ; lento: metade da velocidade
:   clc
    adc enemy_frac, x
    sta enemy_frac, x
    bcc @skip
    inc enemy_dist_lo, x
    bne @step
    inc enemy_dist_hi, x
@step:
    ldy enemy_seg, x
    lda enemy_x, x
    clc
    adc segment_dx, y
    sta enemy_x, x
    lda enemy_y, x
    clc
    adc segment_dy, y
    sta enemy_y, x
    dec enemy_left, x
    bne @skip
    iny
    cpy segment_count
    beq @base
    tya
    sta enemy_seg, x
    lda segment_length, y
    sta enemy_left, x
@skip:
    dex
    bpl @next
    rts
@base:
    lda enemy_type, x
    sta tmp0
    jsr kill_enemy
    lda lives
    beq @skip
    lda tmp0
    cmp #ENEMY_DRAGON     ; o dragão na base encerra a fase
    bne @one
    lda #1
    sta lives
@one:
    dec lives
    lda #1
    sta sfx_req+SFX_LIFE
    sta hud_dirty
    bne @skip
.endproc

; Remove o inimigo e os projéteis que o perseguiam.
; Entrada: X = inimigo
; Altera:  A, Y
.proc kill_enemy
    lda #0
    sta enemy_alive, x
    dec alive_count
    ldy #SLOT_COUNT-1
@shot:
    lda shot_active, y
    beq @skip
    txa
    cmp shot_target, y
    bne @skip
    lda #0
    sta shot_active, y
@skip:
    dey
    bpl @shot
    rts
.endproc

; Fecha a onda quando não sobra inimigo; depois da última, conclui a fase.
; Concluir uma fase com dragão devolve uma vida perdida.
.proc end_wave
    lda wave_active
    beq @done
    lda alive_count
    ldx #ENEMY_TYPES-1
@type:
    ora pending, x
    dex
    bpl @type
    tax
    bne @done
    sta wave_active
    ldx level
    ldy wave
    iny
    tya
    cmp level_wave_count, x
    beq @win
    sta wave
    lda #WAVE_DELAY
    sta wave_timer
    lda #1
    sta hud_dirty
@done:
    rts
@win:
    ldx level
    lda level_has_dragon, x
    beq @score
    lda lives
    cmp #START_LIVES    ; só recupera vida perdida
    bcs @score
    inc lives           ; antes do bônus: a vida recuperada também pontua
@score:
    ldx lives           ; bônus por vida que sobrou
@bonus:
    lda #SCORE_LIFE
    jsr add_score
    dex
    bne @bonus
    ldx level
    cpx #LEVEL_COUNT-1
    beq @victory
    lda #CLEAR_FRAMES
    sta wave_timer      ; a partida acabou: o contador fica livre
    lda #STATE_CLEAR
    jmp load_screen
@victory:
    lda #1
    sta sfx_req+SFX_VICTORY
    jsr update_hi_score
    lda #0              ; os cheats acabam com o jogo
    sta cheats
    sta cheats_off
    lda #STATE_WIN
    jmp load_screen
.endproc

.segment "RODATA"
.include "waves.inc"
stagger:        .byte 1, 9, 17, 25, 33   ; para os tipos não surgirem no mesmo ponto
level_data:
.repeat LEVEL_COUNT, i
    .word levels + i*LEVEL_SIZE
.endrepeat
levels: .incbin "levels.bin"
