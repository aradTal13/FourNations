extends Move
## Air / Close: Gust Strike. A very quick, narrow blast of air: little damage,
## but strong knockback that also cancels enemy windups.

const COLOR := Color(0.9, 0.95, 1.0, 0.55)
const FX_TIME: float = 0.12
const STREAKS: int = 3


func _perform() -> void:
	var reach: float = data.reach
	var arc: float = data.arc
	var shape := ConvexPolygonShape2D.new()
	shape.points = Shapes.sector(reach, arc)
	var hb := make_hitbox(shape, data.damage, data.knockback, caster.facing)
	hb.lifetime = data.active_time
	hb.rotation = caster.facing.angle()
	caster.add_child(hb)
	var art := Visuals.move(caster.element, slot)
	if art.has("fx"):
		VfxSprite.spawn(caster, art.fx, Vector2.ZERO, caster.facing.angle())
		return
	# Fallback placeholder: a few thin wind streaks inside the cone.
	var half := deg_to_rad(arc / 2.0)
	for i in STREAKS:
		var a := lerpf(-half * 0.7, half * 0.7, float(i) / (STREAKS - 1))
		var dir := Vector2.from_angle(a)
		var side := dir.orthogonal() * 2.5
		var streak := PackedVector2Array([dir * 18.0 + side, dir * reach, dir * 18.0 - side])
		FadingShape.spawn(caster, streak, COLOR, FX_TIME, Vector2.ZERO, caster.facing.angle())
