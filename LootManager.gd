extends Node

signal satchel_updated
signal stash_updated

var run_satchel: Array[Dictionary] = []
var shared_stash: Array[Dictionary] = []

const LOOT_TEMPLATES := [
	{
		"name": "Cinder-Forged Greathelm",
		"slot": "Head",
		"transmog_id": "Astral Crown",
		"armor": 42.0,
		"max_hp": 45.0,
		"fire_res": 0.30,
		"chaos_res": 0.10,
		"damage_bonus": 0.10
	},
	{
		"name": "Molten Menagerie Brigandine",
		"slot": "Chest",
		"transmog_id": "Scorched Brigandine",
		"armor": 78.0,
		"max_hp": 80.0,
		"fire_res": 0.35,
		"chaos_res": 0.15,
		"damage_bonus": 0.15
	},
	{
		"name": "Hellfire Cleaver",
		"slot": "MainHand",
		"transmog_id": "Hellfire Cleaver",
		"armor": 0.0,
		"max_hp": 15.0,
		"fire_res": 0.10,
		"chaos_res": 0.0,
		"damage_bonus": 0.42
	},
	{
		"name": "Starlight Ley-Staff",
		"slot": "MainHand",
		"transmog_id": "Starlight Staff",
		"armor": 0.0,
		"max_hp": 25.0,
		"fire_res": 0.15,
		"chaos_res": 0.20,
		"damage_bonus": 0.45
	},
	{
		"name": "Cinder-Bound Grimoire",
		"slot": "OffHand",
		"transmog_id": "Cinder Tome",
		"armor": 20.0,
		"max_hp": 40.0,
		"fire_res": 0.25,
		"chaos_res": 0.20,
		"damage_bonus": 0.22
	},
	{
		"name": "Drape of Archmage Malakor",
		"slot": "Cloak",
		"transmog_id": "Drape of Malakor",
		"armor": 18.0,
		"max_hp": 35.0,
		"fire_res": 0.20,
		"chaos_res": 0.25,
		"damage_bonus": 0.18
	}
]

func _ready() -> void:
	# Seed Shared Stash with two starter cross-class items so players can test swapping immediately
	add_to_shared_stash(LOOT_TEMPLATES[3].duplicate(true))
	add_to_shared_stash(LOOT_TEMPLATES[5].duplicate(true))

func generate_drop() -> Dictionary:
	var item: Dictionary = LOOT_TEMPLATES.pick_random().duplicate(true)
	item["fire_res"] = snappedf(float(item["fire_res"]) + randf_range(-0.04, 0.06), 0.01)
	item["damage_bonus"] = snappedf(float(item["damage_bonus"]) + randf_range(-0.03, 0.08), 0.01)
	run_satchel.append(item)
	GameState.unlock_transmog(item["slot"], item["transmog_id"])
	satchel_updated.emit()
	return item

func extract_satchel_to_stash() -> int:
	var count: int = run_satchel.size()
	for item in run_satchel:
		shared_stash.append(item)
	run_satchel.clear()
	satchel_updated.emit()
	stash_updated.emit()
	return count

func forfeit_satchel_on_death() -> int:
	var lost_count: int = run_satchel.size()
	run_satchel.clear()
	satchel_updated.emit()
	return lost_count

func add_to_shared_stash(item: Dictionary) -> void:
	shared_stash.append(item)
	GameState.unlock_transmog(item.get("slot", ""), item.get("transmog_id", ""))
	stash_updated.emit()

func equip_from_stash(index: int) -> void:
	if index < 0 or index >= shared_stash.size():
		return
	var item: Dictionary = shared_stash[index]
	shared_stash.remove_at(index)
	GameState.equip_item(item)
	stash_updated.emit()
