extends Node
## Online Top 5 for Waves. Autoloaded as "Leaderboard"; keeps working while the game is
## paused (game over). Talks to Firestore through `backend` (FirestoreClient; tests plug in
## a fake). Never blocks play: when the network is down it says so (online = false), keeps
## the last known board, and queues new scores to send on the next successful refresh().
## Board, queue and last initials are kept in OnlineData.CACHE_PATH.

signal changed

## FirestoreClient or a stand-in with the same fetch_top() / submit() methods.
var backend: Node
## Last known top entries, best first: {id, name, wave, element, created, pending?}.
var board: Array[Dictionary] = []
## Scores that could not be sent yet.
var pending: Array[Dictionary] = []
## Result of the last request; false until the first refresh succeeds.
var online: bool = false
## True while a refresh is running (the table shows "Loading...").
var loading: bool = false
var last_initials: String = ""
## Tests point this at their own file so the player's cache is untouched.
var cache_path: String = OnlineData.CACHE_PATH


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_backend(FirestoreClient.new())
	load_cache()


func set_backend(new_backend: Node) -> void:
	if backend != null:
		backend.queue_free()
	backend = new_backend
	add_child(backend)


## Sends queued scores, then fetches the board. Returns whether it is online.
func refresh() -> bool:
	loading = true
	changed.emit()
	var sent_all := await _send_pending()
	var reply: Dictionary = await backend.fetch_top()
	loading = false
	online = reply.ok and sent_all
	if reply.ok:
		var fresh: Array[Dictionary] = []
		fresh.assign(reply.entries)
		fresh.append_array(pending)  # still unsent: show them locally
		board = top_of(fresh)
	save_cache()
	changed.emit()
	return online


## Would a run reaching this wave make the board? Ties lose to the earlier entry.
func qualifies(wave: int) -> bool:
	if wave < 1:
		return false
	if board.size() < OnlineData.TOP_COUNT:
		return true
	return wave > int(board[OnlineData.TOP_COUNT - 1].wave)


## Sends a new score (or queues it when offline) and puts it on the board.
## Returns the entry; its id identifies the row to highlight.
func submit(initials: String, wave: int, element: StringName) -> Dictionary:
	var entry := {
		"id": FirestoreClient.new_id(),
		"name": initials,
		"wave": clampi(wave, 1, OnlineData.WAVE_MAX),
		"element": String(element),
		"created": now_string(),
	}
	last_initials = initials
	var reply: Dictionary = await backend.submit(entry)
	if reply.ok:
		online = true
		if reply.created != "":
			entry.created = reply.created
	elif _retryable(reply.error):
		online = false
		entry.pending = true
		pending.append(entry)
	var all := board.duplicate()
	all.append(entry)
	board = top_of(all)
	save_cache()
	changed.emit()
	return entry


## Tries each queued score once. Rejected ones are dropped; returns false on network trouble.
func _send_pending() -> bool:
	var still: Array[Dictionary] = []
	var ok := true
	for entry in pending:
		if not ok:
			still.append(entry)
			continue
		var send := entry.duplicate()
		send.erase("pending")
		var reply: Dictionary = await backend.submit(send)
		if not reply.ok and _retryable(reply.error):
			ok = false
			still.append(entry)
	pending = still
	return ok


## Network trouble or server hiccup: worth retrying. Rule rejections (4xx) are not.
func _retryable(error: String) -> bool:
	return not (error.begins_with("HTTP 4") and error != "HTTP 429")


# --- Sorting --------------------------------------------------------------------

## Best first: highest wave, then the earliest time. Trimmed to TOP_COUNT.
static func top_of(entries: Array) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = []
	sorted.assign(entries)
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.wave) != int(b.wave):
			return int(a.wave) > int(b.wave)
		return time_value(a.created) < time_value(b.created))
	return sorted.slice(0, OnlineData.TOP_COUNT)


## RFC 3339 UTC string ("2026-12-13T10:20:30.123456Z") -> seconds, fraction included.
static func time_value(text: String) -> float:
	if text.length() < 19:
		return INF
	var seconds := float(Time.get_unix_time_from_datetime_string(text.substr(0, 19)))
	var dot := text.find(".")
	if dot == 19:
		var digits := text.substr(20).trim_suffix("Z")
		seconds += float("0." + digits)
	return seconds


static func now_string() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


## "2026-12-13" from an entry's time.
static func date_of(entry: Dictionary) -> String:
	return String(entry.get("created", "")).substr(0, 10)


# --- Cache --------------------------------------------------------------------------

func load_cache() -> void:
	board.clear()
	pending.clear()
	last_initials = ""
	var cfg := ConfigFile.new()
	if cfg.load(cache_path) != OK:
		return
	board.assign(cfg.get_value("board", "entries", []))
	pending.assign(cfg.get_value("board", "pending", []))
	last_initials = cfg.get_value("board", "initials", "")


func save_cache() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("board", "entries", board)
	cfg.set_value("board", "pending", pending)
	cfg.set_value("board", "initials", last_initials)
	cfg.save(cache_path)
