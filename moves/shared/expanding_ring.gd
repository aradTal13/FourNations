class_name ExpandingRing
extends Move
## Shared Crowd Control shape: a ring expands around the caster over active_time,
## hitting everything inside once and pushing it outward.
## Data keys: damage, start_radius, radius, knockback, active_time, plus status keys.
## Art: the "ring" entry in data/visuals.gd, timed so its expand frames take active_time.
## Without art it falls back to the placeholder RingFx (_ring_color() / _ring_spokes()).

const FADE_TIME: float = 0.2

var _hitbox: Hitbox
var _shape: CircleShape2D
var _ring: RingFx
var _t: float = 0.0


func _ring_color() -> Color:
	return Color.WHITE


## Crack lines inside the ring (0 = none).
func _ring_spokes() -> int:
	return 0


func _perform() -> void:
	_t = 0.0
	_shape = CircleShape2D.new()
	_shape.radius = data.start_radius
	_hitbox = make_hitbox(_shape, data.damage, data.knockback, Vector2.ZERO)
	_hitbox.radial = true
	_hitbox.lifetime = 0.0  # freed in _on_finish
	_hitbox.effects = status_effects()
	caster.add_child(_hitbox)

	var art: Dictionary = Visuals.move(caster.element, slot).get("ring", {})
	if not art.is_empty():
		var fx := VfxSprite.spawn(caster, art)
		fx.fit_frames_to(int(art.expand_frames), float(data.active_time))
		fx.scale = Vector2.ONE * (float(data.radius) / float(art.art_radius))
		return
	_ring = RingFx.new()
	_ring.color = _ring_color()
	_ring.spokes = _ring_spokes()
	_ring.radius = data.start_radius
	caster.add_child(_ring)


func _active_process(delta: float) -> void:
	_t += delta
	var progress := clampf(_t / float(data.active_time), 0.0, 1.0)
	var r := lerpf(data.start_radius, data.radius, progress)
	_shape.radius = r
	if is_instance_valid(_ring):
		_ring.radius = r


func _on_finish() -> void:
	if is_instance_valid(_hitbox):
		_hitbox.queue_free()
	if is_instance_valid(_ring):
		_ring.fade_out(FADE_TIME)
