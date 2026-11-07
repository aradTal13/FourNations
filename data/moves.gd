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
				"script": "res://moves/placeholder_strike.gd",  # real Flame Jab in step 4
				"cooldown": 0.3,
				"windup": 0.06,
				"active_time": 0.08,   # hitbox lifetime
				"slows_during_windup": true,
				"damage": 9,
				"reach": 30.0,         # px from player centre to hitbox centre
				"radius": 30.0,        # px, so it hits up to 60 px away
				"knockback": 200.0,    # px/s initial push
			},
			&"ranged": {
				"name": "Fireball",
				"cooldown": 2.5,
				"windup": 0.15,
				"slows_during_windup": true,
				"damage": 20,
				"range": 320.0,        # px
			},
			&"defense": {
				"name": "Heat Barrier",
				"cooldown": 1.5,
				"cooldown_after_end": true,
				"active_time": 0.8,
			},
			&"crowd": {
				"name": "Fire Ring",
				"cooldown": 10.0,
				"active_time": 0.3,    # ring expansion time
				"damage": 16,
				"radius": 130.0,       # px
			},
		},
	},
}
