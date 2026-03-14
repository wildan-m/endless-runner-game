## AdManager (Autoload Singleton)
##
## Stub ad integration layer. Provides rewarded-ad and interstitial-ad
## interfaces that log debug messages and grant rewards locally.
## Replace the stub implementations with AdMob plugin calls when
## integrating a real ad network.
extends Node

# ---------- signals ----------
signal rewarded_ad_completed(reward_type: String)
signal interstitial_closed
signal ad_failed(reason: String)

# ---------- state ----------
var is_ad_free: bool = false  # set to true after IAP purchase
var _rewarded_ad_ready: bool = true  # simulated
var _interstitial_ready: bool = true


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_load_ad_free_status()


# ------------------------------------------------------------------
# Rewarded ads
# ------------------------------------------------------------------
func show_rewarded_ad(reward_type: String = "continue") -> void:
	if is_ad_free:
		# Ad-free users get the reward directly
		_grant_reward(reward_type)
		return

	if not _rewarded_ad_ready:
		ad_failed.emit("Rewarded ad not ready.")
		return

	# --- STUB: replace with real ad SDK call ---
	print("[AdManager] Showing rewarded ad (stub) — reward_type: %s" % reward_type)
	# Simulate ad completion after a short delay
	var timer := get_tree().create_timer(0.5)
	timer.timeout.connect(func():
		_grant_reward(reward_type)
	)


func _grant_reward(reward_type: String) -> void:
	match reward_type:
		"continue":
			GameManager.add_life()
			print("[AdManager] Reward granted: extra life")
		"coins":
			GameManager.add_coins(25)
			print("[AdManager] Reward granted: 25 coins")
		_:
			print("[AdManager] Reward granted: %s" % reward_type)
	rewarded_ad_completed.emit(reward_type)


# ------------------------------------------------------------------
# Interstitial ads
# ------------------------------------------------------------------
func show_interstitial() -> void:
	if is_ad_free:
		interstitial_closed.emit()
		return

	if not _interstitial_ready:
		ad_failed.emit("Interstitial not ready.")
		interstitial_closed.emit()
		return

	# --- STUB: replace with real ad SDK call ---
	print("[AdManager] Showing interstitial ad (stub)")
	var timer := get_tree().create_timer(0.3)
	timer.timeout.connect(func():
		interstitial_closed.emit()
	)


# ------------------------------------------------------------------
# Ad-free purchase
# ------------------------------------------------------------------
func purchase_ad_free() -> void:
	# In production, trigger IAP flow and wait for confirmation
	is_ad_free = true
	_save_ad_free_status()
	print("[AdManager] Ad-free purchased (stub)")


# ------------------------------------------------------------------
# Persistence
# ------------------------------------------------------------------
const SAVE_PATH := "user://ad_prefs.cfg"

func _save_ad_free_status() -> void:
	var config := ConfigFile.new()
	config.set_value("ads", "ad_free", is_ad_free)
	config.save(SAVE_PATH)


func _load_ad_free_status() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		is_ad_free = config.get_value("ads", "ad_free", false)
