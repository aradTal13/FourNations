class_name HpOverlay
extends Node2D
## Small HP bar above an actor. Added after the body sprite so it draws on top.

const BACK_COLOR := Color(0, 0, 0, 0.6)
const FILL_COLOR := Color(0.9, 0.2, 0.2)

var health: Health
var bar_size: Vector2 = Vector2(30, 4)
## y of the bar's top edge, relative to the actor.
var top: float = -38.0


func _ready() -> void:
	z_index = 2
	health.changed.connect(func(_hp: int, _max: int) -> void: queue_redraw())


func _draw() -> void:
	var top_left := Vector2(-bar_size.x / 2.0, top)
	draw_rect(Rect2(top_left, bar_size), BACK_COLOR)
	var frac := float(health.hp) / float(maxi(health.max_hp, 1))
	draw_rect(Rect2(top_left, Vector2(bar_size.x * frac, bar_size.y)), FILL_COLOR)
