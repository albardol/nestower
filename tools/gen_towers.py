#!/usr/bin/env python3
"""Gera a CHR das torres a partir de uma imagem.

Uso: gen_towers.py <torres.png> <towers.chr>
Grava também, ao lado, o towers.inc com as paletas tiradas da imagem.
"""
import sys
from pathlib import Path

import png
from nes_colors import nes_color
from tiles import block, square

TOWER_TYPES, TOWER_LEVELS = 4, 3


def tower_rows(image):
    """Devolve, por torre, as linhas da imagem e suas cores além do preto (escura, clara)."""
    if len(image) != TOWER_TYPES * 16 or len(image[0]) != TOWER_LEVELS * 16:
        raise ValueError(f"precisa ter {TOWER_LEVELS * 16}x{TOWER_TYPES * 16} px")
    for row in range(TOWER_TYPES):
        lines = image[row * 16:row * 16 + 16]
        colors = sorted({p[:3] for line in lines for p in line if p[3] > 127 and p[:3] != (0, 0, 0)},
                        key=lambda c: 299 * c[0] + 587 * c[1] + 114 * c[2])
        if len(colors) > 2:
            raise ValueError(f"a torre {row + 1} usa mais de 2 cores além do preto")
        yield lines, colors


def tower_tiles(image):
    """Converte a grade de torres (linhas = tipos, colunas = níveis) em tiles.

    Preto é o contorno (cor 0, o preto do fundo). Transparente vira o quadrado
    cinza (cor 1), com uma margem preta de 1 px. As outras cores de cada linha
    viram 2 (a mais escura) e 3.
    """
    tiles = []
    for lines, colors in tower_rows(image):
        value = {(0, 0, 0): 0, **{c: i + 2 for i, c in enumerate(colors)}}
        for level in range(TOWER_LEVELS):
            def pixel(x, y):
                color = lines[y][level * 16 + x]
                return value[color[:3]] if color[3] > 127 else square(x, y)
            tiles += block(pixel)
    return tiles


def tower_palettes(image):
    """Devolve as 2 paletas das torres (cores 2 e 3) e a paleta usada por cada torre."""
    palettes, used = [], []
    for row, (_, colors) in enumerate(tower_rows(image), 1):
        codes = [nes_color(c) for c in colors]
        codes = [0x0F if c is None else c for c in codes]
        pair = tuple((codes + [0x0F, 0x0F])[:2])
        if pair not in palettes:
            palettes.append(pair)
        if len(palettes) > 2:
            raise ValueError(f"a torre {row} pede uma 3ª combinação de cores; o limite é 2")
        used.append(palettes.index(pair))
    return (palettes + palettes)[:2], used


def include_file(image):
    palettes, used = tower_palettes(image)
    lines = ["; gerado por tools/gen_towers.py a partir da imagem das torres"]
    lines += [f".define IMG_TOWERS_{n} ${a:02X},${b:02X}" for n, (a, b) in zip("AB", palettes)]
    names = ("MG", "CANNON", "SNIPER", "FREEZER")
    lines += [f".define IMG_PAL_OF_{n} {p}" for n, p in zip(names, used)]
    return "\n".join(lines) + "\n"


def main():
    art, out = Path(sys.argv[1]), Path(sys.argv[2])
    try:
        image = png.read(art)
        data = b"".join(tower_tiles(image))
        include = include_file(image)
    except ValueError as error:
        sys.exit(f"{art}: {error}")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(data)
    out.with_suffix(".inc").write_text(include)


if __name__ == "__main__":
    main()
