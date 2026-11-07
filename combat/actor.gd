class_name Actor
extends CharacterBody2D
## Shared base for the player, dummies and enemies: health, hurtbox, knockback.
## Scene needs children: CollisionShape2D (circle), Health, Hurtbox/CollisionShape2D (circle).
## Subclasses set team, body_radius, knockback_scale BEFORE calling super._ready().

signal damaged(info: DamageInfo)
signal died

## Every Actor joins this group (used to find nearby enemies).
const GROUP := &"actors"

var team: int = Teams.ENEMY
## Element this actor bends. &"" = non-bender. Bender enemies come later.
var element: StringName = &""
var body_radius: float = 14.0
## Unit vector the actor faces. Moves and attacks aim along it; Defense blocks from it.
var facing: Vector2 = Vector2.DOWN
## 1.0 = normal, 0.5 = half knockback, 0.0 = immovable.
var knockback_scale: float = 1.0
var knockback_velocity: Vector2 = Vector2.ZERO
## Incoming damage is multiplied by this (Earth's stone skin: 0.75). Minimum 1 per hit.
var damage_taken_mult: float = 1.0
## Benders' moves lower this during windups (see MoveSlots / PlayerStats.WINDUP_SPEED_MULT).
var speed_multiplier: float = 1.0

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
var status: StatusEffects


func _ready() -> void:
	collision_layer = PhysicsLayers.BODIES
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.BODIES
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	($CollisionShape2D.shape as CircleShape2D).radius = body_radius
	(hurtbox.get_node("CollisionShape2D").shape as CircleShape2D).radius = body_radius
	hurtbox.team = team
	add_to_group(GROUP)
	hurtbox.hit.connect(_on_hurtbox_hit)
	health.died.connect(_on_health_died)
	status = StatusEffects.new()
	status.name = "Status"
	add_child(status)


func is_dead() -> bool:
	return health.is_dead()


func _on_hurtbox_hit(info: DamageInfo) -> void:
	if is_dead():
		return
	info.amount = _scaled_damage(info.amount)
	health.take_damage(info.amount)
	knockback_velocity += info.direction * info.knockback * knockback_scale
	if info.amount > 0:
		DamageNumber.spawn(self, info.amount)
		VfxSprite.spawn(get_parent(), Visuals.FX.hit_spark,
				position + Vector2(randf_range(-6.0, 6.0), randf_range(-14.0, 2.0)))
	for effect in info.effects:
		if not is_dead():
			status.apply(effect)
	damaged.emit(info)


## Damage from burns and similar: no knockback, no hit flash.
func take_status_damage(amount: int, tint: Color) -> void:
	if is_dead() or amount <= 0:
		return
	amount = _scaled_damage(amount)
	health.take_damage(amount)
	DamageNumber.spawn(self, amount, tint)


func _scaled_damage(amount: int) -> int:
	if amount <= 0 or is_equal_approx(damage_taken_mult, 1.0):
		return amount
	return maxi(1, roundi(amount * damage_taken_mult))


func _on_health_died() -> void:
	status.clear()
	died.emit()


## Nearest of the 8 directions (benders face in 8 directions, like the player).
static func snap_to_8(dir: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(dir.angle(), PI / 4.0))


## Call every physics frame from the subclass.
func decay_knockback(delta: float) -> void:
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO,
			CombatStats.KNOCKBACK_FRICTION * delta)
