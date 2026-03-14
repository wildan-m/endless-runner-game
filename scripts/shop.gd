## Shop (Autoload Singleton)
##
## Manages a coin-based in-game shop with persistent inventory.
## Items: extra_life, starting_shield, 2x_score.
extends Node

# ---------- signals ----------
signal item_purchased(item_id: String)
signal purchase_failed(item_id: String, reason: String)

# ---------- constants ----------
const SAVE_PATH := "user://shop_data.cfg"

# Item catalogue: id -> { name, description, cost, consumable }
const ITEMS := {
	"extra_life": {
		"name": "Extra Life",
		"description": "Start each run with one additional life.",
		"cost": 50,
		"consumable": true,
	},
	"starting_shield": {
		"name": "Starting Shield",
		"description": "Begin each run with a 5-second shield.",
		"cost": 80,
		"consumable": true,
	},
	"2x_score": {
		"name": "2x Score Multiplier",
		"description": "Double all score gained during the next run.",
		"cost": 120,
		"consumable": true,
	},
}

# ---------- state ----------
## Inventory: item_id -> quantity owned
var inventory: Dictionary = {}


# ------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------
func _ready() -> void:
	_load_inventory()


# ------------------------------------------------------------------
# Public API
# ------------------------------------------------------------------
func purchase(item_id: String) -> bool:
	if not ITEMS.has(item_id):
		purchase_failed.emit(item_id, "Unknown item.")
		return false

	var item: Dictionary = ITEMS[item_id]
	if not GameManager.spend_coins(item["cost"]):
		purchase_failed.emit(item_id, "Not enough coins.")
		return false

	# Add to inventory
	inventory[item_id] = inventory.get(item_id, 0) + 1
	_save_inventory()
	item_purchased.emit(item_id)
	return true


func has_item(item_id: String) -> bool:
	return inventory.get(item_id, 0) > 0


func consume_item(item_id: String) -> bool:
	if not has_item(item_id):
		return false
	inventory[item_id] -= 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	_save_inventory()
	return true


func get_quantity(item_id: String) -> int:
	return inventory.get(item_id, 0)


func get_item_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in ITEMS:
		var entry: Dictionary = ITEMS[id].duplicate()
		entry["id"] = id
		entry["owned"] = get_quantity(id)
		result.append(entry)
	return result


# ------------------------------------------------------------------
# Persistence
# ------------------------------------------------------------------
func _save_inventory() -> void:
	var config := ConfigFile.new()
	for id in inventory:
		config.set_value("inventory", id, inventory[id])
	config.save(SAVE_PATH)


func _load_inventory() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	for key in config.get_section_keys("inventory"):
		inventory[key] = config.get_value("inventory", key, 0)
