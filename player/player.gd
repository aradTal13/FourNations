class_name Player
extends Actor
## Top-down player: instant 8-way movement, faces the last movement direction.
## The body is a BenderBody (art in data/visuals.gd); the old circle and facing
## marker only show with the F1 hitbox view.

const BODY_COLOR := Color(0.85, 0.35, 0.2)
const FACING_COLOR := Color(1, 1, 1)

# facing (inherited from Actor) is always one of 8 directions for the player.
## Off during countdowns and between rounds: no walking, no moves.
var input_enabled: bool = true

var _body: BenderBody
var _moving: bool = false

@onready var move_slots: MoveSlots = $MoveSlots


func _ready() -> void:
	add_to_group(&"player")
	team = Teams.PLAYER
	body_radius = PlayerStats.BODY_RADIUS
	knockback_scale = PlayerStats.KNOCKBACK_SCALE
	VfxSprite.spawn(self, Visuals.FX.shadow, Vector2(0, Visuals.FEET_Y))
	_body = BenderBody.new()
	add_child(_body)
	super._ready()
	health.setup(PlayerStats.MAX_HP)
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())
	move_slots.element_changed.connect(func(_id: StringName) -> void: _on_element_changed())
	_body.attach(self, move_slots, Visuals.PLAYER.sheets)
	_on_element_changed()


## Element passives come from data/moves.gd (e.g. Earth's damage_taken_mult).
func _on_element_changed() -> void:
	var info: Dictionary = MoveData.ELEMENTS.get(move_slots.element, {})
	damage_taken_mult = info.get("damage_taken_mult", 1.0)
	queue_redraw()


## Turns walking and move input on or off.
func set_controls(on: bool) -> void:
	input_enabled = on
	move_slots.reads_input = on


## Back to full health, standing, all moves ready (Agni Kai rounds).
func reset_for_round(pos: Vector2, face: Vector2) -> void:
	position = pos
	facing = face
	knockback_velocity = Vector2.ZERO
	status.clear()
	move_slots.reset_all()
	health.reset()
	_body.reset()


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if status.is_stunned() or not input_enabled or is_dead():
		input_dir = Vector2.ZERO
	if input_dir != Vector2.ZERO:
		var new_facing := snap_to_8(input_dir)
		if new_facing != facing:
			facing = new_facing
			queue_redraw()
	_moving = input_dir != Vector2.ZERO
	velocity = input_dir * PlayerStats.MOVE_SPEED * speed_multiplier * status.speed_mult() \
			+ knockback_velocity
	move_and_slide()
	decay_knockback(delta)
	_body.update_body(delta, _moving)


func _draw() -> void:
	if not Debug.show_hitboxes:
		return
	var r := PlayerStats.BODY_RADIUS
	var color: Color = MoveData.ELEMENTS.get(move_slots.element, {}).get("color", BODY_COLOR)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, color, 2.0)
	# Facing marker: a small triangle just outside the body.
	var tip := facing * (r + 10.0)
	var side := facing.orthogonal() * 6.0
	var base := facing * (r + 2.0)
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), FACING_COLOR)
