class_name Move
extends Node
## Base class for every move. Runs READY -> WINDUP -> ACTIVE -> READY and the cooldown.
## On its own it is a placeholder that does nothing but run its timers.
## Subclasses override _perform(), _active_process() and _on_finish().

signal started
signal finished

enum State { READY, WINDUP, ACTIVE }

## Whoever uses the move: the player now, bender enemies later.
var caster: Actor
var slot: StringName
var data: Dictionary
var state: State = State.READY
var cooldown_left: float = 0.0

var _state_left: float = 0.0
var _buffered: bool = false


func setup(p_caster: Actor, p_slot: StringName, p_data: Dictionary) -> void:
	caster = p_caster
	slot = p_slot
	data = p_data


func display_name() -> String:
	return data.get("name", String(slot))


func cooldown_total() -> float:
	return data.get("cooldown", 0.0)


func cooldown_after_end() -> bool:
	return data.get("cooldown_after_end", false)


func is_ready() -> bool:
	return state == State.READY and cooldown_left <= 0.0


func is_busy() -> bool:
	return state != State.READY


## 1.0 = cooldown just started, 0.0 = ready. Used by the HUD clock sweep.
func cooldown_fraction() -> float:
	var total := cooldown_total()
	return clampf(cooldown_left / total, 0.0, 1.0) if total > 0.0 else 0.0


func slows_caster() -> bool:
	return state == State.WINDUP and data.get("slows_during_windup", false)


## Called on button press. Uses the move now, or buffers it if it is almost ready.
func try_use() -> void:
	if caster.is_dead() or caster.status.is_stunned():
		return
	if is_ready():
		_start()
	elif cooldown_left <= CombatStats.INPUT_BUFFER and not (cooldown_after_end() and is_busy()):
		_buffered = true


func cancel() -> void:
	if is_busy():
		_finish()


func _physics_process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left = maxf(cooldown_left - delta, 0.0)
	match state:
		State.WINDUP:
			_state_left -= delta
			if _state_left <= 0.0:
				_enter_active()
		State.ACTIVE:
			_state_left -= delta
			_active_process(delta)
			if _state_left <= 0.0:
				_finish()
	if _buffered and is_ready():
		_buffered = false
		_start()


func _start() -> void:
	if not cooldown_after_end():
		cooldown_left = cooldown_total()
	state = State.WINDUP
	_state_left = data.get("windup", 0.0)
	started.emit()
	if _state_left <= 0.0:
		_enter_active()


func _enter_active() -> void:
	state = State.ACTIVE
	_state_left = data.get("active_time", 0.0)
	_perform()
	if _state_left <= 0.0:
		_finish()


func _finish() -> void:
	state = State.READY
	if cooldown_after_end():
		cooldown_left = cooldown_total()
	_on_finish()
	finished.emit()


# --- Override in subclasses -------------------------------------------------

## The move takes effect (end of windup).
func _perform() -> void:
	pass


## Every physics frame while ACTIVE.
func _active_process(_delta: float) -> void:
	pass


## The move ended (or was cancelled). Clean up here.
func _on_finish() -> void:
	pass


# --- Helpers for subclasses -------------------------------------------------

## Creates a hitbox for this caster with one shape, not yet added to the tree.
func make_hitbox(shape: Shape2D, damage: int, knockback: float, direction: Vector2) -> Hitbox:
	var col := CollisionShape2D.new()
	col.shape = shape
	var hb := Hitbox.new()
	hb.team = caster.team
	hb.element = caster.element
	hb.source = caster
	hb.damage = damage
	hb.knockback = knockback
	hb.direction = direction
	hb.add_child(col)
	return hb


## Status effects this move applies, built from optional data keys
## (burn_dps + burn_duration, stun_duration, freeze_duration, slow_amount + slow_duration).
func status_effects() -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	if data.has("burn_dps"):
		effects.append({"type": &"burn", "dps": data.burn_dps, "duration": data.burn_duration})
	if data.has("stun_duration"):
		effects.append({"type": &"stun", "duration": data.stun_duration})
	if data.has("freeze_duration"):
		effects.append({"type": &"freeze", "duration": data.freeze_duration})
	if data.has("slow_amount"):
		effects.append({"type": &"slow", "amount": data.slow_amount, "duration": data.slow_duration})
	return effects
