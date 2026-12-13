class_name FirestoreClient
extends Node
## Talks to Cloud Firestore through its REST API with Godot's HTTPRequest (no addon).
## Two calls, both awaited, both return a Dictionary and never throw:
##   fetch_top() -> {ok: bool, entries: Array[Dictionary], error: String}
##   submit(entry) -> {ok: bool, created: String, error: String}
## An entry is {id, name, wave, element, created}; created is an RFC 3339 time string.
## Tests swap this for a fake with the same two methods (see Leaderboard.backend).

const BASE := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents"
const ID_CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
const ID_LENGTH: int = 20


func fetch_top() -> Dictionary:
	if not OnlineData.configured():
		return {"ok": false, "entries": [], "error": "not configured"}
	var reply := await _post(":runQuery", top_query_body())
	if not reply.ok:
		return {"ok": false, "entries": [], "error": reply.error}
	return {"ok": true, "entries": parse_query(reply.data), "error": ""}


func submit(entry: Dictionary) -> Dictionary:
	if not OnlineData.configured():
		return {"ok": false, "created": "", "error": "not configured"}
	var reply := await _post(":commit", commit_body(entry))
	if not reply.ok:
		return {"ok": false, "created": "", "error": reply.error}
	var created := ""
	var results: Array = (reply.data as Dictionary).get("writeResults", [])
	if results.size() > 0:
		var transforms: Array = results[0].get("transformResults", [])
		if transforms.size() > 0:
			created = transforms[0].get("timestampValue", "")
	return {"ok": true, "created": created, "error": ""}


# --- JSON (static so tests can check it without a network) ------------------------

static func documents_url() -> String:
	return BASE % OnlineData.PROJECT_ID


static func top_query_body() -> Dictionary:
	return {"structuredQuery": {
		"from": [{"collectionId": OnlineData.COLLECTION}],
		"orderBy": [
			{"field": {"fieldPath": "wave"}, "direction": "DESCENDING"},
			{"field": {"fieldPath": "created"}, "direction": "ASCENDING"},
		],
		"limit": OnlineData.TOP_COUNT,
	}}


## One create: fails if the id exists; "created" is set by the server's clock.
static func commit_body(entry: Dictionary) -> Dictionary:
	var path := "projects/%s/databases/(default)/documents/%s/%s" % [
			OnlineData.PROJECT_ID, OnlineData.COLLECTION, entry.id]
	return {"writes": [{
		"update": {"name": path, "fields": {
			"name": {"stringValue": entry.name},
			"wave": {"integerValue": str(entry.wave)},
			"element": {"stringValue": entry.element},
		}},
		"updateTransforms": [{"fieldPath": "created", "setToServerValue": "REQUEST_TIME"}],
		"currentDocument": {"exists": false},
	}]}


## runQuery answers with an array of {document: {...}} (or just {readTime} when empty).
static func parse_query(data: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not data is Array:
		return out
	for row: Variant in data:
		if row is Dictionary and (row as Dictionary).has("document"):
			var entry := parse_document(row.document)
			if not entry.is_empty():
				out.append(entry)
	return out


static func parse_document(doc: Dictionary) -> Dictionary:
	var f: Dictionary = doc.get("fields", {})
	if not (f.has("name") and f.has("wave")):
		return {}
	return {
		"id": String(doc.get("name", "")).get_file(),
		"name": String(f.name.get("stringValue", "")),
		"wave": int(String(f.wave.get("integerValue", "0"))),
		"element": String(f.get("element", {}).get("stringValue", "")),
		"created": String(f.get("created", {}).get("timestampValue", "")),
	}


static func new_id() -> String:
	var s := ""
	for i in ID_LENGTH:
		s += ID_CHARS[randi() % ID_CHARS.length()]
	return s


# --- HTTP ---------------------------------------------------------------------

## POSTs JSON to documents<suffix>. Returns {ok, data, error}.
func _post(suffix: String, body: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = OnlineData.TIMEOUT
	http.accept_gzip = false  # the browser already unzips; Godot unzipping again fails on web
	add_child(http)
	var url := "%s%s?key=%s" % [documents_url(), suffix, OnlineData.API_KEY.uri_encode()]
	var err := http.request(url, PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"ok": false, "data": null, "error": "request failed (%d)" % err}
	var reply: Array = await http.request_completed
	http.queue_free()
	var result: int = reply[0]
	var code: int = reply[1]
	var text := (reply[3] as PackedByteArray).get_string_from_utf8()
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "data": null, "error": "network error (%d)" % result}
	var data: Variant = JSON.parse_string(text)
	if code < 200 or code >= 300:
		return {"ok": false, "data": data, "error": "HTTP %d" % code}
	return {"ok": true, "data": data, "error": ""}
