class_name WaveData
## Test-arena waves, spawned in order with the debug_next_wave action (F2).
## After the last wave the list repeats. Enemy ids must exist in WaveSpawner.SCENES.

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
