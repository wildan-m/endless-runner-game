## ObstacleSpawner
##
## Procedural generation of obstacles and collectibles using object
## pooling for performance. Spawn rates scale with GameManager's
## difficulty level. Attach to a Node2D placed above the visible
## screen area in the game scene.
extends Node2D

# ---------- constants ----------
const POOL_SIZE_OBSTACLES := 20
const POOL_SIZE_COINS := 30
const POOL_SIZE_POWERUPS := 5

const OBSTACLE_SCENE_PATH := "res://scenes/obstacle.tscn"
const COIN_SCENE_PATH := "res://scenes/coin.tscn"
const POWERUP_SCENE_PATH := "res://scenes/power_up.tscn"

const LANE_WIDTH := 120.0
const VIEWPORT_CENTRE := 240.0

# Spawn timing (seconds) — base values; scaled by difficulty
const BASE_OBSTACLE_INTERVAL := 1.2
const BASE_COIN_INTERVAL := 0.8
const BASE_POWERUP_INTERVAL := 12.0
const MIN_OBSTACLE_INTERVAL := 0.4

# ---------- object pools ----------
var _obstacle_pool: Array[Node2D] = []
var _coin_pool: Array[Node2D] = []
var _powerup_pool: Array[Node2D] = []

# ---------- timers ----------
var _obstacle_timer: float = 0.0
var _coin_timer: float = 0.0
var _powerup_timer: float = 0.0

# Preloaded packed scenes (assigned in _ready)
var _obstacle_scene: PackedScene
var _coin_scene: PackedScene
var _powerup_scene: PackedScene


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_obstacle_scene = _safe_load(OBSTACLE_SCENE_PATH)
	_coin_scene = _safe_load(COIN_SCENE_PATH)
	_powerup_scene = _safe_load(POWERUP_SCENE_PATH)

	_fill_pool(_obstacle_pool, _obstacle_scene, POOL_SIZE_OBSTACLES)
	_fill_pool(_coin_pool, _coin_scene, POOL_SIZE_COINS)
	_fill_pool(_powerup_pool, _powerup_scene, POOL_SIZE_POWERUPS)


func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return

	var difficulty := GameManager.difficulty_level

	# --- obstacles ---
	var obstacle_interval := maxf(
		BASE_OBSTACLE_INTERVAL - 0.04 * difficulty,
		MIN_OBSTACLE_INTERVAL
	)
	_obstacle_timer += delta
	if _obstacle_timer >= obstacle_interval:
		_obstacle_timer -= obstacle_interval
		_spawn_obstacle(difficulty)

	# --- coins ---
	_coin_timer += delta
	if _coin_timer >= BASE_COIN_INTERVAL:
		_coin_timer -= BASE_COIN_INTERVAL
		_spawn_coin()

	# --- power-ups ---
	_powerup_timer += delta
	if _powerup_timer >= BASE_POWERUP_INTERVAL:
		_powerup_timer -= BASE_POWERUP_INTERVAL
		_spawn_powerup()

	# Move all active pooled items downward
	_move_active_items(delta)


# ------------------------------------------------------------------
# Spawning
# ------------------------------------------------------------------
func _spawn_obstacle(difficulty: int) -> void:
	var obj := _get_from_pool(_obstacle_pool)
	if obj == null:
		return

	var lane := randi_range(0, 2)
	obj.position = Vector2(_lane_x(lane), -80.0)
	obj.visible = true
	obj.set_meta("active", true)

	# At higher difficulty, sometimes spawn double obstacles
	if difficulty >= 8 and randf() < 0.3:
		var second := _get_from_pool(_obstacle_pool)
		if second:
			var second_lane := (lane + randi_range(1, 2)) % 3
			second.position = Vector2(_lane_x(second_lane), -80.0)
			second.visible = true
			second.set_meta("active", true)


func _spawn_coin() -> void:
	var obj := _get_from_pool(_coin_pool)
	if obj == null:
		return
	var lane := randi_range(0, 2)
	obj.position = Vector2(_lane_x(lane), -80.0)
	obj.visible = true
	obj.set_meta("active", true)


func _spawn_powerup() -> void:
	var obj := _get_from_pool(_powerup_pool)
	if obj == null:
		return
	var lane := randi_range(0, 2)
	obj.position = Vector2(_lane_x(lane), -80.0)
	obj.visible = true
	obj.set_meta("active", true)

	# Assign random power-up type
	var types := ["shield", "speed_boost", "magnet"]
	if obj.has_method("set_type"):
		obj.set_type(types[randi() % types.size()])


# ------------------------------------------------------------------
# Movement & recycling
# ------------------------------------------------------------------
func _move_active_items(delta: float) -> void:
	var speed := GameManager.game_speed
	var screen_bottom := 900.0  # slightly past viewport height

	for pool in [_obstacle_pool, _coin_pool, _powerup_pool]:
		for item in pool:
			if not item.get_meta("active", false):
				continue
			item.position.y += speed * delta
			if item.position.y > screen_bottom:
				_return_to_pool(item)


func _return_to_pool(item: Node2D) -> void:
	item.visible = false
	item.set_meta("active", false)
	item.position = Vector2(-200, -200)


## Call this when the game restarts to recycle everything.
func reset() -> void:
	for pool in [_obstacle_pool, _coin_pool, _powerup_pool]:
		for item in pool:
			_return_to_pool(item)
	_obstacle_timer = 0.0
	_coin_timer = 0.0
	_powerup_timer = 0.0


# ------------------------------------------------------------------
# Object pooling helpers
# ------------------------------------------------------------------
func _fill_pool(pool: Array[Node2D], scene: PackedScene, count: int) -> void:
	if scene == null:
		# If the scene file doesn't exist yet, create placeholder Node2Ds
		for i in count:
			var placeholder := Node2D.new()
			placeholder.visible = false
			placeholder.set_meta("active", false)
			add_child(placeholder)
			pool.append(placeholder)
		return

	for i in count:
		var instance: Node2D = scene.instantiate()
		instance.visible = false
		instance.set_meta("active", false)
		add_child(instance)
		pool.append(instance)


func _get_from_pool(pool: Array[Node2D]) -> Node2D:
	for item in pool:
		if not item.get_meta("active", false):
			return item
	return null  # pool exhausted


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
func _lane_x(lane: int) -> float:
	return VIEWPORT_CENTRE + (lane - 1) * LANE_WIDTH


func _safe_load(path: String) -> PackedScene:
	if ResourceLoader.exists(path):
		return load(path) as PackedScene
	push_warning("ObstacleSpawner: scene not found at %s — using placeholders" % path)
	return null
