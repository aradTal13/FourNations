extends Move
## Earth / Close: Rock Punch. A slow, heavy punch in a short wide arc with big knockback.
## Strong enough knockback to cancel an enemy's windup.

const COLOR := Color(0.62, 0.48, 0.3, 0.85)
const FX_TIME: float = 0.15


func _perform() -> void:
	var points := Shapes.sector(data.reach, data.arc)
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var hb := make_hitbox(shape, data.damage, data.knockback, caster.facing)
	hb.lifetime = data.active_time
	hb.rotation = caster.facing.angle()
	caster.add_child(hb)
	var art := Visuals.move(caster.element, slot)
	if art.has("fx"):
		VfxSprite.spawn(caster, art.fx, Vector2.ZERO, caster.facing.angle())
	else:
		FadingShape.spawn(caster, points, COLOR, FX_TIME, Vector2.ZERO, caster.facing.angle())
