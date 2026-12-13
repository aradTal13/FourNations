class_name TouchData
## On-screen touch controls for phones and tablets: sizes, positions, timings and texts.
## Positions are in the 1280x720 game view. Button positions are measured from the
## bottom-right corner of the safe area, the joystick hint from the bottom-left.
## Touch controls only press the normal named input actions (move_*, pause, debug_*).

## Joystick (left side of the screen; it appears where the thumb lands).
const JOYSTICK_ZONE: float = 0.5          # left part of the screen (0..1) that starts it
const JOYSTICK_RADIUS: float = 70.0       # px the knob can travel
const JOYSTICK_KNOB_RADIUS: float = 30.0
const JOYSTICK_DEADZONE: float = 0.2      # fraction of the radius that counts as "not moving"
const JOYSTICK_HINT_POS := Vector2(150, -150)  # faint hint circle when not touched

## Move buttons (right side, in a thumb arc). "repeat": holding keeps using the move.
const BUTTONS := [
	{"action": &"move_close", "slot": &"close", "pos": Vector2(-120, -120), "radius": 64.0, "repeat": true},
	{"action": &"move_ranged", "slot": &"ranged", "pos": Vector2(-265, -95), "radius": 46.0, "repeat": false},
	{"action": &"move_defense", "slot": &"defense", "pos": Vector2(-235, -225), "radius": 46.0, "repeat": false},
	{"action": &"move_crowd", "slot": &"crowd", "pos": Vector2(-105, -270), "radius": 46.0, "repeat": false},
]
const HIT_SLOP: float = 1.2               # taps count a little outside the drawn circle
const HOLD_REPEAT: float = 0.1            # s between repeats while a "repeat" button is held

## Small text buttons along the top (finger-sized at 720p).
const SMALL_BUTTON_SIZE := Vector2(110, 52)
const PAUSE_POS := Vector2(270, 16)       # from the top-left of the safe area (right of the HP bar)
const PAUSE_TEXT := "Pause"
## Training only: phones have no F-keys, so these press the debug actions.
const TRAINING_BUTTONS := [
	{"action": &"debug_next_wave", "text": "Wave"},
	{"action": &"debug_element_select", "text": "Element"},
]
const TRAINING_BUTTONS_POS := Vector2(-16, 70)   # from the top-right (below the wave label)

## Mouse input this soon after a touch (ms) is treated as coming from the finger, not a
## real mouse (phone browsers send mouse-like "pointermove" events while dragging).
const MOUSE_AFTER_TOUCH_MS: int = 1000

## Keeps controls away from rounded corners where the phone reports no safe area (web).
const EDGE_MARGIN: float = 24.0

## Texts.
const ROTATE_TEXT := "Turn your phone sideways to play"
const HOME_SCREEN_TIP := "Tip: Add to Home Screen (browser menu) to play fullscreen"
const ELEMENT_HINT := "The Element button reopens this screen"
const NAME_ENTRY_HINT := "Tap the arrows to change a letter, then OK"
