class_name Hitbox
extends Area2D
## A short-lived damaging area. Hits each enemy-team Hurtbox at most once.
## Add CollisionShape2D children before adding it to the tree.

const DEBUG_COLOR := Color(1.0, 0.25, 0.2)

var team: int = Teams.NEUTRAL
var damage: int = 0
var knockback: float = 0.0
## Push direction. Ignored when radial is true.
var direction: Vector2 = Vector2.ZERO
## If true, pushes each target away from the hitbox centre (for 360 degree moves).
var radial: bool = false
var source: Node2D = null
var element: StringName = &""
var is_projectile: bool = false
var effects: Array[Dictionary] = []
## Seconds until the hitbox frees itself. 0 = lives until freed by its owner.
var lifetime: float = 0.1
## Draw even when the F1 hitbox view is off (placeholder visuals).
var always_visible: bool = false

var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.HURTBOXES
	monitorable = false
	area_entered.connect(_on_area_entered)
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())
	if lifetime > 0.0:
		get_tree().create_timer(lifetime, false, true).timeout.connect(queue_free)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.team == team or hurtbox in _already_hit:
		return
	_already_hit.append(hurtbox)
	hurtbox.receive(_make_info(hurtbox))


func _make_info(target: Hurtbox) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = damage
	info.knockback = knockback
	info.source = source
	info.origin = global_position
	info.team = team
	info.element = element
	info.is_projectile = is_projectile
	info.effects = effects
	if radial:
		info.direction = (target.global_position - global_position).normalized()
	else:
		info.direction = direction.normalized()
	return info


func _draw() -> void:
	if always_visible or Debug.show_hitboxes:
		DebugDraw.draw_shapes(self, DEBUG_COLOR)
