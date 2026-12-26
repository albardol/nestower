#!/usr/bin/env python3
"""Gera, a partir do game.config, as constantes e tabelas de balanceamento.

Uso: gen_balance.py <game.config> <pasta de saída>

balance.inc: constantes (incluído por common.inc)
waves.inc:   ondas e vida dos inimigos por fase (src/game.s)
combat.inc:  tabelas das torres e recompensas (src/towers.s)
"""
import math
import sys
from pathlib import Path

import config
from config import ENEMIES, FPS, TOWERS

LEVEL_NAMES = ("ARCHER", "BOMBARD", "BALLISTA", "FROST_ORB")  # nomes das torres no assembly
TOWER_MAX_LEVEL = 3
MAX_ENEMIES = 16
PROJECTILE_SPEED = 4   # px por quadro
NOBODY = 0xFF


SCORE_DIGITS = 6
RING_DOTS = 12


def frames(seconds):
    return max(0, min(255, round(seconds * FPS)))


def speed(pixels):
    """px/s em px/quadro, com 8 bits de fração."""
    return min(255, round(pixels * 256 / FPS))


def damage(tower, level, enemy, data):
    """Dano de um tiro depois da defesa. A bombarda não atinge o morcego."""
    if tower == "frost_orb" or (tower == "bombard" and enemy == "bat"):
        return 0
    raw = data["towers"][tower]["damage"][level]
    return (raw * (100 - data["enemies"][enemy]["defense"]) + 50) // 100


def table(name, values, kind="byte"):
    values = list(values)
    lines = [f"{name}:"]
    lines += [f"    .{kind} " + ", ".join(str(v) for v in values[i:i + 10])
              for i in range(0, len(values), 10)]
    return "\n".join(lines) + "\n"


def sell_value(tower, level, data):
    """Percentual do total pago: a construção e cada evolução custam o preço da torre."""
    paid = data["towers"][tower]["cost"] * (level + 1)
    return paid * data["start"]["sell_percent"] // 100


def constants(data):
    towers = data["towers"]
    lines = ["; gerado por tools/gen_balance.py a partir do game.config",
             f"START_MONEY = {data['start']['money']}",
             f"START_LIVES = {data['start']['lives']}",
             f"WAVE_DELAY = {max(1, frames(data['start']['wave_delay']))}",
             f"TOWER_COUNT = {len(TOWERS)}",
             f"TOWER_MAX_LEVEL = {TOWER_MAX_LEVEL}"]
    lines += [f"TYPE_{n} = {i}" for i, n in enumerate(LEVEL_NAMES, 1)]
    lines += [f"TOWER_{n}_COST = {towers[t]['cost']}" for n, t in zip(LEVEL_NAMES, TOWERS)]
    lines += [f"SELL_{n}_{level + 1} = {sell_value(t, level, data)}"
              for n, t in zip(LEVEL_NAMES, TOWERS) for level in range(TOWER_MAX_LEVEL)]
    lines += [f"SCORE_DIGITS = {SCORE_DIGITS}", f"RING_DOTS = {RING_DOTS}", f"SCORE_LIFE = {len(ENEMIES)}"]
    lines += [f"ENEMY_{n.upper()} = {i}" for i, n in enumerate(ENEMIES)]
    square = max(max(*t["range"], t.get("splash", 0)) for t in towers.values())
    lines += [f"ENEMY_TYPES = {len(ENEMIES)}", f"MAX_ENEMIES = {MAX_ENEMIES}",
              f"PROJECTILE_SPEED = {PROJECTILE_SPEED}", f"SQUARE_MAX = {square}"]
    return "\n".join(lines) + "\n"


def waves(data):
    levels = data["levels"]
    out = ["; gerado por tools/gen_balance.py a partir do game.config\n"]
    out.append(table("level_wave_count", (len(l["waves"]) for l in levels)))
    # fases com dragão: concluí-las devolve uma vida
    out.append(table("level_has_dragon", (int(any(w.get("dragon") for w in l["waves"])) for l in levels)))
    out.append(table("level_waves", (f"waves_{i}" for i in range(len(levels))), "word"))
    for i, level in enumerate(levels):
        out.append(table(f"waves_{i}", (w.get(e, 0) for w in level["waves"] for e in ENEMIES)))
    out.append(table("level_hp", (config.level_life(data["enemies"][e]["life"], l["life_percent"])
                                  for l in levels for e in ENEMIES), "word"))
    out.append(table("enemy_speed", (speed(data["enemies"][e]["speed"]) for e in ENEMIES)))
    out.append(table("enemy_spawn", (max(1, frames(data["enemies"][e]["spawn"])) for e in ENEMIES)))
    return "".join(out)


def combat(data):
    towers = [data["towers"][t] for t in TOWERS]
    hits = [damage(t, level, e, data)
            for t in TOWERS for level in range(TOWER_MAX_LEVEL) for e in ENEMIES]
    splash = [t.get("splash", 0) for t in towers]
    out = ["; gerado por tools/gen_balance.py a partir do game.config\n",
           table("tower_cost", (t["cost"] for t in towers)),
           "; dano por torre, nível e inimigo, já com a defesa\n",
           table("damage_lo", (h & 255 for h in hits)),
           table("damage_hi", (h >> 8 for h in hits)),
           table("slow_time", (frames(s) for s in data["towers"]["frost_orb"]["slow"])),
           table("tower_delay", (max(1, frames(t["interval"])) for t in towers)),
           "; inimigo que cada torre não mira (255 = mira todos)\n",
           table("tower_ignores", (NOBODY, ENEMIES.index("bat"), NOBODY, ENEMIES.index("dragon")))]
    # alcance por torre e nível; área só por torre
    for name, radius in (("range", [r for t in towers for r in t["range"]]), ("splash", splash)):
        out += [table(f"tower_{name}", radius),
                table(f"{name}_sq_lo", (r * r & 255 for r in radius)),
                table(f"{name}_sq_hi", (r * r >> 8 for r in radius))]
    out.append(table("enemy_reward", (data["enemies"][e]["money"] for e in ENEMIES)))
    return "".join(out)


def score(data):
    """Pontos já separados em dígitos, do mais alto para o mais baixo."""
    # a segunda metade é a do modo pesadelo, com 50% a mais
    points = [data["score"][k] for k in config.SCORE_KEYS]
    points += [p * 3 // 2 for p in points]
    digits = [int(d) for p in points for d in f"{p:0{SCORE_DIGITS}}"]
    return "; gerado por tools/gen_balance.py a partir do game.config\n" + table("score_points", digits)


def ring(data):
    """Pontos do anel de alcance de cada torre e nível, em relação ao centro do espaço."""
    out = ["; gerado por tools/gen_balance.py a partir do game.config\n"]
    for name, wave in (("ring_dx", math.cos), ("ring_dy", math.sin)):
        out.append(table(name, (round(r * wave(2 * math.pi * i / RING_DOTS)) & 255
                                for t in TOWERS for r in data["towers"][t]["range"]
                                for i in range(RING_DOTS))))
    return "".join(out)


def main():
    data = config.load(sys.argv[1])["data"]
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    (out / "balance.inc").write_text(constants(data))
    (out / "waves.inc").write_text(waves(data))
    (out / "combat.inc").write_text(combat(data))
    (out / "score.inc").write_text(score(data))
    (out / "ring.inc").write_text(ring(data))


if __name__ == "__main__":
    main()
