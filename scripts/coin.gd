## Coin
##
## A collectible item that awards score and coins when the player
## touches it. Attach to an Area2D with a CollisionShape2D child.
extends Area2D

const COIN_VALUE := 1
const SCORE_VALUE := 10

var _collected := false


func _ready() -> void:
	# Connect the body_entered signal for player collision
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return
	if not body.is_in_group("player"):
		return

	_collected = true
	_apply_pickup(body)
	_play_collect_feedback()

	# Return to pool after short delay for visual feedback
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
	tween.tween_property(self, "modulate:a", 0.0, 0.1)
	tween.tween_callback(_deactivate)


func _apply_pickup(player: Node2D) -> void:
	GameManager.score += int(SCORE_VALUE * GameManager.score_multiplier)
	GameManager.add_coins(COIN_VALUE)
	if player.has_signal("coin_collected"):
		player.coin_collected.emit()


func _play_collect_feedback() -> void:
	AudioManager.play_sfx("coin")


func _deactivate() -> void:
	_collected = false
	scale = Vector2.ONE
	modulate.a = 1.0
	visible = false
	set_meta("active", false)
	position = Vector2(-200, -200)


## Called by the magnet system to pull coins toward the player.
func attract_toward(target_pos: Vector2, delta: float, pull_speed: float = 500.0) -> void:
	var dir := (target_pos - position).normalized()
	position += dir * pull_speed * delta
