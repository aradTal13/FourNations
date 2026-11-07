class_name CombatStats
## Global combat tuning values.

## How fast knockback speed bleeds off, in px/s per second.
## Travel distance = knockback^2 / (2 * friction).
const KNOCKBACK_FRICTION: float = 1800.0
## Floating damage numbers.
const DAMAGE_NUMBER_RISE: float = 30.0      # px
const DAMAGE_NUMBER_TIME: float = 0.7       # s
## A press this many seconds before a move is ready still fires it when ready.
const INPUT_BUFFER: float = 0.12
