; Toda a memória RAM do jogo
.include "common.inc"

.segment "ZEROPAGE"
frame_ready: .res 1      ; 1 = o NMI pode enviar o quadro
mask_shadow: .res 1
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
oam_index:   .res 1
oam_start:   .res 1

.segment "OAM"
oam: .res 256

.segment "BSS"
vbuf:           .res 128
attr_shadow:    .res 64
lives:          .res 1
money:          .res 2
wave:           .res 1   ; 0 a WAVE_COUNT-1
wave_active:    .res 1
hud_dirty:      .res 1
menu_dirty:     .res 1
pending_weak:   .res 1
pending_strong: .res 1
wave_total:     .res 1
mix_acc:        .res 1
spawn_timer:    .res 1
alive_count:    .res 1
cursor:         .res 1
menu_open:      .res 1
menu_sel:       .res 1
enemy_alive:    .res MAX_ENEMIES
enemy_type:     .res MAX_ENEMIES
enemy_hp:       .res MAX_ENEMIES
enemy_x:        .res MAX_ENEMIES   ; centro
enemy_y:        .res MAX_ENEMIES
enemy_frac:     .res MAX_ENEMIES
enemy_seg:      .res MAX_ENEMIES
enemy_left:     .res MAX_ENEMIES   ; px que faltam no trecho
enemy_dist_lo:  .res MAX_ENEMIES   ; distância percorrida
enemy_dist_hi:  .res MAX_ENEMIES
tower_type:     .res SLOT_COUNT    ; 0 = vazio, 1 = rápida, 2 = forte
tower_cooldown: .res SLOT_COUNT
shot_active:    .res SLOT_COUNT    ; um projétil por torre
shot_x:         .res SLOT_COUNT
shot_y:         .res SLOT_COUNT
shot_target:    .res SLOT_COUNT
