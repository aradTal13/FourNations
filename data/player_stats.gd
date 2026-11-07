class_name PlayerStats
## Player tuning values. Change numbers here, never in logic.

const MAX_HP: int = 100
const MOVE_SPEED: float = 220.0          # px/s
const WINDUP_SPEED_MULT: float = 0.6     # speed during Close/Ranged windups
const BODY_RADIUS: float = 14.0          # px, collision + placeholder circle
const KNOCKBACK_SCALE: float = 1.0       # 1.0 = normal knockback taken
## Element until the element-select screen exists. Key into MoveData.ELEMENTS.
const STARTING_ELEMENT: StringName = &"fire"
