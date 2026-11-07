class_name Swordsman
extends Enemy
## Melee non-bender: chases the player, telegraphs, then swings a 90 degree arc.

const COLOR := Color(0.72, 0.28, 0.25)
const TELEGRAPH_COLOR := Color(1.0, 0.2, 0.2)
const SWING_COLOR := Color(0.9, 0.9, 0.95, 0.7)
const SWING_HIT_TIME: float = 0.1
const SWING_FX_TIME: float = 0.15
const ARC_POINTS: int = 10


func _ready() -> void:
	stats = EnemyStats.SWORDSMAN
	body_color = COLOR
	super._ready()


func _attack_distance(target: Player) -> float:
	return float(stats.reach) + target.body_radius - 6.0


func _desired_velocity(target: Player) -> Vector2:
	var dist := position.distance_to(target.position)
	if dist <= _attack_distance(target) * 0.8:
		return Vector2.ZERO
	return facing * float(stats.speed)


func _wants_to_attack(target: Player) -> bool:
	return position.distance_to(target.position) <= _attack_distance(target)


func _release_attack() -> void:
	var points := _sector(float(stats.reach))
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var col := CollisionShape2D.new()
	col.shape = shape
	var hb := Hitbox.new()
	hb.team = team
	hb.source = self
	hb.element = element
	hb.damage = stats.damage
	hb.knockback = stats.knockback
	hb.radial = true
	hb.lifetime = SWING_HIT_TIME
	hb.rotation = facing.angle()
	hb.add_child(col)
	add_child(hb)
	FadingShape.spawn(self, points, SWING_COLOR, SWING_FX_TIME, Vector2.ZERO, facing.angle())


## Pie slice pointing along +x, in local space.
func _sector(radius: float) -> PackedVector2Array:
	var half := deg_to_rad(float(stats.arc) / 2.0)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in ARC_POINTS + 1:
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / ARC_POINTS)) * radius)
	return pts


func _draw_telegraph(progress: float) -> void:
	draw_set_transform(Vector2.ZERO, facing.angle())
	var outline := _sector(float(stats.reach))
	if progress > 0.05:
		draw_colored_polygon(_sector(float(stats.reach) * progress), Color(TELEGRAPH_COLOR, 0.25))
	outline.append(Vector2.ZERO)
	draw_polyline(outline, Color(TELEGRAPH_COLOR, 0.8), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0)
