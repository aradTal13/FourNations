extends Node
## TEMPORARY: a plain test strike on move_close so combat can be tested before
## the move system exists. Delete this node + script when Flame Jab lands (step 4).

var _ready_at: float = 0.0

@onready var player: Player = get_parent()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("move_close"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _ready_at or player.is_dead():
		return
	var d: Dictionary = MoveData.DEBUG_STRIKE
	_ready_at = now + float(d.cooldown)

	var shape := CircleShape2D.new()
	shape.radius = d.radius
	var col := CollisionShape2D.new()
	col.shape = shape

	var hb := Hitbox.new()
	hb.team = player.team
	hb.damage = d.damage
	hb.knockback = d.knockback
	hb.direction = player.facing
	hb.source = player
	hb.lifetime = d.lifetime
	hb.always_visible = true
	hb.position = player.facing * float(d.reach)
	hb.add_child(col)
	player.add_child(hb)
