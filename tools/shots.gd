extends Node
## Screenshot run for checking art (not part of the game). Opens the test arena, uses
## every move of every element next to the dummies, applies each status effect, spawns
## enemy waves, and saves PNGs. Run from the project folder:
##   godot --path . res://tools/shots.tscn -- <output folder>

var _out: String = "user://shots"
var _arena: Node
var _player: Player


func _ready() -> void:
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


func _run() -> void:
	_arena = load("res://arena/test_arena.tscn").instantiate()
	(_arena.get_node("ElementSelect") as ElementSelect).show_on_start = false
	add_child(_arena)
	_player = _arena.get_node("Player")
	await _frames(20)
	await _shot("00_arena")

	for element: StringName in MoveData.ELEMENT_ORDER:
		_player.move_slots.set_element(element)
		await _frames(2)
		var i := 0
		for slot: StringName in MoveData.SLOTS:
			# Stand left of Dummy4 (400, 360), facing it.
			_player.position = Vector2(310, 360)
			_player.facing = Vector2.RIGHT
			_player.knockback_velocity = Vector2.ZERO
			await _frames(2)
			var move: Move = _player.move_slots.get_move(slot)
			move.cooldown_left = 0.0
			move.try_use()
			var wait := {&"close": 5, &"ranged": 14, &"defense": 12, &"crowd": 10}[slot] as int
			if element == &"earth" and slot == &"ranged":
				wait = 20
			if element == &"air" and slot == &"crowd":
				wait = 30
			await _frames(wait)
			await _shot("%s_%d_%s" % [element, i + 1, slot])
			i += 1
			await _frames(70)
		# Facing left and up, to check mirroring.
		_player.position = Vector2(500, 360)
		_player.facing = Vector2.LEFT
		var close: Move = _player.move_slots.get_move(&"close")
		close.cooldown_left = 0.0
		close.try_use()
		await _frames(int(close.data.get("windup", 0.0) * 60.0) + 3)  # just after the windup
		await _shot("%s_5_close_left" % element)
		await _frames(40)

	# Status effects on the dummies.
	_player.position = Vector2(640, 560)
	var d: Array = _arena.get_node("Dummies").get_children()
	(d[0] as Actor).status.apply({"type": &"burn", "dps": 3, "duration": 3.0})
	(d[1] as Actor).status.apply({"type": &"stun", "duration": 3.0})
	(d[2] as Actor).status.apply({"type": &"freeze", "duration": 2.25})
	(d[3] as Actor).status.apply({"type": &"slow", "amount": 0.4, "duration": 3.0})
	await _frames(20)
	await _shot("status_1")
	await _frames(100)   # freeze is cracking now
	await _shot("status_2_freeze_crack")
	await _frames(18)
	await _shot("status_3_freeze_shatter")

	# Enemies.
	var spawner: WaveSpawner = _arena.get_node("WaveSpawner")
	_player.move_slots.set_element(&"fire")
	_player.position = Vector2(640, 400)
	spawner.wave_number = 2
	spawner.spawn_next_wave()
	await _frames(20)
	await _shot("enemies_1_spawn")
	for k in 6:
		await _frames(25)
		await _shot("enemies_%d" % (k + 2))
	get_tree().quit()
