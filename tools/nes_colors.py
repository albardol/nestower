"""Converte as cores das imagens para os códigos de cor do NES."""

# cores que têm um código escolhido à mão; None = preto do fundo
OVERRIDES = {
    (0, 0, 0): None, (34, 32, 52): None,
    (255, 255, 255): 0x30,
    (143, 151, 74): 0x18, (82, 75, 36): 0x08,
    (223, 113, 38): 0x27, (102, 57, 49): 0x07,
    (31, 35, 5): None, (146, 153, 70): 0x18, (179, 194, 73): 0x29,
}

# tabela de referência ($00 a $3F); cada emulador mostra tons um pouco diferentes
_TABLE = (
    "747474 24188C 0000A8 44009C 8C0074 A80010 A40000 7C0800 402C00 004400 005000 003C14 183C5C 000000 000000 000000 "
    "BCBCBC 0070EC 2038EC 8000F0 BC00BC E40058 D82800 C84C0C 887000 009400 00A800 009038 008088 000000 000000 000000 "
    "FCFCFC 3CBCFC 5C94FC CC88FC F478FC FC74B4 FC7460 FC9838 F0BC3C 80D010 4CDC48 58F898 00E8D8 787878 000000 000000 "
    "FCFCFC A8E4FC C4D4FC D4C8FC FCC4FC FCC4D8 FCBCB0 FCD8A8 FCE4A0 E0FCA0 A8F0BC B0FCCC 9CFCF0 C4C4C4 000000 000000"
).split()
PALETTE = {code: tuple(bytes.fromhex(rgb)) for code, rgb in enumerate(_TABLE)
           if code & 0x0F < 0x0E and code != 0x0D}


def nes_color(rgb):
    """Código do NES para a cor RGB, ou None quando é o preto do fundo."""
    rgb = tuple(rgb[:3])
    if rgb in OVERRIDES:
        return OVERRIDES[rgb]
    code = min(PALETTE, key=lambda c: sum((a - b) ** 2 for a, b in zip(PALETTE[c], rgb)))
    return None if PALETTE[code] == (0, 0, 0) else code
