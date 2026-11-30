extends Node2D
class_name ArenaController

signal wave_changed(wave_num: int, total_waves: int, title: String)
signal run_completed(extracted_count: int)
signal run_failed(lost_count: int)

const ENEMY_SCENE := preload("res://scenes/combat/EnemyBase.tscn")

@onready var hero: HeroAI = $HeroPaperDoll
@onready var beacon_marker: Polygon2D = $ExtractionBeacon
@onready var move_ping_marker: Polygon2D = $MovePingMarker

var current_wave: int = 0
const TOTAL_WAVES := 3
var run_finished: bool = false

func _ready() -> void:
	hero.add_to_group("hero")
	hero.extraction_point = beacon_marker.global_position
	hero.hero_died.connect(_on_hero_died)
	hero.hero_extracted.connect(_on_hero_extracted)
	GameState.reset_flasks_for_run()
	move_ping_marker.visible = false
	_spawn_next_wave()

func _process(_delta: float) -> void:
	if hero.move_beacon_timer > 0.0:
		move_ping_marker.visible = true
		move_ping_marker.global_position = hero.move_beacon
	else:
		move_ping_marker.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_handle_arena_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_arena_tap(event.position)

func _handle_arena_tap(screen_pos: Vector2) -> void:
	if screen_pos.y > 830.0:
		return # Tap was on HUD area
	var world_pos: Vector2 = get_canvas_transform().affine_inverse() * screen_pos

	# Check if player tapped near an enemy to set Priority Target
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if is_instance_valid(e) and e.global_position.distance_to(world_pos) < 55.0:
			for other in enemies:
				if is_instance_valid(other):
					other.set_marked(false)
			e.set_marked(true)
			hero.set_priority_target(e)
			spawn_floating_text(e.global_position + Vector2(0, -60), "TARGET!", Color(1.0, 0.85, 0.2))
			return

	# Otherwise place a Move-To tactical beacon
	hero.set_move_beacon(Vector2(clampf(world_pos.x, 60.0, 660.0), clampf(world_pos.y, 220.0, 770.0)))

func _spawn_next_wave() -> void:
	current_wave += 1
	if current_wave == 1:
		wave_changed.emit(1, TOTAL_WAVES, "Wing 2: The Scorched Menagerie — Wave 1/3")
		_spawn_enemy("Scorched Hellhound", Vector2(540, 750), 115.0, 145.0, 62.0, 16.0, false)
		_spawn_enemy("Cinder Imp", Vector2(460, 560), 95.0, 120.0, 190.0, 14.0, false)
	elif current_wave == 2:
		wave_changed.emit(2, TOTAL_WAVES, "Wing 2: Demon-Forge — Wave 2/3")
		_spawn_enemy("Slag Bruiser", Vector2(580, 750), 160.0, 115.0, 68.0, 22.0, false)
		_spawn_enemy("Flame-Binder Acolyte", Vector2(210, 410), 110.0, 110.0, 230.0, 20.0, false)
		_spawn_enemy("Scorched Hellhound", Vector2(520, 560), 125.0, 155.0, 62.0, 18.0, false)
	elif current_wave == 3:
		wave_changed.emit(3, TOTAL_WAVES, "BOSS: Ignis-Warden Kar'gath (Fire Check!)")
		_spawn_enemy("Forge-Warden Kar'gath", Vector2(520, 730), 420.0, 110.0, 85.0, 38.0, true)
	else:
		wave_changed.emit(TOTAL_WAVES, TOTAL_WAVES, "Wing Cleared! Sprint to Extraction Beacon")

func _spawn_enemy(ename: String, pos: Vector2, hp: float, spd: float, rng: float, dmg: float, boss: bool) -> void:
	var e: EnemyController = ENEMY_SCENE.instantiate()
	e.enemy_name = ename
	e.max_hp = hp
	e.move_speed = spd
	e.attack_range = rng
	e.attack_damage = dmg
	e.is_boss = boss
	e.global_position = pos
	e.enemy_defeated.connect(_on_enemy_defeated)
	add_child(e)

func _on_enemy_defeated(_enemy: EnemyController) -> void:
	await get_tree().process_frame
	if get_tree().get_nodes_in_group("enemies").is_empty() and not run_finished:
		if current_wave < TOTAL_WAVES:
			_spawn_next_wave()
		else:
			wave_changed.emit(TOTAL_WAVES, TOTAL_WAVES, "Wing Cleared! Extracting Satchel...")

func _on_hero_extracted() -> void:
	if run_finished:
		return
	run_finished = true
	var count: int = LootManager.extract_satchel_to_stash()
	GameState.currency_shards += 25
	run_completed.emit(count)

func _on_hero_died() -> void:
	if run_finished:
		return
	run_finished = true
	var lost: int = LootManager.forfeit_satchel_on_death()
	run_failed.emit(lost)

func spawn_floating_text(pos: Vector2, text_str: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.modulate = col
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 18)
	add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", pos.y - 38.0, 0.65)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.tween_callback(lbl.queue_free)
