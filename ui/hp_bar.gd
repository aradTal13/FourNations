class_name HpBar
extends Control
## Player HP bar with "HP x / y" text.

const BAR_SIZE := Vector2(240, 18)
const BACK_COLOR := Color(0, 0, 0, 0.6)
const FILL_COLOR := Color(0.85, 0.2, 0.2)
const FONT_SIZE: int = 13

var hp: int = 1
var max_hp: int = 1


func _ready() -> void:
	custom_minimum_size = BAR_SIZE


func track(health: Health) -> void:
	health.changed.connect(_on_changed)
	_on_changed(health.hp, health.max_hp)


func _on_changed(new_hp: int, new_max: int) -> void:
	hp = new_hp
	max_hp = maxi(new_max, 1)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, BAR_SIZE), BACK_COLOR)
	var frac := float(hp) / float(max_hp)
	draw_rect(Rect2(Vector2.ZERO, Vector2(BAR_SIZE.x * frac, BAR_SIZE.y)), FILL_COLOR)
	draw_string(ThemeDB.fallback_font, Vector2(0, BAR_SIZE.y - 4.0), "HP %d / %d" % [hp, max_hp],
			HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, FONT_SIZE, Color.WHITE)
