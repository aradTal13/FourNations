extends Node
## Session state shared by the menu and the arena. Autoloaded as "GameState".
## Nothing here is saved to disk (no save system yet).

var mode: ModeData.Mode = ModeData.Mode.TRAINING
## The player's last element pick (pre-selected next time).
var player_element: StringName = PlayerStats.STARTING_ELEMENT
## Agni Kai opponent for the current match.
var opponent_element: StringName = &""
## Highest wave reached in Waves mode this session.
var best_wave: int = 0
## Testing only (tools/shots.gd): forces the Agni Kai opponent's element. &"" = random.
var opponent_override: StringName = &""


## Opens the arena in the given mode.
func start(p_mode: ModeData.Mode) -> void:
	mode = p_mode
	get_tree().paused = false
	get_tree().change_scene_to_file(ModeData.ARENA_SCENE)


func to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ModeData.MENU_SCENE)
