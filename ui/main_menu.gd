extends Control
## Start screen, built in code: Play (Waves / Agni Kai), Training, Leaderboard, Controls,
## Exit (hidden in the web build: a browser tab can't be quit).
## Controls lets the player rebind keys: click a key button, then press the new key or
## mouse button (Esc cancels). Rows come from data/controls.gd; KeyBindings saves them.

const TITLE_FONT_SIZE: int = 64
const CHAR_SCALE: float = 3.0
const CHAR_GAP: float = 150.0
const KEY_BUTTON_SIZE := Vector2(130, 24)
const KEY_LABEL_WIDTH: float = 130.0
const WAITING_TEXT := "Press a key..."

var _panel: VBoxContainer
var _characters: Control
## action -> its key button on the Controls panel.
var _key_buttons: Dictionary = {}
## Action waiting for a new key (&"" = none).
var _waiting: StringName = &""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	_build_background()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	add_child(column)

	var title := MenuStyle.label(ModeData.GAME_TITLE, TITLE_FONT_SIZE, MenuStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	column.add_child(title)

	_characters = _build_characters()
	column.add_child(_characters)

	var center := CenterContainer.new()
	column.add_child(center)
	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 12)
	center.add_child(_panel)
	_show_main()


func _build_background() -> void:
	var floor_tex := TextureRect.new()
	floor_tex.texture = load(Visuals.ARENA.floor)
	floor_tex.stretch_mode = TextureRect.STRETCH_TILE
	floor_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	floor_tex.modulate = Color(0.45, 0.42, 0.4)
	add_child(floor_tex)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.04, 0.03, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)


## The four element characters idling in a row.
func _build_characters() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 48 * CHAR_SCALE * 0.75)
	var anchor := Node2D.new()
	holder.add_child(anchor)
	holder.resized.connect(func() -> void: anchor.position = Vector2(holder.size.x / 2.0, holder.size.y * 0.55))
	var count := MoveData.ELEMENT_ORDER.size()
	for i in count:
		var element: StringName = MoveData.ELEMENT_ORDER[i]
		var body := CharacterSprite.new()
		anchor.add_child(body)
		body.setup(Visuals.PLAYER, Visuals.PLAYER.sheets[element])
		body.scale = Vector2.ONE * CHAR_SCALE
		body.position = Vector2((i - (count - 1) / 2.0) * CHAR_GAP, 0)
		body.show_anim(&"idle", Vector2.DOWN)
		body.frame = i  # out of step, so they don't breathe in unison
	return holder


func _clear_panel() -> void:
	for child in _panel.get_children():
		child.queue_free()


func _focus_first() -> void:
	for child in _panel.get_children():
		if child is Button:
			(child as Button).call_deferred("grab_focus")
			return


func _show_main() -> void:
	_waiting = &""
	_clear_panel()
	_characters.visible = true
	_panel.add_child(MenuStyle.button("Play", _show_play))
	_panel.add_child(MenuStyle.button(ModeData.NAMES[ModeData.Mode.TRAINING],
			GameState.start.bind(ModeData.Mode.TRAINING)))
	_panel.add_child(MenuStyle.button("Leaderboard", _show_leaderboard))
	if not TouchInput.active:  # key rebinding means nothing on a phone
		_panel.add_child(MenuStyle.button("Controls", _show_controls))
	if not OS.has_feature("web"):
		_panel.add_child(MenuStyle.button("Exit", get_tree().quit))
	if _show_home_screen_tip():
		var tip := MenuStyle.label(TouchData.HOME_SCREEN_TIP, 16, Color(1, 1, 1, 0.7))
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_panel.add_child(tip)
	_focus_first()


## Phone browsers don't let a game go fullscreen in a normal tab; installing it to the home
## screen does. Shown in the web build on phones, unless already running from the home screen.
func _show_home_screen_tip() -> bool:
	if not (OS.has_feature("web_ios") or OS.has_feature("web_android")):
		return false
	var standalone: Variant = JavaScriptBridge.eval(
			"window.navigator.standalone === true || window.matchMedia('(display-mode: fullscreen)').matches || window.matchMedia('(display-mode: standalone)').matches", true)
	return standalone != true


func _show_play() -> void:
	_clear_panel()
	_characters.visible = true
	for mode: ModeData.Mode in [ModeData.Mode.WAVES, ModeData.Mode.AGNI_KAI]:
		_panel.add_child(MenuStyle.button(ModeData.NAMES[mode], GameState.start.bind(mode)))
		var desc := MenuStyle.label(ModeData.DESCRIPTIONS[mode], 15, Color(1, 1, 1, 0.75))
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_panel.add_child(desc)
	_panel.add_child(MenuStyle.button("Back", _show_main))
	_focus_first()


## Waves Top 5 (refreshed from the server each time it opens).
func _show_leaderboard() -> void:
	_clear_panel()
	_characters.visible = true
	var holder := CenterContainer.new()
	holder.add_child(LeaderboardTable.create())
	_panel.add_child(holder)
	var back := MenuStyle.button("Back", _show_main)
	var back_row := CenterContainer.new()
	back_row.add_child(back)
	_panel.add_child(back_row)
	back.call_deferred("grab_focus")
	Leaderboard.refresh()


func _show_controls() -> void:
	_clear_panel()
	_characters.visible = false  # room for the panel
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", MenuStyle.box(MenuStyle.PANEL, MenuStyle.BASE.lightened(0.2)))
	_panel.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	box.add_child(row)

	var keys := VBoxContainer.new()
	keys.add_theme_constant_override("separation", 6)
	row.add_child(keys)
	keys.add_child(MenuStyle.label("Controls", 24, MenuStyle.ACCENT))
	_key_buttons.clear()
	_waiting = &""
	keys.add_child(MenuStyle.label("Click a key to change it", 13, Color(1, 1, 1, 0.7)))
	keys.add_child(_key_grid(ControlsData.ROWS))
	keys.add_child(MenuStyle.label("Training only", 18, MenuStyle.ACCENT))
	keys.add_child(_key_grid(ControlsData.TRAINING_ROWS))
	var note := MenuStyle.label("Arrow keys also move.\nMoves aim where you face.", 13, Color(1, 1, 1, 0.7))
	keys.add_child(note)

	var elements := VBoxContainer.new()
	elements.add_theme_constant_override("separation", 10)
	row.add_child(elements)
	elements.add_child(MenuStyle.label("Elements", 24, MenuStyle.ACCENT))
	for id: StringName in MoveData.ELEMENT_ORDER:
		var info: Dictionary = MoveData.ELEMENTS[id]
		elements.add_child(MenuStyle.label(info.name, 19, (info.color as Color).lightened(0.2)))
		var blurb := MenuStyle.label(info.get("blurb", ""), 14)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.custom_minimum_size = Vector2(520, 0)
		elements.add_child(blurb)
		var names: Array[String] = []
		for slot: StringName in MoveData.SLOTS:
			names.append(info.moves[slot].name)
		elements.add_child(MenuStyle.label("  " + "  ·  ".join(names), 13, Color(1, 1, 1, 0.65)))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	_panel.add_child(buttons)
	buttons.add_child(MenuStyle.button("Reset keys", _reset_keys))
	var back := MenuStyle.button("Back", _show_main)
	buttons.add_child(back)
	back.call_deferred("grab_focus")


func _key_grid(rows: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 3)
	for row: Dictionary in rows:
		var name_label := MenuStyle.label(row.label, 15)
		name_label.custom_minimum_size.x = KEY_LABEL_WIDTH
		grid.add_child(name_label)
		var action: StringName = row.action
		var b := Button.new()
		b.custom_minimum_size = KEY_BUTTON_SIZE
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", MenuStyle.ACCENT.lightened(0.3))
		b.add_theme_stylebox_override("normal", MenuStyle.box(MenuStyle.BASE.darkened(0.2), Color(0, 0, 0, 0), 2.0))
		b.add_theme_stylebox_override("hover", MenuStyle.box(MenuStyle.BASE, MenuStyle.ACCENT, 2.0))
		b.add_theme_stylebox_override("focus", MenuStyle.box(MenuStyle.BASE, MenuStyle.ACCENT, 2.0))
		b.add_theme_stylebox_override("pressed", MenuStyle.box(MenuStyle.ACCENT.darkened(0.4), MenuStyle.ACCENT, 2.0))
		b.pressed.connect(_start_rebind.bind(action))
		grid.add_child(b)
		_key_buttons[action] = b
	_refresh_keys()
	return grid


func _refresh_keys() -> void:
	for action: StringName in _key_buttons:
		var b: Button = _key_buttons[action]
		if is_instance_valid(b):
			b.text = WAITING_TEXT if action == _waiting else CooldownIcon.action_label(action)


func _start_rebind(action: StringName) -> void:
	_waiting = action
	_refresh_keys()


func _reset_keys() -> void:
	_waiting = &""
	KeyBindings.reset_defaults()
	_refresh_keys()


## While waiting, the next key or mouse press becomes the binding (Esc cancels).
func _input(event: InputEvent) -> void:
	if _waiting == &"" or not KeyBindings.is_bindable(event):
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if key != null and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE):
		_waiting = &""
		_refresh_keys()
		return
	var action := _waiting
	_waiting = &""
	KeyBindings.rebind(action, event)
	_refresh_keys()
	if _key_buttons.has(action):
		(_key_buttons[action] as Button).grab_focus()
