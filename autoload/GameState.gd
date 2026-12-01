extends Node

signal tactic_changed(new_tactic: int)
signal speed_changed(new_speed: float)
signal freeze_toggled(is_frozen: bool)
signal loadout_updated
signal flasks_updated
signal run_state_changed(status_text: String)

enum Tactic {
	AGGRO,
	KITE,
	DEF,
	AVOID,
	EXTRACT
}

const TACTIC_NAMES := {
	Tactic.AGGRO: "AGGRO",
	Tactic.KITE: "KITE",
	Tactic.DEF: "DEF",
	Tactic.AVOID: "AVOID",
	Tactic.EXTRACT: "EXTRACT"
}

var current_tactic: int = Tactic.AGGRO
var current_speed: float = 1.0
var is_timeline_frozen: bool = false
var can_midrun_swap: bool = true # True in Campaign wings, false in Fractured Apex

# Hero Class & Spec Selection
var selected_class: String = "Vanguard" # "Vanguard" or "Arcanist"
var selected_spec: String = "Juggernaut" # Vanguard: Juggernaut/Berserker | Arcanist: Pyromancer/Shadowweaver

# Persistent Account Progression
var hero_level: int = 1
var hero_xp: int = 0
var xp_to_next: int = 100
var currency_shards: int = 50

# Flask Belt
const MAX_HEALTH_FLASKS := 3
const MAX_RESOURCE_FLASKS := 5
var health_flasks: int = MAX_HEALTH_FLASKS
var resource_flasks: int = MAX_RESOURCE_FLASKS

# Active Equipped Gear (Slot -> Item Dictionary)
var equipped_gear: Dictionary = {}

# Account-wide Transmog Mirror (Slot -> Appearance Color/Style ID)
var unlocked_transmogs: Dictionary = {
	"Head": ["Iron Helm", "Crimson Hood", "Astral Crown"],
	"Chest": ["Plate Cuirass", "Scorched Brigandine", "Void Vestments"],
	"Legs": ["Steel Greaves", "Ashen Legguards", "Silk Trousers"],
	"MainHand": ["Broadsword", "Hellfire Cleaver", "Starlight Staff"],
	"OffHand": ["Tower Shield", "Cinder Tome", "Runic Buckler"],
	"Cloak": ["Tattered Cape", "Drape of Malakor", "Ember Mantle"]
}
var active_transmog: Dictionary = {
	"Head": "",
	"Chest": "",
	"Legs": "",
	"MainHand": "",
	"OffHand": "",
	"Cloak": ""
}

const TRANSMOG_PALETTE := {
	"Iron Helm": Color(0.62, 0.65, 0.70),
	"Crimson Hood": Color(0.75, 0.16, 0.22),
	"Astral Crown": Color(0.32, 0.76, 0.98),
	"Plate Cuirass": Color(0.55, 0.58, 0.64),
	"Scorched Brigandine": Color(0.85, 0.35, 0.14),
	"Void Vestments": Color(0.48, 0.20, 0.72),
	"Steel Greaves": Color(0.45, 0.48, 0.52),
	"Ashen Legguards": Color(0.32, 0.28, 0.28),
	"Silk Trousers": Color(0.24, 0.34, 0.62),
	"Broadsword": Color(0.82, 0.85, 0.90),
	"Hellfire Cleaver": Color(1.0, 0.45, 0.12),
	"Starlight Staff": Color(0.45, 0.88, 1.0),
	"Tower Shield": Color(0.58, 0.60, 0.66),
	"Cinder Tome": Color(0.90, 0.28, 0.18),
	"Runic Buckler": Color(0.68, 0.42, 0.92),
	"Tattered Cape": Color(0.35, 0.22, 0.22),
	"Drape of Malakor": Color(0.58, 0.12, 0.68),
	"Ember Mantle": Color(0.92, 0.38, 0.10)
}

func _ready() -> void:
	_init_starter_gear()

func _init_starter_gear() -> void:
	equipped_gear = {
		"Head": {
			"name": "Warden's Iron Helm",
			"slot": "Head",
			"transmog_id": "Iron Helm",
			"armor": 35.0,
			"max_hp": 30.0,
			"fire_res": 0.15,
			"chaos_res": 0.05,
			"damage_bonus": 0.0
		},
		"Chest": {
			"name": "Ley-Forged Cuirass",
			"slot": "Chest",
			"transmog_id": "Plate Cuirass",
			"armor": 65.0,
			"max_hp": 60.0,
			"fire_res": 0.20,
			"chaos_res": 0.10,
			"damage_bonus": 0.05
		},
		"Legs": {
			"name": "Spire-Delver Greaves",
			"slot": "Legs",
			"transmog_id": "Steel Greaves",
			"armor": 30.0,
			"max_hp": 25.0,
			"fire_res": 0.10,
			"chaos_res": 0.05,
			"damage_bonus": 0.0
		},
		"MainHand": {
			"name": "Runed Broadsword",
			"slot": "MainHand",
			"transmog_id": "Broadsword",
			"armor": 0.0,
			"max_hp": 0.0,
			"fire_res": 0.0,
			"chaos_res": 0.0,
			"damage_bonus": 0.20
		},
		"OffHand": {
			"name": "Sanctum Tower Shield",
			"slot": "OffHand",
			"transmog_id": "Tower Shield",
			"armor": 45.0,
			"max_hp": 35.0,
			"fire_res": 0.15,
			"chaos_res": 0.10,
			"damage_bonus": 0.0
		},
		"Cloak": {
			"name": "Tattered Nexus Cape",
			"slot": "Cloak",
			"transmog_id": "Tattered Cape",
			"armor": 10.0,
			"max_hp": 20.0,
			"fire_res": 0.10,
			"chaos_res": 0.10,
			"damage_bonus": 0.05
		}
	}

func set_tactic(tactic: int) -> void:
	current_tactic = tactic
	tactic_changed.emit(current_tactic)

func set_game_speed(speed: float) -> void:
	current_speed = speed
	if not is_timeline_frozen:
		Engine.time_scale = current_speed
	speed_changed.emit(current_speed)

func toggle_timeline_freeze() -> void:
	if not can_midrun_swap and not is_timeline_frozen:
		run_state_changed.emit("Timeline Freeze Locked in Fractured Apex!")
		return
	is_timeline_frozen = not is_timeline_frozen
	get_tree().paused = is_timeline_frozen
	Engine.time_scale = 1.0 if is_timeline_frozen else current_speed
	freeze_toggled.emit(is_timeline_frozen)

func set_class_and_spec(class_name_str: String, spec_name_str: String) -> void:
	selected_class = class_name_str
	selected_spec = spec_name_str
	loadout_updated.emit()

func equip_item(item: Dictionary) -> void:
	var slot: String = item.get("slot", "")
	if slot == "":
		return
	var previous: Dictionary = equipped_gear.get(slot, {})
	equipped_gear[slot] = item
	unlock_transmog(slot, item.get("transmog_id", ""))
	if not previous.is_empty():
		LootManager.add_to_shared_stash(previous)
	loadout_updated.emit()

func unlock_transmog(slot: String, transmog_id: String) -> void:
	if transmog_id == "" or not unlocked_transmogs.has(slot):
		return
	var list: Array = unlocked_transmogs[slot]
	if not list.has(transmog_id):
		list.append(transmog_id)

func set_transmog_override(slot: String, transmog_id: String) -> void:
	active_transmog[slot] = transmog_id
	loadout_updated.emit()

func get_effective_visual_color(slot: String) -> Color:
	var override_id: String = active_transmog.get(slot, "")
	if override_id != "" and TRANSMOG_PALETTE.has(override_id):
		return TRANSMOG_PALETTE[override_id]
	var item: Dictionary = equipped_gear.get(slot, {})
	var item_tmog: String = item.get("transmog_id", "")
	return TRANSMOG_PALETTE.get(item_tmog, Color(0.7, 0.7, 0.7))

func get_total_stats() -> Dictionary:
	var totals := {
		"armor": 20.0,
		"max_hp": 220.0 + (hero_level - 1) * 25.0,
		"fire_res": 0.0,
		"cold_res": 0.15,
		"lightning_res": 0.15,
		"chaos_res": 0.0,
		"damage_bonus": 0.0,
		"haste_pct": 0.0,
		"crit_chance": 0.05,
		"crit_damage": 2.0,
		"primary_stat": 12.0,
		"movement_speed": 235.0
	}
	for slot in equipped_gear.keys():
		var item: Dictionary = equipped_gear[slot]
		totals["armor"] += float(item.get("armor", 0.0))
		totals["max_hp"] += float(item.get("max_hp", 0.0))
		totals["fire_res"] += float(item.get("fire_res", 0.0))
		totals["chaos_res"] += float(item.get("chaos_res", 0.0))
		totals["damage_bonus"] += float(item.get("damage_bonus", 0.0))
		totals["haste_pct"] += float(item.get("haste_pct", 0.0))
		totals["crit_chance"] += float(item.get("crit_chance", 0.0))
		totals["primary_stat"] += float(item.get("primary_value", 0.0))
	return totals

## Main-hand weapon used by the auto-attack engine, if the item names one.
func get_equipped_weapon_id() -> String:
	var item: Dictionary = equipped_gear.get("MainHand", {})
	return String(item.get("weapon_id", ""))

func refill_flask_on_kill() -> void:
	if randf() < 0.35 and health_flasks < MAX_HEALTH_FLASKS:
		health_flasks += 1
	if randf() < 0.50 and resource_flasks < MAX_RESOURCE_FLASKS:
		resource_flasks += 1
	flasks_updated.emit()

func reset_flasks_for_run() -> void:
	health_flasks = MAX_HEALTH_FLASKS
	resource_flasks = MAX_RESOURCE_FLASKS
	flasks_updated.emit()

func add_xp(amount: int) -> void:
	hero_xp += amount
	while hero_xp >= xp_to_next:
		hero_xp -= xp_to_next
		hero_level += 1
		xp_to_next = int(xp_to_next * 1.35)
		loadout_updated.emit()
