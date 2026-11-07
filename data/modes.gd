class_name ModeData
## Game modes: names (easy to rename later), scenes and per-mode rules.

enum Mode { TRAINING, WAVES, AGNI_KAI }

const GAME_TITLE := "Four Nations"
const NAMES := {
	Mode.TRAINING: "Training",
	Mode.WAVES: "Waves",
	Mode.AGNI_KAI: "Agni Kai",
}
const DESCRIPTIONS := {
	Mode.TRAINING: "Practice on dummies. F2 spawns waves, F3 switches element.",
	Mode.WAVES: "Endless waves of soldiers that keep getting stronger.",
	Mode.AGNI_KAI: "A 1v1 duel against a computer bender. Best of 3 rounds.",
}

const MENU_SCENE := "res://ui/main_menu.tscn"
const ARENA_SCENE := "res://arena/test_arena.tscn"

const PLAYER_START := Vector2(640, 420)

## Training dummies: position and attack kind (&"" = passive, &"shoot", &"swing").
const TRAINING_DUMMIES := [
	{"position": Vector2(860, 360), "attack": &""},
	{"position": Vector2(960, 240), "attack": &""},
	{"position": Vector2(960, 480), "attack": &""},
	{"position": Vector2(400, 360), "attack": &""},
	{"position": Vector2(640, 180), "attack": &""},
	{"position": Vector2(140, 140), "attack": &"shoot"},
	{"position": Vector2(220, 560), "attack": &"swing"},
]
## Training only: the player gets back up this long after dropping to 0 HP.
const TRAINING_REVIVE_TIME: float = 1.5

## Waves: time between the player dropping and the game-over screen (s).
const WAVES_GAME_OVER_DELAY: float = 1.0

const AGNI_KAI := {
	"rounds_to_win": 2,           # best of 3
	"countdown": 3,               # s of "3, 2, 1" before each round
	"fight_text_time": 0.6,       # s "Fight!" stays up
	"round_end_pause": 2.0,       # s after a round is decided
	"player_start": Vector2(340, 360),
	"opponent_start": Vector2(940, 360),
}
