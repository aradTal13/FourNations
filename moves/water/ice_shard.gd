extends Move
## Water / Ranged: Ice Shard. A fast shard of ice that slows the first enemy it hits.

const COLOR := Color(0.75, 0.92, 1.0)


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
	p.effects = status_effects()
	p.position = caster.position + caster.facing * (caster.body_radius + p.radius)
	caster.get_parent().add_child(p)
