# Four Nations (working title)

Top-down pixel-art action RPG in Godot 4 (GDScript, 2D).
Current phase: COMBAT PROTOTYPE ONLY. No story, world or quests yet.
Story and world get added after the mechanics feel good.

This project is currently EMPTY apart from this file. Start by proposing a plan
(plan mode) for the project setup and the first playable slice.

## About the developer
New to Godot. When a step needs the Godot editor (importing assets, setting up
animations, editing scenes), give short numbered click-by-click instructions.
Prefer solutions that live in plain text files over ones that need editor work.

## Run and check
- Open: `godot --path .` (the `godot` command points to the console exe)
- Error check without a window: `godot --headless --path . --quit-after 120` (main menu)
  and `godot --headless --path . res://arena/test_arena.tscn --quit-after 120` (arena)
- Screenshot run of every mode: `godot --path . res://tools/shots.tscn -- <output folder>`
- First import: `godot --headless --path . --import`
- Run the error check after every script change and fix problems before reporting done.
- Platform: Windows. Godot 4.7.2.

## Core design
- Real-time, responsive combat. Input should feel instant.
- At game start the player chooses ONE element to bend: Earth, Fire, Water or Air.
  [OPEN: can the player learn other elements later?]
- Each element has exactly 4 moves, one per slot:
  1. Close: short-range melee attack
  2. Ranged: projectile that travels a short distance
  3. Defense: blocks in the facing direction
  4. Crowd Control (CC): hits 360 degrees around the player
- Each element should feel different even though the 4 slots are the same.

## Combat spec

All numbers are STARTING VALUES for tuning. Keep them in one data file
(for example `data/moves.gd` or a Resource per move), never in logic. Reference
scale: player HP 100, basic enemy HP 40, player move speed 220 px/s, 1280x720 screen.

### Rules for every element
- Moves aim in the direction the player is FACING. Exception: CC is 360 degrees.
- Each move has its own cooldown. The cooldown starts when the move is used and is
  shown in the HUD as a clock sweep on that move's icon.
- Cooldown tiers:
  - Close: 0.3 to 0.5 s (nearly spammable, the basic attack)
  - Defense: 1.5 to 2.0 s after it ends (always available soon, never stalls combat)
  - Ranged: 2.2 to 3.0 s
  - CC: 9 to 12 s (cannot be spammed)
- Player can still walk while a move is active, at 60% speed during Close/Ranged
  windups. Defense and CC do not root the player.
- Defense blocks hits coming from the facing side only. Hits from behind go through.
  Exception (deliberate): Air Bubble is a 360 degree bubble that blocks from every side.
- Default inputs (via named actions, easy to remap): Close = left click,
  Ranged = right click, Defense = Q, CC = E.

### Earth: heavy, defensive, big knockback
| Slot | Move | Cooldown | Damage | Details |
|---|---|---|---|---|
| Close | Rock Punch | 0.5 s | 14 | 70 px short arc, strong knockback |
| Ranged | Earth Spike | 3.0 s | 22 | A line of spikes erupts 280 px ahead, pierces enemies |
| Defense | Stone Wall | 2.0 s (after it ends) | 0 | Wall lasts 2 s or until it takes 40 damage, blocks projectiles and melee |
| CC | Tremor Ring | 12 s | 18 | 140 px radius, stuns 1.2 s |

### Fire: fast, aggressive, high damage
| Slot | Move | Cooldown | Damage | Details |
|---|---|---|---|---|
| Close | Flame Jab | 0.3 s | 9 | 60 px, three-hit combo, third hit does +50% |
| Ranged | Fireball | 2.5 s | 20 | 320 px, burns for 3 damage/s over 3 s |
| Defense | Heat Barrier | 1.5 s (after it ends) | 0 | 0.8 s fire sheet ahead, destroys projectiles, burns melee attackers (5 damage) |
| CC | Fire Ring | 10 s | 16 | 130 px radius expanding ring, burns 3 s |

### Water: flowing, wide hits, redirect and heal
| Slot | Move | Cooldown | Damage | Details |
|---|---|---|---|---|
| Close | Water Whip | 0.4 s | 11 | 90 px reach, wide arc |
| Ranged | Ice Shard | 2.8 s | 16 | 300 px, slows target 40% for 2 s |
| Defense | Redirect | 1.5 s (after it ends) | 0 | 0.6 s parry window: reflects projectiles back, heals 5 HP on a successful parry |
| CC | Tidal Ring | 11 s | 14 | 150 px radius, knocks enemies outward |

### Air: mobile, crowd control, low damage
| Slot | Move | Cooldown | Damage | Details |
|---|---|---|---|---|
| Close | Gust Strike | 0.3 s | 7 | 80 px, strong knockback |
| Ranged | Air Blade | 2.2 s | 14 | 340 px, fastest projectile |
| Defense | Air Bubble | 1.8 s (after it ends) | 0 | 1.2 s frontal shield, blocks projectiles and pushes enemies away |
| CC | Cyclone | 9 s | 8 | 160 px radius, pulls enemies in for 1 s, then flings them outward |

### Enemies (waves: non-benders only)
- Sword and bow enemies, no elements, so no element-advantage system yet.
- Swordsman: melee, chases the player, short telegraphed swing (about 0.4 s windup).
- Archer: keeps distance, fires arrows (these are projectiles, so Defense moves
  can block or reflect them).
- Enemies should telegraph attacks clearly so Defense timing matters.
- Starting stats: swordsman HP 40, 8 damage per hit; archer HP 25, 6 damage per arrow.
- Bender enemies may come to Waves later. Design enemy code so elements can be added.
- Agni Kai mode has one computer bender (enemies/bender.gd) using the player's moves.

### Balance goals
- Each element can clear the test arena, but in a different way.
- Close moves alone are enough to win slowly, but ranged and CC make fights faster.
- No move should make the player invincible. Defense must be timed.
- A fresh player should always have something available to press.

### Tuning workflow
- Build a test arena with training dummies first, with a toggle to show hitboxes.
- Add one element at a time, starting with Fire, and don't move on until its 4
  moves feel right.

## Art and names
- Pixel art. Placeholder shapes are fine until mechanics work.
- Names, characters and world may use Avatar: The Last Airbender names for now.
  If we ever publish, rename everything first. Keep names in data files, not
  scattered through code, so they are easy to replace.

## Code conventions
- Static typing where practical; tabs for indentation.
- Input actions are defined in one place, named by function (move_*, move_close,
  move_ranged, move_defense, move_crowd...).
- Controller support comes later, so never hardcode keys in game logic. Read
  input only through named actions.
- Phones/tablets: on-screen touch controls (ui/touch_controls.gd, layout in data/touch.gd)
  press the same named actions. TouchInput (autoload) turns them on for touch and off for
  keys/mouse. Taps also arrive as fake left clicks; gameplay ignores those.
  Touch check: `godot --headless --path . res://tools/touch_test.tscn`
- One mechanic per commit; keep scripts small and single-purpose.

## How to work with me
- Use plan mode for anything that touches more than one script. Propose first.
- Build in small steps: one mechanic, then run the check, then I test it.
- Ask before adding plugins, addons, MCP servers or other dependencies.
- Never delete or overwrite my files without asking. Prefer new files.
- Commit with clear messages once I confirm something works.

## Build and share
- Always build with `powershell -ExecutionPolicy Bypass -File tools\export_all.ps1`.
  It exports Windows AND macOS every time and makes
  `build/FourNations-v<version>-windows.zip` and `build/FourNations-v<version>-mac.zip`.
- Never export only one platform. If either export fails, fix it; the script stops and
  leaves nothing half-built.
- The version comes from `config/version` in project.godot. `build/README.txt` goes into
  both zips; keep its Windows and Mac start-up steps current.
- Keep any itch.io page Restricted (not Public) while Avatar names are in the game.

## Not now
Story, dialogue, overworld, inventory, save system, multiplayer, controller support,
bender enemies in Waves.
