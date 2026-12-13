extends Node
## Touch controls test. Fakes finger touches and drags (InputEventScreenTouch/Drag) in
## Training and checks the player walks, turns, uses moves, and that the controls hide
## when a key is pressed.
##   Logic:       godot --headless --path . res://tools/touch_test.tscn
##   Screenshots: godot --path . res://tools/touch_test.tscn -- shots <output folder>
## (The screenshot run resizes the window to phone shapes; it needs a real window.)

var f: int = 0
var mode: String = "logic"
var out_dir: String = ""
var arena: TestArena
var player: Player
var controls: TouchControls
var results: Array[String] = []
var close_uses: int = 0
var start_pos := Vector2.ZERO
var cd_after_tap: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps testing while the game is paused
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "shots":
		mode = "shots"
		out_dir = args[1]
	GameState.mode = ModeData.Mode.TRAINING
	arena = load(ModeData.ARENA_SCENE).instantiate()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	player = arena.player
	for c in arena.get_children():
		if c is TouchControls:
			controls = c
	# Clear the training dummies so nothing interferes with walking.
	var dummies := arena.get_node_or_null("Dummies")
	if dummies != null:
		dummies.queue_free()


func check(label: String, ok: bool, detail: Variant = "") -> void:
	results.append(("PASS " if ok else "FAIL ") + label + "  (" + str(detail) + ")")


## Real touches arrive in window pixels and Godot maps them into the 1280x720-based game
## view; fake ones must do the same (the headless window is tiny and stretched).
func to_window(view_pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * view_pos


## A point on the left (joystick) side, measured from the bottom of the view.
func stick(x: float, from_bottom: float) -> Vector2:
	return Vector2(x, get_viewport().get_visible_rect().size.y - from_bottom)


func touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = to_window(pos)
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = to_window(pos)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func mouse_motion(relative: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.device = 0                       # not marked as emulated, like the web engine's pointermove
	ev.position = to_window(stick(300, 220))
	ev.relative = relative
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func finish() -> void:
	print("[touch]")
	var failed := 0
	for r in results:
		print("  ", r)
		if r.begins_with("FAIL"):
			failed += 1
	print("  %d checks, %d failed" % [results.size(), failed])
	get_tree().quit(1 if failed > 0 else 0)


func _physics_process(_delta: float) -> void:
	f += 1
	if mode == "shots":
		_shots()
	else:
		_logic()


func _logic() -> void:
	match f:
		3:
			arena.select.choose(&"fire")
			player.position = Vector2(640, 360)
			player.move_slots.get_move(&"close").started.connect(func() -> void: close_uses += 1)
		5:
			touch(0, stick(300, 220), true)   # first touch turns touch mode on
		7:
			check("touch turns touch mode on", TouchInput.active)
			check("controls shown", controls.visible)
			var icons_hidden := true
			for n in arena.hud.find_children("*", "HBoxContainer", true, false):
				icons_hidden = icons_hidden and not (n as Control).visible
			check("HUD move icons hidden (buttons show them)", icons_hidden)
			start_pos = player.position
			drag(0, stick(380, 220))           # push the stick fully right
		10, 14, 18, 22:
			mouse_motion(Vector2(6, 0))          # what a phone browser sends while the finger moves
		30:
			check("finger pointer-moves keep touch mode on", TouchInput.active and controls.visible)
			var moved := player.position.x - start_pos.x
			check("joystick walks the player right", moved > 60.0, "%.0f px" % moved)
			check("player faces right", player.facing.is_equal_approx(Vector2.RIGHT), player.facing)
			drag(0, stick(300, 300))           # now straight up
		45:
			check("stick up turns the player up", player.facing.is_equal_approx(Vector2.UP), player.facing)
			touch(0, stick(300, 300), false)
			start_pos = player.position
		52:
			check("letting go stops the player", player.position.distance_to(start_pos) < 3.0,
					"%.1f px" % player.position.distance_to(start_pos))
			for slot_i in [1, 2, 3]:  # ranged, defense, crowd
				var c := controls.button_center(slot_i)
				touch(1, c, true)
				touch(1, c, false)
		56:
			check("joystick and other taps never fire Flame Jab", close_uses == 0, close_uses)
			for slot: StringName in [&"ranged", &"defense", &"crowd"]:
				var m := player.move_slots.get_move(slot)
				check("tap uses %s" % m.display_name(), m.cooldown_left > 0.0 or m.is_busy(),
						"cd %.2f" % m.cooldown_left)
			close_uses = 0
			var c := controls.button_center(0)
			touch(2, c, true)
			touch(2, c, false)
		60:
			var m := player.move_slots.get_move(&"close")
			cd_after_tap = m.cooldown_left
			check("tap uses Flame Jab", close_uses == 1, close_uses)
			var c := controls.button_center(0)
			touch(2, c, true)                     # tap again right away: still on cooldown
			touch(2, c, false)
		66:
			check("a tap during the cooldown does nothing", close_uses == 1, close_uses)
		90:
			close_uses = 0
			touch(3, controls.button_center(0), true)   # hold Close for 1 s
		150:
			touch(3, controls.button_center(0), false)
			check("holding Close keeps jabbing (~3 in 1 s)", close_uses >= 3, close_uses)
		160:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_SHIFT
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
		163:
			check("a key press hides the touch controls", not TouchInput.active and not controls.visible)
			touch(0, stick(300, 220), true)
			touch(0, stick(300, 220), false)
		166:
			check("touching again shows them", TouchInput.active and controls.visible)
		240:
			mouse_motion(Vector2(8, 0))          # a real mouse, over a second after the last touch
		243:
			check("a real mouse later hides the touch controls", not TouchInput.active)
			touch(0, stick(300, 220), true)
			touch(0, stick(300, 220), false)
		246:
			var pause_btn: Button = null
			for b in controls.find_children("*", "Button", true, false):
				if (b as Button).text == TouchData.PAUSE_TEXT:
					pause_btn = b
			check("Pause button exists", pause_btn != null)
			if pause_btn != null:
				pause_btn.pressed.emit()
		250:
			check("Pause button pauses the game", get_tree().paused)
			finish()


## Phone-shaped screenshots: a fight with the stick held, name entry, pause, portrait.
func _shots() -> void:
	match f:
		1:
			DisplayServer.window_set_size(Vector2i(1200, 540))   # 20:9, like most Android phones
		3:
			arena.select.choose(&"water")
			player.position = Vector2(640, 420)
			var wave := arena.get_node_or_null("Mode")
			for c in arena.get_children():
				if c is WaveSpawner:
					(c as WaveSpawner).spawn_wave(3)
		60:
			touch(0, Vector2(260, 560), true)
			drag(0, Vector2(310, 530))
			touch(1, controls.button_center(0), true)
		75:
			_save("touch_fight_20x9.png")
			touch(1, controls.button_center(0), false)
			touch(0, Vector2(310, 530), false)
		80:
			DisplayServer.window_set_size(Vector2i(1170, 540))   # 19.5:9, like an iPhone
		90:
			_save("touch_fight_iphone.png")
			NameEntry.open(arena, 7, &"water", "ZUK")
		95:
			_save("touch_name_entry.png")
			for c in arena.get_children():
				if c is NameEntry:
					(c as NameEntry)._confirm()
			get_tree().paused = false
		100:
			for b in controls.find_children("*", "Button", true, false):
				if (b as Button).text == TouchData.PAUSE_TEXT:
					(b as Button).pressed.emit()
		105:
			_save("touch_pause.png")
			DisplayServer.window_set_size(Vector2i(540, 1170))   # portrait
		115:
			_save("touch_portrait.png")
			get_tree().quit()


func _save(file_name: String) -> void:
	var path := out_dir.path_join(file_name)
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
