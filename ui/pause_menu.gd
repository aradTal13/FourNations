class_name PauseMenu
extends CanvasLayer
## Pause (Esc): Resume or back to the main menu. Only opens while the game is running
## (not over the element picker or a result screen, which pause the game themselves).

var _root: Control


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column := MenuStyle.overlay(self)
	_root = column.get_parent().get_parent()
	var title := MenuStyle.label("Paused", 44, MenuStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(MenuStyle.button("Resume", close))
	column.add_child(MenuStyle.button("Main Menu", GameState.to_menu))
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _root.visible:
		close()
	elif not get_tree().paused:
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	_root.visible = true
	get_tree().paused = true
	(_root.find_children("*", "Button", true, false)[0] as Button).grab_focus()


func close() -> void:
	_root.visible = false
	get_tree().paused = false
