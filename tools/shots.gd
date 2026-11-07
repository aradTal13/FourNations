extends Node
## Screenshot run for checking the game (not part of the game). Visits the menus, plays
## every move in Training, runs Waves to game over, and plays Agni Kai against each rival
## element, printing which moves the AI used. Saves PNGs. Run from the project folder:
##   godot --path . res://tools/shots.tscn -- <output folder>

const MENU := preload("res://ui/main_menu.tscn")
const ARENA := preload("res://arena/test_arena.tscn")

var _out: String = "user://shots"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps running while the game is paused
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("shot ", shot_name)


## Opens the arena in a mode and picks an element (the menu normally does this).
func _arena(mode: ModeData.Mode, element: StringName) -> TestArena:
	get_tree().paused = false
	GameState.mode = mode
	var arena: TestArena = ARENA.instantiate()
	get_tree().root.add_child(arena)
	await _frames(3)
	arena.select.choose(element)
	await _frames(2)
	return arena


func _close(node: Node) -> void:
	get_tree().paused = false
	for child in get_tree().root.get_children():
		if child is CanvasLayer and child.get_parent() == get_tree().root:
			child.queue_free()
	node.queue_free()
	await _frames(3)


func _run() -> void:
	await _frames(1)  # let the root finish setting up before adding scenes
	await _menus()
	await _training()
	await _waves()
	for element: StringName in [&"fire", &"earth", &"water", &"air"]:
		await _agni_kai(element)
	get_tree().quit()


func _menus() -> void:
	var menu := MENU.instantiate()
	get_tree().root.add_child(menu)
	await _frames(10)
	await _shot("menu_1_main")
	menu.call("_show_play")
	await _frames(3)
	await _shot("menu_2_play")
	menu.call("_show_controls")
	await _frames(3)
	await _shot("menu_3_controls")
	await _close(menu)


func _training() -> void:
	var arena := await _arena(ModeData.Mode.TRAINING, &"fire")
	var player := arena.player
	await _frames(10)
	await _shot("training_1")
	for element: StringName in MoveData.ELEMENT_ORDER:
		player.move_slots.set_element(element)
		for slot: StringName in MoveData.SLOTS:
			player.position = Vector2(310, 360)
			player.facing = Vector2.RIGHT
			var move := player.move_slots.get_move(slot)
			move.cooldown_left = 0.0
			move.try_use()
			await _frames(int(move.data.get("windup", 0.0) * 60.0) + 8)
			await _shot("training_%s_%s" % [element, slot])
			await _frames(40)
	await _close(arena)


func _waves() -> void:
	GameState.best_wave = 0
	var arena := await _arena(ModeData.Mode.WAVES, &"water")
	await _frames(70)
	await _shot("waves_1_countdown")
	await _frames(180)
	await _shot("waves_2_wave1")
	_kill_enemies(arena)
	await _frames(20)
	await _shot("waves_3_cleared")
	await _frames(240)
	await _shot("waves_4_wave2")
	arena.player.health.take_damage(999)
	await _frames(90)
	await _shot("waves_5_game_over")
	await _close(arena)


func _kill_enemies(arena: Node) -> void:
	for node in arena.get_children():
		if node is Enemy and not (node as Enemy).is_dead():
			(node as Enemy).health.take_damage(9999)


func _agni_kai(rival_element: StringName) -> void:
	GameState.opponent_override = rival_element
	var player_element: StringName = &"fire" if rival_element != &"fire" else &"water"
	var arena := await _arena(ModeData.Mode.AGNI_KAI, player_element)
	var rival: Bender = null
	for node in arena.get_children():
		if node is Bender:
			rival = node
	var used := {}
	for slot: StringName in rival.move_slots.moves:
		used[slot] = 0
		rival.move_slots.moves[slot].started.connect(func() -> void: used[slot] += 1)
	await _frames(60)
	await _shot("agni_%s_1_countdown" % rival_element)
	await _frames(150)
	# Player stands still, walking toward the rival now and then, firing ranged moves.
	for k in 8:
		var p := arena.player
		p.position = p.position.move_toward(rival.position, 60.0)
		p.facing = Actor.snap_to_8(rival.position - p.position)
		if k % 2 == 0:
			var ranged := p.move_slots.get_move(&"ranged")
			ranged.cooldown_left = 0.0
			ranged.try_use()
		await _frames(45)
		if k == 3:
			await _shot("agni_%s_2_fight" % rival_element)
	print("AI %s used: %s" % [rival_element, used])
	await _shot("agni_%s_3_fight" % rival_element)
	rival.health.take_damage(9999)
	await _frames(30)
	await _shot("agni_%s_4_round_won" % rival_element)
	await _frames(300)
	rival.health.take_damage(9999)
	await _frames(150)
	await _shot("agni_%s_5_result" % rival_element)
	GameState.opponent_override = &""
	await _close(arena)
