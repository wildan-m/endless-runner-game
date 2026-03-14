## UIManager
##
## Drives all UI screens: HUD, main menu, game over, pause, and shop.
## Attach to a CanvasLayer in each scene that needs UI, or use as an
## autoloaded overlay. Expects child Control nodes matching the names
## referenced below.
extends CanvasLayer

# ---------- node references (assign in editor or use onready) ----------
@onready var hud: Control = $HUD
@onready var main_menu_panel: Control = $MainMenuPanel
@onready var game_over_panel: Control = $GameOverPanel
@onready var pause_panel: Control = $PausePanel
@onready var shop_panel: Control = $ShopPanel

# HUD elements
@onready var score_label: Label = $HUD/ScoreLabel
@onready var coins_label: Label = $HUD/CoinsLabel
@onready var lives_label: Label = $HUD/LivesLabel
@onready var power_up_bar: ProgressBar = $HUD/PowerUpBar

# Game over elements
@onready var final_score_label: Label = $GameOverPanel/FinalScoreLabel
@onready var high_score_label: Label = $GameOverPanel/HighScoreLabel


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.lives_changed.connect(_on_lives_changed)
	_show_screen_for_state(GameManager.current_state)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()


# ------------------------------------------------------------------
# State-driven UI
# ------------------------------------------------------------------
func _on_state_changed(new_state: GameManager.GameState) -> void:
	_show_screen_for_state(new_state)


func _show_screen_for_state(state: GameManager.GameState) -> void:
	_hide_all()
	match state:
		GameManager.GameState.MENU:
			_safe_show(main_menu_panel)
		GameManager.GameState.PLAYING:
			_safe_show(hud)
		GameManager.GameState.PAUSED:
			_safe_show(hud)
			_safe_show(pause_panel)
		GameManager.GameState.GAME_OVER:
			_safe_show(game_over_panel)
			_update_game_over_screen()


# ------------------------------------------------------------------
# HUD updates
# ------------------------------------------------------------------
func _on_score_changed(new_score: int) -> void:
	if score_label:
		score_label.text = "Score: %d" % new_score


func _on_coins_changed(new_coins: int) -> void:
	if coins_label:
		coins_label.text = "Coins: %d" % new_coins


func _on_lives_changed(new_lives: int) -> void:
	if lives_label:
		lives_label.text = "Lives: %d" % new_lives


func update_power_up_bar(ratio: float) -> void:
	if power_up_bar:
		power_up_bar.value = ratio * 100.0
		power_up_bar.visible = ratio > 0.0


# ------------------------------------------------------------------
# Game over
# ------------------------------------------------------------------
func _update_game_over_screen() -> void:
	if final_score_label:
		final_score_label.text = "Score: %d" % GameManager.score
	if high_score_label:
		high_score_label.text = "Best: %d" % GameManager.high_score


# ------------------------------------------------------------------
# Pause
# ------------------------------------------------------------------
func _toggle_pause() -> void:
	if GameManager.current_state == GameManager.GameState.PLAYING:
		GameManager.pause_game()
	elif GameManager.current_state == GameManager.GameState.PAUSED:
		GameManager.resume_game()


# ------------------------------------------------------------------
# Button callbacks (connect in editor)
# ------------------------------------------------------------------
func _on_play_button_pressed() -> void:
	GameManager.start_game()
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_restart_button_pressed() -> void:
	GameManager.start_game()
	get_tree().reload_current_scene()


func _on_resume_button_pressed() -> void:
	GameManager.resume_game()


func _on_main_menu_button_pressed() -> void:
	GameManager.current_state = GameManager.GameState.MENU
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_shop_button_pressed() -> void:
	_hide_all()
	_safe_show(shop_panel)


func _on_shop_back_button_pressed() -> void:
	_show_screen_for_state(GameManager.current_state)


func _on_watch_ad_button_pressed() -> void:
	AdManager.show_rewarded_ad()


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
func _hide_all() -> void:
	for panel in [hud, main_menu_panel, game_over_panel, pause_panel, shop_panel]:
		_safe_hide(panel)


func _safe_show(control: Control) -> void:
	if control:
		control.visible = true


func _safe_hide(control: Control) -> void:
	if control:
		control.visible = false
