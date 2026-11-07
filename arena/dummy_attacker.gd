class_name DummyAttacker
extends Node2D
## Test-arena only: makes a TrainingDummy attack the player on a timer, with a
## clear telegraph first, so Defense timing can be practised.
##   &"shoot": aim line, then a projectile (blockable like an arrow)
##   &"swing": growing red circle, then a hit all around the dummy (melee)

const TELEGRAPH_COLOR := Color(1.0, 0.2, 0.2, 0.8)
const SHOT_COLOR := Color(0.85, 0.85, 0.9)
const SWING_HIT_TIME: float = 0.1

var kind: StringName = &"shoot"

var _cooldown: float = 1.0
var _windup_left: float = 0.0
var _aim: Vector2 = Vector2.RIGHT

@onready var dummy: TrainingDummy = get_parent()


func _stats() -> Dictionary:
	return EnemyStats.TEST_SHOOTER if kind == &"shoot" else EnemyStats.TEST_SWINGER


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if dummy.is_dead() or player == null or player.is_dead():
		_windup_left = 0.0
		queue_redraw()
		return
	var stats := _stats()
	if _windup_left > 0.0:
		_windup_left -= delta
		queue_redraw()
		if _windup_left <= 0.0:
			_release()
		return
	_cooldown -= delta
	if _cooldown <= 0.0 and _in_range(player, stats):
		_cooldown = stats.interval
		_windup_left = stats.windup
		_aim = dummy.global_position.direction_to(player.global_position)  # locked: dodgeable


func _in_range(player: Player, stats: Dictionary) -> bool:
	var dist := dummy.global_position.distance_to(player.global_position)
	if kind == &"shoot":
		return dist <= float(stats.aggro_range)
	return dist <= float(stats.radius) + player.body_radius + 40.0


func _release() -> void:
	var stats := _stats()
	if kind == &"shoot":
		var p := Projectile.new()
		p.team = dummy.team
		p.source = dummy
		p.damage = stats.damage
		p.knockback = stats.knockback
		p.direction = _aim
		p.speed = stats.speed
		p.max_distance = stats.range
		p.radius = stats.radius
		p.color = SHOT_COLOR
		p.visual = Visuals.ENEMIES.archer.arrow
		p.impact = Visuals.ENEMIES.archer.arrow_break
		p.position = dummy.position + _aim * (dummy.body_radius + p.radius + 2.0)
		dummy.get_parent().add_child(p)
	else:
		var shape := CircleShape2D.new()
		shape.radius = stats.radius
		var col := CollisionShape2D.new()
		col.shape = shape
		var hb := Hitbox.new()
		hb.team = dummy.team
		hb.source = dummy
		hb.damage = stats.damage
		hb.knockback = stats.knockback
		hb.radial = true
		hb.lifetime = SWING_HIT_TIME
		hb.always_visible = true
		hb.add_child(col)
		dummy.add_child(hb)


func _draw() -> void:
	if _windup_left <= 0.0:
		return
	var stats := _stats()
	var progress := 1.0 - _windup_left / float(stats.windup)
	if kind == &"shoot":
		draw_line(Vector2.ZERO, _aim * 160.0, Color(TELEGRAPH_COLOR, 0.3 + 0.5 * progress), 2.0)
	else:
		var r: float = stats.radius
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, TELEGRAPH_COLOR, 2.0)
		draw_circle(Vector2.ZERO, r * progress, Color(TELEGRAPH_COLOR, 0.25))
