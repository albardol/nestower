#!/usr/bin/env python3
"""Gera a CHR das torres a partir de uma imagem.

Uso: gen_towers.py <torres.png> <towers.chr>
Grava também, ao lado, o towers.inc com as paletas tiradas da imagem.
"""
import sys
from pathlib import Path

import png
from nes_colors import nes_color
from tiles import block

TOWER_TYPES, TOWER_LEVELS = 4, 3


def tower_rows(image):
    """Devolve, por torre, as linhas da imagem e suas cores além do preto (da escura à clara)."""
    if len(image) != TOWER_TYPES * 16 or len(image[0]) != TOWER_LEVELS * 16:
        raise ValueError(f"precisa ter {TOWER_LEVELS * 16}x{TOWER_TYPES * 16} px")
    for row in range(TOWER_TYPES):
        lines = image[row * 16:row * 16 + 16]
        colors = sorted({p[:3] for line in lines for p in line if p[3] > 127 and p[:3] != (0, 0, 0)},
                        key=lambda c: 299 * c[0] + 587 * c[1] + 114 * c[2])
        if len(colors) > 3:
            raise ValueError(f"a torre {row + 1} usa mais de 3 cores além do preto")
        yield lines, colors


def first_value(colors):
    """Cor da paleta que recebe a mais escura: com 3 cores, a 1; senão a 2, e a 1 fica livre."""
    return 1 if len(colors) == 3 else 2


def tower_tiles(image):
    """Converte a grade de torres (linhas = tipos, colunas = níveis) em tiles.

    Transparente e preto são o preto de fundo (cor 0). As outras cores de cada
    linha ocupam as cores 1 a 3 (ou 2 e 3, se forem até duas).
    """
    tiles = []
    for lines, colors in tower_rows(image):
        value = {(0, 0, 0): 0, **{c: i + first_value(colors) for i, c in enumerate(colors)}}
        for level in range(TOWER_LEVELS):
            tiles += block(lambda x, y: value[lines[y][level * 16 + x][:3]]
                           if lines[y][level * 16 + x][3] > 127 else 0)
    return tiles


def tower_palettes(image):
    """Devolve as 2 paletas das torres e a paleta usada por cada torre.

    Cada paleta são 3 textos para o assembler; com até 2 cores na imagem, a
    primeira é DIM_COLOR (include/palettes.inc).
    """
    palettes, used = [], []
    for row, (_, colors) in enumerate(tower_rows(image), 1):
        codes = [nes_color(c) for c in colors]
        codes = [f"${0x0F if c is None else c:02X}" for c in codes]
        if len(codes) < 3:
            codes = ["DIM_COLOR"] + (codes + ["$0F", "$0F"])[:2]
        if codes not in palettes:
            palettes.append(codes)
        if len(palettes) > 2:
            raise ValueError(f"a torre {row} pede uma 3ª combinação de cores; o limite é 2")
        used.append(palettes.index(codes))
    return (palettes + palettes)[:2], used


def include_file(image):
    palettes, used = tower_palettes(image)
    lines = ["; gerado por tools/gen_towers.py a partir da imagem das torres"]
    lines += [f".define IMG_TOWERS_{n} {','.join(codes)}" for n, codes in zip("AB", palettes)]
    names = ("ARCHER", "BOMBARD", "BALLISTA", "FROST_ORB")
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
