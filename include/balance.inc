; Valores de balanceamento (ver docs/design.md)
START_MONEY = 150
START_LIVES = 5           ; um dígito no HUD

; Índice 0 = torre rápida, 1 = torre forte
TOWER_RAPID_COST      = 50
TOWER_STRONG_COST     = 100
TOWER_RAPID_DAMAGE    = 1
TOWER_STRONG_DAMAGE   = 10
TOWER_RAPID_COOLDOWN  = 15     ; quadros
TOWER_STRONG_COOLDOWN = 90
TOWER_RANGE           = 40     ; px, no máximo 127
PROJECTILE_SPEED      = 4      ; px por quadro

; Índice 0 = inimigo fraco, 1 = resistente
ENEMY_WEAK_HP       = 3
ENEMY_STRONG_HP     = 20
ENEMY_WEAK_SPEED    = 171      ; px/quadro em 1/256 (cerca de 40 px/s)
ENEMY_STRONG_SPEED  = 85       ; cerca de 20 px/s
ENEMY_WEAK_REWARD   = 5
ENEMY_STRONG_REWARD = 15

MAX_ENEMIES    = 12
SPAWN_INTERVAL = 60            ; quadros
WAVE_COUNT     = 5

.define WAVE_WEAK_LIST    8, 12, 8, 10, 15
.define WAVE_STRONG_LIST  0,  0, 3,  6, 10
