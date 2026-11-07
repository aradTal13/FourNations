extends Control
## Start screen, built in code: Play (Waves / Agni Kai), Training, Controls, Exit.
## Key names on the Controls panel come from the named input actions, so remapping
## a key in project.godot updates this screen too.

const TITLE_FONT_SIZE: int = 64
const CHAR_SCALE: float = 3.0
const CHAR_GAP: float = 150.0
## Controls panel: label and the input actions it shows.
const KEY_ROWS := [
	["Move", [&"move_up", &"move_left", &"move_down", &"move_right"]],
	["Close attack", [&"move_close"]],
	["Ranged attack", [&"move_ranged"]],
	["Defense", [&"move_defense"]],
	["Crowd control", [&"move_crowd"]],
	["Pause", [&"pause"]],
]
const TRAINING_KEY_ROWS := [
	["Show hitboxes", [&"debug_hitboxes"]],
	["Spawn a wave", [&"debug_next_wave"]],
	["Switch element", [&"debug_element_select"]],
]

var _panel: VBoxContainer
var _characters: Control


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
	_clear_panel()
	_characters.visible = true
	_panel.add_child(MenuStyle.button("Play", _show_play))
	_panel.add_child(MenuStyle.button(ModeData.NAMES[ModeData.Mode.TRAINING],
			GameState.start.bind(ModeData.Mode.TRAINING)))
	_panel.add_child(MenuStyle.button("Controls", _show_controls))
	_panel.add_child(MenuStyle.button("Exit", get_tree().quit))
	_focus_first()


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
	keys.add_child(_key_grid(KEY_ROWS))
	keys.add_child(MenuStyle.label("Training only", 18, MenuStyle.ACCENT))
	keys.add_child(_key_grid(TRAINING_KEY_ROWS))
	var note := MenuStyle.label("Moves aim where you face.\nCrowd control hits all around you.", 14, Color(1, 1, 1, 0.7))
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

	var back := MenuStyle.button("Back", _show_main)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.add_child(back)
	back.call_deferred("grab_focus")


func _key_grid(rows: Array) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	for r: Array in rows:
		grid.add_child(MenuStyle.label(r[0], 16))
		var names: Array[String] = []
		for action: StringName in r[1]:
			names.append(CooldownIcon.action_label(action))
		grid.add_child(MenuStyle.label(" ".join(names), 16, MenuStyle.ACCENT.lightened(0.3)))
	return grid
