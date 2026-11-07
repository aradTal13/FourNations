class_name ControlsData
## Rows on the Controls screen: what each one is called and which input action it sets.
## Every action listed here can be rebound by the player (autoload/key_bindings.gd).

const ROWS := [
	{"label": "Move up", "action": &"move_up"},
	{"label": "Move left", "action": &"move_left"},
	{"label": "Move down", "action": &"move_down"},
	{"label": "Move right", "action": &"move_right"},
	{"label": "Close attack", "action": &"move_close"},
	{"label": "Ranged attack", "action": &"move_ranged"},
	{"label": "Defense", "action": &"move_defense"},
	{"label": "Crowd control", "action": &"move_crowd"},
	{"label": "Pause", "action": &"pause"},
]
const TRAINING_ROWS := [
	{"label": "Show hitboxes", "action": &"debug_hitboxes"},
	{"label": "Spawn a wave", "action": &"debug_next_wave"},
	{"label": "Switch element", "action": &"debug_element_select"},
]


## Every rebindable action, in screen order.
static func actions() -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Dictionary in ROWS + TRAINING_ROWS:
		out.append(row.action)
	return out
