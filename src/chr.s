.segment "CHARS"
; As torres têm CHR própria, encaixada a partir do tile TILE_TOWER (fundo)
.include "level.inc"

TILE_BYTES  = 16
TOWER_BYTES = 4 * 3 * 4 * TILE_BYTES    ; tipos x níveis x tiles

.incbin "tiles.chr", 0, TILE_TOWER * TILE_BYTES
.incbin "towers.chr"
.incbin "tiles.chr", TILE_TOWER * TILE_BYTES + TOWER_BYTES
