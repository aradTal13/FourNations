class_name Bender
extends Actor
## Computer-controlled bender (Agni Kai). Uses the same 4 move scripts and numbers as the
## player (data/moves.gd); only its decisions are tuned, in EnemyStats.BENDER.
## Each attack is telegraphed: it stops and glows for tell_time first.
## Set `element_id` before adding it to the tree.

var element_id: StringName = &"fire"
## Off during countdowns and between rounds.
var active: bool = false

var _body: BenderBody
var _moving: bool = false
var _pending: StringName = &""     # slot being telegraphed
var _tell_left: float = 0.0
var _attack_left: float = 0.5      # time until the next attack decision
var _react_left: float = -1.0      # >= 0: Defense goes up when this runs out
var _threat_cooldown: float = 0.0  # ignores new threats for a moment after a failed roll
var _strafe_sign: float = 1.0
var _strafe_left: float = 0.0

@onready var move_slots: MoveSlots = $MoveSlots


func _ready() -> void:
	team = Teams.ENEMY
	body_radius = PlayerStats.BODY_RADIUS
	knockback_scale = EnemyStats.BENDER.knockback_scale
	VfxSprite.spawn(self, Visuals.FX.shadow, Vector2(0, Visuals.FEET_Y))
	_body = BenderBody.new()
	add_child(_body)
	super._ready()
	health.setup(EnemyStats.BENDER.hp)
	move_slots.set_element(element_id)
	damage_taken_mult = MoveData.ELEMENTS[element_id].get("damage_taken_mult", 1.0)
	_body.attach(self, move_slots, Visuals.RIVAL_SHEETS)
	_body.glow_color = EnemyStats.BENDER.tell_color
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	Debug.hitboxes_toggled.connect(func(_on: bool) -> void: queue_redraw())


## Back to full health, standing, all moves ready (new round).
func reset_for_round(pos: Vector2, face: Vector2) -> void:
	position = pos
	facing = face
	knockback_velocity = Vector2.ZERO
	status.clear()
	move_slots.reset_all()
	health.reset()
	_body.reset()
	_pending = &""
	_react_left = -1.0
	_attack_left = 0.5


func _physics_process(delta: float) -> void:
	var move_velocity := Vector2.ZERO
	var target := get_tree().get_first_node_in_group(&"player") as Player
	_threat_cooldown = maxf(_threat_cooldown - delta, 0.0)
	if active and not is_dead() and not status.is_stunned() \
			and target != null and not target.is_dead():
		move_velocity = _think(delta, target)
	else:
		_pending = &""
	_moving = move_velocity != Vector2.ZERO
	velocity = move_velocity * speed_multiplier * status.speed_mult() + knockback_velocity
	move_and_slide()
	decay_knockback(delta)
	_body.glow = float(EnemyStats.BENDER.tell_glow) if _pending != &"" else 0.0
	_body.update_body(delta, _moving)


# --- Brain ------------------------------------------------------------------

func _think(delta: float, target: Player) -> Vector2:
	var cfg: Dictionary = EnemyStats.BENDER
	var to_target := target.global_position - global_position
	var dist := to_target.length()

	# Telegraphing an attack: stand still, keep aiming, then use it.
	if _pending != &"":
		_face(to_target)
		_tell_left -= delta
		if _tell_left <= 0.0:
			_use(_pending)
			_pending = &""
		return Vector2.ZERO

	# Defense: react to threats after a short delay (and not always).
	if _react_left >= 0.0:
		_react_left -= delta
		if _react_left < 0.0:
			var threat_dir := _threat_direction(target)
			_face(threat_dir if threat_dir != Vector2.ZERO else to_target)
			_use(&"defense")
	elif _threat_cooldown <= 0.0 and _is_ready(&"defense") and _threat_direction(target) != Vector2.ZERO:
		if randf() < float(cfg.defense_chance):
			_react_left = randf_range(cfg.reaction_min, cfg.reaction_max)
		else:
			_threat_cooldown = float(cfg.reaction_max)

	# Attacks (not while a Defense move is up).
	_attack_left -= delta
	var guarding := move_slots.get_move(&"defense").is_busy()
	if _attack_left <= 0.0 and not guarding and _react_left < 0.0:
		var slot := _choose_attack(dist, to_target)
		if slot != &"":
			_pending = slot
			_tell_left = cfg.tell_time
			_attack_left = randf_range(cfg.attack_interval_min, cfg.attack_interval_max)
			_face(to_target)
			return Vector2.ZERO

	_face(to_target)
	return _movement(delta, to_target, dist)


func _choose_attack(dist: float, to_target: Vector2) -> StringName:
	var cfg: Dictionary = EnemyStats.BENDER
	var slots: Dictionary = MoveData.ELEMENTS[element_id].moves
	if _is_ready(&"crowd"):
		var cc: Dictionary = slots[&"crowd"]
		if dist <= float(cc.radius) * float(cfg.crowd_range_frac):
			return &"crowd"
	if _is_ready(&"close"):
		var close: Dictionary = slots[&"close"]
		if dist <= float(close.reach) + PlayerStats.BODY_RADIUS:
			return &"close"
	if _is_ready(&"ranged"):
		var ranged: Dictionary = slots[&"ranged"]
		var reach := float(ranged.get("range", ranged.get("length", 0.0)))
		var aimed := snap_to_8(to_target).dot(to_target.normalized()) >= float(cfg.ranged_aim_dot)
		if dist >= float(cfg.ranged_min_distance) and dist <= reach * float(cfg.ranged_range_frac) and aimed:
			return &"ranged"
	return &""


## Keeps its preferred distance for its element and strafes around the player.
func _movement(delta: float, to_target: Vector2, dist: float) -> Vector2:
	var cfg: Dictionary = EnemyStats.BENDER
	var preferred: float = cfg.preferred_distance.get(element_id, 150.0)
	var dir := to_target / maxf(dist, 0.001)
	var speed: float = cfg.speed
	_strafe_left -= delta
	if _strafe_left <= 0.0 or get_slide_collision_count() > 0:
		_strafe_left = cfg.strafe_switch
		_strafe_sign = -_strafe_sign
	if dist > preferred + float(cfg.distance_band):
		return dir * speed
	if dist < preferred - float(cfg.distance_band):
		return -dir * speed
	return dir.orthogonal() * _strafe_sign * speed * float(cfg.strafe_mult)


## Direction toward a threat (an incoming projectile, or the player winding up a Close
## move nearby), or ZERO if there is none.
func _threat_direction(target: Player) -> Vector2:
	var cfg: Dictionary = EnemyStats.BENDER
	for node in get_parent().get_children():
		var p := node as Projectile
		if p == null or p.team == team:
			continue
		var to_me := global_position - p.global_position
		if to_me.length() <= float(cfg.projectile_threat_distance) \
				and p.direction.normalized().dot(to_me.normalized()) > 0.9:
			return -to_me
	var close := target.move_slots.get_move(&"close")
	if close != null and close.state == Move.State.WINDUP \
			and global_position.distance_to(target.global_position) <= float(cfg.melee_threat_distance):
		return target.global_position - global_position
	return Vector2.ZERO


func _face(dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		facing = snap_to_8(dir)


func _is_ready(slot: StringName) -> bool:
	var m := move_slots.get_move(slot)
	return m != null and m.is_ready()


func _use(slot: StringName) -> void:
	var m := move_slots.get_move(slot)
	if m != null and m.is_ready():
		m.try_use()


func _draw() -> void:
	if not Debug.show_hitboxes:
		return
	draw_arc(Vector2.ZERO, body_radius, 0.0, TAU, 32, Color(1, 0.3, 0.3), 2.0)
