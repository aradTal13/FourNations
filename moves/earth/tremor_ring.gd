extends ExpandingRing
## Earth / Crowd Control: Tremor Ring. The ground cracks outward around the player,
## hitting everything inside once and stunning it.
## Ring logic is shared (moves/shared/expanding_ring.gd); numbers in data/moves.gd.

const COLOR := Color(0.62, 0.47, 0.3, 0.95)
const SPOKES: int = 8


func _ring_color() -> Color:
	return COLOR


func _ring_spokes() -> int:
	return SPOKES
