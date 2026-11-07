class_name TrainingDummy
extends Actor
## Stationary target. Takes hits and knockback, drifts home, respawns when destroyed.

const BODY_COLOR := Color(0.6, 0.45, 0.3)
const ATTACKER_COLORS := {
	&"shoot": Color(0.35, 0.5, 0.7),
	&"swing": Color(0.7, 0.3, 0.3),
}
const HIT_FLASH_COLOR := Color(1, 1, 1)
const HIT_FLASH_TIME: float = 0.08
const BAR_SIZE := Vector2(32, 4)

## &"" = passive, &"shoot" or &"swing" = attacks the player (see DummyAttacker).
@export var attack: StringName = &""

var _home: Vector2
var _flash_left: float = 0.0


func _ready() -> void:
	team = Teams.ENEMY
	body_radius = EnemyStats.DUMMY.radius
	knockback_scale = EnemyStats.DUMMY.knockback_scale
	super._ready()
	health.setup(EnemyStats.DUMMY.hp)
	health.changed.connect(func(_hp: int, _max: int) -> void: queue_redraw())
	damaged.connect(_on_damaged)
	died.connect(_on_died)
	_home = position
	if attack != &"":
		var attacker := DummyAttacker.new()
		attacker.kind = attack
		add_child(attacker)


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			queue_redraw()
	if knockback_velocity == Vector2.ZERO:
		velocity = position.direction_to(_home) * minf(EnemyStats.DUMMY.return_speed,
				position.distance_to(_home) / delta)
	else:
		velocity = knockback_velocity
	move_and_slide()
	decay_knockback(delta)


func _on_damaged(_info: DamageInfo) -> void:
	_flash_left = HIT_FLASH_TIME
	queue_redraw()


func _on_died() -> void:
	_set_active(false)
	await get_tree().create_timer(EnemyStats.DUMMY.respawn_time, false).timeout
	position = _home
	knockback_velocity = Vector2.ZERO
	health.reset()
	_set_active(true)


func _set_active(active: bool) -> void:
	visible = active
	$CollisionShape2D.set_deferred("disabled", not active)
	hurtbox.set_deferred("monitorable", active)
	set_physics_process(active)


func _draw() -> void:
	var color: Color = ATTACKER_COLORS.get(attack, BODY_COLOR)
	if _flash_left > 0.0:
		color = HIT_FLASH_COLOR
	draw_circle(Vector2.ZERO, body_radius, color)
	draw_arc(Vector2.ZERO, body_radius, 0.0, TAU, 32, Color(0, 0, 0, 0.5), 2.0)
	# HP bar above the dummy.
	var top_left := Vector2(-BAR_SIZE.x / 2.0, -body_radius - 10.0)
	draw_rect(Rect2(top_left, BAR_SIZE), Color(0, 0, 0, 0.6))
	var frac := float(health.hp) / float(health.max_hp)
	draw_rect(Rect2(top_left, Vector2(BAR_SIZE.x * frac, BAR_SIZE.y)), Color(0.9, 0.2, 0.2))
