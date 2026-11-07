class_name MoveSlots
extends Node
## Holds the player's 4 moves for the chosen element and routes input to them.

signal element_changed(element: StringName)

var element: StringName = &""
## slot (StringName) -> Move
var moves: Dictionary = {}

@onready var player: Player = get_parent()


func _ready() -> void:
	set_element(PlayerStats.STARTING_ELEMENT)


func set_element(id: StringName) -> void:
	if not MoveData.is_playable(id):
		push_warning("Element %s has no moves yet" % id)
		return
	for m: Move in moves.values():
		m.queue_free()
	moves.clear()
	element = id
	player.element = id
	var move_table: Dictionary = MoveData.ELEMENTS[id].moves
	for slot in MoveData.SLOTS:
		var d: Dictionary = move_table[slot]
		var script: Script = load(d.get("script", "res://moves/move.gd"))
		var m: Move = script.new()
		m.name = String(slot).capitalize()
		m.setup(player, slot, d)
		add_child(m)
		moves[slot] = m
	element_changed.emit(id)


func get_move(slot: StringName) -> Move:
	return moves.get(slot)


func _unhandled_input(event: InputEvent) -> void:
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
	player.speed_multiplier = PlayerStats.WINDUP_SPEED_MULT if slowed else 1.0
