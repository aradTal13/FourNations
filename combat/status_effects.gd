class_name StatusEffects
extends Node2D
## Timed effects on an Actor: burn, stun and slow.
## Added automatically by Actor. Draws a small indicator around the actor.

const BURN_COLOR := Color(1.0, 0.5, 0.1)
const STUN_COLOR := Color(1.0, 0.9, 0.2)
const SLOW_COLOR := Color(0.55, 0.85, 1.0)
const STUN_SPIN: float = 4.0  # rad/s of the stun marker

var _burn_dps: int = 0
var _burn_ticks_left: int = 0
var _burn_tick_timer: float = 0.0
var _stun_left: float = 0.0
var _slow_amount: float = 0.0
var _slow_left: float = 0.0

@onready var actor: Actor = get_parent()


## effect = {"type": &"burn", "dps": int, "duration": float}
##       or {"type": &"stun", "duration": float}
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
		&"slow":
			# Strongest slow wins, timer refreshes; slows never stack.
			_slow_amount = maxf(_slow_amount, float(effect.amount)) if _slow_left > 0.0 					else float(effect.amount)
			_slow_left = maxf(_slow_left, float(effect.duration))
			queue_redraw()
		_:
			push_warning("Unknown status effect: %s" % effect)


func is_burning() -> bool:
	return _burn_ticks_left > 0


func is_stunned() -> bool:
	return _stun_left > 0.0


## Multiplier for movement speed: 1.0 normally, 0.6 under a 40% slow.
func speed_mult() -> float:
	return 1.0 - _slow_amount if _slow_left > 0.0 else 1.0


func clear() -> void:
	_burn_dps = 0
	_burn_ticks_left = 0
	_stun_left = 0.0
	_slow_amount = 0.0
	_slow_left = 0.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - delta, 0.0)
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


func _draw() -> void:
	if is_burning():
		draw_arc(Vector2.ZERO, actor.body_radius + 4.0, 0.0, TAU, 24, Color(BURN_COLOR, 0.8), 2.0)
	if _slow_left > 0.0:
		draw_arc(Vector2.ZERO, actor.body_radius + 7.0, 0.0, TAU, 24, Color(SLOW_COLOR, 0.8), 2.0)
	if is_stunned():
		# Three spinning dots above the head.
		var spin := Time.get_ticks_msec() / 1000.0 * STUN_SPIN
		var center := Vector2(0, -actor.body_radius - 16.0)
		for i in 3:
			var a := spin + TAU * i / 3.0
			draw_circle(center + Vector2(cos(a) * 9.0, sin(a) * 3.0), 2.5, STUN_COLOR)
