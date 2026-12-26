.include "nes.inc"
.include "balance.inc"
.include "level.inc"       ; gerado: LEVEL_COUNT, SLOT_COUNT, MAX_SEGMENTS, LEVEL_SIZE

STATE_TITLE = 0
STATE_PLAY  = 1
STATE_WIN   = 2
STATE_LOSE  = 3
STATE_CLEAR = 4     ; fase concluída
STATE_PASSWORD = 5
STATE_INTRO = 6     ; número e nome antes da fase

; efeitos sonoros, do menos ao mais importante (mesma ordem de SFX no Makefile)
SFX_BUILD   = 0
SFX_UPGRADE = 1
SFX_SELL    = 2     ; até aqui, ações nas torres: uma interrompe a outra
SFX_DRAGON  = 3
SFX_LIFE    = 4
SFX_VICTORY = 5     ; jingle
SFX_COUNT   = 6

; cheats, ligados por código na tela de senha (bits de "cheats")
CHEAT_GOLD  = 1     ; tesouro real: ouro sempre em 9999
CHEAT_BUILD = 2     ; mestres de obra: torre nasce no último nível
CHEAT_NIGHT = 4     ; modo pesadelo: inimigos com o dobro de vida
CHEAT_COUNT = 3

CLEAR_FRAMES = 120  ; "LEVEL CLEAR" fica 2 s na tela
BLINK_FRAMES = 32   ; "PRESS START" aceso e apagado; potência de 2

; memória (definida em ram.s)
.globalzp ctrl_shadow
.globalzp frame_ready, mask_shadow, pad1, pad1_new, pad1_prev
.globalzp state, ptr, tmp0, tmp1, tmp2, tmp3, tmp4, tmp5
.globalzp hit_type, vbuf_len, oam_index, oam_start, oam_free, enemy_first

.global oam, vbuf, attr_shadow
.global lives, money, wave, wave_active, hud_dirty, menu_dirty
.global pending, spawn_timer, alive_count, wave_timer
.global cursor, menu_open, menu_sel, paused, fast
.global enemy_slow
.global enemy_alive, enemy_type, enemy_hp, enemy_hp_hi, enemy_x, enemy_y
.global enemy_frac, enemy_seg, enemy_left, enemy_dist_lo, enemy_dist_hi
.global tower_type, tower_level, tower_cooldown
.global shot_active, shot_x, shot_y, shot_target
.global level, lives_start, blink_timer
.global sfx_req, cheats, cheats_off
.global level_ram, start_x, start_y, segment_count, segment_dx, segment_dy, segment_length
.global slot_x, slot_y, slot_nt_lo, slot_nt_hi, slot_attr, slot_attr_mask
.global slot_up, slot_down, slot_left, slot_right
