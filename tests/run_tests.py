#!/usr/bin/env python3
"""Testes estáticos da ROM e do mapa. Não executam o jogo."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import config  # noqa: E402
import gen_assets  # noqa: E402
import gen_towers  # noqa: E402
import png  # noqa: E402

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


class TerrainTest(unittest.TestCase):
    def test_ground_and_path_differ(self):
        ground, path, _, colors = gen_assets.terrain(SHEET)
        self.assertNotEqual(ground, path)
        self.assertEqual(len(colors), 3)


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
        self.assertEqual(drawn, list(range(gen_assets.TILE_SLOT, gen_assets.TILE_SLOT + 4)))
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
