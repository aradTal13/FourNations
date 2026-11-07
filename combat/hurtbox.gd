class_name Hurtbox
extends Area2D
## The part of an actor that can be hit. Hitboxes call receive().

signal hit(info: DamageInfo)

const DEBUG_COLOR := Color(0.2, 1.0, 0.3)

var team: int = Teams.NEUTRAL
## Optional: (info: DamageInfo) -> bool. Returns true if the hit is blocked.
## Defense moves set this later.
var block_check: Callable


func _ready() -> void:
	collision_layer = PhysicsLayers.HURTBOXES
	collision_mask = 0
	monitoring = false
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())


## The Actor this hurtbox belongs to, or null (e.g. a Stone Wall).
func actor() -> Actor:
	return get_parent() as Actor


## Returns true if the hit landed, false if it was blocked.
func receive(info: DamageInfo) -> bool:
	if block_check.is_valid() and block_check.call(info):
		return false
	hit.emit(info)
	return true


func _draw() -> void:
	if Debug.show_hitboxes:
		DebugDraw.draw_shapes(self, DEBUG_COLOR)
