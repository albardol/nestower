#!/usr/bin/env python3
"""Lê o game.config (JSON). Os caminhos são relativos à pasta do arquivo.

Uso: config.py <game.config> levels|tiles|towers   (imprime os caminhos, para o Makefile)
"""
import json
import os
import sys
from pathlib import Path

MAX_LEVELS = 9  # o HUD mostra a fase com um dígito
KEYS = ("levels", "sprites")
SPRITE_KEYS = ("tiles", "towers")


def load(path):
    """Devolve {'levels': [Path], 'tiles': Path, 'towers': Path}."""
    path = Path(path)
    try:
        data = json.loads(path.read_text())
    except (OSError, ValueError) as error:
        sys.exit(f"{path}: {error}")
    if not isinstance(data, dict) or set(data) != set(KEYS):
        sys.exit(f"{path}: as chaves precisam ser {', '.join(KEYS)}")
    sprites = data["sprites"]
    if not isinstance(sprites, dict) or set(sprites) != set(SPRITE_KEYS):
        sys.exit(f"{path}: 'sprites' precisa ter as chaves {', '.join(SPRITE_KEYS)}")
    levels = data["levels"]
    if not isinstance(levels, list) or not 1 <= len(levels) <= MAX_LEVELS:
        sys.exit(f"{path}: 'levels' precisa ter de 1 a {MAX_LEVELS} mapas")

    def resolve(name):
        file = Path(os.path.relpath(path.parent / name))
        if not file.is_file() or " " in str(file):
            sys.exit(f"{path}: arquivo inexistente ou com espaço no nome: {name}")
        return file

    return {"levels": [resolve(n) for n in levels],
            **{key: resolve(sprites[key]) for key in SPRITE_KEYS}}


if __name__ == "__main__":
    value = load(sys.argv[1])[sys.argv[2]]
    print(*value if isinstance(value, list) else [value])
