extends Node
## Global debug switches. Autoloaded as "Debug".
## Press the debug_hitboxes action (F1) to show/hide hitboxes.

signal hitboxes_toggled(visible: bool)

var show_hitboxes: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_hitboxes"):
		show_hitboxes = not show_hitboxes
		hitboxes_toggled.emit(show_hitboxes)
