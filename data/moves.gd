class_name MoveData
## All move numbers and display names live here. Logic never hardcodes them.
##
## Keys every move understands (see moves/move.gd):
##   name                 display name (HUD)
##   script               move logic; missing = placeholder that only runs its timers
##   cooldown             s
##   cooldown_after_end   true = cooldown starts when the move ENDS (Defense)
##   windup               s before the move takes effect
##   active_time          s the move stays active after the windup
##   slows_during_windup  true = player walks at PlayerStats.WINDUP_SPEED_MULT

## The four slots, in HUD order. Input action for a slot = "move_" + slot.
const SLOTS: Array[StringName] = [&"close", &"ranged", &"defense", &"crowd"]

const ELEMENTS := {
	&"fire": {
		"name": "Fire",
		"color": Color(0.95, 0.4, 0.15),
		"moves": {
			&"close": {
				"name": "Flame Jab",
				"script": "res://moves/fire/flame_jab.gd",
				"cooldown": 0.3,
				"windup": 0.06,
				"active_time": 0.08,   # hitbox lifetime per hit
				"slows_during_windup": true,
				"damage": 9,
				"reach": 60.0,         # px from player centre to the tip of the jab
				"width": 26.0,         # px
				"knockback": 120.0,    # px/s initial push
				"combo_hits": 3,
				"combo_window": 0.6,   # s from one jab's start to the next, or the combo resets
				"finisher_damage_mult": 1.5,   # third hit: 9 * 1.5 = 14 (rounded)
				"finisher_width": 38.0,
				"finisher_knockback": 320.0,
			},
			&"ranged": {
				"name": "Fireball",
				"script": "res://moves/fire/fireball.gd",
				"cooldown": 2.5,
				"windup": 0.15,
				"slows_during_windup": true,
				"damage": 20,
				"range": 320.0,        # px travelled before it fizzles
				"speed": 520.0,        # px/s
				"radius": 9.0,         # px
				"knockback": 150.0,
				"burn_dps": 3,
				"burn_duration": 3.0,  # s -> 3 ticks of 3 = 9 extra damage
			},
			&"defense": {
				"name": "Heat Barrier",
				"script": "res://moves/fire/heat_barrier.gd",
				"cooldown": 1.5,
				"cooldown_after_end": true,
				"active_time": 0.8,
				"distance": 26.0,      # px from player centre to the sheet
				"width": 72.0,         # px across
				"thickness": 14.0,     # px
				"block_arc": 140.0,    # degrees in front that are protected
				"attacker_burn_damage": 5,   # dealt to melee attackers that get blocked
			},
			&"crowd": {
				"name": "Fire Ring",
				"script": "res://moves/fire/fire_ring.gd",
				"cooldown": 10.0,
				"active_time": 0.3,    # s for the ring to expand fully
				"damage": 16,
				"start_radius": 20.0,  # px
				"radius": 130.0,       # px
				"knockback": 220.0,    # pushed outward from the player
				"burn_dps": 3,
				"burn_duration": 3.0,
			},
		},
	},
}
