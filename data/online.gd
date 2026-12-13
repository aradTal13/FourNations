class_name OnlineData
## Online leaderboard settings: Firebase project, limits and screen text. The ONLY place
## the Firebase config lives (tools/deploy_web.ps1 reads PROJECT_ID from here too).
##
## PROJECT_ID and API_KEY come from the Firebase console (Project settings > Your apps >
## Web app config). The web API key is a public identifier, not a password: it ships in
## every build. firestore.rules is what protects the data. Leave both empty to play offline.

const PROJECT_ID: String = "fournations-c7f0d"
const API_KEY: String = "AIzaSyARx32iJbF2ki1zZjoexCWNrggL8ijoDuw"

## Firestore collection for Waves scores.
const COLLECTION: String = "scores"
const TOP_COUNT: int = 5
## Player names: typed freely, 1..NAME_MAX_LENGTH characters from NAME_CHARS (capitals,
## digits and single spaces, never at the start or end). KEEP IN STEP with the name check
## in firestore.rules.
const NAME_MAX_LENGTH: int = 7
const NAME_CHARS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 "
## Filled in (selected) the first time, before the player has a last-used name.
const DEFAULT_NAME: String = "PLAYER"
## Highest wave the server accepts. KEEP IN STEP with WAVE_MAX in firestore.rules.
const WAVE_MAX: int = 500
## Seconds before a request counts as failed (then the game carries on offline).
const TIMEOUT: float = 5.0

## Local files (user://): last known board, unsent scores, last initials used.
const CACHE_PATH: String = "user://leaderboard.cfg"

## Screen text.
const TITLE: String = "Top 5 - Waves"
const NEW_HIGH_SCORE: String = "NEW HIGH SCORE"
const ENTER_NAME: String = "Enter your name"
const ENTRY_HINT: String = "Letters, numbers and spaces, up to 7.   Enter: confirm"
const OFFLINE: String = "Leaderboard offline"
const LOADING: String = "Loading..."
const PENDING: String = "Your score will be sent when the leaderboard is back online."
const EMPTY_ROW: String = "---"


static func configured() -> bool:
	return PROJECT_ID != "" and API_KEY != ""


## Turns whatever was typed into an allowed name: capitals, drops other characters,
## single spaces only, at most NAME_MAX_LENGTH. Leading spaces go; a trailing space is
## kept while typing (so "ZUKO " can become "ZUKO 9") unless trim is set.
static func clean_name(text: String, trim: bool = false) -> String:
	var out := ""
	for c in text.to_upper():
		if not NAME_CHARS.contains(c):
			continue
		if c == " " and (out == "" or out.ends_with(" ")):
			continue
		out += c
	out = out.left(NAME_MAX_LENGTH)
	return out.strip_edges() if trim else out


## A name the server accepts (same rule as firestore.rules).
static func is_valid_name(name_text: String) -> bool:
	if name_text.length() < 1 or name_text.length() > NAME_MAX_LENGTH:
		return false
	return clean_name(name_text, true) == name_text
