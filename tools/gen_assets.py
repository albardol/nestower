#!/usr/bin/env python3
"""Gera CHR, nametables e tabelas das fases (tudo arte original).

Uso: gen_assets.py <pasta dos mapas> <pasta de saída>
"""
import sys
from pathlib import Path

import png
from tiles import block, tile

TILE_SHEET = Path(__file__).resolve().parent.parent / "assets/tiles.png"
SHEET_SCALE = 4       # dois tiles de 16x16 lado a lado (fundo, caminho), ampliados 4x
# cor da folha -> cor do NES; None = fundo. Outras cores usam a mais parecida.
SHEET_COLORS = {
    (0, 0, 0): None, (34, 32, 52): None,
    (255, 255, 255): 0x30, (143, 151, 74): 0x18, (82, 75, 36): 0x08,
}

COLS, ROWS = 16, 12
TOP = 2  # blocos de 16 px reservados ao HUD

TILE_BASE, TILE_SLOT = 2, 6
TILE_GROUND, TILE_PATH = 224, 228    # 4 tiles cada
TILE_ICON = ord("*")
TILE_TOWER = 96       # lugar de towers.chr (gen_towers.py): 4 torres x 3 níveis x 4 tiles
DIM = 128             # letra apagada = código + DIM, desenhada na cor 1
SPR_ENEMY, SPR_SHOT, SPR_CURSOR, SPR_SLOWED, SPR_HEART = 0, 1, 2, 3, 4
# paletas de fundo: metralhadora e canhão dividem uma; atiradora e congeladora, outra
PAL_GREEN, PAL_BLUE, PAL_PATH, PAL_BASE = 0, 1, 2, 3   # PAL_PATH é do fundo e do caminho
HUD_COL = 1
HUD_TEXT = "LIFE:        $0000  LEVEL #-00"  # "#" = fase; corações em tempo de jogo
HEARTS_OFFSET = 6
LEVEL_COUNT = 6
SLOT_COUNT = 10
MAX_SEGMENTS = 32

# fonte 5x7, uma linha por número
FONT = {
    "A": (14, 17, 17, 31, 17, 17, 17), "B": (30, 17, 17, 30, 17, 17, 30),
    "C": (14, 17, 16, 16, 16, 17, 14), "D": (30, 17, 17, 17, 17, 17, 30),
    "E": (31, 16, 16, 30, 16, 16, 31), "F": (31, 16, 16, 30, 16, 16, 16),
    "G": (14, 17, 16, 23, 17, 17, 14), "H": (17, 17, 17, 31, 17, 17, 17),
    "I": (14, 4, 4, 4, 4, 4, 14), "J": (7, 2, 2, 2, 2, 18, 12),
    "K": (17, 18, 20, 24, 20, 18, 17), "L": (16, 16, 16, 16, 16, 16, 31),
    "M": (17, 27, 21, 21, 17, 17, 17), "N": (17, 25, 21, 19, 17, 17, 17),
    "O": (14, 17, 17, 17, 17, 17, 14), "P": (30, 17, 17, 30, 16, 16, 16),
    "Q": (14, 17, 17, 17, 21, 18, 13), "R": (30, 17, 17, 30, 20, 18, 17),
    "S": (15, 16, 16, 14, 1, 1, 30), "T": (31, 4, 4, 4, 4, 4, 4),
    "U": (17, 17, 17, 17, 17, 17, 14), "V": (17, 17, 17, 17, 17, 10, 4),
    "W": (17, 17, 17, 21, 21, 21, 10), "X": (17, 17, 10, 4, 10, 17, 17),
    "Y": (17, 17, 10, 4, 4, 4, 4), "Z": (31, 1, 2, 4, 8, 16, 31),
    "0": (14, 17, 19, 21, 25, 17, 14), "1": (4, 12, 4, 4, 4, 4, 14),
    "2": (14, 17, 1, 2, 4, 8, 31), "3": (31, 2, 4, 2, 1, 17, 14),
    "4": (2, 6, 10, 18, 31, 2, 2), "5": (31, 16, 30, 1, 1, 17, 14),
    "6": (6, 8, 16, 30, 17, 17, 14), "7": (31, 1, 2, 4, 8, 8, 8),
    "8": (14, 17, 17, 14, 17, 17, 14), "9": (14, 17, 17, 15, 1, 2, 12),
    "/": (1, 1, 2, 4, 8, 16, 16), "$": (4, 15, 20, 14, 5, 30, 4),
    ">": (8, 4, 2, 1, 2, 4, 8), "<": (2, 4, 8, 16, 8, 4, 2),
    ":": (0, 4, 4, 0, 4, 4, 0), "-": (0, 0, 0, 31, 0, 0, 0),
}


def terrain():
    """Lê a folha de cenário: tiles do fundo, tiles do caminho e as 3 cores do NES."""
    image = png.read(TILE_SHEET)
    size = 16 * SHEET_SCALE
    if len(image) != size or len(image[0]) != 2 * size:
        sys.exit(f"{TILE_SHEET}: precisa ter {2 * size}x{size} px")

    def nes_color(pixel):
        rgb = pixel[:3]
        nearest = min(SHEET_COLORS, key=lambda c: sum((a - b) ** 2 for a, b in zip(c, rgb)))
        return SHEET_COLORS[nearest]

    pictures = [[[nes_color(image[y * SHEET_SCALE][(n * 16 + x) * SHEET_SCALE])
                  for x in range(16)] for y in range(16)] for n in range(2)]
    colors = sorted({c for picture in pictures for line in picture for c in line if c is not None},
                    key=lambda c: (c >> 4, c))  # da mais escura à mais clara
    if len(colors) > 3:
        sys.exit(f"{TILE_SHEET}: fundo e caminho usam mais de 3 cores além do preto")
    value = {None: 0, **{c: i + 1 for i, c in enumerate(colors)}}
    ground, path = [block(lambda x, y: value[picture[y][x]]) for picture in pictures]
    return ground, path, colors + [0x0F] * (3 - len(colors))


def make_chr():
    bg = [bytes(16)] * 256
    spr = [bytes(16)] * 256
    for char, rows in FONT.items():
        pixels = ["0" + "".join("3" if r & (16 >> x) else "0" for x in range(5)) + "00" for r in rows]
        bg[ord(char)] = tile(pixels + ["0" * 8])

    ground, path, _ = terrain()
    bg[TILE_GROUND:TILE_GROUND + 4] = ground
    bg[TILE_PATH:TILE_PATH + 4] = path
    bg[TILE_BASE:TILE_BASE + 4] = block(lambda x, y: 3 if 5 <= x <= 10 and y >= 8 else (2 if y >= 2 else 0))
    bg[TILE_SLOT:TILE_SLOT + 4] = block(lambda x, y: 1 if (x in (1, 14) or y in (1, 14)) and 0 < x < 15 and 0 < y < 15 else 0)
    bg[TILE_ICON] = tile(["00222200", "02222220", "22222222", "22222222",
                          "22222222", "22222222", "02222220", "00222200"])
    # cópia apagada do texto e do ícone
    for code in range(32, 96):
        low, high = bg[code][:8], bg[code][8:]
        bg[code + DIM] = bytes(a | b for a, b in zip(low, high)) + bytes(8)
    spr[SPR_SLOWED] = tile(["11111111", "10000001", "10000001", "10000001",
                            "10000001", "10000001", "10000001", "11111111"])
    # coração: 1 = rosa, 2 = sombra, 3 = brilho
    spr[SPR_HEART] = tile(["01101100", "13111120", "13111120", "11111120",
                           "01111200", "00112000", "00020000", "00000000"])
    spr[SPR_ENEMY] = tile(["11111111"] * 8)
    spr[SPR_SHOT] = tile(["00000000", "00000000", "00011000", "00111100",
                          "00111100", "00011000", "00000000", "00000000"])
    spr[SPR_CURSOR] = tile(["11110000", "10000000", "10000000", "10000000",
                            "00000000", "00000000", "00000000", "00000000"])
    return b"".join(bg + spr)


class Screen:
    def __init__(self):
        self.tiles = bytearray(b" " * 960)
        self.attr = bytearray([PAL_BLUE * 0x55] * 64)  # texto

    def text(self, row, col, string):
        self.tiles[row * 32 + col:row * 32 + col + len(string)] = string.encode()

    def center(self, row, string):
        self.text(row, (32 - len(string)) // 2, string)

    def paint(self, bx, by, palette):
        """Define a paleta de um bloco de 16x16 px."""
        shift = (by % 2) * 4 + (bx % 2) * 2
        index = by // 2 * 8 + bx // 2
        self.attr[index] = self.attr[index] & ~(3 << shift) | palette << shift

    def block(self, bx, by, tiles, palette=0):
        for i, t in enumerate(tiles):
            self.tiles[(by * 2 + i // 2) * 32 + bx * 2 + i % 2] = t
        self.paint(bx, by, palette)

    def data(self):
        return bytes(self.tiles) + bytes(self.attr)


def read_level(path):
    rows = [l.strip() for l in path.read_text().splitlines() if l.strip() and not l.startswith(";")]
    if len(rows) != ROWS or any(len(r) != COLS for r in rows):
        sys.exit(f"{path}: o mapa precisa ter {COLS}x{ROWS}")
    return rows


def trace_path(rows):
    """Segue o caminho da borda esquerda até a base."""
    walk = {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c in "#B"}
    starts = [(x, y) for x, y in walk if x == 0]
    if len(starts) != 1:
        sys.exit("o caminho precisa de uma única entrada na borda esquerda")
    cells, seen = [starts[0]], {starts[0]}
    while rows[cells[-1][1]][cells[-1][0]] != "B":
        x, y = cells[-1]
        nxt = [p for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if p in walk and p not in seen]
        if len(nxt) != 1:
            sys.exit(f"caminho interrompido ou ramificado em {(x, y)}")
        cells.append(nxt[0])
        seen.add(nxt[0])
    if seen != walk:
        sys.exit("há blocos de caminho fora do trajeto")
    segments = []
    for (ax, ay), (bx, by) in zip(cells, cells[1:]):
        step = (bx - ax, by - ay)
        if segments and segments[-1][0] == step and segments[-1][1] + 16 <= 255:
            segments[-1][1] += 16
        else:
            segments.append([step, 16])
    return cells, segments


def center(cell):
    return cell[0] * 16 + 8, (cell[1] + TOP) * 16 + 8


def neighbor(slots, i, dx, dy):
    """Espaço mais próximo na direção; sem nenhum, fica no mesmo."""
    x, y = slots[i]
    options = []
    for j, (ox, oy) in enumerate(slots):
        ahead = (ox - x) * dx + (oy - y) * dy
        side = abs((ox - x) * dy) + abs((oy - y) * dx)
        if ahead > 0:
            options.append((ahead + 2 * side, j))
    return min(options)[1] if options else i


def read_levels(folder):
    return [read_level(folder / f"level{n}.txt") for n in range(1, LEVEL_COUNT + 1)]


def find_slots(rows):
    return [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "o"]


def build_level(number, rows):
    """Devolve a tela da fase e o registro que o jogo copia para a RAM."""
    cells, segments = trace_path(rows)
    slots = find_slots(rows)
    if len(slots) != SLOT_COUNT:
        sys.exit(f"fase {number}: são {len(slots)} espaços, precisam ser {SLOT_COUNT}")
    if len(segments) > MAX_SEGMENTS:
        sys.exit(f"fase {number}: caminho com trechos demais")

    screen = Screen()
    screen.text(1, HUD_COL, HUD_TEXT.replace("#", str(number)))
    for by in range(TOP, 15):     # cenário do HUD para baixo
        for bx in range(COLS):
            screen.block(bx, by, range(TILE_GROUND, TILE_GROUND + 4), palette=PAL_PATH)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c == "#":
                screen.block(x, y + TOP, range(TILE_PATH, TILE_PATH + 4), palette=PAL_PATH)
            elif c == "B":
                screen.block(x, y + TOP, range(TILE_BASE, TILE_BASE + 4), palette=PAL_BASE)
            elif c == "o":
                screen.block(x, y + TOP, range(TILE_SLOT, TILE_SLOT + 4), palette=PAL_BLUE)

    def pad(values):
        return values + [0] * (MAX_SEGMENTS - len(values))

    pixels = [center(s) for s in slots]
    address = [0x2000 + (y + TOP) * 64 + x * 2 for x, y in slots]
    # a ordem precisa ser a mesma de level_ram em src/ram.s
    record = [*center(cells[0]), len(segments)]
    record += pad([s[0][0] & 255 for s in segments])
    record += pad([s[0][1] & 255 for s in segments])
    record += pad([s[1] for s in segments])
    record += [p[0] for p in pixels] + [p[1] for p in pixels]
    record += [a & 255 for a in address] + [a >> 8 for a in address]
    record += [(y + TOP) // 2 * 8 + x // 2 for x, y in slots]
    record += [3 << (((y + TOP) % 2) * 4 + (x % 2) * 2) for x, y in slots]
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        record += [neighbor(slots, i, dx, dy) for i in range(SLOT_COUNT)]
    record += terrain()[2]
    print(f"fase {number}: {len(segments)} trechos, {sum(s[1] for s in segments)} px")
    return screen, bytes(record)


def main():
    maps, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)

    for number, rows in enumerate(read_levels(maps), 1):
        screen, record = build_level(number, rows)
        (out / f"level{number}.nam").write_bytes(screen.data())
        (out / f"level{number}.bin").write_bytes(record)

    for name, message in (("title", "NESTOWER"), ("win", "VITORIA"), ("lose", "DERROTA"),
                          ("clear", "FASE CONCLUIDA")):
        screen = Screen()
        screen.center(12, message)
        screen.center(18, "APERTE START")
        (out / f"{name}.nam").write_bytes(screen.data())
    (out / "tiles.chr").write_bytes(make_chr())

    constants = {
        "LEVEL_COUNT": LEVEL_COUNT, "SLOT_COUNT": SLOT_COUNT,
        "MAX_SEGMENTS": MAX_SEGMENTS, "LEVEL_SIZE": len(record),
        "TILE_TOWER": TILE_TOWER, "TILE_ICON": TILE_ICON, "DIM": DIM,
        "SPR_ENEMY": SPR_ENEMY, "SPR_SHOT": SPR_SHOT, "SPR_CURSOR": SPR_CURSOR,
        "SPR_SLOWED": SPR_SLOWED, "SPR_HEART": SPR_HEART,
        "HEART_X": (HUD_COL + HEARTS_OFFSET) * 8,
        "HUD_MONEY_COL": HUD_COL + HUD_TEXT.index("$") + 1,
        "HUD_WAVE_COL": HUD_COL + HUD_TEXT.index("#-") + 2,
    }
    (out / "level.inc").write_text("".join(f"{k} = {v}\n" for k, v in constants.items()))


if __name__ == "__main__":
    main()
