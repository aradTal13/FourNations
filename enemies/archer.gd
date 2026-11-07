class_name Archer
extends Enemy
## Ranged non-bender: keeps a set distance, strafes, telegraphs with an aim line,
## then fires an arrow (a Projectile, so Defense moves can block or reflect it).

const COLOR := Color(0.35, 0.6, 0.35)
const TELEGRAPH_COLOR := Color(1.0, 0.25, 0.2)
const ARROW_COLOR := Color(0.9, 0.85, 0.7)
const AIM_LINE_LENGTH: float = 220.0

var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0


func _ready() -> void:
	stats = EnemyStats.ARCHER
	body_color = COLOR
	visual = &"archer"
	super._ready()
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0


func _desired_velocity(target: Player) -> Vector2:
	_strafe_timer -= get_physics_process_delta_time()
	if _strafe_timer <= 0.0 or get_slide_collision_count() > 0:
		_strafe_timer = stats.strafe_switch
		_strafe_sign = -_strafe_sign
	var dist := position.distance_to(target.position)
	var dir := position.direction_to(target.position)
	if dist > float(stats.max_distance):
		return dir * float(stats.speed)
	if dist < float(stats.min_distance):
		return -dir * float(stats.speed)
	return dir.orthogonal() * _strafe_sign * float(stats.speed) * float(stats.strafe_mult)


func _wants_to_attack(target: Player) -> bool:
	return position.distance_to(target.position) <= float(stats.range) - 40.0


func _release_attack() -> void:
	var p := Projectile.new()
	p.team = team
	p.source = self
	p.element = element
	p.damage = scaled_damage()
	p.knockback = stats.knockback
	p.direction = facing
	p.speed = stats.arrow_speed
	p.max_distance = stats.range
	p.radius = stats.arrow_radius
	p.color = ARROW_COLOR
	p.visual = art().get("arrow", {})
	p.impact = art().get("arrow_break", {})
	p.position = position + facing * (body_radius + p.radius + 2.0)
	get_parent().add_child(p)


func _draw_telegraph(progress: float) -> void:
	var end := facing * AIM_LINE_LENGTH
	draw_line(Vector2.ZERO, end, Color(TELEGRAPH_COLOR, 0.15), 2.0)
	draw_line(Vector2.ZERO, end * progress, Color(TELEGRAPH_COLOR, 0.8), 2.0)
