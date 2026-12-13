class_name WavesMode
extends GameMode
## Waves: endless waves that keep getting harder (data/waves.gd). A "Wave N" countdown
## before each one, a small heal after clearing it, and a game-over screen at 0 HP.

var _spawner: WaveSpawner
var _over: bool = false


func _ready() -> void:
	_spawner = WaveSpawner.new()
	arena.add_child(_spawner)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	player().died.connect(_on_player_died)


func start() -> void:
	_next_wave()


func _next_wave() -> void:
	var n := _spawner.wave_number + 1
	await arena.banner.countdown("Wave %d" % n, WaveData.COUNTDOWN_TIME)
	if not _over:
		_spawner.spawn_wave(n)


func _on_wave_cleared(n: int) -> void:
	if _over:
		return
	player().health.heal(WaveData.CLEAR_HEAL)
	if WaveData.CLEAR_HEAL > 0:
		DamageNumber.spawn_text(player(), "+%d" % WaveData.CLEAR_HEAL, Color(0.4, 1.0, 0.5))
	arena.banner.flash("Wave %d cleared" % n, "", WaveData.CLEARED_TEXT_TIME)
	await wait(WaveData.CLEARED_TEXT_TIME)
	_next_wave()


func _on_player_died() -> void:
	if _over:
		return
	_over = true
	var reached := maxi(_spawner.wave_number, 1)
	var new_best := reached > GameState.best_wave
	GameState.best_wave = maxi(GameState.best_wave, reached)
	await wait(ModeData.WAVES_GAME_OVER_DELAY)
	var new_id := await _leaderboard_entry(reached)
	var lines: Array[String] = ["You reached wave %d" % reached]
	lines.append("New best!" if new_best else "Best this session: wave %d" % GameState.best_wave)
	ResultScreen.open(arena, "Game Over", lines, [
		["Retry", GameState.start.bind(ModeData.Mode.WAVES)],
		["Main Menu", GameState.to_menu],
	], LeaderboardTable.create(new_id))


## Online Top 5: refresh (gives up after OnlineData.TIMEOUT and uses the last known board),
## and if the run makes it, the arcade name entry. Returns the new entry's id, or "".
func _leaderboard_entry(reached: int) -> String:
	get_tree().paused = true  # freeze the arena while we wait on the network
	await Leaderboard.refresh()
	if not Leaderboard.qualifies(reached):
		return ""
	var entry_screen := NameEntry.open(arena, reached, GameState.player_element, Leaderboard.last_initials)
	var initials: String = await entry_screen.confirmed
	var entry: Dictionary = await Leaderboard.submit(initials, reached, GameState.player_element)
	return entry.id
