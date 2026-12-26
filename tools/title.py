"""Converte as duas imagens da tela de título (fundo e sprites, 256x240).

O fundo usa a tabela de tiles 1 e os sprites a tabela 0, ao contrário das outras
telas. Os textos (nome à parte) são escritos pelo gerador, com a fonte do jogo.
"""
import sys

import png
from nes_colors import nes_color
from tiles import tile

# tiles que sobram em cada tabela (ver make_chr em tools/gen_assets.py)
BG_SLOTS = [*range(10, 32), *range(136, 256)]
SPRITE_SLOTS = [1, *range(12, 32), *range(144, 160), *range(232, 256)]
TEXT_COLOR = 0x31     # cor 3 da paleta 0 do fundo, usada pela fonte
BLANK = ord(" ")
TOP_LIMIT = 80        # sprites que começam acima dão lugar aos avisos de cheat


def pixels(path):
    """256x240 códigos do NES; None é preto ou transparente."""
    image = png.read(path)
    if len(image) != 240 or len(image[0]) != 256:
        sys.exit(f"{path}: precisa ter 256x240")
    return [[nes_color(p) if p[3] > 127 else None for p in line] for line in image]


def palettes(sets, first, where):
    """Junta os conjuntos de cores em até 4 paletas de 3 cores."""
    result = [set(first)] if first else []
    for colors in sorted(sets, key=lambda s: (-len(s), sorted(s))):
        if len(colors) > 3:
            sys.exit(f"{where}: há uma área com mais de 3 cores")
        if any(colors <= p for p in result):
            continue
        for p in result:
            if len(p | colors) <= 3:
                p |= colors
                break
        else:
            result.append(set(colors))
    if len(result) > 4:
        sys.exit(f"{where}: as cores pedem mais de 4 paletas")
    order = [sorted(p, key=lambda c: (c == TEXT_COLOR, c)) for p in result]
    return [p + [0x0F] * (3 - len(p)) for p in order + [[]] * (4 - len(order))]


def encode(cell, palette):
    return tile(["".join(str(0 if c is None else palette.index(c) + 1) for c in line) for line in cell])


def slot_for(data, used, slots, where):
    if data not in used:
        if len(used) == len(slots):
            sys.exit(f"{where}: passa de {len(slots)} tiles diferentes")
        used[data] = slots[len(used)]
    return used[data]


def background(path):
    """Devolve (nametable de 960 bytes, 64 atributos, {tile: dados}, paletas)."""
    image = pixels(path)

    def block(bx, by):
        return {c for line in image[by * 16:by * 16 + 16] for c in line[bx * 16:bx * 16 + 16]
                if c is not None}

    blocks = {(bx, by): block(bx, by) for by in range(15) for bx in range(16)}
    colors = palettes([s for s in blocks.values() if s], {TEXT_COLOR}, path)
    attr = bytearray(64)
    chosen = {}
    for (bx, by), used in blocks.items():
        chosen[bx, by] = next(i for i, p in enumerate(colors) if used <= set(p))
        attr[by // 2 * 8 + bx // 2] |= chosen[bx, by] << ((by % 2) * 4 + (bx % 2) * 2)
    names, found = bytearray(), {}
    for ty in range(30):
        for tx in range(32):
            cell = [line[tx * 8:tx * 8 + 8] for line in image[ty * 8:ty * 8 + 8]]
            if all(c is None for line in cell for c in line):
                names.append(BLANK)
                continue
            data = encode(cell, colors[chosen[tx // 2, ty // 2]])
            names.append(slot_for(data, found, BG_SLOTS, path))
    return names, attr, {slot: data for data, slot in found.items()}, colors


def sprites(path):
    """Devolve (bytes de OAM, quantos ficam no alto, {tile: dados}, paletas)."""
    image = pixels(path)
    left = {(x, y) for y in range(240) for x in range(256) if image[y][x] is not None}
    cells = []            # (grupo de baixo?, y, x, recorte)
    while left:
        stack = [min(left, key=lambda p: (p[1], p[0]))]
        left.remove(stack[0])
        shape = []
        while stack:      # cada desenho separado começa a própria grade de 8x8
            x, y = stack.pop()
            shape.append((x, y))
            for near in ((x + dx, y + dy) for dx in range(-2, 3) for dy in range(-2, 3)):
                if near in left:
                    left.remove(near)
                    stack.append(near)
        x0, y0 = min(x for x, _ in shape), min(y for _, y in shape)
        for cx, cy in sorted({((x - x0) // 8, (y - y0) // 8) for x, y in shape}):
            px, py = x0 + cx * 8, y0 + cy * 8
            members = set(shape)
            cell = [[image[y][x] if (x, y) in members else None for x in range(px, px + 8)]
                    for y in range(py, py + 8)]
            cells.append((y0 >= TOP_LIMIT, py, px, cell))
    colors = palettes([{c for line in cell for c in line if c is not None}
                       for *_, cell in cells], None, path)
    if len(cells) > 64:
        sys.exit(f"{path}: precisa de {len(cells)} sprites, o máximo é 64")
    if any(sum(py <= line < py + 8 for _, py, _, _ in cells) > 8 for line in range(240)):
        sys.exit(f"{path}: há uma linha com mais de 8 sprites")
    oam, found, top = bytearray(), {}, 0
    for low, py, px, cell in sorted(cells, key=lambda c: c[:3]):
        used = {c for line in cell for c in line if c is not None}
        palette = next(i for i, p in enumerate(colors) if used <= set(p))
        number = slot_for(encode(cell, colors[palette]), found, SPRITE_SLOTS, path)
        oam += bytes((py - 1, number, palette, px))
        top += not low
    return bytes(oam), top, {slot: data for data, slot in found.items()}, colors


def palette_bytes(bg, spr):
    """As 32 cores como vão para a PPU."""
    return bytes(v for p in bg + spr for v in (0x0F, *p))
