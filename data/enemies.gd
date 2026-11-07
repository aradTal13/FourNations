class_name EnemyStats
## Enemy and dummy tuning values. Change numbers here, never in logic.

const DUMMY := {
	"hp": 40,
	"radius": 16.0,
	"knockback_scale": 1.0,
	"respawn_time": 2.0,     # s after being destroyed
	"return_speed": 60.0,    # px/s drifting back to its spot after knockback
}

## Test-arena dummies that attack, so Defense moves can be practised.
## Each telegraphs for `windup` seconds before attacking.
const TEST_SHOOTER := {
	"interval": 2.0,      # s between shots
	"windup": 0.4,        # s aim line shown before firing
	"aggro_range": 700.0, # px; only shoots when the player is this close
	"damage": 6,
	"speed": 320.0,       # px/s
	"range": 700.0,       # px
	"radius": 5.0,
	"knockback": 120.0,
}
const TEST_SWINGER := {
	"interval": 2.2,
	"windup": 0.4,        # s the red circle grows before the swing
	"radius": 60.0,       # px around the dummy
	"damage": 8,
	"knockback": 260.0,
}

# Swordsman and archer get added in a later step:
# swordsman HP 40, 8 damage per hit; archer HP 25, 6 damage per arrow.
