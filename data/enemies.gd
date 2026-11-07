class_name EnemyStats
## Enemy and dummy tuning values. Change numbers here, never in logic.

const DUMMY := {
	"hp": 40,
	"radius": 16.0,
	"knockback_scale": 1.0,
	"respawn_time": 2.0,     # s after being destroyed
	"return_speed": 60.0,    # px/s drifting back to its spot after knockback
}

# Swordsman and archer get added in a later step:
# swordsman HP 40, 8 damage per hit; archer HP 25, 6 damage per arrow.
