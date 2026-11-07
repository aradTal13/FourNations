extends Move
## TEMPORARY close attack: one circle hitbox in the facing direction.
## Uses the slot's numbers from data/moves.gd. Replaced per element by real moves.


func _perform() -> void:
	var shape := CircleShape2D.new()
	shape.radius = data.radius
	var hb := make_hitbox(shape, data.damage, data.knockback, caster.facing)
	hb.lifetime = data.active_time
	hb.always_visible = true
	hb.position = caster.facing * float(data.reach)
	caster.add_child(hb)
