extends Move
## Air / Ranged: Air Blade. The fastest projectile: a thin slicing blade of air.

const COLOR := Color(0.92, 0.95, 1.0)


func _perform() -> void:
	var p := Projectile.new()
	p.team = caster.team
	p.source = caster
	p.element = caster.element
	p.damage = data.damage
	p.knockback = data.knockback
	p.direction = caster.facing
	p.speed = data.speed
	p.max_distance = data.range
	p.radius = data.radius
	p.color = COLOR
	var art := Visuals.move(caster.element, slot)
	p.visual = art.get("projectile", {})
	p.impact = art.get("impact", {})
	p.position = caster.position + caster.facing * (caster.body_radius + p.radius)
	caster.get_parent().add_child(p)
