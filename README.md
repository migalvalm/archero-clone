# archero-clone

A 2D Archero-style game in Godot 4.7. Actors and UI are `.tscn` scenes under
`scenes/`, all game data (classes, weapons, perks, upgrades, enemies, spawn
table) lives in `.tres` resources under `resources/`, and meta progression
persists through the `GameState` autoload.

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

**Scenes** (`scenes/`): `main.tscn` is the boot scene (camera + UI);
`camp.tscn`, `room.tscn`, `player.tscn`, `enemy.tscn`, `projectile.tscn`, and
`melee_slash.tscn` are instantiated at runtime — the spawner owns the
`preload`, calls `instantiate()` then `configure(data)` before `add_child()`.

**Game data** (`resources/`): survivor classes, weapons, perks, upgrades,
enemy archetypes, and the spawn table are `.tres` resources (typed Resource
classes in `scripts/resources/`); `resources/game_data.tres` is the registry
everything loads from. Balance tweaks and new content are data edits in the
inspector, not code changes.

**Scripts** (`scripts/`):
- `game_state.gd` — `GameState` autoload: game data registry, meta progression
  (scrap, upgrades, selected survivor), save/load
- `main.gd` — game flow: camp/expedition modes, stages, XP/levels, perks, game over
- `camp.gd` — the campsite hub: campfire, tents, upgrade bench, NPCs, gate
- `player.gd` — movement, auto-aim attacks (bow shots or glove
  strikes per class), animated character
- `melee_slash.gd` — short-lived arc flash where a glove strike lands
- `hit_splash.gd` — blood/acid burst where an enemy takes a hit, lingering
  as a ground stain
- `character_sprites.gd` — builds SpriteFrames from `assets/character` and
  `assets/enemies` sheets (square cells sized from sheet height / 8, 8
  direction rows clockwise from East, column count derived from sheet width)
- `enemy.gd` — data-driven enemy AI (chase / kite / shoot per `EnemyDef`
  flags), animated zombie picked from the def's sprite folders
- `projectile.gd` — arrows and enemy bullets
- `room.gd` — isometric arena: diamond-cut bounds, iso floor, walls, spawning, door
- `ui.gd` — HUD, side panels, level-up / game-over / camp menus
- `iso.gd` — shared iso drawing helpers (diamonds, cubes, shadows)
- `iso_block.gd` — cube obstacles (visuals + diamond collision footprint)

The view is isometric only visually — gameplay and physics run in plain screen
space, and depth layering comes from merged Y-sorting (main + room).

## Saves

Meta progression (scrap, upgrades, selected survivor) persists to
`user://save.cfg` — on Windows that's
`%APPDATA%\Godot\app_userdata\archero-clone\save.cfg`. Saves happen on
upgrade purchase, survivor switch, room clear, camp return, and quit.
Delete the file to reset progression.

## Verify

```bash
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import                          # after adding files
"$GODOT" --headless --path . --quit-after 300                  # boot check
"$GODOT" --headless --path . --script res://tests/smoke_test.gd  # full flow test
```
