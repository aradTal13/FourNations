extends FrontalGuard
## Air / Defense: Air Bubble. A full bubble of air around the player (360 degrees,
## an exception to the usual front-only Defense rule).
## Deflects enemy projectiles sideways (at a nearby enemy if there is one on that
## side), keeps pushing enemies inside it away, and shoves melee attackers it blocks.
## Shared guard logic: moves/shared/frontal_guard.gd; numbers in data/moves.gd.

const COLOR := Color(0.85, 0.92, 1.0, 0.3)
const EDGE_STEPS: int = 32


func _sheet_color() -> Color:
	return COLOR


func _extra_sheet_mask() -> int:
	return PhysicsLayers.HURTBOXES


## A circle around the player instead of a slab in front.
func _sheet_shape() -> Shape2D:
	var shape := CircleShape2D.new()
	shape.radius = data.radius
	return shape


func _sheet_polygon() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in EDGE_STEPS:
		pts.append(Vector2.from_angle(TAU * i / EDGE_STEPS) * float(data.radius))
	return pts


func _on_guard_process(_delta: float) -> void:
	if not is_instance_valid(_sheet):
		return
	var push: float = data.push_speed
	for area in _sheet.get_overlapping_areas():
		var hurtbox := area as Hurtbox
		if hurtbox == null or hurtbox.team == caster.team:
			continue
		var target := hurtbox.actor()
		if target == null or target.is_dead():
			continue
		var out := caster.global_position.direction_to(target.global_position)
		var along := target.knockback_velocity.dot(out)
		if along < push:
			target.knockback_velocity += out * (push - along)


## Air's advantage: a blocked projectile is deflected to one side of the line it came
## in on (the side of the bubble it touched), at the nearest enemy on that side if one
## is close, otherwise straight out sideways.
func _on_projectile(projectile: Projectile) -> void:
	var incoming := -projectile.direction.normalized()   # points back toward the shooter
	if incoming == Vector2.ZERO:
		incoming = _dir
	var to_projectile := projectile.global_position - caster.global_position
	var side_sign := signf(incoming.cross(to_projectile))
	if side_sign == 0.0:
		side_sign = 1.0
	var side_dir := incoming.rotated(side_sign * PI / 2.0)
	var target := _nearest_enemy_on_side(incoming, side_dir)
	var new_dir := side_dir
	if target != null:
		new_dir = projectile.global_position.direction_to(target.global_position)
	projectile.redirect(caster.team, caster, new_dir, data.deflect_damage_mult)
	projectile.element = caster.element


func _nearest_enemy_on_side(incoming: Vector2, side_dir: Vector2) -> Actor:
	var max_front_dot := cos(deg_to_rad(float(data.deflect_side_angle)))
	var best: Actor = null
	var best_dist := float(data.deflect_seek_radius)
	for node in caster.get_tree().get_nodes_in_group(Actor.GROUP):
		var other := node as Actor
		if other == null or other.team == caster.team or other.is_dead():
			continue
		var to_other := other.global_position - caster.global_position
		var dist := to_other.length()
		if dist > best_dist or dist == 0.0:
			continue
		var dir := to_other / dist
		# Must be off to the side of the incoming line (not the shooter's direction)
		# and on the side the projectile hit.
		if dir.dot(incoming) > max_front_dot or dir.dot(side_dir) <= 0.0:
			continue
		best = other
		best_dist = dist
	return best


func _on_front_melee(info: DamageInfo) -> void:
	hit_back(info.source as Actor, 0, data.melee_knockback)
