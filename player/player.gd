class_name Player
extends CharacterBody2D
## Top-down player: instant 8-way movement, faces the last movement direction.

const BODY_COLOR := Color(0.85, 0.35, 0.2)
const FACING_COLOR := Color(1, 1, 1)

## Unit vector, always one of 8 directions. Moves aim along this.
var facing: Vector2 = Vector2.DOWN
## Moves lower this during windups (see PlayerStats.WINDUP_SPEED_MULT).
var speed_multiplier: float = 1.0


func _ready() -> void:
	var shape := $CollisionShape2D.shape as CircleShape2D
	shape.radius = PlayerStats.BODY_RADIUS
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())


func _physics_process(_delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir != Vector2.ZERO:
		var new_facing := _snap_to_8(input_dir)
		if new_facing != facing:
			facing = new_facing
			queue_redraw()
	velocity = input_dir * PlayerStats.MOVE_SPEED * speed_multiplier
	move_and_slide()


func _snap_to_8(dir: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(dir.angle(), PI / 4.0))


func _draw() -> void:
	var r := PlayerStats.BODY_RADIUS
	draw_circle(Vector2.ZERO, r, BODY_COLOR)
	# Facing marker: a small triangle just outside the body.
	var tip := facing * (r + 10.0)
	var side := facing.orthogonal() * 6.0
	var base := facing * (r + 2.0)
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), FACING_COLOR)
	if Debug.show_hitboxes:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(0, 1, 0, 0.9), 1.0)
