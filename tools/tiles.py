"""Conversão de desenhos para o formato de tiles da CHR."""


def tile(pixels):
    """8 strings de 8 cores (0-3) -> 16 bytes de CHR."""
    planes = []
    for bit in (0, 1):
        for row in pixels:
            planes.append(sum(((int(c) >> bit) & 1) << (7 - x) for x, c in enumerate(row)))
    return bytes(planes)


def block(color_at):
    """Desenho 16x16 -> 4 tiles (cima-esq, cima-dir, baixo-esq, baixo-dir)."""
    return [
        tile(["".join(str(color_at(ox + x, oy + y)) for x in range(8)) for y in range(8)])
        for oy in (0, 8) for ox in (0, 8)
    ]


def square(x, y):
    """Quadrado onde fica a torre: cinza (cor 1) com margem preta de 1 px."""
    return 1 if 0 < x < 15 and 0 < y < 15 else 0
