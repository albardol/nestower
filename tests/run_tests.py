#!/usr/bin/env python3
"""Testes estáticos da ROM e do mapa. Não executam o jogo."""
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import config  # noqa: E402
import gen_assets  # noqa: E402
import gen_balance  # noqa: E402
import gen_music  # noqa: E402
import gen_towers  # noqa: E402
import png  # noqa: E402
import title  # noqa: E402

ARGS = sys.argv[1:] + [None] * 4
ROM = Path(ARGS[0] or ROOT / "build/nestower.nes").read_bytes()
SETTINGS = config.load(ARGS[1] or ROOT / "game.config")
SHEET = Path(ARGS[2] or SETTINGS["tiles"])
ART = Path(ARGS[3] or SETTINGS["towers"])
LEVELS = gen_assets.read_levels(SETTINGS["levels"])
ALL_MAPS = sorted((ROOT / "assets/maps").glob("*.map"))


class RomTest(unittest.TestCase):
    def test_header(self):
        self.assertEqual(ROM[:8], b"NES\x1a\x02\x01\x00\x00")

    def test_size(self):
        self.assertEqual(len(ROM), 16 + 32 * 1024 + 8 * 1024)

    def test_vectors_point_to_prg(self):
        end = 16 + 32 * 1024
        for offset in (6, 4, 2):
            address = int.from_bytes(ROM[end - offset:end - offset + 2], "little")
            self.assertGreaterEqual(address, 0x8000)


class ChrTest(unittest.TestCase):
    def test_each_tower_level_looks_different(self):
        tiles = gen_towers.tower_tiles(png.read(ART))
        looks = {b"".join(tiles[i:i + 4]) for i in range(0, len(tiles), 4)}
        self.assertEqual(len(looks), 12)

    def test_tower_chr_is_in_the_rom(self):
        tiles = gen_towers.tower_tiles(png.read(ART))
        start = 16 + 32 * 1024 + gen_assets.TILE_TOWER * 16
        self.assertEqual(ROM[start:start + len(tiles) * 16], b"".join(tiles))


    def test_tower_palettes_come_from_the_image(self):
        palettes, used = gen_towers.tower_palettes(png.read(ART))
        self.assertEqual((len(palettes), len(used)), (2, 4))


    def test_enemy_art_is_in_the_rom(self):
        tiles, drawn, colors = gen_assets.enemy_art(SETTINGS["enemies"])
        self.assertEqual(len(tiles), len(config.ENEMIES) * gen_assets.ART_TILES)
        self.assertEqual(len(colors), 3)
        for name in gen_assets.ART_REQUIRED:
            start = config.ENEMIES.index(name) * gen_assets.ART_TILES
            self.assertTrue(drawn[config.ENEMIES.index(name)])
            self.assertNotEqual(tiles[start:start + 4], tiles[start + 4:start + 8], name)
        start = 16 + 32 * 1024 + 4096 + gen_assets.SPR_ART * 16
        self.assertEqual(ROM[start:start + len(tiles) * 16], b"".join(tiles))


class TitleTest(unittest.TestCase):
    def test_title_art_is_in_the_rom(self):
        names, attr, bg_tiles, bg_colors = title.background(SETTINGS["title"])
        oam, top, sprite_tiles, sprite_colors = title.sprites(SETTINGS["title_sprites"])
        self.assertIn(oam, ROM)
        self.assertIn(title.palette_bytes(bg_colors, sprite_colors), ROM)
        chr_rom = ROM[16 + 32 * 1024:]
        for table, tiles in ((4096, bg_tiles), (0, sprite_tiles)):
            for number, data in tiles.items():
                self.assertEqual(chr_rom[table + number * 16:table + number * 16 + 16], data)
        self.assertLessEqual(len(oam) // 4, 64)
        self.assertLess(top, len(oam) // 4)


class PasswordTest(unittest.TestCase):
    codes = gen_assets.password_codes()

    def test_one_code_per_level_and_lives(self):
        self.assertEqual(len(set(self.codes)), config.MAX_LEVELS * gen_assets.PW_LIVES)
        self.assertIn(b"".join(self.codes), ROM)

    def test_one_wrong_letter_is_not_another_code(self):
        for i, a in enumerate(self.codes):
            for b in self.codes[i + 1:]:
                self.assertGreaterEqual(sum(x != y for x, y in zip(a, b)), 2)


class CheatTest(unittest.TestCase):
    codes = [bytes(gen_assets.PW_ALPHABET.index(c) for c in code) for code in gen_assets.CHEAT_CODES]

    def test_cheats_are_not_one_letter_away_from_a_password(self):
        for code in self.codes:
            for password in gen_assets.password_codes():
                self.assertGreaterEqual(sum(a != b for a, b in zip(code, password)), 2)
        self.assertIn(b"".join(self.codes), ROM)


class IntroTest(unittest.TestCase):
    def test_level_names_come_from_the_map_files(self):
        self.assertEqual(gen_assets.level_title("a/fish-hook.map"), "FISH HOOK")
        text = b"".join(gen_assets.intro_text(n, p) for n, p in enumerate(SETTINGS["levels"], 1))
        self.assertEqual(len(text), 64 * len(LEVELS))
        self.assertIn(text, ROM)


class MusicTest(unittest.TestCase):
    text = (ROOT / "assets/sounds/castle-siege.txt").read_text(encoding="utf-8-sig")

    def test_song_is_in_the_rom_and_channels_loop_together(self):
        _, channels, _ = gen_music.convert(self.text)
        lengths = {sum(frames for frames, _ in events) for *_, events in channels}
        self.assertEqual(lengths, {16 * 16 * 15 // 2})     # 16 padrões de 16 notas de 7,5 quadros
        for *_, events in channels:
            self.assertIn(bytes(v for event in events for v in event) + b"\0", ROM)

    effects = [(ROOT / f"assets/sounds/{name}.txt").read_text(encoding="utf-8-sig")
               for name in ("sfx-tower-build", "sfx-tower-upgrade", "sfx-tower-sell",
                            "sfx-dragon-arrival", "sfx-life-lost", "jingle-victory")]

    def test_effects_are_in_the_rom_and_use_only_their_channels(self):
        periods, _, effects = gen_music.convert(self.text, self.effects)
        self.assertEqual([sorted(e) for e in effects], [[1], [1], [1], [3], [1, 3], [0, 1]])
        for effect in effects:
            for *_, events in effect.values():
                self.assertIn(bytes(v for event in events for v in event) + b"\0", ROM)
        # D3 no arquivo soa como D4 (293,66 Hz), como no .wav
        first = effects[0][1][2][0][1]
        self.assertEqual(periods[first - 1], 380)

    def test_groove_alternates_note_lengths(self):
        self.assertEqual([gen_music.frame_of(t, 7, [7, 8]) for t in (0, 7, 14, 21)], [0, 7, 15, 22])

    def test_unsupported_feature_is_rejected(self):
        with self.assertRaises(gen_music.MusicError):
            gen_music.convert(self.text.replace('Type="DutyCycle"', 'Type="Arpeggio"', 1))


class TerrainTest(unittest.TestCase):
    def test_ground_and_path_differ(self):
        ground, path, *_, colors = gen_assets.terrain(SHEET)
        self.assertNotEqual(ground, path)
        self.assertEqual(len(colors), 3)


class BalanceTest(unittest.TestCase):
    data = SETTINGS["data"]

    def test_defense_reduces_damage_by_percentage(self):
        raw = self.data["towers"]["archer"]["damage"][0]
        defense = self.data["enemies"]["knight"]["defense"]
        self.assertEqual(gen_balance.damage("archer", 0, "knight", self.data),
                         (raw * (100 - defense) + 50) // 100)

    def test_bombard_cannot_hit_bat_and_frost_orb_does_no_damage(self):
        for level in range(3):
            self.assertEqual(gen_balance.damage("bombard", level, "bat", self.data), 0)
            self.assertEqual(gen_balance.damage("frost_orb", level, "skeleton", self.data), 0)

    def test_sell_value_is_a_percentage_of_everything_paid(self):
        data = json.loads(json.dumps(self.data))
        data["start"]["sell_percent"] = 50
        data["towers"]["bombard"]["cost"] = 100
        data["towers"]["ballista"]["cost"] = 125
        self.assertEqual([gen_balance.sell_value("bombard", n, data) for n in range(3)], [50, 100, 150])
        self.assertEqual(gen_balance.sell_value("ballista", 0, data), 62)     # arredonda para baixo

    def test_sell_values_are_in_the_rom(self):
        values = [gen_balance.sell_value(t, n, self.data) for t in config.TOWERS for n in range(3)]
        self.assertIn(bytes(v & 255 for v in values) + bytes(v >> 8 for v in values), ROM)

    def test_score_points_are_in_the_rom(self):
        points = self.data["score"]
        digits = bytes(int(d) for k in config.SCORE_KEYS for d in f"{points[k]:06}")
        self.assertIn(digits, ROM)

    def test_range_ring_matches_the_tower_range(self):
        ring = gen_balance.ring(self.data)
        values = [int(v) for line in ring.split("ring_dx:\n")[1].split("ring_dy:")[0].splitlines()
                  for v in line.split(None, 1)[1].split(",")]
        radii = [r for tower in config.TOWERS for r in self.data["towers"][tower]["range"]]
        self.assertEqual(values[::gen_balance.RING_DOTS], radii)
        self.assertIn(bytes(values), ROM)

    def test_every_enemy_can_be_hurt(self):
        for enemy in config.ENEMIES:
            self.assertGreater(gen_balance.damage("ballista", 0, enemy, self.data), 0, enemy)

    def test_generated_tables_are_in_the_rom(self):
        def numbers(text, label, size=1):
            body = text.split(f"{label}:\n", 1)[1]
            values = []
            for line in body.splitlines():
                if not line.startswith("    ."):
                    break
                values += [int(v) for v in line.split(None, 1)[1].split(",")]
            return b"".join(v.to_bytes(size, "little") for v in values)

        waves, combat = gen_balance.waves(self.data), gen_balance.combat(self.data)
        self.assertIn(numbers(waves, "level_hp", 2), ROM)
        for i in range(len(self.data["levels"])):
            self.assertIn(numbers(waves, f"waves_{i}"), ROM)
        for label in ("damage_lo", "damage_hi", "enemy_reward"):
            self.assertIn(numbers(combat, label), ROM)

    def test_dragon_levels_are_flagged_in_the_rom(self):
        flags = [int(any(w.get("dragon") for w in level["waves"])) for level in self.data["levels"]]
        table = gen_balance.table("level_has_dragon", flags)
        self.assertIn(table, gen_balance.waves(self.data))
        self.assertIn(bytes(flags), ROM)

    def test_invalid_config_is_rejected(self):
        for change in (lambda d: d["enemies"]["bat"].update(speed=200),
                       lambda d: d["levels"][0]["waves"].append({"ogre": 1}),
                       lambda d: d["levels"][0].update(waves=[])):
            data = json.loads(json.dumps(self.data))
            change(data)
            with self.assertRaises(config.ConfigError):
                config.check(data)


class MapTest(unittest.TestCase):
    def each_level(self):
        # todos os mapas da pasta, mesmo os que não estão na configuração
        for name, rows in zip(ALL_MAPS, gen_assets.read_levels(ALL_MAPS)):
            with self.subTest(mapa=name.name):
                cells, segments = gen_assets.trace_path(rows)
                yield rows, cells, segments, gen_assets.find_slots(rows)

    def test_configured_levels_are_in_the_rom_order(self):
        records = b"".join(gen_assets.build_level(n, rows, SHEET)[1] for n, rows in enumerate(LEVELS, 1))
        self.assertIn(records, ROM)

    def test_path_ends_at_base(self):
        for rows, cells, segments, _ in self.each_level():
            x, y = cells[-1]
            self.assertEqual(rows[y][x], "B")
            self.assertLessEqual(len(segments), gen_assets.MAX_SEGMENTS)

    def test_empty_block_is_black_and_not_a_slot(self):
        rows = list(LEVELS[0])
        y, x = next((y, x) for y, row in enumerate(rows) for x, c in enumerate(row) if c in ".:")
        rows[y] = rows[y][:x] + ":" + rows[y][x + 1:]
        screen, _ = gen_assets.build_level(1, rows, SHEET)
        top = (y + gen_assets.TOP) * 64 + x * 2
        drawn = [screen.tiles[top + i] for i in (0, 1, 32, 33)]
        self.assertEqual(drawn, [gen_assets.TILE_EMPTY] * 4)
        self.assertEqual(len(gen_assets.find_slots(rows)), 10)

    def test_ten_slots(self):
        for *_, slots in self.each_level():
            self.assertEqual(len(slots), 10)

    def test_every_slot_reaches_the_path(self):
        for _, cells, _, slots in self.each_level():
            for x, y in slots:
                self.assertTrue(any((x - a) ** 2 + (y - b) ** 2 <= (40 / 16) ** 2 for a, b in cells), (x, y))

    def test_every_slot_is_selectable_from_the_first(self):
        for *_, slots in self.each_level():
            seen, pending = {0}, [0]
            while pending:
                i = pending.pop()
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    j = gen_assets.neighbor(slots, i, dx, dy)
                    if j not in seen:
                        seen.add(j)
                        pending.append(j)
            self.assertEqual(seen, set(range(len(slots))))


if __name__ == "__main__":
    unittest.main(argv=sys.argv[:1])
