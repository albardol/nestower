; Valores de balanceamento (ver docs/design.md)
START_MONEY = 150
START_LIVES = 5           ; um dígito no HUD; acumulam entre as fases

; Índice 0 = torre rápida, 1 = torre forte
TOWER_RAPID_COST      = 50
TOWER_STRONG_COST     = 100
; dano nos níveis 1, 2 e 3; cada evolução custa o preço da torre
.define TOWER_RAPID_DAMAGE_LIST   1,  2,  3
.define TOWER_STRONG_DAMAGE_LIST 10, 16, 24
TOWER_MAX_LEVEL       = 3
TOWER_RAPID_COOLDOWN  = 15     ; quadros
TOWER_STRONG_COOLDOWN = 150    ; no máximo 255
TOWER_RANGE           = 40     ; px, no máximo 127
SPLASH_RADIUS         = 24     ; área do tiro forte, no máximo TOWER_RANGE
PROJECTILE_SPEED      = 4      ; px por quadro

; Índice 0 = inimigo fraco, 1 = resistente
; vida dos inimigos, uma linha por fase (no máximo 255)
.linecont +
;                        fraco, resistente
.define ENEMY_HP_LIST        3, 20, \
                             4, 24, \
                             4, 28, \
                             5, 32, \
                             5, 36, \
                             6, 40
ENEMY_WEAK_SPEED    = 171      ; px/quadro em 1/256 (cerca de 40 px/s)
ENEMY_STRONG_SPEED  = 85       ; cerca de 20 px/s
ENEMY_WEAK_REWARD   = 5
ENEMY_STRONG_REWARD = 15

MAX_ENEMIES    = 12
SPAWN_INTERVAL = 60            ; quadros
WAVE_COUNT     = 10

; no máximo 127 inimigos por onda
.define WAVE_WEAK_LIST    8, 12, 8, 10, 15, 15, 20, 20, 25, 25
.define WAVE_STRONG_LIST  0,  0, 3,  6, 10, 12, 12, 15, 18, 20
