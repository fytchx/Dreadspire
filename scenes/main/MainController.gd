extends Node

const ARENA_SCENE := preload("res://scenes/combat/ArenaBase.tscn")

@onready var arena_holder: Node2D = $ArenaHolder
@onready var hud: HUDController = $UILayer/CombatHUD
@onready var loadout_modal: LoadoutModalController = $UILayer/LoadoutModal

var active_arena: ArenaController = null

func _ready() -> void:
	var hud_node: Node = get_node_or_null("UILayer/CombatHUD")
	var modal_node: Node = get_node_or_null("UILayer/LoadoutModal")
	if hud_node:
		hud = hud_node as HUDController
	if modal_node:
		loadout_modal = modal_node as LoadoutModalController

	if hud:
		hud.open_loadout_requested.connect(_on_open_loadout)
		hud.restart_run_requested.connect(_load_new_run)
	if loadout_modal:
		loadout_modal.resume_requested.connect(_on_close_loadout)
		loadout_modal.visible = false
	_load_new_run()

func _load_new_run() -> void:
	if is_instance_valid(active_arena):
		active_arena.queue_free()
		await get_tree().process_frame

	if hud:
		hud.outcome_panel.visible = false
	if not ResourceLoader.exists("res://scenes/combat/ArenaBase.tscn"):
		push_warning("ArenaBase.tscn is not present yet")
		return

	active_arena = ARENA_SCENE.instantiate()
	arena_holder.add_child(active_arena)
	if hud:
		active_arena.wave_changed.connect(hud.set_wave_banner)
		active_arena.run_completed.connect(func(cnt): hud.show_outcome(true, cnt))
		active_arena.run_failed.connect(func(cnt): hud.show_outcome(false, cnt))
		hud.bind_hero(active_arena.hero)

func _on_open_loadout() -> void:
	if not GameState.is_timeline_frozen:
		GameState.toggle_timeline_freeze()
	loadout_modal.refresh_lists()
	loadout_modal.visible = true

func _on_close_loadout() -> void:
	loadout_modal.visible = false
	if GameState.is_timeline_frozen:
		GameState.toggle_timeline_freeze()
