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
## Each element also has "blurb": one line for the Controls screen.

## Element-select order. An element is playable once it has all four slot moves.
const ELEMENT_ORDER: Array[StringName] = [&"fire", &"earth", &"water", &"air"]

## The four slots, in HUD order. Input action for a slot = "move_" + slot.
const SLOTS: Array[StringName] = [&"close", &"ranged", &"defense", &"crowd"]

const ELEMENTS := {
	&"fire": {
		"name": "Fire",
		"color": Color(0.95, 0.4, 0.15),
		"blurb": "Fast and aggressive. Combo jabs, a burning fireball, a fire sheet that burns arrows away, and a burning ring.",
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
	&"earth": {
		"name": "Earth",
		"color": Color(0.6, 0.45, 0.28),
		"blurb": "Heavy and defensive: takes 25% less damage. Big knockback, piercing spikes, a stone wall, and a stunning tremor.",
		"damage_taken_mult": 0.75,  # Earth's advantage, stone skin: take 25% less damage
		"moves": {
			&"close": {
				"name": "Rock Punch",
				"script": "res://moves/earth/rock_punch.gd",
				"cooldown": 0.5,
				"windup": 0.12,
				"active_time": 0.08,   # hitbox lifetime
				"slows_during_windup": true,
				"damage": 14,
				"reach": 70.0,         # px from player centre
				"arc": 100.0,          # degrees
				"knockback": 420.0,    # big shove (~49 px); cancels enemy windups
			},
			&"ranged": {
				"name": "Earth Spike",
				"script": "res://moves/earth/earth_spike.gd",
				"cooldown": 3.0,
				"windup": 0.2,
				"slows_during_windup": true,
				"damage": 22,
				"length": 280.0,       # px the spike line reaches (shorter at walls)
				"width": 30.0,         # px
				"erupt_time": 0.3,     # s to reach full length
				"linger": 0.25,        # s the spikes stay visible after erupting
				"knockback": 140.0,    # along the line
			},
			&"defense": {
				"name": "Stone Wall",
				"script": "res://moves/earth/stone_wall_move.gd",
				"cooldown": 2.0,
				"cooldown_after_end": true,
				"active_time": 2.0,    # s the wall stands (unless broken first)
				"hp": 40,              # damage it absorbs before breaking
				"distance": 40.0,      # px from player centre to wall centre
				"width": 90.0,         # px across
				"thickness": 16.0,     # px
				"placement_knockback": 250.0,  # shoves enemies standing where it rises
			},
			&"crowd": {
				"name": "Tremor Ring",
				"script": "res://moves/earth/tremor_ring.gd",
				"cooldown": 12.0,
				"active_time": 0.15,   # s for the tremor to spread fully
				"damage": 18,
				"start_radius": 20.0,
				"radius": 140.0,       # px
				"knockback": 120.0,
				"stun_duration": 1.2,  # s
			},
		},
	},
	&"water": {
		"name": "Water",
		"color": Color(0.25, 0.55, 0.95),
		"blurb": "Flowing, with the longest reach. Ice shards slow, Redirect reflects arrows and heals, and the tidal ring freezes.",
		"moves": {
			&"close": {
				"name": "Water Whip",
				"script": "res://moves/water/water_whip.gd",
				"cooldown": 0.4,
				"windup": 0.08,
				"active_time": 0.08,   # hitbox lifetime
				"slows_during_windup": true,
				"damage": 11,
				"reach": 90.0,         # px from player centre: longest Close move
				"arc": 140.0,          # degrees: widest Close move
				"knockback": 160.0,
			},
			&"ranged": {
				"name": "Ice Shard",
				"script": "res://moves/water/ice_shard.gd",
				"cooldown": 2.8,
				"windup": 0.12,
				"slows_during_windup": true,
				"damage": 16,
				"range": 300.0,        # px
				"speed": 480.0,        # px/s
				"radius": 6.0,
				"knockback": 100.0,
				"slow_amount": 0.4,    # 40% slower
				"slow_duration": 2.0,  # s
			},
			&"defense": {
				"name": "Redirect",
				"script": "res://moves/water/redirect.gd",
				"cooldown": 1.5,
				"cooldown_after_end": true,
				"active_time": 0.6,    # the parry window
				"distance": 26.0,      # px from player centre to the water sheet
				"width": 72.0,
				"thickness": 20.0,
				"block_arc": 140.0,    # degrees in front that are protected
				"reflect_damage_mult": 1.5,  # reflected arrow: 6 -> 9
				"parry_knockback": 250.0,    # pushes a parried melee attacker away
				"heal": 5,             # HP, once per activation
			},
			&"crowd": {
				"name": "Tidal Ring",
				"script": "res://moves/water/tidal_ring.gd",
				"cooldown": 11.0,
				"active_time": 0.25,   # s for the wave to spread fully
				"damage": 14,
				"start_radius": 20.0,
				"radius": 150.0,       # px
				"knockback": 450.0,    # big outward push (~56 px); cancels windups
				"freeze_duration": 2.25,  # Water's advantage: ~0.25 s flight + 2.0 s frozen
			},
		},
	},
	&"air": {
		"name": "Air",
		"color": Color(0.85, 0.85, 0.72),
		"blurb": "Mobile crowd control. Strong knockback, the fastest projectile, a 360 degree bubble that deflects shots, and a cyclone that pulls then flings.",
		"moves": {
			&"close": {
				"name": "Gust Strike",
				"script": "res://moves/air/gust_strike.gd",
				"cooldown": 0.3,
				"windup": 0.05,        # fastest Close move
				"active_time": 0.08,
				"slows_during_windup": true,
				"damage": 7,
				"reach": 80.0,         # px
				"arc": 60.0,           # degrees: narrow cone
				"knockback": 380.0,    # strong (~40 px); cancels enemy windups
			},
			&"ranged": {
				"name": "Air Blade",
				"script": "res://moves/air/air_blade.gd",
				"cooldown": 2.2,
				"windup": 0.08,
				"slows_during_windup": true,
				"damage": 14,
				"range": 340.0,        # px: longest ranged move
				"speed": 750.0,        # px/s: fastest projectile
				"radius": 5.0,
				"knockback": 120.0,
			},
			&"defense": {
				"name": "Air Bubble",
				"script": "res://moves/air/air_bubble.gd",
				"cooldown": 1.8,
				"cooldown_after_end": true,
				"active_time": 1.2,    # longest Defense window
				"radius": 46.0,        # px: bubble all around the player
				"block_arc": 360.0,    # Air exception: blocks from every direction
				"push_speed": 260.0,   # px/s outward for enemies inside the bubble
				"melee_knockback": 300.0,  # shove for a blocked melee attacker
				# Air's advantage: blocked projectiles are deflected sideways.
				"deflect_seek_radius": 220.0,  # px: aim at an enemy this close on that side
				"deflect_side_angle": 45.0,    # degrees: enemies must be at least this far off the shooter's line
				"deflect_damage_mult": 1.0,
			},
			&"crowd": {
				"name": "Cyclone",
				"script": "res://moves/air/cyclone.gd",
				"cooldown": 9.0,
				"active_time": 1.0,    # s of pulling (caught enemies are held/stunned)
				"radius": 160.0,       # px: enemies inside get caught
				"pull_speed": 220.0,   # px/s toward the player
				"hold_radius": 40.0,   # px: pulled this close, then held
				"damage": 8,           # dealt by the fling at the end
				"fling_radius": 110.0, # px
				"fling_knockback": 450.0,  # ~56 px outward
				"fling_stun": 0.4,     # s tumbling after the fling (0 = none)
			},
		},
	},
}


static func is_playable(element: StringName) -> bool:
	return ELEMENTS.has(element) and ELEMENTS[element].moves.size() == SLOTS.size()
