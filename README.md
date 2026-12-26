# Nestower

## Game Concept

*The night the dragon woke, the dead came with it.*

For three hundred years the castle of Nestower has kept the old road closed. Now the graves have opened: skeletons march in ragged columns, bats pour out of the belfries, slimes ooze up from the moat and fallen knights strap on their armor once more. Behind them, slow and patient, comes the dragon.

The king's army is gone. What remains is a handful of gold, ten stone plots beside the road and you, the last warden of the gate. Raise archers, roll out the bombards, wind the great ballista and wake the frost orbs. If the horde reaches the castle door, the story ends there.

![Title screen](assets/screenshots/title.png)

![The dragon arrives](assets/screenshots/dragon-wave.png)

![Building a tower, with its range shown on the field](assets/screenshots/build-menu.png)

## Gameplay

Enemies walk along the road toward your castle. Build towers beside it to stop them. Every enemy you kill pays gold, and gold buys more and better towers. Survive every wave to clear the level.

### Controls

| Button | During a level | Other screens |
|---|---|---|
| D-pad | Move the selector between tower plots; browse the menu | Type a password |
| A | Open the menu and confirm | |
| B | Close the menu | Go back from the password screen |
| Start | Pause and resume | Start the game, continue or retry |
| Select | Switch between normal and double speed | Open the password screen (title) |

### What you can do

- **Build:** select an empty plot, press **A**, pick a tower with the D-pad and press **A** again. A ring of dots shows how far it reaches.
- **Upgrade:** select a tower, press **A** and choose *Upgrade*. Each tower has three levels, and each one looks different. An upgrade costs the same as building the tower, and adds reach and power.
- **Sell:** select a tower, press **A** and choose *Sell*. You get back half of everything you spent on it.
- **Speed up:** press **Select** for 2x, and again to return to normal.
- **Pause:** press **Start**. Nothing moves and nothing can be bought while paused.

The game does not stop while a menu is open, so choose quickly.

### Levels

- **24 levels**, each with its own road and its own name.
- **7 to 12 waves** per level, each level with its own mix. The first arrives a few seconds after you start, and the next ones follow on their own.
- **10 tower plots** per level.
- You begin with **5 lives**. Each enemy that reaches the castle takes one.
- Lives carry over from level to level. Gold and towers start fresh each time.
- Clear a level with the Dragon and you win back one lost life.
- If you lose, you retry the same level with the lives you had when you entered it.
- Each level begins by showing a four-letter **password**. Write it down to come back later with the same level and lives.

### Enemies

| Enemy | What to expect |
|---|---|
| **Skeleton** | The common foot soldier. Weak alone, steady in numbers. |
| **Bat** | Fragile but twice as fast. It flies, so the Bombard cannot touch it. |
| **Slime** | Tiny, frail and worth little, but it comes in swarms. |
| **Knight** | Slow and heavily armored: every hit does only half the damage. |
| **Dragon** | Arrives on the last wave of levels 6, 12, 18 and 24. Very tough, immune to frost, and if it reaches the castle you lose at once, however many lives you have. |

Enemies grow tougher as you advance through the levels.

### Towers

| Tower | Gold | How it fights | Best against |
|---|---|---|---|
| **Archer** | 50 | Very fast, light arrows at one enemy | Bats and weak enemies |
| **Bombard** | 75 | Slow blast that hurts everything around the target (not bats) | Crowds and slimes |
| **Ballista** | 100 | Slow, very heavy bolt with the longest reach | Knights and the dragon |
| **Frost Orb** | 75 | No damage; slows every enemy in an area to half speed (not the dragon) | Holding crowds in front of your other towers |

A tower always aims at the enemy that has walked the farthest.

### Score

Kills earn points, and every life you keep is worth a bonus at the end of a level. The high score survives the Reset button but is lost when the console is turned off. Continuing with a password starts the score from zero.

### Cheats

On the title screen, press **Select** to open the password screen, type one of these codes and press **Start**. The title screen then shows that the cheat is on.

| Code | Cheat | Effect |
|---|---|---|
| `GLDD` | **Royal Treasure** | Your gold is always 9999. |
| `BLDR` | **Master Builders** | Towers are built at level 3 for the usual price. They sell for what a level 1 tower would. |
| `NGHT` | **Nightmare Mode** | Every enemy has twice the health, and points are worth 50% more. |

- Cheats can be combined.
- Enter a code again to turn that cheat off.
- They stay on until you win the game, press Reset or turn the console off.
- With Royal Treasure or Master Builders on, the high score is not updated.

<hr>

## For Developers

An NES (NTSC) game written in 6502 assembly, using mapper 0 (NROM) with 32 KB of PRG-ROM and 8 KB of CHR-ROM. The full rules are in [`docs/design.md`](docs/design.md) (in Portuguese), changes in [`CHANGELOG.md`](CHANGELOG.md) and asset authorship in [`CREDITS.md`](CREDITS.md).

The screenshots above were rendered from the ROM by a small script, not captured in an emulator, so colors differ slightly from what your emulator shows.

### Dependencies

- `cc65` (provides `ca65` and `ld65`)
- `python3`, standard library only
- `make`
- An NES emulator. [Mesen](https://www.mesen.ca/) is the reference.

On Debian or Ubuntu:

```sh
sudo apt install cc65 python3 make
```

### Building

```sh
make                        # builds build/nestower.nes
make test                   # static checks on the ROM, data and maps
make run                    # opens the ROM in fceux
make run EMULATOR=mesen     # or in another emulator
make clean                  # deletes build/
```

The tests do not run the game. Check behavior, graphics and sound in an emulator.

Alternative inputs can be given on the command line:

```sh
make CONFIG=path/other.config
make TILES=path/scenery.png
make TOWERS=path/towers.png
```

### Configuration

#### `game.config`

A JSON file. `make` validates it and stops with a message if a value is out of range.

| Key | Contents |
|---|---|
| `start` | Starting `money` (up to 9999), `lives` (1–5), `wave_delay` in seconds (up to 4.25) and `sell_percent` |
| `score` | Points per enemy type and the bonus per remaining `life` |
| `enemies` | `life`, `defense` (percent), `speed` (up to 60 px/s), `money` reward and `spawn` interval for `skeleton`, `bat`, `slime`, `knight` and `dragon` |
| `towers` | `cost`, `damage` or `slow` per level, `interval`, `range` per level and `splash` for `archer`, `bombard`, `ballista` and `frost_orb` |
| `levels` | 1 to 25 entries with `map`, `life_percent` (enemy health multiplier) and 1 to 19 `waves` |
| `sprites` | Paths to the `tiles`, `towers`, `enemies`, `title` and `title_sprites` images |

The enemy and tower keys match their names in the game.

#### Palettes: `include/palettes.inc`

All 8 palettes, as NES color codes. The `IMG_*` names take the colors from the images; replace a name with values to fix the colors by hand. Do not use color `$0D`.

#### Assets: `assets/`

| Path | Format |
|---|---|
| `maps/*.map` | A 16×12 grid: `#` road, `B` castle, `o` tower plot, `.` ground, `:` empty black block. One road starting on the left edge, no branches, exactly 10 plots, up to 32 straight segments. The file name is the level name. |
| `sprites/tiles.png` | 2 to 4 blocks of 16×16, side by side: ground, road and, optionally, castle and empty plot |
| `sprites/towers.png` | 48×64: one row per tower, one column per level. Black plus up to 3 colors per row, and at most 2 different color sets |
| `sprites/enemies.png` | 32×80: one row per enemy, 2 frames of 16×16. All share 3 colors; the slime uses only the top-left 8×8 |
| `sprites/title-background.png` | 256×240 title art. Up to 3 colors plus black per 16×16 area, 4 color sets and 142 different tiles. The 8 px rows 22, 24 and 26 stay black for the text |
| `sprites/title-sprites.png` | 256×240, transparent except flags, banners, gate, windows and moon. Up to 64 sprites, 8 per line, 3 colors each and 61 different tiles |
| `sounds/castle-siege.txt` | Background music (FamiStudio text export) |
| `sounds/sfx-*.txt`, `jingle-*.txt` | Sound effects and jingle (FamiStudio text export) |

Sounds support only what the built-in player handles: FamiStudio tempo and one instrument per channel, with a volume envelope and a fixed duty cycle. The music must loop from the start; effects play once and cannot use the triangle channel. Anything else makes `make` fail.

### What Is Easy to Change

**Just edit a file and run `make`:**

- Balance: prices, damage, range, enemy health, speed and rewards
- Waves, level order and difficulty
- New or redrawn maps (up to 25 levels)
- Artwork and colors
- Music and the existing sound effects

**Needs a small code change:**

| Change | Where |
|---|---|
| Tower names in the menu | `src/hud.s` |
| Screen texts (victory, game over, title prompts) | `tools/gen_assets.py` |
| Blink rate, "LEVEL CLEAR" duration | `include/common.inc` |
| A new sound effect or event | `Makefile`, `include/common.inc` and the line in `src/` where the event happens |

**Harder:** new tower or enemy types, more than 10 plots, scrolling maps or another mapper. These touch data layouts, the HUD and the limited RAM and graphics memory.
