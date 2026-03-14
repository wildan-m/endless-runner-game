## Player
##
## Handles lane-based movement, jump/slide mechanics, collision
## detection, power-up effects, and a simple animation state machine.
## Attach to a CharacterBody2D with an AnimatedSprite2D child named
## "Sprite" and a CollisionShape2D child named "Collider".
extends CharacterBody2D

# ---------- signals ----------
signal hit
signal coin_collected
signal power_up_collected(type: String)

# ---------- constants ----------
const LANE_COUNT := 3
const LANE_WIDTH := 120.0  # pixels between lane centres
const LANE_SWITCH_SPEED := 600.0

const JUMP_VELOCITY := -600.0
const GRAVITY := 1400.0
const SLIDE_DURATION := 0.6

# ---------- enums ----------
enum AnimState { RUN, JUMP, SLIDE, HIT }

# ---------- state ----------
var current_lane: int = 1  # 0 = left, 1 = centre, 2 = right
var target_x: float = 0.0
var is_jumping: bool = false
var is_sliding: bool = false
var is_invincible: bool = false

# Power-up timers
var shield_timer: float = 0.0
var speed_boost_timer: float = 0.0
var magnet_timer: float = 0.0

var _slide_timer: float = 0.0
var _anim_state: AnimState = AnimState.RUN
var _touch_start: Vector2 = Vector2.ZERO
var _swiping: bool = false
const SWIPE_THRESHOLD := 40.0


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	target_x = _lane_x(current_lane)
	position.x = target_x

	# Apply starting shield from shop
	if Shop.has_item("starting_shield"):
		_activate_shield(5.0)


func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	_handle_input()
	_handle_touch_input()
	_update_power_ups(delta)
	_update_slide(delta)
	_update_animation()


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	# Horizontal lane movement
	var diff := target_x - position.x
	if abs(diff) > 2.0:
		position.x += sign(diff) * LANE_SWITCH_SPEED * delta
	else:
		position.x = target_x

	# Vertical movement (jump / gravity)
	if is_jumping:
		velocity.y += GRAVITY * delta
		move_and_slide()
		if is_on_floor():
			is_jumping = false
			velocity.y = 0.0
	elif not is_on_floor():
		velocity.y += GRAVITY * delta
		move_and_slide()


# ------------------------------------------------------------------
# Input handling
# ------------------------------------------------------------------
func _handle_input() -> void:
	if Input.is_action_just_pressed("move_left"):
		_switch_lane(-1)
	elif Input.is_action_just_pressed("move_right"):
		_switch_lane(1)
	elif Input.is_action_just_pressed("jump"):
		_jump()
	elif Input.is_action_just_pressed("slide"):
		_start_slide()


func _handle_touch_input() -> void:
	# Detect swipe gestures for mobile
	if Input.is_action_just_pressed("ui_touch"):
		_touch_start = get_viewport().get_mouse_position()
		_swiping = true

	if _swiping and Input.is_action_just_released("ui_touch"):
		_swiping = false
		var swipe := get_viewport().get_mouse_position() - _touch_start
		if swipe.length() < SWIPE_THRESHOLD:
			return

		if abs(swipe.x) > abs(swipe.y):
			# Horizontal swipe
			_switch_lane(1 if swipe.x > 0 else -1)
		else:
			# Vertical swipe
			if swipe.y < 0:
				_jump()
			else:
				_start_slide()


# ------------------------------------------------------------------
# Movement actions
# ------------------------------------------------------------------
func _switch_lane(direction: int) -> void:
	var new_lane := clampi(current_lane + direction, 0, LANE_COUNT - 1)
	if new_lane != current_lane:
		current_lane = new_lane
		target_x = _lane_x(current_lane)
		AudioManager.play_sfx("swoosh")


func _jump() -> void:
	if is_jumping or is_sliding:
		return
	is_jumping = true
	velocity.y = JUMP_VELOCITY
	AudioManager.play_sfx("jump")


func _start_slide() -> void:
	if is_jumping or is_sliding:
		return
	is_sliding = true
	_slide_timer = SLIDE_DURATION
	# Shrink collider while sliding (handled by animation / collider toggle)
	AudioManager.play_sfx("slide")


func _update_slide(delta: float) -> void:
	if is_sliding:
		_slide_timer -= delta
		if _slide_timer <= 0.0:
			is_sliding = false


# ------------------------------------------------------------------
# Power-ups
# ------------------------------------------------------------------
func apply_power_up(type: String) -> void:
	match type:
		"shield":
			_activate_shield(8.0)
		"speed_boost":
			speed_boost_timer = 6.0
			GameManager.game_speed *= 1.4
		"magnet":
			magnet_timer = 7.0
	power_up_collected.emit(type)
	AudioManager.play_sfx("power_up")


func _activate_shield(duration: float) -> void:
	is_invincible = true
	shield_timer = duration


func _update_power_ups(delta: float) -> void:
	if shield_timer > 0.0:
		shield_timer -= delta
		if shield_timer <= 0.0:
			is_invincible = false

	if speed_boost_timer > 0.0:
		speed_boost_timer -= delta
		if speed_boost_timer <= 0.0:
			GameManager.game_speed = GameManager.BASE_SPEED + GameManager.SPEED_INCREMENT * GameManager.difficulty_level

	if magnet_timer > 0.0:
		magnet_timer -= delta


func has_magnet() -> bool:
	return magnet_timer > 0.0


# ------------------------------------------------------------------
# Collision
# ------------------------------------------------------------------
func take_hit() -> void:
	if is_invincible:
		is_invincible = false
		shield_timer = 0.0
		AudioManager.play_sfx("shield_break")
		return

	_anim_state = AnimState.HIT
	AudioManager.play_sfx("hit")
	hit.emit()
	GameManager.lose_life()


# ------------------------------------------------------------------
# Animation state machine
# ------------------------------------------------------------------
func _update_animation() -> void:
	var desired: AnimState
	if is_jumping:
		desired = AnimState.JUMP
	elif is_sliding:
		desired = AnimState.SLIDE
	else:
		desired = AnimState.RUN

	if desired != _anim_state:
		_anim_state = desired
		# In a full project: $Sprite.play(_anim_name(_anim_state))


func _anim_name(state: AnimState) -> String:
	match state:
		AnimState.RUN: return "run"
		AnimState.JUMP: return "jump"
		AnimState.SLIDE: return "slide"
		AnimState.HIT: return "hit"
	return "run"


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
func _lane_x(lane: int) -> float:
	# Lanes centred on viewport width (480)
	var viewport_centre := 240.0
	var offset := (lane - 1) * LANE_WIDTH
	return viewport_centre + offset
