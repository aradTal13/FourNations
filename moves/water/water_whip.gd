extends Move
## Water / Close: Water Whip. A long, wide lash: the widest and longest Close move,
## with light knockback, good for keeping enemies at a distance.

const COLOR := Color(0.35, 0.65, 1.0, 0.8)
const FX_TIME: float = 0.15
const INNER_RATIO: float = 0.55  # the crescent visual starts this far out
const ARC_STEPS: int = 12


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
	else:
		FadingShape.spawn(caster, _crescent(reach, arc), COLOR, FX_TIME, Vector2.ZERO,
				caster.facing.angle())


## Curved band from INNER_RATIO * reach out to reach, pointing along +x.
func _crescent(reach: float, arc: float) -> PackedVector2Array:
	var half := deg_to_rad(arc / 2.0)
	var pts := PackedVector2Array()
	for i in ARC_STEPS + 1:
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / ARC_STEPS)) * reach)
	for i in range(ARC_STEPS, -1, -1):
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / ARC_STEPS)) * reach * INNER_RATIO)
	return pts
