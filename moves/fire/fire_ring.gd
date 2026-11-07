extends ExpandingRing
## Fire / Crowd Control: Fire Ring. A ring of fire expands around the player,
## hitting everything inside once, pushing it outward and setting it burning.
## Ring logic is shared (moves/shared/expanding_ring.gd); numbers in data/moves.gd.

const COLOR := Color(1.0, 0.45, 0.1, 0.9)


func _ring_color() -> Color:
	return COLOR
