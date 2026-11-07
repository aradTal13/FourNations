class_name Enemy
extends Actor
## Shared enemy shell: faces the player, moves, telegraphs, attacks, recovers.
##   MOVE -> WINDUP (telegraph, aim locked) -> RECOVER -> MOVE
##   A hard hit during WINDUP -> STAGGER (attack cancelled).
## Subclasses set `stats`, `body_color` and `visual` (key in Visuals.ENEMIES) before
## super._ready() and override _desired_velocity(), _wants_to_attack(), _release_attack(),
## _draw_telegraph(). The body is a CharacterSprite; the telegraph is still drawn under it.

enum State { MOVE, WINDUP, RECOVER, STAGGER, DYING }

const HIT_FLASH_TIME: float = 0.08
const RELEASE_FLASH_TIME: float = 0.1   # body glows just before the attack lands
const RELEASE_FLASH_COLOR := Color(1.0, 0.95, 0.6)
const DEATH_FADE_TIME: float = 0.3
const DEATH_ANIM_TIME: float = 0.4    # body falls before it fades (visual only)
const STAGGER_FLASH: float = 0.35
const BAR_SIZE := Vector2(30, 4)

var stats: Dictionary = {}
var body_color: Color = Color.GRAY
## Key in Visuals.ENEMIES for this enemy's art.
var visual: StringName = &""
## Wave scaling, set by the spawner before the enemy is added (data/waves.gd).
var hp_mult: float = 1.0
var damage_mult: float = 1.0
var state: State = State.MOVE

var _state_left: float = 0.0
var _cooldown: float = 0.0
var _hit_flash: float = 0.0
var _walk_velocity: Vector2 = Vector2.ZERO
var _sprite: CharacterSprite


func _ready() -> void:
	team = Teams.ENEMY
	body_radius = stats.radius
	knockback_scale = stats.knockback_scale
	element = stats.get("element", &"")
	VfxSprite.spawn(self, Visuals.FX.shadow, Vector2(0, Visuals.FEET_Y))
	_sprite = CharacterSprite.new()
	add_child(_sprite)
	var def: Dictionary = art()
	if not def.is_empty():
		_sprite.setup(def, def.sheet)
	super._ready()
	health.setup(maxi(1, roundi(float(stats.hp) * hp_mult)))
	var bar := HpOverlay.new()
	bar.health = health
	bar.bar_size = BAR_SIZE
	add_child(bar)
	damaged.connect(_on_damaged)
	died.connect(_on_died)
	_cooldown = stats.get("first_attack_delay", 0.5)


## This enemy's art table from data/visuals.gd.
func art() -> Dictionary:
	return Visuals.ENEMIES.get(visual, {})


## Damage of one attack after wave scaling.
func scaled_damage() -> int:
	return maxi(1, roundi(float(stats.damage) * damage_mult))


func get_target() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func windup_progress() -> float:
	return 1.0 - clampf(_state_left / float(stats.windup), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if state == State.DYING:
		return
	_hit_flash = maxf(_hit_flash - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	var target := get_target()
	var has_target := target != null and not target.is_dead()
	var move_velocity := Vector2.ZERO

	if status.is_stunned():
		# Stunned or frozen: held in STAGGER (no walking, no attacks). Any stagger time
		# left over from a hard hit still plays out after the stun ends.
		if state == State.WINDUP:
			_cooldown = stats.cooldown
		if state != State.STAGGER:
			state = State.STAGGER
			_state_left = 0.0
	else:
		move_velocity = _update_state(delta, target, has_target)

	velocity = move_velocity * status.speed_mult() + knockback_velocity
	move_and_slide()
	decay_knockback(delta)
	_walk_velocity = move_velocity
	_update_body()
	queue_redraw()


## Advances MOVE / WINDUP / RECOVER / STAGGER and returns the walking velocity.
func _update_state(delta: float, target: Player, has_target: bool) -> Vector2:
	var move_velocity := Vector2.ZERO
	match state:
		State.MOVE:
			if has_target:
				var to_target := target.position - position
				if to_target != Vector2.ZERO:
					facing = to_target.normalized()
				move_velocity = _desired_velocity(target)
				if _cooldown <= 0.0 and _wants_to_attack(target):
					state = State.WINDUP
					_state_left = stats.windup
		State.WINDUP:
			move_velocity = facing * float(stats.speed) * float(stats.windup_move_mult)
			_state_left -= delta
			if _state_left <= 0.0:
				_release_attack()
				state = State.RECOVER
				_state_left = stats.recover
				_cooldown = stats.cooldown
		State.RECOVER, State.STAGGER:
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.MOVE
	return move_velocity


func _on_damaged(info: DamageInfo) -> void:
	_hit_flash = HIT_FLASH_TIME
	if state == State.WINDUP and info.knockback * knockback_scale >= float(stats.stagger_knockback):
		state = State.STAGGER
		_state_left = stats.stagger_time
		_cooldown = stats.cooldown


func _on_died() -> void:
	state = State.DYING
	$CollisionShape2D.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	_sprite.flash(Color.WHITE, 0.0)
	_sprite.speed_scale = 1.0
	_sprite.show_anim(&"death", facing)
	queue_redraw()
	var tween := create_tween()
	tween.tween_interval(DEATH_ANIM_TIME)
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE_TIME)
	tween.tween_callback(queue_free)


func _update_body() -> void:
	var anim: StringName = &"idle"
	match state:
		State.MOVE:
			anim = &"walk" if _walk_velocity.length() > 5.0 else &"idle"
		State.WINDUP:
			anim = &"windup"
		State.RECOVER:
			anim = &"attack"
		State.STAGGER:
			anim = &"hurt"
	_sprite.show_anim(anim, facing)
	_sprite.speed_scale = 0.0 if status.is_frozen() else 1.0
	if _hit_flash > 0.0:
		_sprite.flash(Color.WHITE, 1.0)
	elif state == State.WINDUP and _state_left <= RELEASE_FLASH_TIME:
		_sprite.flash(RELEASE_FLASH_COLOR, 0.75)
	elif state == State.STAGGER:
		_sprite.flash(Color.WHITE, STAGGER_FLASH)
	else:
		_sprite.flash(Color.WHITE, 0.0)


# --- Override in subclasses -------------------------------------------------

## Velocity while in MOVE state.
func _desired_velocity(_target: Player) -> Vector2:
	return Vector2.ZERO


## Start a windup now? (Only asked when the cooldown is over.)
func _wants_to_attack(_target: Player) -> bool:
	return false


## The attack lands (end of windup). Aim along `facing`, which is locked during windup.
func _release_attack() -> void:
	pass


## Draw the warning shape. progress goes 0 -> 1 over the windup.
func _draw_telegraph(_progress: float) -> void:
	pass


# --- Drawing ----------------------------------------------------------------
# The telegraph is drawn by this node, so it sits under the body sprite. The old body
# circle and facing marker only show with the F1 hitbox view.

func _draw() -> void:
	if state == State.WINDUP:
		_draw_telegraph(windup_progress())
	if Debug.show_hitboxes:
		draw_arc(Vector2.ZERO, body_radius, 0.0, TAU, 32, body_color, 2.0)
		var tip := facing * (body_radius + 7.0)
		var base := facing * (body_radius + 1.0)
		var side := facing.orthogonal() * 4.0
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), body_color)
