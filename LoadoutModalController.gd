extends PanelContainer
class_name LoadoutModalController

signal resume_requested

@onready var class_opt: OptionButton = $VBox/ClassRow/ClassOption
@onready var spec_opt: OptionButton = $VBox/ClassRow/SpecOption
@onready var gear_list: ItemList = $VBox/GearStashRow/EquippedList
@onready var stash_list: ItemList = $VBox/GearStashRow/StashList
@onready var equip_stash_btn: Button = $VBox/EquipStashBtn
@onready var tmog_slot_opt: OptionButton = $VBox/TransmogRow/SlotOption
@onready var tmog_style_opt: OptionButton = $VBox/TransmogRow/StyleOption
@onready var apply_tmog_btn: Button = $VBox/TransmogRow/ApplyTmogBtn
@onready var resume_btn: Button = $VBox/ResumeBtn

const SLOTS := ["Head", "Chest", "Legs", "MainHand", "OffHand", "Cloak"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	class_opt.clear()
	class_opt.add_item("Vanguard")
	class_opt.add_item("Arcanist")
	class_opt.item_selected.connect(_on_class_selected)
	spec_opt.item_selected.connect(_on_spec_selected)

	for s in SLOTS:
		tmog_slot_opt.add_item(s)
	tmog_slot_opt.item_selected.connect(_on_tmog_slot_changed)
	apply_tmog_btn.pressed.connect(_on_apply_transmog)
	equip_stash_btn.pressed.connect(_on_equip_selected_stash)
	resume_btn.pressed.connect(func(): resume_requested.emit())

	_populate_specs("Vanguard")
	_on_tmog_slot_changed(0)
	refresh_lists()

func refresh_lists() -> void:
	gear_list.clear()
	for s in SLOTS:
		var item: Dictionary = GameState.equipped_gear.get(s, {})
		gear_list.add_item("[%s] %s (FireRes +%d%%)" % [
			s,
			item.get("name", "Empty"),
			int(float(item.get("fire_res", 0.0)) * 100.0)
		])

	stash_list.clear()
	for item in LootManager.shared_stash:
		stash_list.add_item("[%s] %s (+%d%% Dmg, +%d%% FireRes)" % [
			item.get("slot", ""),
			item.get("name", "Item"),
			int(float(item.get("damage_bonus", 0.0)) * 100.0),
			int(float(item.get("fire_res", 0.0)) * 100.0)
		])

func _on_class_selected(idx: int) -> void:
	var cname: String = class_opt.get_item_text(idx)
	_populate_specs(cname)
	var sname: String = spec_opt.get_item_text(0)
	GameState.set_class_and_spec(cname, sname)

func _populate_specs(cname: String) -> void:
	spec_opt.clear()
	if cname == "Vanguard":
		spec_opt.add_item("Juggernaut")
		spec_opt.add_item("Berserker")
	else:
		spec_opt.add_item("Pyromancer")
		spec_opt.add_item("Shadowweaver")

func _on_spec_selected(idx: int) -> void:
	var cname: String = class_opt.get_item_text(class_opt.selected)
	var sname: String = spec_opt.get_item_text(idx)
	GameState.set_class_and_spec(cname, sname)

func _on_equip_selected_stash() -> void:
	var selected: PackedInt32Array = stash_list.get_selected_items()
	if selected.is_empty():
		return
	LootManager.equip_from_stash(selected[0])
	refresh_lists()

func _on_tmog_slot_changed(idx: int) -> void:
	var slot: String = tmog_slot_opt.get_item_text(idx)
	tmog_style_opt.clear()
	tmog_style_opt.add_item("Default Item Look")
	var unlocked: Array = GameState.unlocked_transmogs.get(slot, [])
	for style_id in unlocked:
		tmog_style_opt.add_item(str(style_id))

func _on_apply_transmog() -> void:
	var slot: String = tmog_slot_opt.get_item_text(tmog_slot_opt.selected)
	if tmog_style_opt.selected == 0:
		GameState.set_transmog_override(slot, "")
	else:
		var style_id: String = tmog_style_opt.get_item_text(tmog_style_opt.selected)
		GameState.set_transmog_override(slot, style_id)
