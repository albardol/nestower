"""Leitor mínimo de PNG (8 bits ou paleta), só com a biblioteca padrão."""
import struct
import zlib


def read(path):
    """Devolve linhas de pixels (r, g, b, a)."""
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: não é um PNG")
    pos, compressed, palette, alpha = 8, b"", [], b""
    while pos < len(data):
        size = struct.unpack(">I", data[pos:pos + 4])[0]
        kind, chunk = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + size]
        pos += 12 + size
        if kind == b"IHDR":
            width, height, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
        elif kind == b"PLTE":
            palette = [tuple(chunk[i:i + 3]) for i in range(0, size, 3)]
        elif kind == b"tRNS":
            alpha = chunk
        elif kind == b"IDAT":
            compressed += chunk
    channels = {2: 3, 3: 1, 6: 4}.get(color)
    if channels is None or interlace or (depth != 8 and color != 3):
        raise ValueError(f"{path}: use PNG RGB, RGBA ou indexado, sem entrelaçamento")
    step = max(1, channels * depth // 8)
    stride = (width * channels * depth + 7) // 8
    raw, previous, rows = zlib.decompress(compressed), bytearray(stride), []
    for y in range(height):
        start = y * (stride + 1)
        method, line = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        for x in range(stride):
            left = line[x - step] if x >= step else 0
            up, corner = previous[x], previous[x - step] if x >= step else 0
            guess = left + up - corner
            paeth = min((left, up, corner), key=lambda v: abs(guess - v))
            line[x] = (line[x] + (0, left, up, (left + up) // 2, paeth)[method]) & 255
        previous = line
        pixels = []
        for x in range(width):
            if color == 3:
                index = (line[x * depth // 8] >> (8 - depth - x * depth % 8)) & ((1 << depth) - 1)
                pixels.append((*palette[index], alpha[index] if index < len(alpha) else 255))
            else:
                value = tuple(line[x * step:x * step + step])
                pixels.append(value if color == 6 else (*value, 255))
        rows.append(pixels)
    return rows
