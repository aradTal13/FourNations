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

## Shared keys for real enemies (see enemies/enemy.gd):
##   hp, radius, speed (px/s), knockback_scale, element (&"" = non-bender)
##   windup (telegraph s), windup_move_mult, recover (s after attacking), cooldown (s)
##   stagger_knockback: a hit pushing at least this hard cancels a windup
##   stagger_time (s), first_attack_delay (s after spawning)

const SWORDSMAN := {
	"hp": 40,
	"radius": 15.0,
	"speed": 150.0,
	"knockback_scale": 1.0,
	"element": &"",
	"damage": 8,
	"reach": 56.0,          # px from its centre to the edge of the swing
	"arc": 90.0,            # degrees
	"knockback": 220.0,
	"windup": 0.4,
	"windup_move_mult": 0.3,  # creeps forward while winding up
	"recover": 0.5,
	"cooldown": 1.2,
	"stagger_knockback": 200.0,
	"stagger_time": 0.35,
	"first_attack_delay": 0.6,
}

const ARCHER := {
	"hp": 25,
	"radius": 13.0,
	"speed": 130.0,
	"knockback_scale": 1.1,
	"element": &"",
	"damage": 6,
	"min_distance": 220.0,  # backs away if the player is closer
	"max_distance": 320.0,  # walks closer if the player is further
	"strafe_mult": 0.6,     # sideways speed while in the band
	"strafe_switch": 1.5,   # s between strafe direction changes
	"windup": 0.5,
	"windup_move_mult": 0.0,
	"recover": 0.3,
	"cooldown": 2.0,
	"arrow_speed": 360.0,
	"range": 450.0,         # px the arrow flies
	"arrow_radius": 4.0,
	"knockback": 120.0,
	"stagger_knockback": 200.0,
	"stagger_time": 0.35,
	"first_attack_delay": 1.0,
}
