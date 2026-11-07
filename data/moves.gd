class_name MoveData
## All move numbers and display names live here. Filled in per element from step 3 on.

## TEMPORARY test attack on move_close until the real move system (step 3) replaces it.
const DEBUG_STRIKE := {
	"damage": 10,
	"knockback": 350.0,   # px/s initial push (~34 px travel)
	"reach": 30.0,        # px from player centre to hitbox centre
	"radius": 22.0,       # px
	"lifetime": 0.1,      # s the hitbox stays active
	"cooldown": 0.3,      # s
}
