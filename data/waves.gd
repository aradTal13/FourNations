class_name WaveData
## Waves. The first waves are hand-made (WAVES); after that they are generated from the
## numbers below and keep getting harder. Enemy ids must exist in WaveSpawner.SCENES.
## Waves mode starts them automatically; Training spawns them with debug_next_wave (F2).

const WAVES: Array = [
	[&"swordsman", &"swordsman"],
	[&"archer", &"archer"],
	[&"swordsman", &"swordsman", &"swordsman", &"archer"],
	[&"swordsman", &"swordsman", &"swordsman", &"archer", &"archer", &"archer"],
]

## Spawn rules.
const SPAWN_MARKER_TIME: float = 0.6     # s warning before an enemy appears
const SPAWN_EDGE_INSET: float = 50.0     # px in from the arena walls
const MIN_PLAYER_DISTANCE: float = 260.0 # px; never spawn closer than this to the player

## Generated waves (after the hand-made ones):
##   enemies = BASE_COUNT + COUNT_PER_WAVE * wave, at most MAX_ENEMIES
##   archer share = ARCHER_SHARE_START + ARCHER_SHARE_GROWTH * (wave - 1), at most ARCHER_SHARE_MAX
const BASE_COUNT: int = 1
const COUNT_PER_WAVE: float = 1.0
const MAX_ENEMIES: int = 12
const ARCHER_SHARE_START: float = 0.2
const ARCHER_SHARE_GROWTH: float = 0.03
const ARCHER_SHARE_MAX: float = 0.5

## Every wave (hand-made ones too) scales enemy HP and damage:
##   x (1 + GROWTH * (wave - 1)). Speeds never change.
const HP_GROWTH: float = 0.12
const DAMAGE_GROWTH: float = 0.06

## Waves mode flow.
const COUNTDOWN_TIME: int = 3            # s "Wave N" countdown before each wave
const CLEAR_HEAL: int = 10               # HP restored after clearing a wave
const CLEARED_TEXT_TIME: float = 1.0     # s "Wave N cleared" stays up
