class_name StatusEffects
extends Node2D
## Timed effects on an Actor: burn, stun, freeze and slow.
## Freeze works like stun (no walking or attacking) but looks icy.
## Added automatically by Actor. Shows each effect with its animation from
## data/visuals.gd (STATUS); the old drawn rings remain as a fallback for missing art.

const BURN_COLOR := Color(1.0, 0.5, 0.1)
const STUN_COLOR := Color(1.0, 0.9, 0.2)
const SLOW_COLOR := Color(0.55, 0.85, 1.0)
const FREEZE_FILL := Color(0.7, 0.9, 1.0, 0.55)
const FREEZE_EDGE := Color(1.0, 1.0, 1.0, 0.9)
const STUN_SPIN: float = 4.0  # rad/s of the stun marker

var _burn_dps: int = 0
var _burn_ticks_left: int = 0
var _burn_tick_timer: float = 0.0
var _stun_left: float = 0.0
var _freeze_left: float = 0.0
var _slow_amount: float = 0.0
var _slow_left: float = 0.0

## Looping status sprites by effect (&"burn", &"stun", &"slow", &"freeze").
var _sprites: Dictionary = {}
var _block_stage: StringName = &""

@onready var actor: Actor = get_parent()


func _ready() -> void:
	z_index = 1  # over the body sprite


## effect = {"type": &"burn", "dps": int, "duration": float}
##       or {"type": &"stun", "duration": float}
##       or {"type": &"freeze", "duration": float}
##       or {"type": &"slow", "amount": 0..1, "duration": float}
func apply(effect: Dictionary) -> void:
	match effect.get("type", &""):
		&"burn":
			_burn_dps = maxi(_burn_dps, int(effect.dps))
			var ticks := ceili(float(effect.duration) / CombatStats.BURN_TICK - 0.001)
			if _burn_ticks_left == 0:
				_burn_tick_timer = CombatStats.BURN_TICK
			_burn_ticks_left = maxi(_burn_ticks_left, ticks)  # refresh, never stack
			queue_redraw()
		&"stun":
			_stun_left = maxf(_stun_left, float(effect.duration))  # refresh, never stack
		&"freeze":
			_freeze_left = maxf(_freeze_left, float(effect.duration))  # refresh, never stack
			queue_redraw()
		&"slow":
			# Strongest slow wins, timer refreshes; slows never stack.
			if _slow_left > 0.0:
				_slow_amount = maxf(_slow_amount, float(effect.amount))
			else:
				_slow_amount = float(effect.amount)
			_slow_left = maxf(_slow_left, float(effect.duration))
			queue_redraw()
		_:
			push_warning("Unknown status effect: %s" % effect)


func is_burning() -> bool:
	return _burn_ticks_left > 0


## True while stunned OR frozen: the actor can't walk or attack.
func is_stunned() -> bool:
	return _stun_left > 0.0 or _freeze_left > 0.0


func is_frozen() -> bool:
	return _freeze_left > 0.0


## Multiplier for movement speed: 1.0 normally, 0.6 under a 40% slow.
func speed_mult() -> float:
	return 1.0 - _slow_amount if _slow_left > 0.0 else 1.0


func clear() -> void:
	_burn_dps = 0
	_burn_ticks_left = 0
	_stun_left = 0.0
	_freeze_left = 0.0
	_slow_amount = 0.0
	_slow_left = 0.0
	for key: StringName in _sprites.keys():
		_hide(key)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - delta, 0.0)
		queue_redraw()
	if _freeze_left > 0.0:
		_freeze_left = maxf(_freeze_left - delta, 0.0)
		if _freeze_left == 0.0:
			queue_redraw()
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left - delta, 0.0)
		if _slow_left == 0.0:
			_slow_amount = 0.0
			queue_redraw()
	if _burn_ticks_left > 0:
		_burn_tick_timer -= delta
		if _burn_tick_timer <= 0.0:
			_burn_tick_timer += CombatStats.BURN_TICK
			_burn_ticks_left -= 1
			actor.take_status_damage(roundi(_burn_dps * CombatStats.BURN_TICK), BURN_COLOR)
			if _burn_ticks_left == 0:
				_burn_dps = 0
				queue_redraw()
	_sync_sprites()


# --- Animations ---------------------------------------------------------------

func _sync_sprites() -> void:
	_show_loop(&"burn", &"burn", is_burning())
	_show_loop(&"stun", &"stun", _stun_left > 0.0)
	_show_loop(&"slow", &"slow", _slow_left > 0.0)
	_sync_freeze()


## Shows or hides one looping status animation.
func _show_loop(key: StringName, art_key: StringName, on: bool) -> void:
	if on and not _sprites.has(key) and Visuals.STATUS.has(art_key):
		_sprites[key] = VfxSprite.spawn(self, Visuals.STATUS[art_key], Visuals.STATUS_OFFSETS[key])
	elif not on and _sprites.has(key):
		_hide(key)


## Ice block: forms, holds, cracks near the end, then shatters.
func _sync_freeze() -> void:
	if not Visuals.STATUS.has(&"freeze_hold"):
		return
	if _freeze_left > 0.0:
		if not _sprites.has(&"freeze"):
			_set_block(&"freeze_form")
		elif _block_stage == &"freeze_form" and not _sprites[&"freeze"].is_playing():
			_set_block(&"freeze_hold")
		elif _freeze_left <= Visuals.FREEZE_CRACK_TIME and _block_stage != &"freeze_crack":
			_set_block(&"freeze_crack")
	elif _sprites.has(&"freeze"):
		_hide(&"freeze")
		VfxSprite.spawn(self, Visuals.STATUS.freeze_shatter, Visuals.STATUS_OFFSETS[&"freeze"])


## Replaces the ice block sprite with one stage (form, hold or crack).
func _set_block(stage: StringName) -> void:
	_hide(&"freeze")
	var block := VfxSprite.spawn(self, Visuals.STATUS[stage], Visuals.STATUS_OFFSETS[&"freeze"],
			0.0, false)
	if stage == &"freeze_crack":
		block.fit_frames_to(int(block.entry.frames), Visuals.FREEZE_CRACK_TIME)
	_sprites[&"freeze"] = block
	_block_stage = stage


func _hide(key: StringName) -> void:
	var s: Node = _sprites.get(key)
	if is_instance_valid(s):
		s.queue_free()
	_sprites.erase(key)


func _draw() -> void:
	if not Visuals.STATUS.is_empty():
		return  # animations handle it (see _sync_sprites)
	var r := actor.body_radius
	if is_frozen():
		# Placeholder ice block over the body (real animation later).
		draw_circle(Vector2.ZERO, r + 2.0, FREEZE_FILL)
		draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 6, FREEZE_EDGE, 2.0)  # hexagon-ish edge
	if is_burning():
		draw_arc(Vector2.ZERO, r + 4.0, 0.0, TAU, 24, Color(BURN_COLOR, 0.8), 2.0)
	if _slow_left > 0.0:
		draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 24, Color(SLOW_COLOR, 0.8), 2.0)
	if _stun_left > 0.0:
		# Three spinning dots above the head.
		var spin := Time.get_ticks_msec() / 1000.0 * STUN_SPIN
		var center := Vector2(0, -r - 16.0)
		for i in 3:
			var a := spin + TAU * i / 3.0
			draw_circle(center + Vector2(cos(a) * 9.0, sin(a) * 3.0), 2.5, STUN_COLOR)
