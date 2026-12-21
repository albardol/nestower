.include "nes.inc"
.include "balance.inc"
.include "level.inc"       ; gerado: SLOT_COUNT, SEGMENT_COUNT, START_X, START_Y

STATE_TITLE = 0
STATE_PLAY  = 1
STATE_WIN   = 2
STATE_LOSE  = 3

; memória (definida em ram.s)
.globalzp frame_ready, mask_shadow, pad1, pad1_new, pad1_prev
.globalzp state, ptr, tmp0, tmp1, tmp2, tmp3, tmp4, tmp5
.globalzp vbuf_len, oam_index, oam_start

.global oam, vbuf, attr_shadow
.global lives, money, wave, wave_active, hud_dirty, menu_dirty
.global pending_weak, pending_strong, wave_total, mix_acc, spawn_timer, alive_count
.global cursor, menu_open, menu_sel
.global enemy_alive, enemy_type, enemy_hp, enemy_x, enemy_y
.global enemy_frac, enemy_seg, enemy_left, enemy_dist_lo, enemy_dist_hi
.global tower_type, tower_cooldown
.global shot_active, shot_x, shot_y, shot_target
