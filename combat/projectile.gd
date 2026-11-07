class_name Projectile
extends Hitbox
## A moving hitbox. Stops at walls, after max_distance, or on its first hit
## (unless pierce). Defense moves can destroy() or reflect() it.
## Set the fields, then add it to the arena (not to the shooter).

const PUFF_TIME: float = 0.15

var speed: float = 300.0
var max_distance: float = 300.0
var radius: float = 6.0
var color: Color = Color.WHITE
var pierce: bool = false
## Art from data/visuals.gd: a looping sprite while flying and a one-shot on impact.
## Empty = the old placeholder circle and puff.
var visual: Dictionary = {}
var impact: Dictionary = {}

var _sprite: VfxSprite

var _travelled: float = 0.0
var _dead: bool = false


func _ready() -> void:
	lifetime = 0.0
	is_projectile = true
	var shape := CircleShape2D.new()
	shape.radius = radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	super._ready()
	collision_layer = PhysicsLayers.PROJECTILES
	collision_mask = PhysicsLayers.HURTBOXES | PhysicsLayers.WORLD
	monitorable = true  # so Defense areas can see it
	if not visual.is_empty():
		_sprite = VfxSprite.spawn(self, visual, Vector2.ZERO, direction.angle())
	body_entered.connect(func(_body: Node2D) -> void: destroy())


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var step := direction.normalized() * speed * delta
	position += step
	_travelled += step.length()
	if _travelled >= max_distance:
		destroy()


func _on_area_entered(area: Area2D) -> void:
	if _dead:
		return
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.team == team or hurtbox in _already_hit:
		return
	super._on_area_entered(area)
	if not pierce:
		destroy()


func destroy() -> void:
	if _dead:
		return
	_dead = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if not impact.is_empty():
		VfxSprite.spawn(get_parent(), impact, position, direction.angle())
	else:
		var puff := PackedVector2Array()
		for i in 8:
			puff.append(Vector2.from_angle(TAU * i / 8.0) * radius * 1.8)
		FadingShape.spawn(get_parent(), puff, Color(color, 0.6), PUFF_TIME, position)
	queue_free()


## Sends the projectile back, now on new_team (Water's Redirect). Aims at aim_at if
## given (e.g. the archer who fired it), otherwise straight back the way it came.
func reflect(new_team: int, new_source: Node2D, aim_at: Node2D = null,
		damage_mult: float = 1.0) -> void:
	var new_direction := -direction
	if aim_at != null and is_instance_valid(aim_at):
		new_direction = global_position.direction_to(aim_at.global_position)
	redirect(new_team, new_source, new_direction, damage_mult)


## Sends the projectile off in new_direction, now on new_team, with full range again
## (Water's Redirect, Air Bubble's deflect).
func redirect(new_team: int, new_source: Node2D, new_direction: Vector2,
		damage_mult: float = 1.0) -> void:
	team = new_team
	source = new_source
	direction = new_direction.normalized()
	damage = roundi(damage * damage_mult)
	_travelled = 0.0
	_already_hit.clear()
	if is_instance_valid(_sprite):
		_sprite.aim(direction.angle())
	queue_redraw()


func _draw() -> void:
	if visual.is_empty():
		var back := -direction.normalized() * radius * 2.5
		draw_line(Vector2.ZERO, back, Color(color, 0.45), radius * 1.2)
		draw_circle(Vector2.ZERO, radius, color)
	if Debug.show_hitboxes:
		DebugDraw.draw_shapes(self, DEBUG_COLOR)
