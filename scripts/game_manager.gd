## GameManager (Autoload Singleton)
##
## Controls global game state, score tracking, difficulty scaling, and
## player life/power management. Persists high score and coin balance
## to user:// so data survives between sessions.
extends Node

# ---------- signals ----------
signal state_changed(new_state: GameState)
signal score_changed(new_score: int)
signal coins_changed(new_coins: int)
signal lives_changed(new_lives: int)
signal difficulty_changed(new_level: int)

# ---------- enums ----------
enum GameState { MENU, PLAYING, PAUSED, GAME_OVER }

# ---------- constants ----------
const SAVE_PATH := "user://save_data.cfg"
const BASE_SPEED := 300.0
const SPEED_INCREMENT := 15.0
const DIFFICULTY_INTERVAL := 10.0  # seconds between difficulty bumps
const MAX_DIFFICULTY := 20

# ---------- exported ----------
@export var starting_lives := 3

# ---------- state ----------
var current_state: GameState = GameState.MENU:
	set(value):
		current_state = value
		state_changed.emit(current_state)

var score: int = 0:
	set(value):
		score = value
		score_changed.emit(score)

var coins: int = 0:
	set(value):
		coins = value
		coins_changed.emit(coins)

var lives: int = 3:
	set(value):
		lives = value
		lives_changed.emit(lives)

var high_score: int = 0
var difficulty_level: int = 1
var score_multiplier: float = 1.0
var game_speed: float = BASE_SPEED

var _difficulty_timer: float = 0.0
var _score_timer: float = 0.0
var _distance_score_interval := 0.25  # award 1 point every 0.25 s


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_load_save_data()


func _process(delta: float) -> void:
	if current_state != GameState.PLAYING:
		return

	# Passive score from distance
	_score_timer += delta
	if _score_timer >= _distance_score_interval:
		_score_timer -= _distance_score_interval
		score += int(1 * score_multiplier)

	# Difficulty ramp
	_difficulty_timer += delta
	if _difficulty_timer >= DIFFICULTY_INTERVAL and difficulty_level < MAX_DIFFICULTY:
		_difficulty_timer -= DIFFICULTY_INTERVAL
		difficulty_level += 1
		game_speed = BASE_SPEED + SPEED_INCREMENT * difficulty_level
		difficulty_changed.emit(difficulty_level)


# ------------------------------------------------------------------
# Public API
# ------------------------------------------------------------------
func start_game() -> void:
	score = 0
	lives = starting_lives
	difficulty_level = 1
	game_speed = BASE_SPEED
	score_multiplier = 1.0
	_difficulty_timer = 0.0
	_score_timer = 0.0

	# Apply shop bonuses
	if Shop.has_item("starting_shield"):
		# The player script will check this flag
		pass
	if Shop.has_item("2x_score"):
		score_multiplier = 2.0

	current_state = GameState.PLAYING


func pause_game() -> void:
	if current_state == GameState.PLAYING:
		current_state = GameState.PAUSED
		get_tree().paused = true


func resume_game() -> void:
	if current_state == GameState.PAUSED:
		get_tree().paused = false
		current_state = GameState.PLAYING


func end_game() -> void:
	current_state = GameState.GAME_OVER
	if score > high_score:
		high_score = score
	Leaderboard.submit_score(score)
	_save_data()


func add_coins(amount: int) -> void:
	coins += amount


func spend_coins(amount: int) -> bool:
	if coins >= amount:
		coins -= amount
		_save_data()
		return true
	return false


func lose_life() -> void:
	lives -= 1
	if lives <= 0:
		end_game()


func add_life() -> void:
	lives += 1


# ------------------------------------------------------------------
# Persistence
# ------------------------------------------------------------------
func _save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "high_score", high_score)
	config.set_value("player", "coins", coins)
	config.save(SAVE_PATH)


func _load_save_data() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		high_score = config.get_value("player", "high_score", 0)
		coins = config.get_value("player", "coins", 0)
