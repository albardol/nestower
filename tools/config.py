#!/usr/bin/env python3
"""Lê e valida o game.config (JSON). Os caminhos são relativos à pasta do arquivo.

Uso: config.py <game.config> levels|tiles|towers|enemies|title|title_sprites   (imprime os caminhos, para o Makefile)
"""
import json
import os
import sys
from pathlib import Path

# a ordem é a mesma das tabelas do jogo
ENEMIES = ("skeleton", "bat", "slime", "knight", "dragon")
SCORE_KEYS = ENEMIES + ("life",)   # pontos por inimigo e por vida no fim da fase
TOWERS = ("archer", "bombard", "ballista", "frost_orb")
SPRITE_KEYS = ("tiles", "towers", "enemies", "title", "title_sprites")
MAX_LEVELS = 25  # limite da ROM e da senha
MAX_WAVES = 19   # o HUD mostra a onda com "1" na dezena
FPS = 60


class ConfigError(Exception):
    pass


def keys(value, where, required, optional=()):
    if not isinstance(value, dict):
        raise ConfigError(f"{where}: precisa ser um objeto")
    missing = set(required) - set(value)
    unknown = set(value) - set(required) - set(optional)
    if missing or unknown:
        raise ConfigError(f"{where}: faltam {sorted(missing)}, desconhecidas {sorted(unknown)}")


def number(value, where, low, high, kind=int):
    valid = (int,) if kind is int else (int, float)
    if isinstance(value, bool) or not isinstance(value, valid) or not low <= value <= high:
        raise ConfigError(f"{where}: precisa ser um número de {low} a {high}")
    return value


def three(value, where, low, high, kind=int):
    if not isinstance(value, list) or len(value) != 3:
        raise ConfigError(f"{where}: precisa ter 3 valores, um por nível")
    return [number(v, where, low, high, kind) for v in value]


def check(data):
    keys(data, "game.config", ("start", "score", "enemies", "towers", "levels", "sprites"))
    keys(data["start"], "start", ("money", "lives", "wave_delay", "sell_percent"))
    number(data["start"]["money"], "start.money", 0, 9999)
    number(data["start"]["lives"], "start.lives", 1, 5)
    number(data["start"]["wave_delay"], "start.wave_delay", 1 / FPS, 4.25, float)

    number(data["start"]["sell_percent"], "start.sell_percent", 0, 100)

    keys(data["score"], "score", SCORE_KEYS)
    for name, points in data["score"].items():
        number(points, f"score.{name}", 0, 9999)

    keys(data["enemies"], "enemies", ENEMIES)
    for name, enemy in data["enemies"].items():
        where = f"enemies.{name}"
        keys(enemy, where, ("life", "defense", "speed", "money", "spawn"))
        number(enemy["life"], f"{where}.life", 1, 65535)
        number(enemy["defense"], f"{where}.defense", 0, 100)
        number(enemy["speed"], f"{where}.speed", 1, 60)     # no máximo 1 px por quadro
        number(enemy["money"], f"{where}.money", 0, 255)
        number(enemy["spawn"], f"{where}.spawn", 1 / FPS, 4.25, float)

    keys(data["towers"], "towers", TOWERS)
    for name, tower in data["towers"].items():
        where = f"towers.{name}"
        area = ("splash",) if name in ("bombard", "frost_orb") else ()
        power = "slow" if name == "frost_orb" else "damage"
        keys(tower, where, ("cost", power, "interval", "range") + area)
        number(tower["cost"], f"{where}.cost", 0, 255)
        number(tower["interval"], f"{where}.interval", 1 / FPS, 4.25, float)
        three(tower["range"], f"{where}.range", 1, 127)
        if area:
            number(tower["splash"], f"{where}.splash", 1, 127)
        if power == "slow":
            three(tower[power], f"{where}.slow", 0, 4.25, float)
        else:
            three(tower[power], f"{where}.damage", 0, 65535)

    levels = data["levels"]
    if not isinstance(levels, list) or not 1 <= len(levels) <= MAX_LEVELS:
        raise ConfigError(f"levels: precisa ter de 1 a {MAX_LEVELS} fases")
    for n, level in enumerate(levels, 1):
        where = f"levels[{n}]"
        keys(level, where, ("map", "life_percent", "waves"))
        percent = number(level["life_percent"], f"{where}.life_percent", 1, 10000)
        for name, enemy in data["enemies"].items():
            if not 1 <= level_life(enemy["life"], percent) <= 65535:
                raise ConfigError(f"{where}: vida do {name} fora de 1 a 65535")
        waves = level["waves"]
        if not isinstance(waves, list) or not 1 <= len(waves) <= MAX_WAVES:
            raise ConfigError(f"{where}.waves: precisa ter de 1 a {MAX_WAVES} ondas")
        money = data["start"]["money"]
        for w, wave in enumerate(waves, 1):
            keys(wave, f"{where}.waves[{w}]", (), ENEMIES)
            counts = [number(c, f"{where}.waves[{w}].{k}", 0, 255) for k, c in wave.items()]
            if not sum(counts):
                raise ConfigError(f"{where}.waves[{w}]: a onda está vazia")
            money += sum(c * data["enemies"][k]["money"] for k, c in wave.items())
        if money > 9999:
            raise ConfigError(f"{where}: o dinheiro pode chegar a {money}; o HUD vai até 9999")

    keys(data["sprites"], "sprites", SPRITE_KEYS)


def level_life(life, percent):
    return (life * percent + 50) // 100


def load(path):
    """Devolve o conteúdo validado, com 'levels' (mapas) e as imagens como Path."""
    path = Path(path)

    def resolve(name):
        file = Path(os.path.relpath(path.parent / name))
        if not file.is_file() or " " in str(file):
            raise ConfigError(f"arquivo inexistente ou com espaço no nome: {name}")
        return file

    try:
        data = json.loads(path.read_text())
        check(data)
        return {"data": data,
                "levels": [resolve(level["map"]) for level in data["levels"]],
                **{key: resolve(data["sprites"][key]) for key in SPRITE_KEYS}}
    except (OSError, ValueError, ConfigError) as error:
        sys.exit(f"{path}: {error}")


if __name__ == "__main__":
    value = load(sys.argv[1])[sys.argv[2]]
    print(*value if isinstance(value, list) else [value])
