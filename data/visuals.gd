class_name Visuals
## Every sprite sheet the game uses: where it is, its frame size, frame count, speed and
## pivot, plus a sound id for the sound pass later. Swapping art means editing this table only.
## All sheets are made by tools/make_art.py (scripted) from the SpriteCook stills in art/.
##
## Keys of one animation entry:
##   sheet    res:// path of the PNG (horizontal strip; multi-row sheets use "row")
##   size     frame size in px
##   frames   frame count
##   row      sheet row, 0 by default
##   fps      playback speed
##   loop     true = loops until removed, false = plays once and frees itself
##   pivot    px inside the frame that sits on the node's origin (default: frame centre)
##   upright  true = never rotated with the move's facing (spikes, bubbles)
##   sound    sound id for later (&"" = none yet)
##
## Directional move art is drawn pointing right; the game rotates it to the facing.
## Ring art is drawn at the ring's real radius ("art_radius"), so no scaling happens
## unless data/moves.gd changes that radius.

const VFX := "res://art/vfx/"
const STATUS_DIR := "res://art/status/"

## Feet of a 48x48 character frame sit this far below the actor's origin.
const FEET_Y: float = 16.0

# ------------------------------------------------------------------ characters

## Animation rows: row = index * 3 + direction (down, up, side). Side faces right.
const PLAYER := {
	"sheets": {
		&"fire": "res://art/characters/player/player_fire.png",
		&"earth": "res://art/characters/player/player_earth.png",
		&"water": "res://art/characters/player/player_water.png",
		&"air": "res://art/characters/player/player_air.png",
	},
	"size": Vector2i(48, 48),
	"pivot": Vector2(24, 30),
	"anims": [
		{"name": &"idle", "frames": 4, "fps": 5.0, "loop": true},
		{"name": &"walk", "frames": 4, "fps": 10.0, "loop": true, "sound": &"step"},
		{"name": &"attack", "frames": 4, "fps": 20.0, "loop": false},
		{"name": &"cast", "frames": 4, "fps": 16.0, "loop": false},
		{"name": &"guard", "frames": 2, "fps": 6.0, "loop": true},
		{"name": &"burst", "frames": 4, "fps": 14.0, "loop": false},
		{"name": &"hurt", "frames": 2, "fps": 10.0, "loop": false, "sound": &"player_hurt"},
		{"name": &"death", "frames": 6, "fps": 10.0, "loop": false, "sound": &"player_death"},
	],
	## Which body animation each move slot plays.
	"slot_anims": {&"close": &"attack", &"ranged": &"cast", &"defense": &"guard", &"crowd": &"burst"},
}

## Agni Kai opponent: the player's sheets with an indigo robe (same rows as PLAYER).
const RIVAL_SHEETS := {
	&"fire": "res://art/characters/player/rival_fire.png",
	&"earth": "res://art/characters/player/rival_earth.png",
	&"water": "res://art/characters/player/rival_water.png",
	&"air": "res://art/characters/player/rival_air.png",
}

const ENEMY_ANIMS := [
	{"name": &"idle", "frames": 4, "fps": 5.0, "loop": true},
	{"name": &"walk", "frames": 4, "fps": 9.0, "loop": true},
	{"name": &"windup", "frames": 3, "fps": 10.0, "loop": false},
	{"name": &"attack", "frames": 4, "fps": 16.0, "loop": false},
	{"name": &"hurt", "frames": 2, "fps": 10.0, "loop": false, "sound": &"enemy_hurt"},
	{"name": &"death", "frames": 6, "fps": 12.0, "loop": false, "sound": &"enemy_death"},
]

const ENEMIES := {
	&"swordsman": {
		"sheet": "res://art/characters/soldier/swordsman.png",
		"size": Vector2i(48, 48),
		"pivot": Vector2(24, 30),
		"anims": ENEMY_ANIMS,
		"windup_sound": &"sword_windup",
		"swing": {"sheet": VFX + "sword_swing.png", "size": Vector2i(64, 96), "frames": 4,
				"fps": 26.0, "pivot": Vector2(0, 48), "sound": &"sword_swing"},
	},
	&"archer": {
		"sheet": "res://art/characters/soldier/archer.png",
		"size": Vector2i(48, 48),
		"pivot": Vector2(24, 30),
		"anims": ENEMY_ANIMS,
		"windup_sound": &"bow_draw",
		"arrow": {"sheet": VFX + "arrow.png", "size": Vector2i(24, 8), "frames": 1, "fps": 1.0,
				"loop": true, "sound": &"arrow_release"},
		"arrow_break": {"sheet": VFX + "arrow_break.png", "size": Vector2i(24, 24), "frames": 3,
				"fps": 18.0, "sound": &"arrow_hit"},
	},
}

# ------------------------------------------------------------------ moves (same keys as MoveData)

const MOVES := {
	&"fire": {
		&"close": {
			"fx": {"sheet": VFX + "fire_jab.png", "size": Vector2i(64, 32), "frames": 4,
					"fps": 30.0, "pivot": Vector2(0, 16), "sound": &"flame_jab"},
			"fx_finisher": {"sheet": VFX + "fire_jab_finisher.png", "size": Vector2i(64, 48),
					"frames": 4, "fps": 24.0, "pivot": Vector2(0, 24), "sound": &"flame_jab_finisher"},
		},
		&"ranged": {
			"projectile": {"sheet": VFX + "fireball.png", "size": Vector2i(32, 32), "frames": 4,
					"fps": 14.0, "loop": true, "pivot": Vector2(20, 16), "sound": &"fireball_whoosh"},
			"impact": {"sheet": VFX + "fireball_burst.png", "size": Vector2i(48, 48), "frames": 5,
					"fps": 22.0, "upright": true, "sound": &"fireball_boom"},
		},
		&"defense": {
			"sheet": {"sheet": VFX + "heat_barrier.png", "size": Vector2i(28, 80), "frames": 4,
					"fps": 14.0, "loop": true, "pivot": Vector2(10, 40), "sound": &"heat_barrier"},
		},
		&"crowd": {
			"ring": {"sheet": VFX + "fire_ring.png", "size": Vector2i(296, 296), "frames": 9,
					"fps": 20.0, "art_radius": 130.0, "expand_frames": 6, "upright": true,
					"sound": &"fire_ring"},
		},
	},
	&"earth": {
		&"close": {
			"fx": {"sheet": VFX + "rock_punch.png", "size": Vector2i(80, 112), "frames": 4,
					"fps": 24.0, "pivot": Vector2(0, 56), "sound": &"rock_punch"},
		},
		&"ranged": {
			"spike": {"sheet": VFX + "earth_spike.png", "size": Vector2i(24, 32), "frames": 5,
					"row": 0, "fps": 30.0, "pivot": Vector2(12, 28), "upright": true,
					"sound": &"spike_rumble"},
			"spike_crumble": {"sheet": VFX + "earth_spike.png", "size": Vector2i(24, 32),
					"frames": 4, "row": 1, "fps": 20.0, "pivot": Vector2(12, 28), "upright": true},
		},
		&"defense": {
			"rise": {"sheet": VFX + "stone_wall.png", "size": Vector2i(28, 104), "frames": 4,
					"row": 0, "fps": 30.0, "sound": &"stone_wall_rise"},
			## One frame per crack stage (0 = undamaged .. 3 = nearly broken).
			"stand": {"sheet": VFX + "stone_wall.png", "size": Vector2i(28, 104), "frames": 4,
					"row": 1, "fps": 0.0},
			"crumble": {"sheet": VFX + "stone_wall.png", "size": Vector2i(28, 104), "frames": 4,
					"row": 2, "fps": 20.0, "sound": &"stone_wall_crumble"},
		},
		&"crowd": {
			"ring": {"sheet": VFX + "tremor_ring.png", "size": Vector2i(312, 312), "frames": 9,
					"fps": 33.0, "art_radius": 140.0, "expand_frames": 5, "upright": true,
					"sound": &"tremor"},
		},
	},
	&"water": {
		&"close": {
			"fx": {"sheet": VFX + "water_whip.png", "size": Vector2i(96, 176), "frames": 4,
					"fps": 26.0, "pivot": Vector2(0, 88), "sound": &"water_whip"},
		},
		&"ranged": {
			"projectile": {"sheet": VFX + "ice_shard.png", "size": Vector2i(24, 16), "frames": 2,
					"fps": 8.0, "loop": true, "sound": &"ice_shard"},
			"impact": {"sheet": VFX + "ice_shatter.png", "size": Vector2i(32, 32), "frames": 4,
					"fps": 20.0, "upright": true, "sound": &"ice_clink"},
		},
		&"defense": {
			"sheet": {"sheet": VFX + "redirect.png", "size": Vector2i(28, 80), "frames": 4,
					"fps": 12.0, "loop": true, "pivot": Vector2(10, 40), "sound": &"redirect"},
		},
		&"crowd": {
			"ring": {"sheet": VFX + "tidal_ring.png", "size": Vector2i(336, 336), "frames": 8,
					"fps": 20.0, "art_radius": 150.0, "expand_frames": 5, "upright": true,
					"sound": &"tidal_wave"},
		},
	},
	&"air": {
		&"close": {
			"fx": {"sheet": VFX + "gust_strike.png", "size": Vector2i(88, 96), "frames": 4,
					"fps": 30.0, "pivot": Vector2(0, 48), "sound": &"gust"},
		},
		&"ranged": {
			"projectile": {"sheet": VFX + "air_blade.png", "size": Vector2i(32, 16), "frames": 4,
					"fps": 20.0, "loop": true, "pivot": Vector2(18, 8), "sound": &"air_blade"},
			"impact": {"sheet": VFX + "air_puff.png", "size": Vector2i(32, 32), "frames": 4,
					"fps": 20.0, "upright": true, "sound": &"air_puff"},
		},
		&"defense": {
			"sheet": {"sheet": VFX + "air_bubble.png", "size": Vector2i(104, 104), "frames": 4,
					"row": 0, "fps": 8.0, "loop": true, "upright": true, "sound": &"air_bubble"},
			"end": {"sheet": VFX + "air_bubble.png", "size": Vector2i(104, 104), "frames": 4,
					"row": 1, "fps": 20.0, "upright": true, "sound": &"bubble_pop"},
		},
		&"crowd": {
			## Plays over the move's active_time while the swirl tightens.
			"swirl": {"sheet": VFX + "cyclone.png", "size": Vector2i(344, 344), "frames": 8,
					"fps": 8.0, "upright": true, "sound": &"cyclone_wind"},
			"fling": {"sheet": VFX + "cyclone_fling.png", "size": Vector2i(252, 252), "frames": 5,
					"fps": 20.0, "art_radius": 110.0, "upright": true, "sound": &"cyclone_fling"},
		},
	},
}

# ------------------------------------------------------------------ status and general effects

const STATUS := {
	&"burn": {"sheet": STATUS_DIR + "burn.png", "size": Vector2i(32, 40), "frames": 6,
			"fps": 12.0, "loop": true, "pivot": Vector2(16, 36), "sound": &"burn_tick"},
	&"stun": {"sheet": STATUS_DIR + "stun.png", "size": Vector2i(40, 16), "frames": 8,
			"fps": 12.0, "loop": true, "sound": &"stun"},
	&"slow": {"sheet": STATUS_DIR + "slow.png", "size": Vector2i(40, 48), "frames": 6,
			"fps": 8.0, "loop": true, "pivot": Vector2(20, 44), "sound": &"slow_chime"},
	&"freeze_form": {"sheet": STATUS_DIR + "freeze.png", "size": Vector2i(40, 48), "frames": 4,
			"row": 0, "fps": 24.0, "pivot": Vector2(20, 44), "sound": &"freeze"},
	&"freeze_hold": {"sheet": STATUS_DIR + "freeze.png", "size": Vector2i(40, 48), "frames": 4,
			"row": 1, "fps": 4.0, "loop": true, "pivot": Vector2(20, 44)},
	&"freeze_crack": {"sheet": STATUS_DIR + "freeze.png", "size": Vector2i(40, 48), "frames": 3,
			"row": 2, "fps": 8.0, "pivot": Vector2(20, 44), "sound": &"freeze_crack"},
	&"freeze_shatter": {"sheet": STATUS_DIR + "freeze.png", "size": Vector2i(40, 48), "frames": 5,
			"row": 3, "fps": 20.0, "pivot": Vector2(20, 44), "sound": &"freeze_shatter"},
}

## How long before a freeze ends the ice starts cracking (s). Visual only.
const FREEZE_CRACK_TIME: float = 0.4
## Where status art sits relative to the actor's origin.
const STATUS_OFFSETS := {
	&"burn": Vector2(0, FEET_Y), &"slow": Vector2(0, FEET_Y), &"freeze": Vector2(0, FEET_Y),
	&"stun": Vector2(0, -46),   # above the HP bar
}

const FX := {
	&"hit_spark": {"sheet": VFX + "hit_spark.png", "size": Vector2i(32, 32), "frames": 4,
			"fps": 24.0, "upright": true, "sound": &"hit"},
	&"heal": {"sheet": VFX + "heal_sparkle.png", "size": Vector2i(32, 48), "frames": 6,
			"fps": 12.0, "pivot": Vector2(16, 44), "upright": true, "sound": &"heal"},
	&"spawn_marker": {"sheet": VFX + "spawn_marker.png", "size": Vector2i(48, 48), "frames": 8,
			"fps": 12.0, "loop": true, "upright": true, "sound": &"spawn"},
	&"shadow": {"sheet": VFX + "shadow.png", "size": Vector2i(32, 12), "frames": 1, "fps": 1.0,
			"loop": true, "upright": true},
	## Generic projectile pop (test-arena shooter dummy).
	&"puff": {"sheet": VFX + "air_puff.png", "size": Vector2i(32, 32), "frames": 4,
			"fps": 20.0, "upright": true},
}

# ------------------------------------------------------------------ arena

const ARENA := {
	"walls": "res://art/arena/walls.png",       # 4x4 dual-grid atlas (SpriteCook 15-piece layout)
	"floor": "res://art/arena/floor.png",       # 4 floor variants in a row
	"tile": 32,
	"torch": {"sheet": "res://art/arena/torch.png", "size": Vector2i(16, 32), "frames": 4,
			"fps": 8.0, "loop": true, "pivot": Vector2(8, 28), "upright": true},
	"torch_glow": "res://art/arena/torch_glow.png",
	"rocks": "res://art/arena/rocks.png",       # 3 rocks, 32x24 each
	"pillar": "res://art/arena/pillar.png",     # 32x56, base at (16, 50)
	"dummy": "res://art/arena/training_dummy.png",  # rows: plain, shooter, swinger; cols: idle, hit
}


## The art table for one of the player's moves, or {} if there is none.
static func move(element: StringName, slot: StringName) -> Dictionary:
	return MOVES.get(element, {}).get(slot, {})
