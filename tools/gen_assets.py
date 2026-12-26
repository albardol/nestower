#!/usr/bin/env python3
"""Gera CHR, nametables e tabelas das fases (tudo arte original).

Uso: gen_assets.py <game.config> <pasta de saída> <folha de cenário.png>
"""
import random
import sys
from pathlib import Path

import config
import png
import title
from nes_colors import nes_color
from tiles import block, tile

COLS, ROWS = 16, 12
TOP = 2  # blocos de 16 px reservados ao HUD

TILE_BASE, TILE_SLOT = 2, 6
TILE_EMPTY = 0        # tile em branco
TILE_LIFE, TILE_LOST = 10, 11   # segmentos da barra de vida
TILE_GROUND, TILE_PATH = 224, 228    # 4 tiles cada
TILE_TOWER = 96       # lugar de towers.chr (gen_towers.py): 4 torres x 3 níveis x 4 tiles
DIM = 128             # letra apagada = código + DIM, desenhada na cor 1
SPR_ENEMY, SPR_SHOT, SPR_CURSOR, SPR_SLOWED = 0, 1, 2, 3
# os mesmos quadrados nas cores 2 e 3 da paleta
SPR_ENEMY_2, SPR_SLOWED_2, SPR_ENEMY_3, SPR_SLOWED_3 = 5, 6, 7, 8
SPR_RANGE = 9         # ponto do anel de alcance
SPR_ART = 96          # depois da cópia da fonte; por inimigo: 2 quadros de 4 tiles (16x16)
ART_TILES = 8
ART_REQUIRED = ("skeleton", "bat")   # os demais podem ficar sem desenho
ART_SMALL = ("slime",)                # só o 8x8 de cima, à esquerda: 1 sprite
# paletas de fundo: 0 e 1 são das torres (palettes.inc), 2 do cenário, 3 do HUD e da base
PAL_TILES, PAL_HUD = 2, 3
HUD_COL = 2
HUD_TEXT = "       $0000  000000  ##-00"  # "##" = fase; barra de vida em tempo de jogo
# códigos dos blocos na grade de cada fase (mesma ordem de block_tiles em src/ppu.s)
BLOCK_CODE = {".": 0, "#": 1, "B": 2, "o": 3, ":": 4}
LIFE_OFFSET = 0       # a barra de vida abre a linha
# pontuação nas telas de fim e recorde no título
SCORE_ROW, HI_ROW, TITLE_HI_ROW = 14, 16, 22
# título: linhas do nome e da senha, afastadas para abrir espaço aos cheats
TITLE_PROMPT_ROW, TITLE_PW_ROW = 24, 26
TITLE_CHEAT_ROW = 6        # um cheat por linha, no lugar das nuvens e da lua
# códigos digitados na tela de senha; a ordem é a das constantes CHEAT_*
CHEAT_CODES = ("GLDD", "BLDR", "NGHT")
SCORE_LABEL, HI_LABEL = "SCORE    000000", "HI SCORE 000000"
SLOT_COUNT = 10
MAX_SEGMENTS = 32

# senha: um código por fase e número de vidas. Só consoantes, para não formar palavras.
PW_ALPHABET = "BCDFGHJKLMNPQRST"
PW_LENGTH, PW_LIVES = 4, 5
PW_ENTRY_ROW, PW_ENTRY_COL = 12, 12
PW_WRONG_ROW, PW_WRONG = 16, "WRONG PASSWORD"
PW_LABEL = "PASSWORD:     "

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


def terrain(sheet):
    """Lê a folha de cenário.

    Blocos de 16x16 lado a lado: fundo ('.'), caminho ('#') e, opcionalmente,
    base ('B') e espaço de torre ('o'). Devolve os tiles de cada um (None para os
    que a folha não tiver) e as 3 cores do NES.
    """
    image = png.read(sheet)
    scale = len(image) // 16  # aceita qualquer ampliação inteira
    count = len(image[0]) // (16 * scale) if scale else 0
    if count not in (2, 3, 4) or len(image) != 16 * scale or len(image[0]) != 16 * count * scale:
        sys.exit(f"{sheet}: precisa ter de 2 a 4 blocos de 16x16 lado a lado (64x16 ou um múltiplo)")

    pictures = [[[nes_color(image[y * scale][(n * 16 + x) * scale])
                  for x in range(16)] for y in range(16)] for n in range(count)]
    colors = sorted({c for picture in pictures for line in picture for c in line if c is not None},
                    key=lambda c: (c >> 4, c))  # da mais escura à mais clara
    if len(colors) > 3:
        sys.exit(f"{sheet}: fundo e caminho usam mais de 3 cores além do preto")
    value = {None: 0, **{c: i + 1 for i, c in enumerate(colors)}}
    tiles = [block(lambda x, y: value[picture[y][x]]) for picture in pictures]
    ground, path, base, slot = (tiles + [None, None])[:4]
    return ground, path, base, slot, colors + [0x0F] * (3 - len(colors))


def enemy_art(path):
    """Lê a folha dos inimigos: uma linha por tipo, 2 quadros de 16x16.

    Devolve os tiles de sprite (8 por tipo), quais tipos têm desenho e as 3 cores,
    comuns a todos. Sem o quadro 2, o inimigo é provisório e vira um quadrado.
    Transparente é a cor 0 do sprite; o preto da imagem é uma cor visível.
    """
    image = png.read(path)
    count = len(config.ENEMIES)
    scale = len(image[0]) // 32
    if not scale or len(image[0]) != 32 * scale or len(image) != 16 * count * scale:
        sys.exit(f"{path}: precisa ter {count} linhas de 2 quadros de 16x16 "
                 f"(32x{16 * count} ou um múltiplo)")

    def code(pixel):
        if pixel[3] <= 127:
            return None
        color = nes_color(pixel)
        return 0x0F if color is None else color

    cells, drawn = [], []
    for row, name in enumerate(config.ENEMIES):
        frames = [[[code(image[(row * 16 + y) * scale][(n * 16 + x) * scale]) for x in range(16)]
                   for y in range(16)] for n in range(2)]
        filled = [any(c is not None for line in f for c in line) for f in frames]
        if name in ART_REQUIRED and not all(filled):
            sys.exit(f"{path}: {name} precisa dos 2 quadros")
        has_art = filled[1]
        if has_art and not filled[0]:
            sys.exit(f"{path}: {name} tem o quadro 2 sem o quadro 1")
        if has_art and name in ART_SMALL and any(
                f[y][x] is not None for f in frames for y in range(16) for x in range(16)
                if x >= 8 or y >= 8):
            sys.exit(f"{path}: {name} só pode usar o 8x8 de cima, à esquerda, de cada quadro")
        cells.append(frames)
        drawn.append(has_art)

    colors = sorted({c for frames, has_art in zip(cells, drawn) if has_art
                     for f in frames for line in f for c in line if c is not None},
                    key=lambda c: (c != 0x0F, c >> 4, c))
    if len(colors) > 3:
        sys.exit(f"{path}: usa mais de 3 cores; os inimigos dividem uma paleta de sprite")
    value = {None: 0, **{c: i + 1 for i, c in enumerate(colors)}}
    tiles = []
    for frames, has_art in zip(cells, drawn):
        if has_art:
            tiles += [t for f in frames for t in block(lambda x, y: value[f[y][x]])]
        else:
            tiles += [bytes(16)] * ART_TILES
    return tiles, drawn, colors + [0x0F] * (3 - len(colors))


def make_chr(sheet, art, title_bg, title_spr):
    bg = [bytes(16)] * 256
    spr = [bytes(16)] * 256
    for char, rows in FONT.items():
        pixels = ["0" + "".join("3" if r & (16 >> x) else "0" for x in range(5)) + "00" for r in rows]
        bg[ord(char)] = tile(pixels + ["0" * 8])

    ground, path, base, slot, _ = terrain(sheet)
    bg[TILE_GROUND:TILE_GROUND + 4] = ground
    bg[TILE_PATH:TILE_PATH + 4] = path
    # sem base na folha, usa a desenhada aqui; sem bloco de espaço, ele fica preto
    bg[TILE_BASE:TILE_BASE + 4] = base or block(
        lambda x, y: 3 if 5 <= x <= 10 and y >= 8 else (2 if y >= 2 else 0))
    bg[TILE_SLOT:TILE_SLOT + 4] = slot or [bytes(16)] * 4
    # segmento da barra: cheio na cor 2 do HUD, perdido na cor 1
    for index, color in ((TILE_LIFE, "2"), (TILE_LOST, "1")):
        bg[index] = tile(["0" + color * 6 + "0"] * 7 + ["0" * 8])
    # cópia apagada do texto
    for code in range(32, 96):
        low, high = bg[code][:8], bg[code][8:]
        bg[code + DIM] = bytes(a | b for a, b in zip(low, high)) + bytes(8)
    for color, solid, hollow in (("1", SPR_ENEMY, SPR_SLOWED), ("2", SPR_ENEMY_2, SPR_SLOWED_2),
                                 ("3", SPR_ENEMY_3, SPR_SLOWED_3)):
        edge = color + "000000" + color
        spr[solid] = tile([color * 8] * 8)
        spr[hollow] = tile([color * 8] + [edge] * 6 + [color * 8])
    spr[SPR_RANGE] = tile(["00000000"] * 3 + ["00011000"] * 2 + ["00000000"] * 3)
    spr[SPR_SHOT] = tile(["00000000", "00000000", "00011000", "00111100",
                          "00111100", "00011000", "00000000", "00000000"])
    spr[SPR_CURSOR] = tile(["11110000", "10000000", "10000000", "10000000",
                            "00000000", "00000000", "00000000", "00000000"])
    tiles = enemy_art(art)[0]
    spr[SPR_ART:SPR_ART + len(tiles)] = tiles
    # o título troca as tabelas: fundo na dos sprites, com a própria cópia da fonte
    spr[32:96] = bg[32:96]
    for table, extra in ((spr, title_bg), (bg, title_spr)):
        for number, data in extra.items():
            table[number] = data
    return b"".join(bg + spr)


class Screen:
    def __init__(self):
        self.tiles = bytearray(b" " * 960)
        self.attr = bytearray([PAL_HUD * 0x55] * 64)  # texto

    def text(self, row, col, string):
        self.tiles[row * 32 + col:row * 32 + col + len(string)] = string.encode()

    def center(self, row, string):
        self.text(row, (32 - len(string)) // 2, string)

    def paint(self, bx, by, palette):
        """Define a paleta de um bloco de 16x16 px."""
        shift = (by % 2) * 4 + (bx % 2) * 2
        index = by // 2 * 8 + bx // 2
        self.attr[index] = self.attr[index] & ~(3 << shift) | palette << shift

    def block(self, bx, by, tiles, palette):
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


def read_levels(files):
    return [read_level(f) for f in files]


def find_slots(rows):
    return [(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "o"]


def build_level(number, rows, sheet):
    """Devolve a tela da fase e o registro que o jogo copia para a RAM."""
    cells, segments = trace_path(rows)
    _, _, base, slot, colors = terrain(sheet)
    base_palette = PAL_TILES if base else PAL_HUD
    slot_palette = PAL_TILES if slot else PAL_HUD
    slots = find_slots(rows)
    if len(slots) != SLOT_COUNT:
        sys.exit(f"fase {number}: são {len(slots)} espaços, precisam ser {SLOT_COUNT}")
    if len(segments) > MAX_SEGMENTS:
        sys.exit(f"fase {number}: caminho com trechos demais")

    screen = Screen()
    screen.text(1, HUD_COL, HUD_TEXT.replace("##", f"{number:2}"))
    for by in range(TOP, 15):     # cenário do HUD para baixo
        for bx in range(COLS):
            screen.block(bx, by, range(TILE_GROUND, TILE_GROUND + 4), palette=PAL_TILES)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c == "#":
                screen.block(x, y + TOP, range(TILE_PATH, TILE_PATH + 4), palette=PAL_TILES)
            elif c == "B":
                screen.block(x, y + TOP, range(TILE_BASE, TILE_BASE + 4), palette=base_palette)
            elif c == "o":
                screen.block(x, y + TOP, range(TILE_SLOT, TILE_SLOT + 4), palette=slot_palette)
            elif c == ":":
                screen.block(x, y + TOP, [TILE_EMPTY] * 4, palette=PAL_HUD)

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
    print(f"fase {number}: {len(segments)} trechos, {sum(s[1] for s in segments)} px")
    return screen, bytes(record)


def level_layout(screen, rows):
    """O que vai para a ROM: a grade de blocos e os atributos (256 bytes)."""
    return bytes(BLOCK_CODE[c] for row in rows for c in row) + bytes(screen.attr)


def password_codes():
    """Códigos fixos (índices no alfabeto), na ordem fase x vidas.

    Dois códigos diferem em ao menos 2 letras, então errar uma não leva a outra
    fase. Não dependem da configuração: a senha continua valendo se ela mudar.
    """
    rng, codes = random.Random("nestower"), []
    while len(codes) < config.MAX_LEVELS * PW_LIVES:
        code = bytes(rng.randrange(len(PW_ALPHABET)) for _ in range(PW_LENGTH))
        if all(sum(a != b for a, b in zip(code, other)) >= 2 for other in codes):
            codes.append(code)
    return codes


INTRO_ROWS = (11, 14)     # linhas do número e do nome na tela de abertura
INTRO_PW_ROW = 21
PROMPT, PROMPT_ROW = "PRESS START", 18     # pisca; ver blink_prompt


def level_title(path):
    """Nome mostrado antes da fase, tirado do nome do arquivo: a-b.map vira "A B"."""
    name = Path(path).stem.replace("-", " ").upper()
    if len(name) > 28 or any(c != " " and c not in FONT for c in name):
        sys.exit(f"{path}: o nome do mapa aparece na tela; use até 28 letras, números e hífens")
    return name


def intro_text(number, path):
    """As 2 linhas de 32 tiles escritas na tela de abertura da fase."""
    return f"{f'LEVEL {number:2}':^32}{level_title(path):^32}".encode()


def main():
    settings, out, sheet = map(Path, sys.argv[1:4])
    loaded = config.load(settings)
    levels = read_levels(loaded["levels"])
    out.mkdir(parents=True, exist_ok=True)

    layouts, records = [], []
    for number, rows in enumerate(levels, 1):
        screen, record = build_level(number, rows, sheet)
        layouts.append(level_layout(screen, rows))
        records.append(record)
    # telas e registros têm tamanho fixo; o jogo calcula o endereço de cada fase
    (out / "levels.map").write_bytes(b"".join(layouts))
    (out / "intro.txt").write_bytes(b"".join(
        intro_text(n, path) for n, path in enumerate(loaded["levels"], 1)))
    # linha de status igual em todas as fases; o número entra ao carregar
    hud = Screen()
    hud.text(0, HUD_COL, HUD_TEXT.replace("##", "  "))
    (out / "hud.row").write_bytes(bytes(hud.tiles[:32]))
    (out / "levels.bin").write_bytes(b"".join(records))

    names, attr, title_bg, bg_colors = title.background(loaded["title"])
    oam, top, title_spr, spr_colors = title.sprites(loaded["title_sprites"])
    screen = Screen()
    screen.tiles, screen.attr = names, attr
    for row, text in ((TITLE_HI_ROW, HI_LABEL), (TITLE_PROMPT_ROW, PROMPT),
                      (TITLE_PW_ROW, "SELECT: PASSWORD")):
        if screen.tiles[row * 32:row * 32 + 32].strip():
            sys.exit(f"{loaded['title']}: a linha {row} é do texto e precisa ficar preta")
        screen.center(row, text)
    (out / "title.nam").write_bytes(screen.data())
    (out / "title.oam").write_bytes(oam)
    (out / "title.pal").write_bytes(title.palette_bytes(bg_colors, spr_colors))

    for name, message in (("win", "VICTORY"), ("lose", "GAME OVER"), ("clear", "LEVEL CLEAR")):
        screen = Screen()
        screen.center(12, message)
        if name != "clear":           # essa passa sozinha
            screen.center(PROMPT_ROW, PROMPT)
        if name in ("win", "lose"):
            screen.center(SCORE_ROW, SCORE_LABEL)
            screen.center(HI_ROW, HI_LABEL)
        (out / f"{name}.nam").write_bytes(screen.data())
    screen = Screen()
    screen.center(PROMPT_ROW, PROMPT)
    screen.center(INTRO_PW_ROW, PW_LABEL)
    (out / "intro.nam").write_bytes(screen.data())
    screen = Screen()
    screen.center(8, "ENTER PASSWORD")
    screen.text(PW_ENTRY_ROW, PW_ENTRY_COL, " ".join(PW_ALPHABET[0] * PW_LENGTH))
    screen.text(PW_ENTRY_ROW + 1, PW_ENTRY_COL, "-")
    screen.center(20, "START: OK   B: BACK")
    (out / "password.nam").write_bytes(screen.data())
    (out / "password.bin").write_bytes(b"".join(password_codes()))
    (out / "cheats.bin").write_bytes(bytes(PW_ALPHABET.index(c) for code in CHEAT_CODES for c in code))
    (out / "tiles.chr").write_bytes(make_chr(sheet, loaded["enemies"], title_bg, title_spr))

    constants = {
        "LEVEL_COUNT": len(levels), "SLOT_COUNT": SLOT_COUNT,
        "MAX_SEGMENTS": MAX_SEGMENTS, "LEVEL_SIZE": len(record),
        "TILE_TOWER": TILE_TOWER, "DIM": DIM,
        "SPR_ENEMY": SPR_ENEMY, "SPR_SHOT": SPR_SHOT, "SPR_CURSOR": SPR_CURSOR,
        "SPR_SLOWED": SPR_SLOWED,
        "SPR_ENEMY_2": SPR_ENEMY_2, "SPR_SLOWED_2": SPR_SLOWED_2,
        "SPR_ENEMY_3": SPR_ENEMY_3, "SPR_SLOWED_3": SPR_SLOWED_3,
        "SPR_ART": SPR_ART, "SPR_RANGE": SPR_RANGE, "ART_TILES": ART_TILES,
        "TILE_LIFE": TILE_LIFE, "TILE_LOST": TILE_LOST,
        "TILE_EMPTY": TILE_EMPTY, "TILE_BASE": TILE_BASE,
        "TILE_GROUND": TILE_GROUND, "TILE_PATH": TILE_PATH,
        "HUD_LEVEL_COL": HUD_COL + HUD_TEXT.index("##"),
        "HUD_LIFE_COL": HUD_COL + LIFE_OFFSET,
        "HUD_MONEY_COL": HUD_COL + HUD_TEXT.index("$") + 1,
        "HUD_WAVE_COL": HUD_COL + HUD_TEXT.index("#-") + 2,
    }
    constants.update({
        "PW_LENGTH": PW_LENGTH, "PW_LIVES": PW_LIVES, "PW_LETTERS": len(PW_ALPHABET),
        "PW_ENTRY_ROW": PW_ENTRY_ROW, "PW_ENTRY_COL": PW_ENTRY_COL,
        "PW_WRONG_ROW": PW_WRONG_ROW, "PW_WRONG_COL": (32 - len(PW_WRONG)) // 2,
        "PW_WRONG_LEN": len(PW_WRONG),
        "PW_SHOW_COL": (32 - len(PW_LABEL)) // 2 + PW_LABEL.index(":") + 2,
    })
    constants.update({"INTRO_NUMBER_ROW": INTRO_ROWS[0], "INTRO_NAME_ROW": INTRO_ROWS[1],
                      "INTRO_PW_ROW": INTRO_PW_ROW})
    constants.update({"PROMPT_ROW": PROMPT_ROW, "PROMPT_COL": (32 - len(PROMPT)) // 2,
                      "PROMPT_LEN": len(PROMPT)})
    constants.update({
        "HUD_SCORE_COL": HUD_COL + HUD_TEXT.index("000000"),
        "SCORE_ROW": SCORE_ROW, "HI_ROW": HI_ROW, "TITLE_HI_ROW": TITLE_HI_ROW,
        "TITLE_CHEAT_ROW": TITLE_CHEAT_ROW,
        "SCORE_COL": (32 - len(HI_LABEL)) // 2 + HI_LABEL.index("0"),
    })
    constants.update({"TITLE_PROMPT_ROW": TITLE_PROMPT_ROW,
                      "TITLE_SPRITES": len(oam) // 4, "TITLE_TOP_SPRITES": top})
    # espaço vazio, para redesenhar depois de uma venda
    constants["TILE_SLOT"] = TILE_SLOT
    constants["PAL_SLOT"] = PAL_TILES if terrain(sheet)[3] else PAL_HUD
    scenery = ",".join(f"${c:02X}" for c in terrain(sheet)[4])
    _, drawn, colors = enemy_art(loaded["enemies"])
    (out / "level.inc").write_text("".join(f"{k} = {v}\n" for k, v in constants.items())
                                   + f".define IMG_SCENERY {scenery}\n"
                                   + f'.define PW_ALPHABET "{PW_ALPHABET}"\n'
                                   + ".define IMG_ENEMIES " + ",".join(f"${c:02X}" for c in colors) + "\n"
                                   + ".define IMG_ENEMY_DRAWN " + ",".join(str(int(d)) for d in drawn) + "\n")


if __name__ == "__main__":
    main()
