class_name RingFx
extends Node2D
## Placeholder effect: a ring whose radius the owner changes; fade_out() removes it.

var radius: float = 10.0:
	set(value):
		radius = value
		queue_redraw()
var color: Color = Color.WHITE
var width: float = 6.0
## Radial crack lines drawn inside the ring (0 = none).
var spokes: int = 0


func fade_out(time: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, time)
	tween.tween_callback(queue_free)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(color, color.a * 0.15))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, color, width)
	for i in spokes:
		var dir := Vector2.from_angle(TAU * i / spokes + 0.3 * (i % 2))
		draw_line(dir * radius * 0.35, dir * radius * 0.9, Color(color, color.a * 0.7), 2.0)
