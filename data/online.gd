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
const NAME_LENGTH: int = 3
const LETTERS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Highest wave the server accepts. KEEP IN STEP with WAVE_MAX in firestore.rules.
const WAVE_MAX: int = 500
## Seconds before a request counts as failed (then the game carries on offline).
const TIMEOUT: float = 5.0

## Local files (user://): last known board, unsent scores, last initials used.
const CACHE_PATH: String = "user://leaderboard.cfg"

## Screen text.
const TITLE: String = "Top 5 - Waves"
const NEW_HIGH_SCORE: String = "NEW HIGH SCORE"
const ENTER_INITIALS: String = "Enter your initials"
const ENTRY_HINT: String = "Up/Down: letter   Left/Right: move   Enter: confirm"
const OFFLINE: String = "Leaderboard offline"
const LOADING: String = "Loading..."
const PENDING: String = "Your score will be sent when the leaderboard is back online."
const EMPTY_ROW: String = "---"


static func configured() -> bool:
	return PROJECT_ID != "" and API_KEY != ""
