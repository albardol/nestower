# nestower — game design

A simplified, single-screen tower defense for the NES. This document explains how the game works. The values in effect are in [`../game.config`](../game.config).

## Screen flow

"NESTOWER" title → level 1 → ... → last level.

- On clearing a level: "LEVEL CLEAR" for 2 s, with no button press, then the intro of the next one.
- On clearing the last level: "VICTORY"; Start returns to the title.
- On losing: "GAME OVER"; Start replays the same level.

All on-screen text is in English ("PRESS START" on the title, level intro, "GAME OVER" and "VICTORY" screens). The title only appears at power-on and after the final victory; there is no way back to it from the defeat screen without resetting the console. The password screen is opened from the title. "PRESS START" always blinks: 32 frames on and 32 off, starting on; Start works at any moment.

## Title screen

A castle at night, with the name "NESTOWER" in blocks, clouds and a moon; below, the high score, "PRESS START" and "SELECT: PASSWORD". It is made of two 256×240 images in `assets/sprites/`, listed under `sprites` in `game.config`:

- `title-background.png` (background): up to 3 colors besides black per 16×16 area, 4 combinations in total and 142 distinct tiles. Rows 22, 24 and 26 (8 px rows) stay black, for the text.
- `title-sprites.png` (flags, banners, gate, windows and moon; the rest is transparent): up to 64 sprites, 8 per line, 3 colors per sprite and 61 distinct tiles.

When there are cheat notices, they take the place of the clouds, the moon and the central flag.

## Levels

There are 24 levels, each with a map, a life multiplier (`life_percent`) and its own wave list, all in `game.config` (which accepts 1 to 25). The 24th is the last.

- Lives carry over from one level to the next. When a level is replayed, they return to the value they had on entry.
- Clearing a level with the dragon (6, 12, 18 and 24) restores 1 lost life, without going above the starting lives (`start.lives`). On the 24th, the restored life also counts toward the score bonus.
- Money, towers and waves reset on every level.
- Restoring 1 life for defeating the dragon helps those who slip up midway through the campaign without making the game easier for those who lose no lives.
- `life_percent` multiplies the life of every enemy, including the dragon; defense, speed and reward do not change.

Current order. The percentage compensates for the path length and the map layout, so it does not grow evenly:

| Level | Map | Path | Enemy life |
|---|---|---|---|
| 1 | `short-s` | 608 px | 135% |
| 2 | `zigzag` | 880 px | 140% |
| 3 | `long-climb` | 928 px | 195% |
| 4 | `watchtower` | 864 px | 140% |
| 5 | `castle` | 1040 px | 160% |
| 6 | `fish-hook` | 816 px | 190% |
| 7 | `columns` | 944 px | 100% |
| 8 | `stairway` | 976 px | 240% |
| 9 | `big-key` | 848 px | 170% |
| 10 | `chimney` | 1040 px | 160% |
| 11 | `swan` | 800 px | 205% |
| 12 | `snail` | 1328 px | 245% |
| 13 | `anchor` | 896 px | 245% |
| 14 | `pipeline` | 832 px | 225% |
| 15 | `trident` | 992 px | 255% |
| 16 | `bridge` | 768 px | 160% |
| 17 | `lighthouse` | 912 px | 265% |
| 18 | `elbow` | 752 px | 230% |
| 19 | `crane` | 880 px | 150% |
| 20 | `bull-horns` | 752 px | 300% |
| 21 | `serpent` | 704 px | 250% |
| 22 | `harbor` | 784 px | 270% |
| 23 | `goblet` | 784 px | 180% |
| 24 | `double-u` | 704 px | 205% |

## Maps

Each map has an English name, inspired by the shape of its path.

Each level is a `.map` file in `assets/maps/`, with a grid of 16×12 blocks of 16×16 px below the HUD:

| Symbol | Meaning |
|---|---|
| `#` | path |
| `B` | base, at the end of the path |
| `o` | tower slot |
| `.` | free area |
| `:` | empty block, black and with no interaction |

- The path starts at the only `#` on the left edge and ends at `B`.
- It cannot branch, and two parallel stretches need at least one block between them.
- There are exactly 10 tower slots and at most 32 straight stretches.
- The levels, their order (1 to 24) and the images used (under `sprites`) are in `game.config`.

## Rules

- The goal is to survive every wave of each level, starting with 5 lives.
- Each enemy that reaches the base takes 1 life. The dragon takes them all: it is an immediate defeat.
- Waves start on their own: the first one 3 s after the level begins, and each of the following ones 3 s after the previous one ends (`start.wave_delay` in `game.config`, up to 4.25 s).
- The level ends when the last wave is over with at least 1 life left. Defeat is immediate on reaching 0 lives.
- Starting money is 225; money is only earned by killing enemies. With the current composition, a level yields 1825 to 2018, including the starting amount.
- Defense, speed and reward are the same on every level; progression comes from the map, the waves and enemy life.
- You can build and upgrade at any time. You can sell a tower (see "Selling towers").

## Level intro

Before each level, including when replaying or entering by password, a screen shows the number, the name, "PRESS START" and the level password. The match and the countdown to the first wave only begin on Start. The name comes from the map file: `fish-hook.map` appears as "FISH HOOK" (up to 28 letters, digits and hyphens).

## Score

- Each enemy killed by a tower gives points; one that reaches the base does not. On clearing a level, each remaining life is worth a bonus, including on the last one.
- Values under `score` in `game.config` (0 to 9999): skeleton 10, bat 15, slime 5, knight 30, dragon 500 and 200 per life.
- There are 6 digits, up to 999999.
- When a level is replayed, the score returns to the value it had on entry, so points cannot be piled up by losing on purpose. The password does not store it: entering by password starts from zero.
- "GAME OVER" and "VICTORY" show the score and the high score; the title shows the high score.
- The high score is updated on "GAME OVER" and "VICTORY", survives the Reset button and is lost when the console is turned off.

## Password

There is no save: the password lets you continue after turning the console off.

- It stores the level and the lives. Money and towers already reset on every level.
- It is 4 consonants (`BCDFGHJKLMNPQRST`). Any two codes differ in at least 2 letters, so getting one wrong does not lead to another level. They do not change when `game.config` changes.
- The intro screen shows the password of the level about to start, with the current lives. "GAME OVER" shows no password; on replay, it appears on the intro.
- On the title, Select opens the "ENTER PASSWORD" screen. Up and down change the letter, left and right change position, Start confirms and B returns to the title.
- An invalid password shows "WRONG PASSWORD" and the screen stays open.

## Controls

| Situation | Button | Action |
|---|---|---|
| Title, "GAME OVER" and "VICTORY" | Start | continues |
| Level intro | Start | begins the match |
| Title | Select | opens the password screen |
| Match | D-pad | moves the cursor to the nearest tower slot in that direction |
| Match | Start | pauses and resumes |
| Match | Select | turns 2x on and off |
| Match | A | on an empty slot, opens the build menu; on a tower, the upgrade and sell menu |
| Build menu | D-pad | cycles through the four towers |
| Tower menu | D-pad | switches between upgrade and sell |
| Menus | A | confirms and closes |
| Menus | B | closes without buying or selling |

- The cursor is four corners around the slot.
- With a menu open, a ring of 12 dots shows the range: of the selected tower, in the build menu, or of the tower in the slot, at its current level. The radius comes from `towers` in `game.config`; dots off screen are not shown, and the ring disappears on pause.
- The menus take up one HUD line and the game does not stop. They show the name (ARCHER, BOMBARD, BALLISTA, FROST ORB) and the price, with no icon.
- An option you cannot afford is dimmed, and A does nothing.

## Pause

- Start pauses the match; press it again to resume.
- Pause does not allow planning at leisure, which would make the game easier. While paused, everything freezes and the other buttons do nothing: you cannot move the cursor, build, upgrade or sell.
- "PAUSED" appears on the menu line. An open menu is hidden and comes back as it was.

## 2x speed

It serves to shorten the campaign. Running two steps of the same simulation per frame keeps the rules and the outcome of combat, which would not happen if the speeds were doubled.

- Select switches between 1x and 2x during the match, including with a menu open; on pause it does nothing.
- At 2x, waves, enemies, towers and projectiles take two steps per frame. The cursor and the menus do not change, nor do damage, reward and score.
- The choice persists across levels and attempts; a new game, from the title or by password, starts at 1x.
- "2X" appears at the end of the menu line.

## Music

The game has its own player: the music is converted from the FamiStudio text at build time, without needing FamiStudio. It covers volume envelopes and a fixed timbre; any feature beyond that makes `make` fail.

- "Castle Siege" (`assets/sounds/castle-siege.txt`) loops only during the match and restarts on every level or attempt.
- Pause silences the music, which resumes from the same point. 2x does not change the tempo.
- The title, password, level intro, "LEVEL CLEAR", "GAME OVER" and "VICTORY" screens are silent.

## Sound effects

| Event | File in `assets/sounds/` |
|---|---|
| Tower built | `sfx-tower-build.txt` |
| Tower upgraded | `sfx-tower-upgrade.txt` |
| Tower sold | `sfx-tower-sell.txt` |
| Dragon appears | `sfx-dragon-arrival.txt` |
| Life lost | `sfx-life-lost.txt` |
| "VICTORY" screen | `jingle-victory.txt` |

- Effects use pulse 2 and noise; the melody and bass keep playing. The jingle uses both pulses.
- Building, upgrading and selling currently sound the same, in separate files so they can change; one interrupts the other.
- On the same channel, the priority is: jingle, life lost, dragon, tower actions.
- The start of a wave has no sound, because it was tiring.
- An effect finishes even if the screen changes (the last life sounds on "GAME OVER"). Pause cuts it. 2x does not change its speed.
- Effects and jingles sound one octave above the note name; the converter makes that adjustment, which does not apply to the music.

## Cheats

Secret codes typed on the password screen. Each one turns its cheat on and, typed again, off; the screen returns to the title, which shows at the top "... ON" for the active ones and "... OFF" for the one just turned off.

| Code | On-screen name | Effect |
|---|---|---|
| `GLDD` | ROYAL TREASURE | gold is always 9999 |
| `BLDR` | MASTER BUILDERS | a tower is built at level 3 for the build price and sells as level 1 |
| `NGHT` | NIGHTMARE MODE | every enemy, including the dragon, has twice the life; points are worth 50% more |

- They can be combined and persist across levels and attempts, until "VICTORY", Reset or power off.
- With ROYAL TREASURE or MASTER BUILDERS, the high score is not updated. With NIGHTMARE MODE alone, it is.
- There is no infinite-life cheat: it would remove the risk from the game.
- MASTER BUILDERS sells a tower as level 1 because, at level 3, building and selling would make a profit.

## Towers

They are drawn on the background (they are not sprites), from an image chosen at build time (`make TOWERS=file.png`; the default is `assets/sprites/towers.png`), converted by `tools/gen_towers.py` into `build/towers.chr`: a 48×64 px grid where the rows are the types (archer, bombard, ballista, frost orb) and the columns are levels 1 to 3. Black in the image is the outline, as are transparent areas: the tower sits on a black background; besides black, each row uses up to 3 colors. The art is castle-themed, over the map's brick, and each level has its own design: archers (wooden lookout, turret, roofed tower), bombards (on a carriage, reinforced, double-barreled), ballistas (on a tripod, wheeled, armored) and magic (orb on an altar, larger orb in claws, pinnacle). In the menu, the types appear as ARCHER, BOMBARD, BALLISTA and FROST ORB; in `game.config`, as `archer`, `bombard`, `ballista` and `frost_orb`.

| Tower | Cost | Interval | Targets | Best against |
|---|---|---|---|---|
| Archer | 50 | 0.15 s (9 frames) | one | fragile enemies |
| Bombard | 75 | 2 s (120 frames) | area | groups |
| Ballista | 100 | 2 s (120 frames) | one | tough enemies |
| Frost orb | 75 | 1 s (60 frames) | area | slowing groups |

- Cost, damage, interval, range and area come from `towers` in `game.config` (`archer`, `bombard`, `ballista`, `frost_orb`, in the table's order). Range has one value per level: currently the ballista has 50, 54 and 58 px and the others 40, 44 and 48 px.
- Range grows 4 px per upgrade; a 1 px step would make almost no difference. The range ring only appears with a menu open, so as not to clutter the screen.
- A tower aims at the enemy furthest along the path within range, measured between centers. The bombard ignores the bat, which flies and is not hit even by the area; the frost orb ignores the dragon, which is immune to slowing.
- It fires as soon as there is a target and the interval has passed.
- Bombard and frost orb hit everyone within 24 px of the target at the moment of impact, even out of range.
- The frost orb does no damage. An enemy it hits moves at half speed and turns hollow. The effect does not stack: a new shot only extends the slow.

## Tower upgrades

Each tower has 3 levels, and each upgrade costs the price of the tower.

| Tower | What improves | Level 1 | Level 2 | Level 3 |
|---|---|---|---|---|
| Archer | damage | 8 | 12 | 16 |
| Bombard | damage | 180 | 300 | 450 |
| Ballista | damage | 400 | 700 | 1000 |
| Frost orb | slow duration | 2 s | 3 s | 4 s |

- Each upgrade adds less damage than building another identical tower for the same price. It pays off when the slot is good and is necessary late on, because there are only 10 slots.
- At level 3, the menu shows "MAX LEVEL".
- The tower's level at the moment of impact is what counts.
- Towers and their levels are removed on every level.

## Selling towers

- In the tower menu, the D-pad switches between `UPGRADE LEVEL N` (or `MAX LEVEL`) and `SELL`, with the value beside it. The menu always opens on upgrade, and A on `SELL` sells without asking for confirmation.
- The value is a percentage of the total paid (construction and upgrades), rounded down: `start.sell_percent` in `game.config`, from 0 to 100 (currently 50).
- The slot becomes empty again and that tower's projectile in flight disappears.

## Projectiles

- They chase the target in a straight line, at 240 px/s (4 px per frame), and always hit.
- If the target dies first, the projectile disappears.
- There is at most one projectile per tower.

## Enemies

Enemies come from a sheet (`sprites.enemies` in `game.config`) with one row per type, in the order of the table below, and 2 frames of 16×16 per row, at any integer scale (32×80 px or a multiple). Skeleton and bat are required. For the others, while frame 2 is empty, the game ignores the row and draws a colored square: 8×8, and 16×16 for the dragon.

- A drawn enemy alternates frames every 4 px walked and is mirrored when walking left.
- The slime uses only the top-left 8×8 of each frame (1 sprite); the others use 16×16 (4 sprites).
- All drawn enemies share one palette: the sheet uses at most 3 colors, counting black. Transparent does not count.

| Enemy | `game.config` | Color | Life | Defense | Speed | Reward | Spawns every |
|---|---|---|---|---|---|---|---|
| Skeleton | `skeleton` | from the image | 120 | 10% | 30 px/s | 6 | 1 s |
| Bat | `bat` | from the image | 60 | 0% | 60 px/s | 5 | 1 s |
| Slime | `slime` | from the image | 30 | 0% | 30 px/s | 1 | 0.25 s |
| Knight | `knight` | from the image | 350 | 50% | 18 px/s | 16 | 1 s |
| Dragon | `dragon` | purple | 5000 | 30% | 12 px/s | 130 | 1 s |

- Defense reduces the damage of each shot by a percentage, so in practice it works as extra life.
- A slowed enemy changes color, if drawn, or turns hollow, if it is a square.

## Waves

Each level has its own script, with a size and composition that vary from wave to wave: there are single-type, mixed, breather and peak waves. The counts are in `game.config`. The dragon appears only every 6 levels.

| Level | Script | Waves | Dragon |
|---|---|---|---|
| 1 | Original | 10 |  |
| 2 | Two fronts | 10 |  |
| 3 | Anthill | 10 |  |
| 4 | Wall | 10 |  |
| 5 | Escalation | 10 |  |
| 6 | Closed sky | 10 | last wave |
| 7 | Early ram | 10 |  |
| 8 | Tides | 9 |  |
| 9 | Alternation | 10 |  |
| 10 | Long siege | 12 |  |
| 11 | Few and big | 7 |  |
| 12 | Drip feed | 12 | last wave |
| 13 | Air raid | 10 |  |
| 14 | Infantry | 10 |  |
| 15 | Plague | 9 |  |
| 16 | Royal guard | 10 |  |
| 17 | Three acts | 9 |  |
| 18 | Surprises | 10 | last wave |
| 19 | Pincer | 10 |  |
| 20 | Avalanche | 8 |  |
| 21 | False calm | 10 |  |
| 22 | Two peaks | 9 |  |
| 23 | Colossi | 10 |  |
| 24 | Judgment day | 11 | last wave |

- The total gold of each level is similar; what changes is how it is spread across the waves.
- The slime has at most 40 per wave.
- Each type spawns at its own interval, at the same time as the others.
- There are at most 16 live enemies; spawning waits when the limit is reached.
- An enemy that reaches the base yields no money.

## HUD

- Status line: `▮▮▮▮▮  $0150  001250   1-3`, with the life bar, money, score and `level-wave`, without labels. Between waves, it shows the next one.
- The bar has 5 8×8 segments drawn on the background, one per life: full in orange and lost in gray, using the HUD palette.

## Colors

The background uses the 4 NES palettes, each with 3 colors besides black.

| Palette | Use | Where the colors come from |
|---|---|---|
| 0 and 1 | towers | tower image (`make TOWERS=file.png`), with up to 3 colors per tower |
| 2 | map background, path and base | scenery sheet (`make TILES=file.png`) |
| 3 | HUD and text screens | `include/palettes.inc` |

The 8 palettes (4 background and 4 sprite) and the palette used by each tower are listed in `include/palettes.inc`. Those that come from the images appear as `IMG_*` names, which can be replaced with fixed values.

- Image colors are converted to NES codes in `tools/nes_colors.py`: some have a hand-picked code (`OVERRIDES`) and the rest become the closest match.
- The scenery sheet has 16×16 blocks side by side, in the order background (`.`), path (`#`), base (`B`) and tower slot (`o`), at any integer scale (64×16 px or a multiple), the same on all levels, with up to 3 colors besides black. Without the third block, the base is drawn by the generator; without the fourth, the tower slot is black. The default is `assets/sprites/tiles.png`.
- In the towers, black in the image is the outline and each tower uses up to 3 other colors. Across all four, there are at most 2 distinct combinations.
- The current tower art already includes the brick behind them, with the scenery colors. The empty tower slot uses the sheet's fourth block; the `:` block is black.
- The sprites (enemies, projectiles and cursor) are configured in `include/palettes.inc`.
- The menu uses the same palette and color as the status line; an unaffordable option appears in gray (`DIM_COLOR`).

## Technical requirements

- When there are more than 8 sprites on a line, alternate OAM priority every frame.
- Balance values live only in `game.config`; `tools/gen_balance.py` generates `balance.inc`, `waves.inc` and `combat.inc` in `build/` from it.
- Sprites in use: at most 16 enemies (skeleton, bat, knight and dragon use 4 sprites each; the slime, 1; past 64, the excess ones flicker), 10 projectiles, 4 for the cursor and 12 for the range ring (the first to disappear if space runs out). Towers, path, base and HUD are background.
- Each level takes up in ROM a 16×12 block grid plus the attributes (256 bytes); the screen is assembled on load, with rendering turned off.
- Limits: 1 to 25 levels, 1 to 19 waves per level, up to 255 enemies of each type per wave, life up to 65535, speed up to 60 px/s and money up to 9999.
