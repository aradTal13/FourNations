class_name StoneWall
extends StaticBody2D
## A solid slab of rock raised by the Stone Wall move. Blocks movement and
## projectiles (it is on the WORLD layer), and has its own HP via a player-team
## Hurtbox so enemy attacks wear it down. Emits `broken` at 0 HP.

signal broken

const GROUP := &"stone_wall"
const COLOR := Color(0.55, 0.43, 0.3)
const EDGE_COLOR := Color(0.3, 0.22, 0.15)
const CRACK_COLOR := Color(0.2, 0.15, 0.1, 0.8)
## The hurtbox is a bit bigger than the body so arrows touch it before the body.
const HURTBOX_MARGIN: float = 8.0
const PLACE_SHOVE_TIME: float = 0.1
const CRUMBLE_TIME: float = 0.2

var size: Vector2 = Vector2(16, 90)   # x = thickness (along facing), y = width
var max_hp: int = 40
var team: int = Teams.PLAYER
var shove_knockback: float = 250.0

var health: Health
var hurtbox: Hurtbox
var _gone: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0

	var body_shape := RectangleShape2D.new()
	body_shape.size = size
	var body_col := CollisionShape2D.new()
	body_col.shape = body_shape
	add_child(body_col)

	health = Health.new()
	add_child(health)
	health.setup(max_hp)
	health.changed.connect(func(_hp: int, _max: int) -> void: queue_redraw())
	health.died.connect(_on_died)

	var hurt_shape := RectangleShape2D.new()
	hurt_shape.size = size + Vector2.ONE * HURTBOX_MARGIN * 2.0
	var hurt_col := CollisionShape2D.new()
	hurt_col.shape = hurt_shape
	hurtbox = Hurtbox.new()
	hurtbox.add_child(hurt_col)
	add_child(hurtbox)
	hurtbox.team = team
	hurtbox.hit.connect(_on_hit)

	_shove_overlapping()


## Two end points of the wall's centre line, in world space (for line-of-attack checks).
func segment() -> PackedVector2Array:
	var along := Vector2.DOWN.rotated(global_rotation) * size.y / 2.0
	return PackedVector2Array([global_position - along, global_position + along])


func is_standing() -> bool:
	return not _gone


func crumble() -> void:
	if _gone:
		return
	_gone = true
	remove_from_group(GROUP)  # a crumbling wall no longer counts as a wall
	set_deferred("collision_layer", 0)
	hurtbox.set_deferred("monitorable", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, CRUMBLE_TIME)
	tween.tween_callback(queue_free)


func _on_hit(info: DamageInfo) -> void:
	if _gone:
		return
	health.take_damage(info.amount)
	DamageNumber.spawn(self, info.amount, Color(0.8, 0.75, 0.65))


func _on_died() -> void:
	broken.emit()
	crumble()


## Pushes enemies that were standing where the wall appears (no damage).
func _shove_overlapping() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size + Vector2(24, 24)
	var col := CollisionShape2D.new()
	col.shape = shape
	var hb := Hitbox.new()
	hb.team = team
	hb.damage = 0
	hb.knockback = shove_knockback
	hb.radial = true
	hb.lifetime = PLACE_SHOVE_TIME
	hb.add_child(col)
	add_child(hb)


func _draw() -> void:
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, COLOR)
	draw_rect(rect, EDGE_COLOR, false, 2.0)
	# Cracks appear as the wall loses HP.
	var damage_frac := 1.0 - float(health.hp) / float(health.max_hp)
	var cracks := int(damage_frac * 4.0 + 0.5)
	for i in cracks:
		var y := lerpf(-size.y / 2.0 + 10.0, size.y / 2.0 - 10.0, (i + 0.5) / 4.0)
		draw_line(Vector2(-size.x / 2.0, y - 4.0), Vector2(size.x / 2.0, y + 5.0), CRACK_COLOR, 2.0)
