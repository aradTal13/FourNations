extends Node
## Leaderboard test run (not part of the game). Uses a fake backend, no network, and its
## own cache file, so the real leaderboard and the player's cache are never touched.
## Plays Waves to game over with a run that makes the Top 5 (types "zuko 99" on the name
## screen) and one that doesn't, checks ties, offline play and the Firestore JSON.
## Prints PASS/FAIL lines and saves screenshots. Run from the project folder:
##   godot --path . res://tools/leaderboard_test.tscn -- <output folder>

const MENU := preload("res://ui/main_menu.tscn")
const ARENA := preload("res://arena/test_arena.tscn")
const TEST_CACHE := "user://leaderboard_test.cfg"

var _out: String = "user://leaderboard_test"
var _fake: FakeLeaderboardBackend
var _failures: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_tree().create_timer(120.0, true).timeout.connect(func() -> void:
		print("FAIL test run timed out")
		get_tree().quit(1))
	_run()


func _run() -> void:
	await _frames(1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CACHE))
	Leaderboard.cache_path = TEST_CACHE
	Leaderboard.load_cache()
	_fake = FakeLeaderboardBackend.new()
	Leaderboard.set_backend(_fake)
	_seed_board()
	await Leaderboard.refresh()

	await _test_json()
	await _test_qualifies_rules()
	_test_name_rules()
	await _test_run_makes_top5()
	await _test_run_misses_top5()
	await _test_offline()
	await _test_menu()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CACHE))
	print("RESULT %s (%d failure(s))" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- helpers -------------------------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(what: String, ok: bool) -> void:
	if not ok:
		_failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("shot ", shot_name)


## Waits (up to max_frames) for a node of the class to appear under root.
func _wait_for(cls: Variant, root: Node, max_frames: int = 600) -> Node:
	for i in max_frames:
		var found := _find(cls, root)
		if found != null:
			return found
		await get_tree().process_frame
	return null


func _find(cls: Variant, root: Node) -> Node:
	for n in root.find_children("*", "", true, false):
		if is_instance_of(n, cls):
			return n
	return null


## Types text with real key events (like a keyboard), one character per frame.
func _type(text: String) -> void:
	for c in text:
		var ev := InputEventKey.new()
		ev.unicode = c.unicode_at(0)
		ev.pressed = true
		Input.parse_input_event(ev)
		var up := ev.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await _frames(1)


func _key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _press(action: StringName, times: int = 1) -> void:
	for i in times:
		var down := InputEventAction.new()
		down.action = action
		down.pressed = true
		Input.parse_input_event(down)
		var up := InputEventAction.new()
		up.action = action
		up.pressed = false
		Input.parse_input_event(up)
		await _frames(1)


func _entry(entry_name: String, wave: int, element: String, created: String) -> Dictionary:
	return {"id": FirestoreClient.new_id(), "name": entry_name, "wave": wave, "element": element, "created": created}


func _seed_board() -> void:
	_fake.stored.assign([
		_entry("AAN", 10, "fire", "2026-11-01T10:00:00.000Z"),
		_entry("KAT", 8, "water", "2026-11-02T10:00:00.000Z"),
		_entry("TOF", 6, "earth", "2026-11-03T10:00:00.000Z"),
		_entry("SOK", 5, "air", "2026-11-04T10:00:00.000Z"),
		_entry("ZKO", 4, "fire", "2026-11-05T10:00:00.000Z"),
	])


## Waves until game over at `reached` waves. Returns the arena (still open).
func _waves_game_over(element: StringName, reached: int) -> TestArena:
	get_tree().paused = false
	GameState.mode = ModeData.Mode.WAVES
	var arena: TestArena = ARENA.instantiate()
	get_tree().root.add_child(arena)
	await _frames(3)
	arena.select.choose(element)
	await _frames(2)
	(arena.mode.get("_spawner") as WaveSpawner).wave_number = reached
	arena.player.health.take_damage(9999)
	return arena


func _close(node: Node) -> void:
	get_tree().paused = false
	node.queue_free()
	await _frames(3)


# --- tests -----------------------------------------------------------------------------

func _test_json() -> void:
	var entry := {"id": "abc123", "name": "ZUK", "wave": 7, "element": "water"}
	var body := FirestoreClient.commit_body(entry)
	var write: Dictionary = body.writes[0]
	_check("commit: create-only (exists=false)", write.currentDocument.exists == false)
	_check("commit: server sets created",
			write.updateTransforms[0].fieldPath == "created"
			and write.updateTransforms[0].setToServerValue == "REQUEST_TIME")
	_check("commit: fields", write.update.fields.name.stringValue == "ZUK"
			and write.update.fields.wave.integerValue == "7"
			and write.update.fields.element.stringValue == "water"
			and not write.update.fields.has("created")
			and String(write.update.name).ends_with("/%s/abc123" % OnlineData.COLLECTION))
	var q: Dictionary = FirestoreClient.top_query_body().structuredQuery
	_check("query: wave desc, created asc, limit 5",
			q.orderBy[0].field.fieldPath == "wave" and q.orderBy[0].direction == "DESCENDING"
			and q.orderBy[1].field.fieldPath == "created" and q.orderBy[1].direction == "ASCENDING"
			and q.limit == OnlineData.TOP_COUNT)
	# A real-shaped runQuery reply, sent through JSON text like the network would.
	var reply_text := JSON.stringify([
		{"document": {"name": "projects/p/databases/(default)/documents/scores/doc1",
			"fields": {"name": {"stringValue": "ZUK"}, "wave": {"integerValue": "7"},
				"element": {"stringValue": "water"},
				"created": {"timestampValue": "2026-12-13T09:15:02.481233Z"}}},
			"readTime": "2026-12-13T09:20:00Z"},
	])
	var parsed := FirestoreClient.parse_query(JSON.parse_string(reply_text))
	_check("parse: runQuery reply", parsed.size() == 1 and parsed[0].id == "doc1"
			and parsed[0].name == "ZUK" and parsed[0].wave == 7 and parsed[0].element == "water"
			and Leaderboard.date_of(parsed[0]) == "2026-12-13")
	_check("parse: empty board reply", FirestoreClient.parse_query(
			JSON.parse_string("[{\"readTime\": \"2026-12-13T09:20:00Z\"}]")).is_empty())
	var real := FirestoreClient.new()
	add_child(real)
	var r: Dictionary = await real.fetch_top()
	_check("real client with no config fails softly", not r.ok or OnlineData.configured())
	real.queue_free()


func _test_qualifies_rules() -> void:
	_check("board loaded: 10 8 6 5 4", _waves_of_board() == [10, 8, 6, 5, 4])
	_check("tie with 5th (4) does not qualify", not Leaderboard.qualifies(4))
	_check("5 qualifies", Leaderboard.qualifies(5))
	var tied := Leaderboard.top_of([
		_entry("LAT", 9, "air", "2026-12-02T10:00:00.900Z"),
		_entry("EAR", 9, "air", "2026-12-02T10:00:00.25Z"),
	])
	_check("tie goes to whoever set it first", tied[0].name == "EAR")


func _test_name_rules() -> void:
	_check("clean: '  a  b  ' -> 'A B'", OnlineData.clean_name("  a  b  ", true) == "A B")
	_check("clean: 'abcdefghij' -> 'ABCDEFG'", OnlineData.clean_name("abcdefghij") == "ABCDEFG")
	_check("clean: symbols and emoji dropped", OnlineData.clean_name("z!u@k#o 🔥9") == "ZUKO 9")
	_check("valid: 'ZUKO 99', 'A1', 'LEE', old 'ARD'", OnlineData.is_valid_name("ZUKO 99")
			and OnlineData.is_valid_name("A1") and OnlineData.is_valid_name("LEE") and OnlineData.is_valid_name("ARD"))
	_check("invalid: '', ' AB', 'AB ', 'A  B', 'abc', 'ABCDEFGH'", not OnlineData.is_valid_name("")
			and not OnlineData.is_valid_name(" AB") and not OnlineData.is_valid_name("AB ")
			and not OnlineData.is_valid_name("A  B") and not OnlineData.is_valid_name("abc")
			and not OnlineData.is_valid_name("ABCDEFGH"))


func _waves_of_board() -> Array:
	var waves := []
	for e in Leaderboard.board:
		waves.append(int(e.wave))
	return waves


func _test_run_makes_top5() -> void:
	var arena := await _waves_game_over(&"water", 7)
	var entry_screen := await _wait_for(NameEntry, arena) as NameEntry
	_check("wave 7 run: name entry shown", entry_screen != null)
	if entry_screen == null:
		await _close(arena)
		return
	_check("no game-over screen yet", _find(ResultScreen, arena) == null)
	_check("first time: PLAYER filled in", entry_screen.field.text == OnlineData.DEFAULT_NAME)
	await _type("!!")                   # replaces the selected PLAYER; symbols are dropped
	_check("symbols only: box empty, OK disabled", entry_screen.field.text == "" and entry_screen._ok.disabled)
	await _key(KEY_ENTER)
	_check("Enter on an empty name does nothing", _find(NameEntry, arena) != null)
	await _type("zuko 99x")             # lower case -> capitals, 8th character refused
	_check("typed 'zuko 99x' -> 'ZUKO 99'", entry_screen.field.text == "ZUKO 99")
	_check("OK enabled for a valid name", not entry_screen._ok.disabled)
	await _shot("1_name_entry")
	await _key(KEY_ENTER)               # confirm
	var result := await _wait_for(ResultScreen, arena) as ResultScreen
	_check("game-over screen after confirming", result != null)
	var sent: Dictionary = _fake.submitted.back() if _fake.submitted.size() > 0 else {}
	_check("submitted ZUKO 99 / 7 / water", sent.get("name") == "ZUKO 99" and sent.get("wave") == 7
			and sent.get("element") == "water")
	_check("board is now 10 8 7 6 5 (the 4 dropped off)", _waves_of_board() == [10, 8, 7, 6, 5])
	_check("ZUKO 99 is 3rd", Leaderboard.board[2].name == "ZUKO 99")
	var table: LeaderboardTable = _find(LeaderboardTable, result) as LeaderboardTable if result else null
	_check("table highlights the new entry", table != null and table.highlight_id == sent.get("id")
			and table.highlight_id == Leaderboard.board[2].id)
	await _frames(5)
	await _shot("2_game_over_top5")
	await _close(arena)


func _test_run_misses_top5() -> void:
	var count := _fake.submitted.size()
	var arena := await _waves_game_over(&"fire", 3)
	var result := await _wait_for(ResultScreen, arena) as ResultScreen
	_check("wave 3 run: straight to game over", result != null)
	_check("wave 3 run: no name entry", _find(NameEntry, arena) == null)
	_check("wave 3 run: nothing submitted", _fake.submitted.size() == count)
	var table: LeaderboardTable = _find(LeaderboardTable, result) as LeaderboardTable if result else null
	_check("wave 3 run: table shown, no highlight", table != null and table.highlight_id == "")
	await _frames(5)
	await _shot("3_game_over_no_entry")
	await _close(arena)


func _test_offline() -> void:
	_fake.fail = true
	var online := await Leaderboard.refresh()
	_check("offline: refresh reports offline", not online and not Leaderboard.online)
	_check("offline: last board kept", _waves_of_board() == [10, 8, 7, 6, 5])
	var arena := await _waves_game_over(&"earth", 9)
	var entry_screen := await _wait_for(NameEntry, arena) as NameEntry
	_check("offline: qualifying run still gets name entry", entry_screen != null)
	if entry_screen != null:
		_check("offline: last name filled in", entry_screen.field.text == "ZUKO 99")
		await _key(KEY_ENTER)          # confirm the last name
	var result := await _wait_for(ResultScreen, arena) as ResultScreen
	_check("offline: game over still shown", result != null)
	_check("offline: run queued, not lost", Leaderboard.pending.size() == 1
			and Leaderboard.pending[0].wave == 9 and Leaderboard.pending[0].name == "ZUKO 99")
	var cfg := ConfigFile.new()
	cfg.load(TEST_CACHE)
	_check("offline: queue saved to disk", (cfg.get_value("board", "pending", []) as Array).size() == 1)
	_check("offline: shown on the board", Leaderboard.board[1].wave == 9)
	await _frames(5)
	await _shot("4_offline_game_over")
	await _close(arena)

	_fake.fail = false
	online = await Leaderboard.refresh()
	_check("back online: queued run uploaded", online and Leaderboard.pending.is_empty()
			and _fake.submitted.back().wave == 9)
	_check("back online: board 10 9 8 7 6", _waves_of_board() == [10, 9, 8, 7, 6])


func _test_menu() -> void:
	var menu := MENU.instantiate()
	get_tree().root.add_child(menu)
	await _frames(10)
	menu.call("_show_leaderboard")
	await _frames(15)
	_check("menu: leaderboard table shown", _find(LeaderboardTable, menu) != null)
	await _shot("5_menu_leaderboard")
	_fake.fail = true
	await Leaderboard.refresh()
	await _frames(3)
	await _shot("6_menu_offline")
	_fake.fail = false
	await _close(menu)
