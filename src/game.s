; Partida: fases, ondas e inimigos
.include "common.inc"
.import load_screen, update_build, update_towers, update_shots
.export start_phase, update_play, kill_enemy

.segment "CODE"
; Começa a fase "level" com as vidas atuais e mostra o mapa.
; Altera: A, X, Y, ptr
.proc start_phase
    lda lives
    sta lives_start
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
    lda #<START_MONEY
    sta money
    lda #>START_MONEY
    sta money+1
    lda #STATE_PLAY
    jsr load_screen
    lda #1
    sta hud_dirty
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

; Um quadro da partida.
; Altera: A, X, Y, ptr, tmp0-tmp5
.proc update_play
    jsr update_build
    jsr call_wave
    jsr spawn
    jsr move_enemies
    lda lives
    bne @alive
    lda #STATE_LOSE
    jmp load_screen
@alive:
    jsr update_towers
    jsr update_shots
    jmp end_wave
.endproc

; Start chama a próxima onda.
.proc call_wave
    lda wave_active
    bne @done
    lda pad1_new
    and #PAD_START
    beq @done
    ldx wave
    lda wave_weak, x
    sta pending_weak
    clc
    adc wave_strong, x
    sta wave_total
    lda wave_strong, x
    sta pending_strong
    lda #0
    sta mix_acc
    lda #1
    sta wave_active
    sta spawn_timer
@done:
    rts
.endproc

; Cria um inimigo por intervalo, intercalando os tipos.
.proc spawn
    lda wave_active
    beq @done
    lda pending_weak
    ora pending_strong
    beq @done
    lda spawn_timer
    cmp #1
    beq @ready
    dec spawn_timer
@done:
    rts
@ready:
    ldx #MAX_ENEMIES-1
@find:
    lda enemy_alive, x
    beq @free
    dex
    bpl @find
    rts                 ; limite de inimigos: tenta no próximo quadro
@free:
    ldy wave
    lda mix_acc
    clc
    adc wave_strong, y
    cmp wave_total
    bcc @weak
    sbc wave_total
    sta mix_acc
    dec pending_strong
    ldy #1
    bne @create
@weak:
    sta mix_acc
    dec pending_weak
    ldy #0
@create:
    tya
    sta enemy_type, x
    sty tmp0
    lda level
    asl a
    ora tmp0            ; índice = fase * 2 + tipo
    tay
    lda enemy_start_hp, y
    sta enemy_hp, x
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
    lda #SPAWN_INTERVAL
    sta spawn_timer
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
    jsr kill_enemy
    lda lives
    beq @skip
    dec lives
    lda #1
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
.proc end_wave
    lda wave_active
    beq @done
    lda pending_weak
    ora pending_strong
    ora alive_count
    bne @done
    sta wave_active
    lda wave
    cmp #WAVE_COUNT-1
    beq @win
    inc wave
    lda #1
    sta hud_dirty
@done:
    rts
@win:
    ldx level
    cpx #LEVEL_COUNT-1
    beq @victory
    lda #STATE_CLEAR
    jmp load_screen
@victory:
    lda #STATE_WIN
    jmp load_screen
.endproc

.segment "RODATA"
wave_weak:      .byte WAVE_WEAK_LIST
wave_strong:    .byte WAVE_STRONG_LIST
.assert wave_strong - wave_weak = WAVE_COUNT, error, "uma quantidade por onda"
.assert * - wave_strong = WAVE_COUNT, error, "uma quantidade por onda"
enemy_start_hp: .byte ENEMY_HP_LIST
.assert * - enemy_start_hp = LEVEL_COUNT*2, error, "um par de vidas por fase"
enemy_speed:    .byte ENEMY_WEAK_SPEED, ENEMY_STRONG_SPEED
level_data:
    .word level_1, level_2, level_3, level_4, level_5, level_6
level_1: .incbin "level1.bin"
level_2: .incbin "level2.bin"
level_3: .incbin "level3.bin"
level_4: .incbin "level4.bin"
level_5: .incbin "level5.bin"
level_6: .incbin "level6.bin"
