class_name TrainingDummy
extends Actor
## Stationary target. Takes hits and knockback, drifts home, respawns when destroyed.
## Art: a straw dummy (row by attack kind, column 1 = leaning back on a hit).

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

const DUMMY_ROWS := {&"": 0, &"shoot": 1, &"swing": 2}
const DUMMY_FRAME := Vector2i(32, 48)
const DUMMY_PIVOT := Vector2(16, 44)

var _home: Vector2
var _flash_left: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	team = Teams.ENEMY
	body_radius = EnemyStats.DUMMY.radius
	knockback_scale = EnemyStats.DUMMY.knockback_scale
	VfxSprite.spawn(self, Visuals.FX.shadow, Vector2(0, Visuals.FEET_Y))
	_sprite = Sprite2D.new()
	_sprite.texture = load(Visuals.ARENA.dummy)
	_sprite.hframes = 2
	_sprite.vframes = 3
	_sprite.offset = Vector2(DUMMY_FRAME) / 2.0 - DUMMY_PIVOT + Vector2(0, Visuals.FEET_Y)
	var mat := ShaderMaterial.new()
	mat.shader = CharacterSprite.SHADER
	_sprite.material = mat
	add_child(_sprite)
	super._ready()
	health.setup(EnemyStats.DUMMY.hp)
	var bar := HpOverlay.new()
	bar.health = health
	bar.bar_size = BAR_SIZE
	add_child(bar)
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())
	_show_frame()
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
			_show_frame()
	if knockback_velocity == Vector2.ZERO:
		velocity = position.direction_to(_home) * minf(EnemyStats.DUMMY.return_speed,
				position.distance_to(_home) / delta)
	else:
		velocity = knockback_velocity
	move_and_slide()
	decay_knockback(delta)


func _on_damaged(_info: DamageInfo) -> void:
	_flash_left = HIT_FLASH_TIME
	_show_frame()


func _show_frame() -> void:
	var hit := _flash_left > 0.0
	_sprite.frame = int(DUMMY_ROWS.get(attack, 0)) * 2 + (1 if hit else 0)
	(_sprite.material as ShaderMaterial).set_shader_parameter(&"flash", 0.8 if hit else 0.0)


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
	if not Debug.show_hitboxes:
		return
	var color: Color = ATTACKER_COLORS.get(attack, BODY_COLOR)
	draw_arc(Vector2.ZERO, body_radius, 0.0, TAU, 32, color, 2.0)
