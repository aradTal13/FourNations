class_name StatusEffects
extends Node2D
## Timed effects on an Actor. Burn for now; slow and stun get added with Water/Earth.
## Added automatically by Actor. Draws a small indicator around the actor.

const BURN_COLOR := Color(1.0, 0.5, 0.1)

var _burn_dps: int = 0
var _burn_ticks_left: int = 0
var _burn_tick_timer: float = 0.0

@onready var actor: Actor = get_parent()


## effect = {"type": &"burn", "dps": int, "duration": float}
func apply(effect: Dictionary) -> void:
	match effect.get("type", &""):
		&"burn":
			_burn_dps = maxi(_burn_dps, int(effect.dps))
			var ticks := ceili(float(effect.duration) / CombatStats.BURN_TICK - 0.001)
			if _burn_ticks_left == 0:
				_burn_tick_timer = CombatStats.BURN_TICK
			_burn_ticks_left = maxi(_burn_ticks_left, ticks)  # refresh, never stack
			queue_redraw()
		_:
			push_warning("Unknown status effect: %s" % effect)


func is_burning() -> bool:
	return _burn_ticks_left > 0


func clear() -> void:
	_burn_dps = 0
	_burn_ticks_left = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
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
