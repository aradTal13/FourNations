extends Move
## Air / Crowd Control: Cyclone. A whirlwind around the player catches every enemy
## inside `radius`, holds them (stunned) and drags them in for active_time seconds,
## then flings everything near the player outward.

const COLOR := Color(0.85, 0.92, 1.0, 0.7)
const FLING_COLOR := Color(0.92, 0.96, 1.0, 0.5)
const SPIN_SPEED: float = 9.0    # rad/s of the swirl visual
const SPOKES: int = 6
const FADE_TIME: float = 0.2
const FLING_HIT_TIME: float = 0.1

var _area: Area2D
var _ring: RingFx
var _swirl: VfxSprite
var _caught: Array[Actor] = []
var _t: float = 0.0


func _perform() -> void:
	_t = 0.0
	_caught.clear()
	var shape := CircleShape2D.new()
	shape.radius = data.radius
	var col := CollisionShape2D.new()
	col.shape = shape
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = PhysicsLayers.HURTBOXES
	_area.monitorable = false
	_area.add_child(col)
	caster.add_child(_area)

	var art := Visuals.move(caster.element, slot)
	if art.has("swirl"):
		# The swirl art tightens from radius to hold_radius over its frames.
		_swirl = VfxSprite.spawn(caster, art.swirl)
		_swirl.fit_frames_to(int(art.swirl.frames), float(data.active_time))
		return
	_ring = RingFx.new()
	_ring.color = COLOR
	_ring.width = 3.0
	_ring.spokes = SPOKES
	_ring.radius = data.radius
	caster.add_child(_ring)


func _active_process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_ring):
		_ring.rotation += SPIN_SPEED * delta
		# The visible swirl tightens as it pulls.
		var progress := clampf(_t / float(data.active_time), 0.0, 1.0)
		_ring.radius = lerpf(data.radius, float(data.hold_radius) * 1.5, progress)
	_catch_new()
	_pull_caught()


func _catch_new() -> void:
	if not is_instance_valid(_area):
		return
	for area in _area.get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null or hurtbox.team == caster.team:
			continue
		var target := hurtbox.actor()
		if target == null or target.is_dead() or target in _caught:
			continue
		_caught.append(target)
		# Held for the rest of the pull: no walking or attacking.
		target.status.apply({"type": &"stun", "duration": float(data.active_time) - _t + 0.05})


func _pull_caught() -> void:
	for target in _caught:
		if not is_instance_valid(target) or target.is_dead():
			continue
		var to_center := caster.global_position - target.global_position
		var dist := to_center.length()
		if dist > float(data.hold_radius):
			target.knockback_velocity = to_center / dist * float(data.pull_speed)
		else:
			target.knockback_velocity = Vector2.ZERO


func _on_finish() -> void:
	if is_instance_valid(_area):
		_area.queue_free()
	if is_instance_valid(_ring):
		_ring.fade_out(FADE_TIME)
	if is_instance_valid(_swirl):
		_swirl.queue_free()
	for target in _caught:
		if is_instance_valid(target):
			target.knockback_velocity = Vector2.ZERO
	_caught.clear()
	_fling()


func _fling() -> void:
	var shape := CircleShape2D.new()
	shape.radius = data.fling_radius
	var hb := make_hitbox(shape, data.damage, data.fling_knockback, Vector2.ZERO)
	hb.radial = true
	hb.lifetime = FLING_HIT_TIME
	if float(data.fling_stun) > 0.0:
		# Tumbling: flung enemies don't walk straight back while still flying.
		var fx: Array[Dictionary] = [{"type": &"stun", "duration": data.fling_stun}]
		hb.effects = fx
	caster.add_child(hb)
	var fling: Dictionary = Visuals.move(caster.element, slot).get("fling", {})
	if not fling.is_empty():
		var fx := VfxSprite.spawn(caster, fling)
		fx.scale = Vector2.ONE * (float(data.fling_radius) / float(fling.art_radius))
		return
	var burst := RingFx.new()
	burst.color = FLING_COLOR
	burst.radius = data.fling_radius
	caster.add_child(burst)
	burst.fade_out(FADE_TIME)
