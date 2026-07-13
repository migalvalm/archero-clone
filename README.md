# archero-clone

A 2D Archero-style game in Godot 4.7. Everything is built from code (one bootstrap
scene at `scenes/main.tscn`) — a deliberate PoC style choice; a scene-based
migration is the plan if this outgrows prototype stage.

## Game loop

The game boots into the **Camp** — the meta hub. From there:

- Walk into the **UPGRADES bench** to spend scrap on permanent base stats
  (damage, max HP, fire rate, move speed); costs rise per level.
- Walk up to a **survivor** (Soldier / Scout / Brute — different base stats)
  to switch characters. Upgrades are camp-wide and apply to everyone.
  The Soldier shoots a bow; Scout and Brute fight with melee gloves —
  they only swing when an enemy is in close range, lunge into the punch, and
  hit everything in a frontal arc (arrow perks are excluded from their pool).
- Walk through the **EXPEDITION gate** to start an Arena run.

**Arena expeditions**: isometric room-by-room progression. Clear all enemies,
the door opens, walk through to the next stage. Difficulty scales per stage;
an elite spawns every 5th stage. Kills earn XP (in-run levels, pick 1 of 3
perks) and scrap (1:1). Death returns you to camp — scrap and upgrades
persist, run levels and perks reset.

**Survival** (planned): an infinite scrolling road with endless waves.

## Controls

WASD / arrow keys to move. Standing still auto-attacks the nearest enemy
(melee classes only swing once it is in reach).
Camp interactions trigger on walk-in. R returns to camp after game over.

## Structure

- `scripts/main.gd` — game flow: camp/expedition modes, meta state (scrap,
  upgrades, survivors), stages, XP/levels, perks, game over
- `scripts/camp.gd` — the campsite hub: campfire, tents, upgrade bench, NPCs, gate
- `scripts/player.gd` — movement, auto-aim attacks (bow shots or glove
  strikes per class), animated character
- `scripts/melee_slash.gd` — short-lived arc flash where a glove strike lands
- `scripts/character_sprites.gd` — builds SpriteFrames from `assets/character`
  sheets (128px cells, 8 direction rows clockwise from East, column count
  derived from sheet width)
- `scripts/enemy.gd` — chaser / shooter / elite variants
- `scripts/projectile.gd` — arrows and enemy bullets
- `scripts/room.gd` — isometric arena: diamond-cut bounds, iso floor, walls, spawning, door
- `scripts/iso.gd` — shared iso drawing helpers (diamonds, cubes, shadows)
- `scripts/iso_block.gd` — cube obstacles (visuals + diamond collision footprint)

The view is isometric only visually — gameplay and physics run in plain screen
space, and depth layering comes from merged Y-sorting (main + room).
- `scripts/ui.gd` — HUD, level-up menu, game over screen

## Verify

```bash
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import                          # after adding files
"$GODOT" --headless --path . --quit-after 300                  # boot check
"$GODOT" --headless --path . --script res://tests/smoke_test.gd  # full flow test
```
