extends ExpandingRing
## Water / Crowd Control: Tidal Ring. A wave rushes outward around the player,
## hitting everything inside once and throwing it far outward.
## Ring logic is shared (moves/shared/expanding_ring.gd); numbers in data/moves.gd.

const COLOR := Color(0.3, 0.6, 1.0, 0.9)


func _ring_color() -> Color:
	return COLOR
