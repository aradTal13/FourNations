class_name Player
extends Actor
## Top-down player: instant 8-way movement, faces the last movement direction.

const BODY_COLOR := Color(0.85, 0.35, 0.2)
const FACING_COLOR := Color(1, 1, 1)

## Unit vector, always one of 8 directions. Moves aim along this.
var facing: Vector2 = Vector2.DOWN
## Moves lower this during windups (see PlayerStats.WINDUP_SPEED_MULT).
var speed_multiplier: float = 1.0

@onready var move_slots: MoveSlots = $MoveSlots


func _ready() -> void:
	add_to_group(&"player")
	team = Teams.PLAYER
	body_radius = PlayerStats.BODY_RADIUS
	knockback_scale = PlayerStats.KNOCKBACK_SCALE
	super._ready()
	health.setup(PlayerStats.MAX_HP)


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir != Vector2.ZERO:
		var new_facing := _snap_to_8(input_dir)
		if new_facing != facing:
			facing = new_facing
			queue_redraw()
	velocity = input_dir * PlayerStats.MOVE_SPEED * speed_multiplier + knockback_velocity
	move_and_slide()
	decay_knockback(delta)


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
