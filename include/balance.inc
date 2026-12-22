; Valores de balanceamento (ver docs/design.md)
START_MONEY = 150
START_LIVES = 5           ; um dígito no HUD; acumulam entre as fases

; Tipos de torre, nesta ordem em todas as tabelas
TOWER_COUNT   = 4
TYPE_MG       = 1       ; metralhadora
TYPE_CANNON   = 2       ; canhão
TYPE_SNIPER   = 3       ; atiradora
TYPE_FREEZER  = 4       ; congeladora

; cada evolução custa o preço da torre (até 255)
TOWER_MG_COST      = 50
TOWER_CANNON_COST  = 100
TOWER_SNIPER_COST  = 125
TOWER_FREEZER_COST = 75

; níveis 1, 2 e 3: dano (até 255)
.define TOWER_MG_POWER_LIST        1,   2,   3
.define TOWER_CANNON_POWER_LIST   10,  16,  24
.define TOWER_SNIPER_POWER_LIST   30,  45,  60
; congeladora: duração da lentidão em quadros (2, 3 e 4 s)
.define TOWER_FREEZER_POWER_LIST 120, 180, 240
TOWER_MAX_LEVEL = 3

; quadros entre tiros (até 255)
TOWER_MG_COOLDOWN      = 9
TOWER_CANNON_COOLDOWN  = 150
TOWER_SNIPER_COOLDOWN  = 180
TOWER_FREEZER_COOLDOWN = 60
TOWER_RANGE           = 40     ; px, no máximo 127
SPLASH_RADIUS         = 24     ; área do canhão e da congeladora, até TOWER_RANGE
PROJECTILE_SPEED      = 4      ; px por quadro

; Índice 0 = inimigo fraco, 1 = resistente
; vida dos inimigos, uma linha por fase, na ordem de game.config (no máximo
; 255). Linhas que sobram são ignoradas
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
