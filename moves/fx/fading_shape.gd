class_name FadingShape
extends Node2D
## Placeholder effect: a filled polygon that fades out and frees itself.

var points: PackedVector2Array
var color: Color = Color.WHITE
var lifetime: float = 0.15


## Adds the effect as a child of parent, with local position/rotation.
static func spawn(parent: Node, p_points: PackedVector2Array, p_color: Color,
		p_lifetime: float, p_position: Vector2 = Vector2.ZERO,
		p_rotation: float = 0.0) -> FadingShape:
	var fx := FadingShape.new()
	fx.points = p_points
	fx.color = p_color
	fx.lifetime = p_lifetime
	fx.position = p_position
	fx.rotation = p_rotation
	parent.add_child(fx)
	return fx


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, lifetime).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _draw() -> void:
	draw_colored_polygon(points, color)
