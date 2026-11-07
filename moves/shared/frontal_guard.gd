class_name FrontalGuard
extends Move
## Shared Defense shape: a sheet in front of the caster for active_time, aimed where
## the caster faced when it started (locked). Enemy projectiles that touch the sheet
## and hits from inside block_arc are handed to the subclass; other hits go through.
## Data keys: active_time, distance, width, thickness, block_arc (degrees; 360 = all round).
## Subclasses override the _on_* hooks (Heat Barrier, Redirect), and can replace the
## shape entirely (Air Bubble is a 360 degree bubble).
## Art: "sheet" (looping, while up) and optional "end" (one-shot when it drops) in
## data/visuals.gd. Without art, a flickering polygon in _sheet_color() is drawn.

const FLICKER_SPEED: float = 0.03

var _dir: Vector2 = Vector2.RIGHT
var _sheet: Area2D
var _visual: Polygon2D
var _art_sprite: VfxSprite


func _sheet_color() -> Color:
	return Color.WHITE


## Extra collision layers the sheet should see (e.g. HURTBOXES to push enemies).
func _extra_sheet_mask() -> int:
	return 0


## Collision shape of the sheet (local space, facing +x). Default: a flat slab.
func _sheet_shape() -> Shape2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(data.thickness, data.width)
	return shape


## Outline of the sheet visual (local space, facing +x). Default: the slab, slightly tapered.
func _sheet_polygon() -> PackedVector2Array:
	var half := Vector2(data.thickness, data.width) / 2.0
	return PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y * 0.8),
		Vector2(half.x, half.y * 0.8), Vector2(-half.x, half.y)])


## The guard just went up.
func _on_guard_start() -> void:
	pass


## Every physics frame while the guard is up.
func _on_guard_process(_delta: float) -> void:
	pass


## An enemy projectile touched the sheet.
func _on_projectile(_projectile: Projectile) -> void:
	pass


## An enemy projectile reached the caster from the front without touching the sheet.
func _on_front_projectile_hit(_info: DamageInfo) -> void:
	pass


## A melee hit from the front (already blocked).
func _on_front_melee(_info: DamageInfo) -> void:
	pass


func _perform() -> void:
	_dir = caster.facing

	var col := CollisionShape2D.new()
	col.shape = _sheet_shape()

	_sheet = Area2D.new()
	_sheet.collision_layer = 0
	_sheet.collision_mask = PhysicsLayers.PROJECTILES | _extra_sheet_mask()
	_sheet.monitorable = false
	_sheet.position = _dir * float(data.get("distance", 0.0))
	_sheet.rotation = _dir.angle()
	_sheet.add_child(col)
	_sheet.area_entered.connect(_on_sheet_area_entered)

	var art := Visuals.move(caster.element, slot)
	if art.has("sheet"):
		_art_sprite = VfxSprite.spawn(_sheet, art.sheet)
		_art_sprite.aim(0.0)
		# Facing left: mirror instead of turning upside down (top light stays on top).
		_art_sprite.flip_v = cos(_dir.angle()) < -0.01 and not art.sheet.get("upright", false)
	else:
		_visual = Polygon2D.new()
		_visual.polygon = _sheet_polygon()
		_visual.color = _sheet_color()
		_sheet.add_child(_visual)

	caster.add_child(_sheet)
	caster.hurtbox.block_check = _blocks
	_on_guard_start()


func _active_process(delta: float) -> void:
	_on_guard_process(delta)
	var flicker := 0.75 + 0.25 * sin(Time.get_ticks_msec() * FLICKER_SPEED)
	if is_instance_valid(_visual):
		_visual.color.a = _sheet_color().a * flicker
	if is_instance_valid(_art_sprite):
		_art_sprite.modulate.a = 0.85 + 0.15 * flicker


func _on_finish() -> void:
	if is_instance_valid(_sheet):
		var end_art: Dictionary = Visuals.move(caster.element, slot).get("end", {})
		if not end_art.is_empty():
			VfxSprite.spawn(caster.get_parent(), end_art, _sheet.global_position, _dir.angle())
		_sheet.queue_free()
	caster.hurtbox.block_check = Callable()


func _on_sheet_area_entered(area: Area2D) -> void:
	var projectile := area as Projectile
	if projectile != null and projectile.team != caster.team:
		_on_projectile(projectile)


## Hurtbox block check: true = blocked.
func _blocks(info: DamageInfo) -> bool:
	var min_dot := cos(deg_to_rad(float(data.block_arc) / 2.0))
	if info.direction.dot(_dir) > -min_dot:
		return false  # outside the protected arc (with 360 nothing is outside)
	if info.is_projectile:
		_on_front_projectile_hit(info)
	else:
		_on_front_melee(info)
	return true


## Sends a no-damage push (and optional damage) back at a melee attacker.
func hit_back(attacker: Actor, amount: int, knockback: float) -> void:
	if attacker == null or attacker.is_dead():
		return
	var info := DamageInfo.new()
	info.amount = amount
	info.knockback = knockback
	info.direction = caster.global_position.direction_to(attacker.global_position)
	info.source = caster
	info.origin = caster.global_position
	info.team = caster.team
	info.element = caster.element
	attacker.hurtbox.receive.call_deferred(info)
