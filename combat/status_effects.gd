class_name StatusEffects
extends Node2D
## Timed effects on an Actor: burn and stun. Slow gets added with Water.
## Added automatically by Actor. Draws a small indicator around the actor.

const BURN_COLOR := Color(1.0, 0.5, 0.1)
const STUN_COLOR := Color(1.0, 0.9, 0.2)
const STUN_SPIN: float = 4.0  # rad/s of the stun marker

var _burn_dps: int = 0
var _burn_ticks_left: int = 0
var _burn_tick_timer: float = 0.0
var _stun_left: float = 0.0

@onready var actor: Actor = get_parent()


## effect = {"type": &"burn", "dps": int, "duration": float}
##       or {"type": &"stun", "duration": float}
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
		_:
			push_warning("Unknown status effect: %s" % effect)


func is_burning() -> bool:
	return _burn_ticks_left > 0


func is_stunned() -> bool:
	return _stun_left > 0.0


func clear() -> void:
	_burn_dps = 0
	_burn_ticks_left = 0
	_stun_left = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - delta, 0.0)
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


func _draw() -> void:
	if is_burning():
		draw_arc(Vector2.ZERO, actor.body_radius + 4.0, 0.0, TAU, 24, Color(BURN_COLOR, 0.8), 2.0)
	if is_stunned():
		# Three spinning dots above the head.
		var spin := Time.get_ticks_msec() / 1000.0 * STUN_SPIN
		var center := Vector2(0, -actor.body_radius - 16.0)
		for i in 3:
			var a := spin + TAU * i / 3.0
			draw_circle(center + Vector2(cos(a) * 9.0, sin(a) * 3.0), 2.5, STUN_COLOR)
