class_name Player
extends Actor
## Top-down player: instant 8-way movement, faces the last movement direction.
## The body is a CharacterSprite (art in data/visuals.gd); the old circle and facing
## marker only show with the F1 hitbox view.

const BODY_COLOR := Color(0.85, 0.35, 0.2)
const FACING_COLOR := Color(1, 1, 1)
## Visual-only timings (s).
const HURT_TIME: float = 0.2
const HIT_FLASH_TIME: float = 0.08

# facing (inherited from Actor) is always one of 8 directions for the player.
## Moves lower this during windups (see PlayerStats.WINDUP_SPEED_MULT).
var speed_multiplier: float = 1.0

var _sprite: CharacterSprite
var _action: StringName = &""   # one-shot body animation from a move (attack, cast, burst)
var _hurt_left: float = 0.0
var _flash_left: float = 0.0
var _moving: bool = false

@onready var move_slots: MoveSlots = $MoveSlots


func _ready() -> void:
	add_to_group(&"player")
	team = Teams.PLAYER
	body_radius = PlayerStats.BODY_RADIUS
	knockback_scale = PlayerStats.KNOCKBACK_SCALE
	VfxSprite.spawn(self, Visuals.FX.shadow, Vector2(0, Visuals.FEET_Y))
	_sprite = CharacterSprite.new()
	add_child(_sprite)
	super._ready()
	health.setup(PlayerStats.MAX_HP)
	damaged.connect(_on_damaged)
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())
	move_slots.element_changed.connect(func(_id: StringName) -> void: _on_element_changed())
	_on_element_changed()


## Element passives come from data/moves.gd (e.g. Earth's damage_taken_mult).
func _on_element_changed() -> void:
	var info: Dictionary = MoveData.ELEMENTS.get(move_slots.element, {})
	damage_taken_mult = info.get("damage_taken_mult", 1.0)
	var sheets: Dictionary = Visuals.PLAYER.sheets
	if sheets.has(move_slots.element):
		_sprite.setup(Visuals.PLAYER, sheets[move_slots.element])
	for slot: StringName in move_slots.moves:
		var m: Move = move_slots.moves[slot]
		m.started.connect(_on_move_started.bind(slot))
	_action = &""
	queue_redraw()


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if status.is_stunned():
		input_dir = Vector2.ZERO
	if input_dir != Vector2.ZERO:
		var new_facing := _snap_to_8(input_dir)
		if new_facing != facing:
			facing = new_facing
			queue_redraw()
	_moving = input_dir != Vector2.ZERO
	velocity = input_dir * PlayerStats.MOVE_SPEED * speed_multiplier * status.speed_mult() \
			+ knockback_velocity
	move_and_slide()
	decay_knockback(delta)
	_update_body(delta)


func _snap_to_8(dir: Vector2) -> Vector2:
	return Vector2.RIGHT.rotated(snappedf(dir.angle(), PI / 4.0))


# --- Body animation ---------------------------------------------------------

func _on_move_started(slot: StringName) -> void:
	var anim: StringName = Visuals.PLAYER.slot_anims.get(slot, &"")
	if anim == &"" or anim == &"guard":
		return  # guard is held while the Defense move is busy, see _update_body
	_action = anim
	_sprite.show_anim(anim, facing, true)


func _on_damaged(info: DamageInfo) -> void:
	if info.amount > 0:
		_hurt_left = HURT_TIME
		_flash_left = HIT_FLASH_TIME


func _update_body(delta: float) -> void:
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_sprite.flash(Color.WHITE, 1.0 if _flash_left > 0.0 else 0.0)
	_sprite.speed_scale = 0.0 if status.is_frozen() else 1.0
	if is_dead():
		_action = &""
		_sprite.show_anim(&"death", facing)
		return
	var anim: StringName = &"walk" if _moving else &"idle"
	if _hurt_left > 0.0:
		anim = &"hurt"
	var defense := move_slots.get_move(&"defense")
	if defense != null and defense.is_busy():
		anim = &"guard"
	if _action != &"":
		if _sprite.current_anim() == _action and not _sprite.is_finished():
			anim = _action
		else:
			_action = &""
	_sprite.show_anim(anim, facing)


func _draw() -> void:
	if not Debug.show_hitboxes:
		return
	var r := PlayerStats.BODY_RADIUS
	var color: Color = MoveData.ELEMENTS.get(move_slots.element, {}).get("color", BODY_COLOR)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, color, 2.0)
	# Facing marker: a small triangle just outside the body.
	var tip := facing * (r + 10.0)
	var side := facing.orthogonal() * 6.0
	var base := facing * (r + 2.0)
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), FACING_COLOR)
