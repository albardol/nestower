; Toda a memória RAM do jogo
.include "common.inc"

.segment "ZEROPAGE"
frame_ready: .res 1      ; 1 = o NMI pode enviar o quadro
mask_shadow: .res 1
ctrl_shadow: .res 1
pad1:        .res 1
pad1_new:    .res 1      ; botões recém-apertados
pad1_prev:   .res 1
state:       .res 1
ptr:         .res 2
tmp0:        .res 1
tmp1:        .res 1
tmp2:        .res 1
tmp3:        .res 1
tmp4:        .res 1
tmp5:        .res 1
vbuf_len:    .res 1
hit_type:    .res 1      ; tipo da torre cujo projétil chegou
oam_index:   .res 1
oam_start:   .res 1
oam_free:    .res 1      ; posições livres na OAM neste quadro
enemy_first: .res 1      ; primeiro inimigo desenhado; gira a cada quadro

.segment "OAM"
oam: .res 256

.segment "BSS"
vbuf:           .res 128
attr_shadow:    .res 64
lives:          .res 1
money:          .res 2
wave:           .res 1   ; 0 ao número de ondas da fase - 1
wave_active:    .res 1
wave_timer:     .res 1   ; quadros até a próxima onda
hud_dirty:      .res 1
menu_dirty:     .res 1
pending:        .res ENEMY_TYPES   ; inimigos da onda que faltam surgir
spawn_timer:    .res ENEMY_TYPES
alive_count:    .res 1
cursor:         .res 1
menu_open:      .res 1   ; 0 = fechado, 1 = construir, 2 = evoluir
menu_sel:       .res 1
paused:         .res 1
fast:           .res 1   ; 1 = partida em 2x; vale até o próximo jogo novo
enemy_alive:    .res MAX_ENEMIES
enemy_type:     .res MAX_ENEMIES
enemy_hp:       .res MAX_ENEMIES
enemy_hp_hi:    .res MAX_ENEMIES
enemy_slow:     .res MAX_ENEMIES   ; quadros de lentidão restantes
enemy_x:        .res MAX_ENEMIES   ; centro
enemy_y:        .res MAX_ENEMIES
enemy_frac:     .res MAX_ENEMIES
enemy_seg:      .res MAX_ENEMIES
enemy_left:     .res MAX_ENEMIES   ; px que faltam no trecho
enemy_dist_lo:  .res MAX_ENEMIES   ; distância percorrida
enemy_dist_hi:  .res MAX_ENEMIES
tower_type:     .res SLOT_COUNT    ; 0 = vazio, senão TYPE_*
tower_level:    .res SLOT_COUNT    ; 0 a TOWER_MAX_LEVEL-1
tower_cooldown: .res SLOT_COUNT
shot_active:    .res SLOT_COUNT    ; um projétil por torre
shot_x:         .res SLOT_COUNT
shot_y:         .res SLOT_COUNT
shot_target:    .res SLOT_COUNT
level:          .res 1   ; 0 a LEVEL_COUNT-1
lives_start:    .res 1   ; vidas ao entrar na fase, para repetir
cheats:         .res 1   ; bits CHEAT_*; vale até a VICTORY ou o Reset
cheats_off:     .res 1   ; desligados há pouco, para o título avisar
blink_timer:    .res 1   ; quadros desde a troca de tela

; Dados da fase atual, copiados da ROM (ordem de tools/gen_assets.py)
level_ram:
start_x:        .res 1
start_y:        .res 1
segment_count:  .res 1
segment_dx:     .res MAX_SEGMENTS
segment_dy:     .res MAX_SEGMENTS
segment_length: .res MAX_SEGMENTS
slot_x:         .res SLOT_COUNT
slot_y:         .res SLOT_COUNT
slot_nt_lo:     .res SLOT_COUNT
slot_nt_hi:     .res SLOT_COUNT
slot_attr:      .res SLOT_COUNT
slot_attr_mask: .res SLOT_COUNT
slot_up:        .res SLOT_COUNT
slot_down:      .res SLOT_COUNT
slot_left:      .res SLOT_COUNT
slot_right:     .res SLOT_COUNT
.assert * - level_ram = LEVEL_SIZE, error, "registro de fase com tamanho errado"
.assert LEVEL_SIZE <= 256, error, "a cópia usa um índice de 8 bits"
