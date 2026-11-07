class_name BenderBody
extends CharacterSprite
## Body of a bender (the player or the Agni Kai opponent). Plays the slot animation when
## a move starts (attack, cast, burst), holds guard while Defense is up, and shows hurt,
## death and a hit flash. Call update_body() every physics frame.

## Visual-only timings (s).
const HURT_TIME: float = 0.2
const HIT_FLASH_TIME: float = 0.08

var actor: Actor
var slots: MoveSlots
## element -> sheet path (Visuals.PLAYER.sheets or Visuals.RIVAL_SHEETS).
var sheets: Dictionary
## Extra glow 0..1 in glow_color (the AI's attack tell).
var glow: float = 0.0
var glow_color: Color = Color.WHITE

var _action: StringName = &""
var _hurt_left: float = 0.0
var _flash_left: float = 0.0


func attach(p_actor: Actor, p_slots: MoveSlots, p_sheets: Dictionary) -> void:
	actor = p_actor
	slots = p_slots
	sheets = p_sheets
	actor.damaged.connect(_on_damaged)
	slots.element_changed.connect(func(_id: StringName) -> void: refresh_element())
	if slots.element != &"":
		refresh_element()


## New element: new sheet, and listen to the new moves.
func refresh_element() -> void:
	if sheets.has(slots.element):
		setup(Visuals.PLAYER, sheets[slots.element])
	for slot: StringName in slots.moves:
		var m: Move = slots.moves[slot]
		m.started.connect(_on_move_started.bind(slot))
	_action = &""


## Back to standing (new round).
func reset() -> void:
	_action = &""
	_hurt_left = 0.0
	_flash_left = 0.0
	glow = 0.0


func _on_move_started(slot: StringName) -> void:
	var anim: StringName = Visuals.PLAYER.slot_anims.get(slot, &"")
	if anim == &"" or anim == &"guard":
		return  # guard is held while the Defense move is busy, see update_body
	_action = anim
	show_anim(anim, actor.facing, true)


func _on_damaged(info: DamageInfo) -> void:
	if info.amount > 0:
		_hurt_left = HURT_TIME
		_flash_left = HIT_FLASH_TIME


func update_body(delta: float, moving: bool) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _flash_left > 0.0:
		flash(Color.WHITE, 1.0)
	else:
		flash(glow_color, glow)
	speed_scale = 0.0 if actor.status.is_frozen() else 1.0
	if actor.is_dead():
		_action = &""
		show_anim(&"death", actor.facing)
		return
	var anim: StringName = &"walk" if moving else &"idle"
	if _hurt_left > 0.0:
		anim = &"hurt"
	var defense := slots.get_move(&"defense")
	if defense != null and defense.is_busy():
		anim = &"guard"
	if _action != &"":
		if current_anim() == _action and not is_finished():
			anim = _action
		else:
			_action = &""
	show_anim(anim, actor.facing)
