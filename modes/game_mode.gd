class_name GameMode
extends Node
## Base for the mode controllers. The arena adds one for GameState.mode, opens the element
## picker, then calls start(). Modes can reach the arena's player, HUD and banner.

var arena: TestArena


func player() -> Player:
	return arena.player


## Called once the player has picked an element.
func start() -> void:
	pass


## Seconds-long wait that stops while the game is paused.
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
