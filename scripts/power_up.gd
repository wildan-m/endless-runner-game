## PowerUp
##
## A collectible power-up that grants the player a temporary effect.
## Types: shield (invincibility), speed_boost, magnet (attract coins).
## Attach to an Area2D with a CollisionShape2D and a Sprite2D child.
extends Area2D

# ---------- exported ----------
@export var type: String = "shield"  # "shield" | "speed_boost" | "magnet"

# ---------- constants ----------
const POWER_UP_COLORS := {
	"shield": Color(0.2, 0.6, 1.0),       # blue
	"speed_boost": Color(1.0, 0.8, 0.0),  # yellow
	"magnet": Color(0.9, 0.2, 0.6),       # magenta
}

var _collected := false


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_visual()


# ------------------------------------------------------------------
# Public
# ------------------------------------------------------------------
func set_type(new_type: String) -> void:
	type = new_type
	_apply_visual()


# ------------------------------------------------------------------
# Collision
# ------------------------------------------------------------------
func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return
	if not body.is_in_group("player"):
		return

	_collected = true

	# Grant effect to player
	if body.has_method("apply_power_up"):
		body.apply_power_up(type)

	_play_collect_feedback()
	_deactivate()


# ------------------------------------------------------------------
# Visual helpers
# ------------------------------------------------------------------
func _apply_visual() -> void:
	# Tint the sprite based on power-up type
	var color: Color = POWER_UP_COLORS.get(type, Color.WHITE)
	modulate = color


func _play_collect_feedback() -> void:
	AudioManager.play_sfx("power_up")


func _deactivate() -> void:
	_collected = false
	visible = false
	set_meta("active", false)
	position = Vector2(-200, -200)
