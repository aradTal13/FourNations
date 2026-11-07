class_name AgniKaiMode
extends GameMode
## Agni Kai: a best-of-3 duel against a computer bender (enemies/bender.gd) whose element
## is random but never the player's. Each round: reset, "3, 2, 1, Fight!", fight to 0 HP.

const BENDER_SCENE := preload("res://enemies/bender.tscn")

var _rival: Bender
var _round: int = 0
var _player_wins: int = 0
var _rival_wins: int = 0
var _round_live: bool = false


func start() -> void:
	var options: Array[StringName] = []
	for id: StringName in MoveData.ELEMENT_ORDER:
		if id != GameState.player_element and MoveData.is_playable(id):
			options.append(id)
	GameState.opponent_element = options.pick_random()
	if GameState.opponent_override != &"":
		GameState.opponent_element = GameState.opponent_override
	_rival = BENDER_SCENE.instantiate()
	_rival.element_id = GameState.opponent_element
	_rival.position = ModeData.AGNI_KAI.opponent_start
	arena.add_child(_rival)
	arena.hud.show_opponent(_rival, GameState.opponent_element)
	player().died.connect(_on_round_decided.bind(false))
	_rival.died.connect(_on_round_decided.bind(true))
	_start_round()


func _start_round() -> void:
	_round += 1
	var rules: Dictionary = ModeData.AGNI_KAI
	_clear_arena()
	player().reset_for_round(rules.player_start, Vector2.RIGHT)
	_rival.reset_for_round(rules.opponent_start, Vector2.LEFT)
	_set_fighting(false)
	arena.hud.set_rounds(_player_wins, _rival_wins, rules.rounds_to_win)
	var vs := "%s vs %s" % [MoveData.ELEMENTS[GameState.player_element].name,
			MoveData.ELEMENTS[GameState.opponent_element].name]
	await arena.banner.countdown("Round %d   ·   %s" % [_round, vs], rules.countdown)
	_set_fighting(true)
	_round_live = true
	arena.banner.flash("Fight!", "", rules.fight_text_time)


func _set_fighting(on: bool) -> void:
	player().set_controls(on)
	_rival.active = on


func _on_round_decided(player_won: bool) -> void:
	if not _round_live:
		return
	_round_live = false
	_set_fighting(false)
	var rules: Dictionary = ModeData.AGNI_KAI
	if player_won:
		_player_wins += 1
	else:
		_rival_wins += 1
	arena.hud.set_rounds(_player_wins, _rival_wins, rules.rounds_to_win)
	var match_over: bool = _player_wins >= rules.rounds_to_win or _rival_wins >= rules.rounds_to_win
	if not match_over:
		arena.banner.flash("Round won!" if player_won else "Round lost", "", rules.round_end_pause)
	await wait(rules.round_end_pause)
	if match_over:
		var won := _player_wins > _rival_wins
		var lines: Array[String] = ["%d - %d against the %s bender" % [_player_wins, _rival_wins,
				MoveData.ELEMENTS[GameState.opponent_element].name]]
		ResultScreen.open(arena, "Victory!" if won else "Defeat", lines, [
			["Rematch", GameState.start.bind(ModeData.Mode.AGNI_KAI)],
			["Main Menu", GameState.to_menu],
		])
	else:
		_start_round()


## Removes projectiles, walls and spike lines left over from the last round.
func _clear_arena() -> void:
	for node in arena.get_children():
		if node is Projectile or node is StoneWall or node is SpikeLine:
			node.queue_free()
