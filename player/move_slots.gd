class_name MoveSlots
extends Node
## Holds a bender's 4 moves for its element. For the player it also routes input to them;
## the computer bender (enemies/bender.gd) turns reads_input off and calls try_use() itself.

signal element_changed(element: StringName)

## Element set up on _ready (&"" = the owner calls set_element itself).
@export var starting_element: StringName = PlayerStats.STARTING_ELEMENT
## Player: true. AI: false.
@export var reads_input: bool = true

var element: StringName = &""
## slot (StringName) -> Move
var moves: Dictionary = {}

@onready var actor: Actor = get_parent()


func _ready() -> void:
	if starting_element != &"":
		set_element(starting_element)


func set_element(id: StringName) -> void:
	if not MoveData.is_playable(id):
		push_warning("Element %s has no moves yet" % id)
		return
	for m: Move in moves.values():
		m.queue_free()
	moves.clear()
	element = id
	actor.element = id
	var move_table: Dictionary = MoveData.ELEMENTS[id].moves
	for slot in MoveData.SLOTS:
		var d: Dictionary = move_table[slot]
		var script: Script = load(d.get("script", "res://moves/move.gd"))
		var m: Move = script.new()
		m.name = String(slot).capitalize()
		m.setup(actor, slot, d)
		add_child(m)
		moves[slot] = m
	element_changed.emit(id)


func get_move(slot: StringName) -> Move:
	return moves.get(slot)


## Ends every move and clears all cooldowns (new Agni Kai round).
func reset_all() -> void:
	for m: Move in moves.values():
		m.cancel()
		m.cooldown_left = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not reads_input:
		return
	# Phones turn every tap into a fake left click (so menus work). Left click is Close,
	# so without this any tap, even on the joystick, would also jab. Touch players use
	# the on-screen buttons, which send the actions directly.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	for slot in MoveData.SLOTS:
		if event.is_action_pressed("move_" + slot):
			moves[slot].try_use()
			get_viewport().set_input_as_handled()
			return


func _physics_process(_delta: float) -> void:
	var slowed := false
	for m: Move in moves.values():
		if m.slows_caster():
			slowed = true
			break
	actor.speed_multiplier = PlayerStats.WINDUP_SPEED_MULT if slowed else 1.0
