## AudioManager (Autoload Singleton)
##
## Handles background music and sound effects with volume control.
## Uses AudioStreamPlayer nodes created at runtime.
extends Node

# ---------- constants ----------
const SAVE_PATH := "user://audio_settings.cfg"

const SFX_PATHS := {
	"jump": "res://audio/sfx_jump.ogg",
	"slide": "res://audio/sfx_slide.ogg",
	"coin": "res://audio/sfx_coin.ogg",
	"hit": "res://audio/sfx_hit.ogg",
	"power_up": "res://audio/sfx_powerup.ogg",
	"shield_break": "res://audio/sfx_shield_break.ogg",
	"swoosh": "res://audio/sfx_swoosh.ogg",
	"button": "res://audio/sfx_button.ogg",
}

const MUSIC_PATH := "res://audio/bgm_main.ogg"

# ---------- state ----------
var music_volume: float = 0.8:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		_apply_music_volume()
		_save_settings()

var sfx_volume: float = 1.0:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		_save_settings()

var music_enabled: bool = true
var sfx_enabled: bool = true

# ---------- nodes ----------
var _music_player: AudioStreamPlayer
var _sfx_players: Dictionary = {}  # name -> AudioStreamPlayer


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_load_settings()
	_setup_music_player()
	_preload_sfx()


# ------------------------------------------------------------------
# Music
# ------------------------------------------------------------------
func play_music() -> void:
	if not music_enabled:
		return
	if _music_player and not _music_player.playing:
		_music_player.play()


func stop_music() -> void:
	if _music_player:
		_music_player.stop()


func toggle_music() -> void:
	music_enabled = not music_enabled
	if music_enabled:
		play_music()
	else:
		stop_music()
	_save_settings()


# ------------------------------------------------------------------
# SFX
# ------------------------------------------------------------------
func play_sfx(sfx_name: String) -> void:
	if not sfx_enabled:
		return

	if _sfx_players.has(sfx_name):
		var player: AudioStreamPlayer = _sfx_players[sfx_name]
		player.volume_db = linear_to_db(sfx_volume)
		player.play()
	else:
		push_warning("AudioManager: unknown SFX '%s'" % sfx_name)


func toggle_sfx() -> void:
	sfx_enabled = not sfx_enabled
	_save_settings()


# ------------------------------------------------------------------
# Setup
# ------------------------------------------------------------------
func _setup_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	if ResourceLoader.exists(MUSIC_PATH):
		_music_player.stream = load(MUSIC_PATH)
		_apply_music_volume()
	else:
		push_warning("AudioManager: music file not found at %s" % MUSIC_PATH)


func _preload_sfx() -> void:
	for sfx_name in SFX_PATHS:
		var path: String = SFX_PATHS[sfx_name]
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)

		if ResourceLoader.exists(path):
			player.stream = load(path)
		else:
			push_warning("AudioManager: SFX file not found at %s" % path)

		_sfx_players[sfx_name] = player


func _apply_music_volume() -> void:
	if _music_player:
		_music_player.volume_db = linear_to_db(music_volume)


# ------------------------------------------------------------------
# Persistence
# ------------------------------------------------------------------
func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "sfx_enabled", sfx_enabled)
	config.save(SAVE_PATH)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	music_volume = config.get_value("audio", "music_volume", 0.8)
	sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
	music_enabled = config.get_value("audio", "music_enabled", true)
	sfx_enabled = config.get_value("audio", "sfx_enabled", true)
