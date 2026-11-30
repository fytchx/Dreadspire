extends Node

const ARENA_SCENE := preload("res://scenes/combat/ArenaBase.tscn")

@onready var arena_holder: Node2D = $ArenaHolder
@onready var hud: HUDController = $UILayer/CombatHUD
@onready var loadout_modal: LoadoutModalController = $UILayer/LoadoutModal

var active_arena: ArenaController = null

func _ready() -> void:
	hud.open_loadout_requested.connect(_on_open_loadout)
	hud.restart_run_requested.connect(_load_new_run)
	loadout_modal.resume_requested.connect(_on_close_loadout)
	loadout_modal.visible = false
	_load_new_run()

func _load_new_run() -> void:
	if is_instance_valid(active_arena):
		active_arena.queue_free()
		await get_tree().process_frame

	hud.outcome_panel.visible = false
	active_arena = ARENA_SCENE.instantiate()
	arena_holder.add_child(active_arena)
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
