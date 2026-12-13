class_name Hud
extends CanvasLayer
## HUD: HP bar top-left, element name + 4 move icons bottom-centre.
## Agni Kai adds the opponent's HP bar top-right and round pips top-centre.
## (The wave tracker is the WaveSpawner's own label, top-right.)
## Finds the player through the "player" group.

const MARGIN: float = 16.0
const ICON_GAP: int = 8

var _player: Player
var _hp_bar: HpBar
var _element_label: Label
var _icon_row: HBoxContainer
var _rounds: Label


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	_build()
	if _player == null:
		push_warning("HUD: no node in group 'player'")
		return
	_hp_bar.track(_player.health)
	_player.move_slots.element_changed.connect(func(_id: StringName) -> void: _rebuild_icons())
	_rebuild_icons()
	# Touch players see the same cooldowns on the on-screen buttons instead.
	TouchInput.changed.connect(_on_touch_mode)
	_on_touch_mode(TouchInput.active)


func _on_touch_mode(on: bool) -> void:
	_icon_row.visible = not on
	_element_label.visible = not on


func _build() -> void:
	_hp_bar = HpBar.new()
	_hp_bar.position = Vector2(MARGIN, MARGIN)
	add_child(_hp_bar)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE,
			int(MARGIN))
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.alignment = BoxContainer.ALIGNMENT_END
	add_child(bottom)

	_element_label = Label.new()
	_element_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(_element_label)

	_icon_row = HBoxContainer.new()
	_icon_row.add_theme_constant_override("separation", ICON_GAP)
	_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_icon_row)


func _rebuild_icons() -> void:
	for child in _icon_row.get_children():
		child.queue_free()
	var element_data: Dictionary = MoveData.ELEMENTS[_player.move_slots.element]
	_element_label.text = element_data.name
	for slot in MoveData.SLOTS:
		var icon := CooldownIcon.new()
		icon.setup(_player.move_slots.get_move(slot), element_data.color)
		_icon_row.add_child(icon)


## Agni Kai: the opponent's HP bar in the top-right corner.
func show_opponent(opponent: Actor, element: StringName) -> void:
	var info: Dictionary = MoveData.ELEMENTS[element]
	var bar := HpBar.new()
	bar.title = "Rival (%s)" % info.name
	bar.fill_color = (info.color as Color).darkened(0.1)
	bar.position.y = MARGIN
	bar.position.x = get_viewport().get_visible_rect().size.x - HpBar.BAR_SIZE.x - MARGIN
	add_child(bar)
	bar.track(opponent.health)
	_rounds = Label.new()
	_rounds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rounds.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE,
			int(MARGIN))
	_rounds.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rounds.add_theme_font_size_override("font_size", 20)
	add_child(_rounds)


## Round pips: filled = round won.
func set_rounds(player_wins: int, opponent_wins: int, to_win: int) -> void:
	if _rounds == null:
		return
	var pips := func(n: int) -> String:
		return "●".repeat(n) + "○".repeat(to_win - n)
	_rounds.text = "You %s   vs   %s Rival" % [pips.call(player_wins), pips.call(opponent_wins)]
