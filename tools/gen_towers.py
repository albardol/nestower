#!/usr/bin/env python3
"""Gera a CHR das torres a partir de uma imagem.

Uso: gen_towers.py <tower.png> <towers.chr>
"""
import sys
from pathlib import Path

import png
from tiles import block

TOWER_TYPES, TOWER_LEVELS = 4, 3


def tower_tiles(image):
    """Converte a grade de torres (linhas = tipos, colunas = níveis) em tiles.

    Transparente é o fundo (cor 0) e preto é o contorno (cor 1). Cada linha usa
    até 2 outras cores, que da mais escura à mais clara viram 2 e 3.
    """
    if len(image) != TOWER_TYPES * 16 or len(image[0]) != TOWER_LEVELS * 16:
        raise ValueError(f"precisa ter {TOWER_LEVELS * 16}x{TOWER_TYPES * 16} px")
    tiles = []
    for row in range(TOWER_TYPES):
        lines = image[row * 16:row * 16 + 16]
        colors = sorted({p[:3] for line in lines for p in line if p[3] > 127 and p[:3] != (0, 0, 0)},
                        key=lambda c: 299 * c[0] + 587 * c[1] + 114 * c[2])
        if len(colors) > 2:
            raise ValueError(f"a torre {row + 1} usa mais de 2 cores além do preto")
        value = {(0, 0, 0): 1, **{c: i + 2 for i, c in enumerate(colors)}}
        for level in range(TOWER_LEVELS):
            tiles += block(lambda x, y: value[lines[y][level * 16 + x][:3]]
                           if lines[y][level * 16 + x][3] > 127 else 0)
    return tiles


def main():
    art, out = Path(sys.argv[1]), Path(sys.argv[2])
    try:
        data = b"".join(tower_tiles(png.read(art)))
    except ValueError as error:
        sys.exit(f"{art}: {error}")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(data)


if __name__ == "__main__":
    main()
