class_name ResultScreen
extends CanvasLayer
## End-of-game overlay (game over, victory, defeat) with buttons. Pauses the game.


## buttons: Array of [text, Callable]. extra: optional control shown above the buttons
## (Waves puts the leaderboard table there).
static func open(parent: Node, title: String, lines: Array[String], buttons: Array,
		extra: Control = null) -> ResultScreen:
	var screen := ResultScreen.new()
	screen.layer = 20
	screen.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(screen)
	var column := MenuStyle.overlay(screen)
	var t := MenuStyle.label(title, 48, MenuStyle.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(t)
	for line in lines:
		var l := MenuStyle.label(line, 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(l)
	if extra != null:
		var holder := CenterContainer.new()
		holder.add_child(extra)
		column.add_child(holder)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	column.add_child(gap)
	for b: Array in buttons:
		column.add_child(MenuStyle.button(b[0], b[1]))
	if column.get_child_count() > 0:
		(column.get_child(column.get_child_count() - buttons.size()) as Button).grab_focus()
	parent.get_tree().paused = true
	return screen
