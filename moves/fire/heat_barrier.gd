extends Move
## Fire / Defense: Heat Barrier. A sheet of fire in front of the player for a short time.
## Destroys enemy projectiles that touch it, blocks hits from the front only, and
## burns melee attackers it blocks. Hits from behind go through.

const COLOR := Color(1.0, 0.35, 0.1, 0.75)

var _dir: Vector2 = Vector2.RIGHT
var _sheet: Area2D
var _visual: Polygon2D


func _perform() -> void:
	_dir = caster.facing  # locked for the whole barrier

	var shape := RectangleShape2D.new()
	shape.size = Vector2(data.thickness, data.width)
	var col := CollisionShape2D.new()
	col.shape = shape

	_sheet = Area2D.new()
	_sheet.collision_layer = 0
	_sheet.collision_mask = PhysicsLayers.PROJECTILES
	_sheet.monitorable = false
	_sheet.position = _dir * float(data.distance)
	_sheet.rotation = _dir.angle()
	_sheet.add_child(col)
	_sheet.area_entered.connect(_on_sheet_area_entered)

	var half := shape.size / 2.0
	_visual = Polygon2D.new()
	_visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y * 0.8),
		Vector2(half.x, half.y * 0.8), Vector2(-half.x, half.y)])
	_visual.color = COLOR
	_sheet.add_child(_visual)

	caster.add_child(_sheet)
	caster.hurtbox.block_check = _blocks


func _active_process(_delta: float) -> void:
	if is_instance_valid(_visual):
		_visual.color.a = COLOR.a * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.03))


func _on_finish() -> void:
	if is_instance_valid(_sheet):
		_sheet.queue_free()
	caster.hurtbox.block_check = Callable()


func _on_sheet_area_entered(area: Area2D) -> void:
	var projectile := area as Projectile
	if projectile != null and projectile.team != caster.team:
		projectile.destroy()


## Hurtbox block check: true = blocked.
func _blocks(info: DamageInfo) -> bool:
	var min_dot := cos(deg_to_rad(float(data.block_arc) / 2.0))
	var from_front := info.direction.dot(_dir) <= -min_dot
	if not from_front:
		return false
	if not info.is_projectile:
		_burn_attacker(info.source as Actor)
	return true


func _burn_attacker(attacker: Actor) -> void:
	if attacker == null or attacker.is_dead():
		return
	var info := DamageInfo.new()
	info.amount = data.attacker_burn_damage
	info.direction = caster.position.direction_to(attacker.position)
	info.source = caster
	info.team = caster.team
	info.element = caster.element
	attacker.hurtbox.receive.call_deferred(info)
