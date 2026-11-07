class_name DamageNumber
extends Node2D
## Floating number that rises and fades, then frees itself.

const FONT_SIZE: int = 16
const WIDTH: float = 60.0

var text: String = ""
var color: Color = Color.WHITE


static func spawn(at: Node2D, amount: int, tint: Color = Color.WHITE) -> void:
	spawn_text(at, str(amount), tint)


## Any short text, e.g. "+5" for a heal.
static func spawn_text(at: Node2D, p_text: String, tint: Color = Color.WHITE) -> void:
	var parent := at.get_parent()
	if parent == null:
		return
	var n := DamageNumber.new()
	n.text = p_text
	n.color = tint
	n.z_index = 10
	parent.add_child(n)
	n.global_position = at.global_position + Vector2(randf_range(-8.0, 8.0), -24.0)


func _ready() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - CombatStats.DAMAGE_NUMBER_RISE,
			CombatStats.DAMAGE_NUMBER_TIME)
	tween.tween_property(self, "modulate:a", 0.0, CombatStats.DAMAGE_NUMBER_TIME) \
			.set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var pos := Vector2(-WIDTH / 2.0, 0.0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, FONT_SIZE, 4,
			Color.BLACK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, FONT_SIZE, color)
