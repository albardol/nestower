; Construção, mira e projéteis
.include "common.inc"
.include "palettes.inc"
.import vbuf_start, vbuf_put, kill_enemy, add_score
.export update_build, update_towers, update_shots

.segment "ZEROPAGE"
reach:       .res 1      ; alcance + 1 ou raio da área + 1
reach_sq:    .res 2
skip_type:   .res 1      ; inimigo que a torre não mira
hit_row:     .res 1      ; linha da tabela de dano (torre e nível)

.segment "CODE"
; Seletor de espaço e menus de construção e evolução.
; Altera: A, X, Y, tmp0-tmp2
.proc update_build
    lda menu_open
    bne @menu

    ldx cursor
    lda pad1_new
    and #PAD_UP
    beq :+
    lda slot_up, x
    sta cursor
:   lda pad1_new
    and #PAD_DOWN
    beq :+
    lda slot_down, x
    sta cursor
:   lda pad1_new
    and #PAD_LEFT
    beq :+
    lda slot_left, x
    sta cursor
:   lda pad1_new
    and #PAD_RIGHT
    beq :+
    lda slot_right, x
    sta cursor
:   lda pad1_new
    and #PAD_A
    beq @done
    lda #1
    sta menu_dirty
    ldx cursor
    ldy tower_type, x
    beq :+
    lda #2              ; espaço ocupado: menu da torre
:   sta menu_open
    lda #0
    sta menu_sel
@done:
    rts

@menu:
    lda #1
    sta menu_dirty      ; o dinheiro pode ter mudado
    lda pad1_new
    and #PAD_B
    beq :+
    jmp @close          ; longe demais para um desvio
:   lda menu_open
    cmp #2
    beq @upgrade

    lda pad1_new        ; percorre as torres em círculo
    and #PAD_LEFT|PAD_UP
    beq :+
    dec menu_sel
:   lda pad1_new
    and #PAD_RIGHT|PAD_DOWN
    beq :+
    inc menu_sel
:   lda menu_sel
    and #TOWER_COUNT-1
    sta menu_sel
    lda pad1_new
    and #PAD_A
    beq @done
    ldy menu_sel
    jsr pay
    bcc @done           ; sem dinheiro
    ldx cursor
    iny
    tya
    sta tower_type, x
    lda #1
    sta sfx_req+SFX_BUILD
    lda cheats
    and #CHEAT_BUILD
    beq :+
    lda #TOWER_MAX_LEVEL-1
:   sta tower_level, x
    lda #0
    sta tower_cooldown, x
    jmp @draw

@upgrade:               ; menu da torre: menu_sel 0 = evoluir, 1 = vender
    lda pad1_new
    and #PAD_UP|PAD_DOWN|PAD_LEFT|PAD_RIGHT
    beq :+
    lda menu_sel
    eor #1
    sta menu_sel
:   lda pad1_new
    and #PAD_A
    beq @done
    lda menu_sel
    bne @sell
    ldx cursor
    lda tower_level, x
    cmp #TOWER_MAX_LEVEL-1
    beq @close
    ldy tower_type, x
    dey
    jsr pay
    bcs :+
    rts                 ; sem dinheiro
:   ldx cursor
    inc tower_level, x
    lda #1
    sta sfx_req+SFX_UPGRADE
@draw:
    lda #1
    sta hud_dirty
    jsr draw_tower
@close:
    lda #0
    sta menu_open
    rts
@sell:
    ldx cursor
    jsr sell_index
    lda money
    clc
    adc sell_lo, y
    sta money
    lda money+1
    adc sell_hi, y
    sta money+1
    lda #1
    sta sfx_req+SFX_SELL
    lda #0
    sta tower_type, x
    sta tower_level, x
    sta tower_cooldown, x
    sta shot_active, x  ; o projétil em voo some com a torre
    beq @draw
.endproc

; Índice de uma torre nas tabelas de venda.
; Entrada: X = espaço ocupado (preservado)
; Saída:   Y = (tipo - 1) * 3 + nível
; Com mestres de obra vale como nível 1, senão vender daria lucro.
; Altera:  A, tmp0
.export sell_index
.proc sell_index
    lda tower_type, x
    sec
    sbc #1
    sta tmp0
    asl a
    adc tmp0
    sta tmp0
    lda cheats
    and #CHEAT_BUILD
    bne @first
    lda tower_level, x
    beq @first
    clc
    adc tmp0
    tay
    rts
@first:
    ldy tmp0
    rts
.endproc
.assert TOWER_MAX_LEVEL = 3, error, "as tabelas de venda assumem 3 níveis"

; Cobra o preço de uma torre (construção ou evolução).
; Entrada: Y = tipo - 1 (preservado)
; Saída:   carry ligado se pagou
; Altera:  A, X
.proc pay
    lda money
    sec
    sbc tower_cost, y
    tax
    lda money+1
    sbc #0
    bcc @done
    sta money+1
    stx money
@done:
    rts
.endproc

; Põe no buffer os 4 tiles e o atributo do espaço (torre ou vazio).
; Entrada: X = espaço
; Altera:  A, X, Y, tmp0-tmp2
.proc draw_tower
    stx tmp1
    ldy tower_type, x
    lda tower_level, x
    asl a
    asl a
    clc
    adc tower_tile, y
    sta tmp3            ; primeiro tile do tipo e nível
    ldy slot_nt_lo, x
    lda slot_nt_hi, x
    tax
    lda #2
    jsr vbuf_start
    lda tmp3
    jsr vbuf_put
    inc tmp3
    lda tmp3
    jsr vbuf_put
    ldx tmp1
    lda slot_nt_lo, x
    clc
    adc #32             ; os espaços nunca cruzam uma página aqui
    tay
    lda slot_nt_hi, x
    tax
    lda #2
    jsr vbuf_start
    inc tmp3
    lda tmp3
    jsr vbuf_put
    inc tmp3
    lda tmp3
    jsr vbuf_put

    ldx tmp1
    ldy slot_attr, x    ; índice na tabela de atributos
    lda tower_type, x
    tax
    lda tower_attr, x
    ldx tmp1
    and slot_attr_mask, x
    sta tmp2
    lda slot_attr_mask, x
    eor #$FF
    and attr_shadow, y
    ora tmp2
    sta attr_shadow, y
    sta tmp2
    tya
    clc
    adc #$C0
    tay
    ldx #$23
    lda #1
    jsr vbuf_start
    lda tmp2
    jmp vbuf_put
.endproc

; Cada torre pronta mira o inimigo mais avançado no alcance.
; Altera: A, X, Y, tmp0-tmp4
.proc update_towers
    ldx #SLOT_COUNT-1
@tower:
    lda tower_type, x
    beq @skip
    lda tower_cooldown, x
    beq @ready
    dec tower_cooldown, x
    bne @skip
@ready:
    lda shot_active, x
    bne @skip
    jsr find_target     ; Y = alvo, ou negativo
    bmi @skip
    tya
    sta shot_target, x
    lda slot_x, x
    sta shot_x, x
    lda slot_y, x
    sta shot_y, x
    lda #1
    sta shot_active, x
    ldy tower_type, x
    lda tower_delay-1, y
    sta tower_cooldown, x
@skip:
    dex
    bpl @tower
    rts
.endproc

; Entrada: X = torre
; Saída:   Y = inimigo escolhido ou $FF
; Altera:  A, Y, tmp0-tmp5
.proc find_target
    lda tower_type, x
    asl a
    adc tower_type, x
    adc tower_level, x
    tay                 ; tipo * 3 + nível (tipo começa em 1)
    lda tower_range-3, y
    clc
    adc #1
    sta reach
    lda range_sq_lo-3, y
    sta reach_sq
    lda range_sq_hi-3, y
    sta reach_sq+1
    ldy tower_type, x
    lda tower_ignores-1, y
    sta skip_type
    lda #$FF
    sta tmp0            ; melhor até agora
    lda #0
    sta tmp1            ; distância do melhor (16 bits)
    sta tmp2
    ldy #MAX_ENEMIES-1
@enemy:
    lda enemy_alive, y
    beq @skip
    lda enemy_type, y
    cmp skip_type
    beq @skip
    lda enemy_x, y
    sec
    sbc slot_x, x
    bcs :+
    eor #$FF
    adc #1
:   cmp reach
    bcs @skip
    sta tmp3
    lda enemy_y, y
    sec
    sbc slot_y, x
    bcs :+
    eor #$FF
    adc #1
:   cmp reach
    bcs @skip
    jsr square_sum
    ; dx² + dy² <= alcance² ?
    lda reach_sq
    cmp tmp3
    lda reach_sq+1
    sbc tmp5
    bcc @skip
    lda tmp1
    cmp enemy_dist_lo, y
    lda tmp2
    sbc enemy_dist_hi, y
    bcs @skip
    lda enemy_dist_lo, y
    sta tmp1
    lda enemy_dist_hi, y
    sta tmp2
    sty tmp0
@skip:
    dey
    bpl @enemy
    ldy tmp0
    rts
.endproc

; Projéteis perseguem o alvo em linha reta, 1 px por passo.
; Altera: A, X, Y, tmp0-tmp5
.proc update_shots
    ldx #SLOT_COUNT-1
@shot:
    lda shot_active, x
    beq @skip
    jsr move_shot
@skip:
    dex
    bpl @shot
    rts
.endproc

; Entrada: X = projétil
.proc move_shot
    ldy shot_target, x
    ; tmp0 = |dx|, tmp2 = sentido x; tmp1 = |dy|, tmp3 = sentido y
    lda #1
    sta tmp2
    sta tmp3
    lda enemy_x, y
    sec
    sbc shot_x, x
    bcs :+
    eor #$FF
    adc #1
    dec tmp2
    dec tmp2
:   sta tmp0
    lda enemy_y, y
    sec
    sbc shot_y, x
    bcs :+
    eor #$FF
    adc #1
    dec tmp3
    dec tmp3
:   sta tmp1

    lda tmp0            ; chegou?
    cmp #PROJECTILE_SPEED+1
    bcs @move
    lda tmp1
    cmp #PROJECTILE_SPEED+1
    bcs @move
    jmp hit

@move:
    ldy #PROJECTILE_SPEED
    lda tmp0
    cmp tmp1
    bcc @steep
    lsr a
    sta tmp4            ; erro
@flat:
    lda shot_x, x
    clc
    adc tmp2
    sta shot_x, x
    lda tmp4
    clc
    adc tmp1
    bcs @flat_step
    cmp tmp0
    bcc @flat_next
@flat_step:
    sbc tmp0
    sta tmp4
    lda shot_y, x
    clc
    adc tmp3
    sta shot_y, x
    jmp @flat_end
@flat_next:
    sta tmp4
@flat_end:
    dey
    bne @flat
    rts
@steep:
    lda tmp1
    lsr a
    sta tmp4
@tall:
    lda shot_y, x
    clc
    adc tmp3
    sta shot_y, x
    lda tmp4
    clc
    adc tmp0
    bcs @tall_step
    cmp tmp1
    bcc @tall_next
@tall_step:
    sbc tmp1
    sta tmp4
    lda shot_x, x
    clc
    adc tmp2
    sta shot_x, x
    jmp @tall_end
@tall_next:
    sta tmp4
@tall_end:
    dey
    bne @tall
    rts
.endproc

; Entrada: A = |dy|, tmp3 = |dx|, ambos até SQUARE_MAX
; Saída:   tmp5:tmp3 = dx² + dy²
; Altera:  A (preserva X e Y)
.proc square_sum
    sta tmp5
    stx tmp4
    ldx tmp5
    lda square_lo, x
    ldx tmp3
    clc
    adc square_lo, x
    pha
    lda square_hi, x
    ldx tmp5
    adc square_hi, x
    sta tmp5
    pla
    sta tmp3
    ldx tmp4
    rts
.endproc

; Projétil chegou. Arqueiro e balista ferem o alvo; bombarda fere e
; orbe de gelo retarda todos em volta dele.
; Entrada: X = projétil (preservado)
; Altera:  A, Y, tmp0-tmp5, hit_type
.proc hit
    lda #0
    sta shot_active, x
    lda tower_type, x
    sta hit_type
    ; linha da tabela: ((tipo-1)*3 + nível) * 5
    asl a
    adc hit_type        ; tipo * 3 (carry desligado após o asl)
    adc tower_level, x
    sec
    sbc #TOWER_MAX_LEVEL
    sta tmp0
    asl a
    asl a
    adc tmp0
    sta hit_row
    ldy tower_level, x
    lda slow_time, y
    sta tmp0            ; duração da lentidão
    txa
    pha
    lda hit_type
    cmp #TYPE_BOMBARD
    beq @area
    cmp #TYPE_FROST_ORB
    beq @area
    lda shot_target, x
    tax                 ; X = inimigo
    jsr damage_enemy
    jmp @done
@area:
    ldy hit_type
    lda tower_splash-1, y
    clc
    adc #1
    sta reach
    lda splash_sq_lo-1, y
    sta reach_sq
    lda splash_sq_hi-1, y
    sta reach_sq+1
    ldy shot_target, x
    lda enemy_x, y      ; guarda o centro: o alvo pode morrer no laço
    sta tmp1
    lda enemy_y, y
    sta tmp2
    ldx #MAX_ENEMIES-1
@enemy:
    lda enemy_alive, x
    beq @next
    lda enemy_x, x
    sec
    sbc tmp1
    bcs :+
    eor #$FF
    adc #1
:   cmp reach
    bcs @next
    sta tmp3
    lda enemy_y, x
    sec
    sbc tmp2
    bcs :+
    eor #$FF
    adc #1
:   cmp reach
    bcs @next
    jsr square_sum
    lda reach_sq
    cmp tmp3
    lda reach_sq+1
    sbc tmp5
    bcc @next
    lda hit_type
    cmp #TYPE_FROST_ORB
    beq @freeze
    jsr damage_enemy
    jmp @next
@freeze:                ; não acumula nem encurta a lentidão atual
    lda enemy_type, x
    cmp #ENEMY_DRAGON     ; o dragão é imune
    beq @next
    lda tmp0
    cmp enemy_slow, x
    bcc @next
    sta enemy_slow, x
@next:
    dex
    bpl @enemy
@done:
    pla
    tax
    rts
.endproc

; Aplica o dano da tabela; recompensa se o inimigo morrer.
; Entrada: X = inimigo (preservado), hit_row
; Altera:  A, Y, tmp4
.proc damage_enemy
    lda enemy_type, x
    clc
    adc hit_row
    tay
    lda enemy_hp, x
    sec
    sbc damage_lo, y
    sta tmp4
    lda enemy_hp_hi, x
    sbc damage_hi, y
    bcc @dead
    sta enemy_hp_hi, x
    ora tmp4
    beq @dead
    lda tmp4
    sta enemy_hp, x
    rts
@dead:
    ldy enemy_type, x
    lda money
    clc
    adc enemy_reward, y
    sta money
    bcc :+
    inc money+1
:   lda #1
    sta hud_dirty
    lda enemy_type, x
    jsr add_score
    jmp kill_enemy
.endproc

.segment "RODATA"
.include "combat.inc"
; por tipo, com o espaço vazio (tipo 0) na frente
tower_tile:             ; 3 níveis de 4 tiles por tipo
    .byte TILE_SLOT, TILE_TOWER, TILE_TOWER+12, TILE_TOWER+24, TILE_TOWER+36
tower_attr:
    .byte PAL_SLOT*$55, PAL_OF_ARCHER*$55, PAL_OF_BOMBARD*$55, PAL_OF_BALLISTA*$55, PAL_OF_FROST_ORB*$55
sell_lo:
    .byte <SELL_ARCHER_1, <SELL_ARCHER_2, <SELL_ARCHER_3, <SELL_BOMBARD_1, <SELL_BOMBARD_2, <SELL_BOMBARD_3
    .byte <SELL_BALLISTA_1, <SELL_BALLISTA_2, <SELL_BALLISTA_3, <SELL_FROST_ORB_1, <SELL_FROST_ORB_2, <SELL_FROST_ORB_3
sell_hi:
    .byte >SELL_ARCHER_1, >SELL_ARCHER_2, >SELL_ARCHER_3, >SELL_BOMBARD_1, >SELL_BOMBARD_2, >SELL_BOMBARD_3
    .byte >SELL_BALLISTA_1, >SELL_BALLISTA_2, >SELL_BALLISTA_3, >SELL_FROST_ORB_1, >SELL_FROST_ORB_2, >SELL_FROST_ORB_3
square_lo:
.repeat SQUARE_MAX+1, i
    .byte <(i*i)
.endrepeat
square_hi:
.repeat SQUARE_MAX+1, i
    .byte >(i*i)
.endrepeat
.assert TOWER_MAX_LEVEL = 3, error, "o índice da tabela de dano assume 3 níveis"
.assert ENEMY_TYPES = 5, error, "o índice da tabela de dano assume 5 inimigos"
