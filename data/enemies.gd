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

## Computer-controlled bender for Agni Kai. Uses the same moves (and numbers) as the player
## from data/moves.gd; these values only shape how it moves and decides.
const BENDER := {
	"hp": 100,
	"speed": 190.0,              # px/s (player: 220)
	"knockback_scale": 1.0,
	## Before each attack it stands still and glows for this long, so you can react.
	"tell_time": 0.22,
	"tell_color": Color(1.0, 0.95, 0.6),
	"tell_glow": 0.6,
	## Pause between attack decisions (s), random in this range.
	"attack_interval_min": 0.35,
	"attack_interval_max": 0.85,
	## Defense: chance to react to a threat, and how long the reaction takes (s).
	"defense_chance": 0.55,
	"reaction_min": 0.12,
	"reaction_max": 0.28,
	"projectile_threat_distance": 170.0,   # px: incoming projectile this close = threat
	"melee_threat_distance": 110.0,        # px: player winding up a Close move this close
	## When to use each slot.
	"crowd_range_frac": 0.7,     # player within this fraction of the CC radius
	"ranged_min_distance": 110.0,
	"ranged_range_frac": 0.85,   # player within this fraction of the projectile range
	"ranged_aim_dot": 0.92,      # only fires when facing within ~23 degrees of the player
	## Movement.
	"distance_band": 30.0,       # px either side of the preferred distance
	"strafe_mult": 0.6,
	"strafe_switch": 1.4,        # s between strafe direction changes
	"preferred_distance": {
		&"fire": 140.0,
		&"earth": 100.0,
		&"water": 160.0,
		&"air": 190.0,
	},
}
