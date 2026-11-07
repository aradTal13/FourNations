extends FrontalGuard
## Air / Defense: Air Bubble. A curved cushion of air in front of the player.
## Destroys enemy projectiles that touch it, keeps pushing enemies inside it away,
## and shoves melee attackers it blocks. Hits from behind go through.
## Sheet logic is shared (moves/shared/frontal_guard.gd); numbers in data/moves.gd.

const COLOR := Color(0.85, 0.92, 1.0, 0.45)
const CURVE_STEPS: int = 10


func _sheet_color() -> Color:
	return COLOR


func _extra_sheet_mask() -> int:
	return PhysicsLayers.HURTBOXES


## A curved band (bulging forward) instead of a flat slab.
func _sheet_polygon(half: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in CURVE_STEPS + 1:
		var t := lerpf(-1.0, 1.0, float(i) / CURVE_STEPS)
		pts.append(Vector2(half.x * (1.0 - t * t), t * half.y))
	for i in range(CURVE_STEPS, -1, -1):
		var t := lerpf(-1.0, 1.0, float(i) / CURVE_STEPS)
		pts.append(Vector2(-half.x + half.x * 0.6 * (1.0 - t * t), t * half.y))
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


func _on_projectile(projectile: Projectile) -> void:
	projectile.destroy()


func _on_front_melee(info: DamageInfo) -> void:
	hit_back(info.source as Actor, 0, data.melee_knockback)
