class_name Shapes
## Shared geometry helpers for hitboxes and placeholder visuals.

const SECTOR_POINTS: int = 10


## Pie slice pointing along +x in local space: centre point plus an arc.
## Convex as long as arc_degrees <= 180, so it works as a ConvexPolygonShape2D.
static func sector(radius: float, arc_degrees: float) -> PackedVector2Array:
	var half := deg_to_rad(arc_degrees / 2.0)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in SECTOR_POINTS + 1:
		pts.append(Vector2.from_angle(lerpf(-half, half, float(i) / SECTOR_POINTS)) * radius)
	return pts
