## Leaderboard (Autoload Singleton)
##
## Stores a local top-10 leaderboard with persistence. Exposes an
## interface ready for online leaderboard integration via HTTP.
extends Node

# ---------- signals ----------
signal leaderboard_updated
signal online_submit_completed(success: bool)

# ---------- constants ----------
const SAVE_PATH := "user://leaderboard.cfg"
const MAX_ENTRIES := 10
const ONLINE_ENDPOINT := "https://api.example.com/leaderboard"  # placeholder

# ---------- state ----------
var entries: Array[Dictionary] = []  # [{ "score": int, "date": String }, ...]


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_load_entries()


# ------------------------------------------------------------------
# Public API
# ------------------------------------------------------------------
func submit_score(score: int) -> void:
	var entry := {
		"score": score,
		"date": Time.get_datetime_string_from_system(),
	}
	entries.append(entry)
	entries.sort_custom(_compare_desc)
	if entries.size() > MAX_ENTRIES:
		entries.resize(MAX_ENTRIES)
	_save_entries()
	leaderboard_updated.emit()

	# Attempt online submission (non-blocking)
	_submit_online(score)


func get_entries() -> Array[Dictionary]:
	return entries


func get_high_score() -> int:
	if entries.is_empty():
		return 0
	return entries[0]["score"]


func is_high_score(score: int) -> bool:
	if entries.size() < MAX_ENTRIES:
		return true
	return score > entries[-1]["score"]


# ------------------------------------------------------------------
# Online integration (placeholder)
# ------------------------------------------------------------------
func _submit_online(score: int) -> void:
	# In production, replace this with an HTTPRequest node call:
	#   var http := HTTPRequest.new()
	#   add_child(http)
	#   http.request_completed.connect(_on_online_submit_done)
	#   http.request(ONLINE_ENDPOINT, [], HTTPClient.METHOD_POST,
	#       JSON.stringify({"score": score}))
	push_warning("Leaderboard: Online submit is a placeholder (score=%d)" % score)
	online_submit_completed.emit(false)


# ------------------------------------------------------------------
# Persistence
# ------------------------------------------------------------------
func _save_entries() -> void:
	var config := ConfigFile.new()
	for i in entries.size():
		config.set_value("entry_%d" % i, "score", entries[i]["score"])
		config.set_value("entry_%d" % i, "date", entries[i]["date"])
	config.set_value("meta", "count", entries.size())
	config.save(SAVE_PATH)


func _load_entries() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	var count: int = config.get_value("meta", "count", 0)
	entries.clear()
	for i in count:
		var section := "entry_%d" % i
		entries.append({
			"score": config.get_value(section, "score", 0),
			"date": config.get_value(section, "date", ""),
		})
	entries.sort_custom(_compare_desc)


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
func _compare_desc(a: Dictionary, b: Dictionary) -> bool:
	return a["score"] > b["score"]
