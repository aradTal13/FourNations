class_name FakeLeaderboardBackend
extends FirestoreClient
## Test stand-in for Firestore (tools only, not exported): keeps scores in memory, answers
## after a few frames, and can pretend the network is down (fail = true).

var stored: Array[Dictionary] = []
var submitted: Array[Dictionary] = []
var fail: bool = false
var delay_frames: int = 3


func fetch_top() -> Dictionary:
	await _delay()
	if fail:
		return {"ok": false, "entries": [], "error": "network error (fake)"}
	return {"ok": true, "entries": Leaderboard.top_of(stored), "error": ""}


func submit(entry: Dictionary) -> Dictionary:
	await _delay()
	if fail:
		return {"ok": false, "created": "", "error": "network error (fake)"}
	var saved := entry.duplicate()
	saved.created = Leaderboard.now_string()
	stored.append(saved)
	submitted.append(saved)
	return {"ok": true, "created": saved.created, "error": ""}


func _delay() -> void:
	for i in delay_frames:
		await get_tree().process_frame
