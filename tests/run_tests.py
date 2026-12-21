#!/usr/bin/env python3
"""Testes estáticos da ROM e do mapa. Não executam o jogo."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gen_assets  # noqa: E402

ROM = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "build/nestower.nes").read_bytes()
ROWS = gen_assets.read_level(ROOT / "assets/maps/level.txt")
SLOTS = [(x, y) for y, r in enumerate(ROWS) for x, c in enumerate(r) if c == "o"]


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


class MapTest(unittest.TestCase):
    def test_path_is_single_and_ends_at_base(self):
        cells, _ = gen_assets.trace_path(ROWS)
        x, y = cells[-1]
        self.assertEqual(ROWS[y][x], "B")

    def test_ten_slots(self):
        self.assertEqual(len(SLOTS), 10)

    def test_every_slot_reaches_the_path(self):
        cells, _ = gen_assets.trace_path(ROWS)
        for x, y in SLOTS:
            self.assertTrue(any((x - a) ** 2 + (y - b) ** 2 <= (40 / 16) ** 2 for a, b in cells))

    def test_every_slot_is_selectable(self):
        seen, pending = {0}, [0]
        while pending:
            i = pending.pop()
            for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                j = gen_assets.neighbor(SLOTS, i, dx, dy)
                if j not in seen:
                    seen.add(j)
                    pending.append(j)
        self.assertEqual(seen, set(range(len(SLOTS))))


if __name__ == "__main__":
    unittest.main(argv=sys.argv[:1])
