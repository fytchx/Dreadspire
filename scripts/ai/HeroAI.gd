extends CharacterBody2D
class_name HeroAI

signal health_changed(current: float, maximum: float)
signal resource_changed(current: float, maximum: float, is_rage: bool)
signal hero_died
signal hero_extracted

@onready var visuals: PaperDollVisuals = $PaperDollVisuals
@onready var navigator: PlatformNavigator = $PlatformNavigator
@onready var skill_exec: SkillExecutor = $SkillExecutor
@onready var weapon: WeaponAutoAttack = $WeaponAutoAttack

var max_hp: float = 300.0
var current_hp: float = 300.0
var max_resource: float = 100.0
var current_resource: float = 100.0
var armor: float = 50.0
var resistances: Dictionary = {}
var damage_bonus: float = 0.0

var dr_buff_timer: float = 0.0
var haste_buff_timer: float = 0.0

var priority_target: Node2D = null
var move_beacon: Vector2 = Vector2.ZERO
var move_beacon_timer: float = 0.0
var extraction_point: Vector2 = Vector2(630, 770)

func _ready() -> void:
	GameState.loadout_updated.connect(recalculate_stats)
	recalculate_stats()
	weapon.refresh_from_gear(GameState.selected_class)
	current_hp = max_hp
	current_resource = 25.0 if _is_rage_class() else max_resource
	_emit_vitals()

func _is_rage_class() -> bool:
	return GameState.selected_class == "Vanguard"

func recalculate_stats() -> void:
	var stats: Dictionary = GameState.get_total_stats()
	var hp_ratio: float = clampf(current_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	max_hp = float(stats["max_hp"])
	current_hp = max_hp * hp_ratio
	armor = float(stats["armor"])
	damage_bonus = float(stats["damage_bonus"])
	if is_node_ready():
		weapon.refresh_from_gear(GameState.selected_class)
	resistances = {
		"Fire": float(stats["fire_res"]),
		"Cold": float(stats["cold_res"]),
		"Lightning": float(stats["lightning_res"]),
		"Chaos": float(stats["chaos_res"])
	}
	_emit_vitals()

func set_priority_target(enemy: Node2D) -> void:
	priority_target = enemy

func set_move_beacon(pos: Vector2) -> void:
	move_beacon = pos
	move_beacon_timer = 3.0

func use_health_flask() -> bool:
	if GameState.health_flasks <= 0 or current_hp >= max_hp:
		return false
	GameState.health_flasks -= 1
	current_hp = minf(max_hp, current_hp + max_hp * 0.45)
	GameState.flasks_updated.emit()
	_emit_vitals()
	return true

func use_resource_flask() -> bool:
	if GameState.resource_flasks <= 0 or current_resource >= max_resource:
		return false
	GameState.resource_flasks -= 1
	current_resource = minf(max_resource, current_resource + 50.0)
	GameState.flasks_updated.emit()
	_emit_vitals()
	return true

func _physics_process(delta: float) -> void:
	if dr_buff_timer > 0.0:
		dr_buff_timer -= delta
	if haste_buff_timer > 0.0:
		haste_buff_timer -= delta
	if move_beacon_timer > 0.0:
		move_beacon_timer -= delta

	# Resource generation
	if _is_rage_class():
		current_resource = maxf(0.0, current_resource - 2.0 * delta)
	else:
		current_resource = minf(max_resource, current_resource + 11.0 * delta)

	var haste: float = 1.35 if haste_buff_timer > 0.0 else 1.0
	skill_exec.tick_cooldowns(delta, haste)

	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	var facing: float = 1.0 if visuals.scale.x >= 0.0 else -1.0
	weapon.tick(delta, self, GameState.get_total_stats(), facing, _pick_target(enemies))
	var tactic: int = GameState.current_tactic

	# EXTRACT: break off and sprint to the beacon; the satchel only banks on arrival
	if tactic == GameState.Tactic.EXTRACT:
		var nav_p: Dictionary = navigator.step_navigation(self, extraction_point, 20.0, false, false, delta)
		visuals.update_animation(delta, nav_p["is_moving"], nav_p["facing"])
		if global_position.distance_to(extraction_point) < 48.0:
			hero_extracted.emit()
		_emit_vitals()
		return

	# Tactical Move-To Ping override
	if move_beacon_timer > 0.0:
		var nav_b: Dictionary = navigator.step_navigation(self, move_beacon, 16.0, false, false, delta)
		visuals.update_animation(delta, nav_b["is_moving"], nav_b["facing"])
		_emit_vitals()
		return

	var target: Node2D = _pick_target(enemies)

	# AVOID: disengage entirely and put distance between us and the nearest threat
	if tactic == GameState.Tactic.AVOID:
		var retreat: Vector2 = _avoid_point(target)
		var nav_a: Dictionary = navigator.step_navigation(self, retreat, 18.0, false, false, delta)
		visuals.update_animation(delta, nav_a["is_moving"], nav_a["facing"])
		_emit_vitals()
		return

	if target == null:
		# Wing cleared: hold position. Banking the satchel is the player's call via EXTRACT.
		var nav_hold: Dictionary = navigator.step_navigation(self, global_position, 20.0, false, false, delta)
		visuals.update_animation(delta, nav_hold["is_moving"], nav_hold["facing"])
		_emit_vitals()
		return

	var is_ranged: bool = not _is_rage_class()
	var desired_range: float = 240.0 if is_ranged else 68.0
	var kite_away: bool = false
	var hold_elevation: bool = false

	match tactic:
		GameState.Tactic.KITE:
			# Stand-off band: back off when the enemy closes, still cast what lands
			desired_range = 300.0 if is_ranged else 190.0
			kite_away = true
		GameState.Tactic.DEF:
			# Hold current elevation, give ground if they close to melee
			hold_elevation = true
			kite_away = is_ranged or global_position.distance_to(target.global_position) < 115.0
		_:
			# AGGRO: close to optimal range
			kite_away = is_ranged and global_position.distance_to(target.global_position) < 115.0

	var nav: Dictionary = navigator.step_navigation(self, target.global_position, desired_range, kite_away, hold_elevation, delta)
	visuals.update_animation(delta, nav["is_moving"], nav["facing"])

	# Execute Priority Skill Rotation
	var base_power: float = (26.0 + GameState.hero_level * 5.0) * (1.0 + damage_bonus)
	var result: Dictionary = skill_exec.try_execute_priority(
		self, target, enemies, GameState.selected_spec, _is_rage_class(), current_resource, base_power
	)
	if result.get("casted", false):
		_apply_skill_effect(result, target, enemies)

	_emit_vitals()

func _pick_target(enemies: Array) -> Node2D:
	if is_instance_valid(priority_target) and priority_target.is_inside_tree():
		return priority_target
	var best: Node2D = null
	var best_dist: float = 999999.0
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	return best

# Farthest reachable platform from the current threat, used by the AVOID tactic.
func _avoid_point(threat: Node2D) -> Vector2:
	var best: Vector2 = global_position
	var best_score: float = -INF
	for p in get_tree().get_nodes_in_group("platforms"):
		var cs: CollisionShape2D = p.get_node_or_null("CollisionShape2D")
		if cs == null or not (cs.shape is RectangleShape2D):
			continue
		var size: Vector2 = cs.shape.size
		var center: Vector2 = p.global_position + cs.position
		var stand: Vector2 = Vector2(center.x, center.y - size.y * 0.5)
		var travel: float = stand.distance_to(global_position)
		if travel > 600.0:
			continue
		var threat_dist: float = 999.0
		if is_instance_valid(threat):
			threat_dist = stand.distance_to(threat.global_position)
		var score: float = threat_dist - travel * 0.25
		if score > best_score:
			best_score = score
			best = stand
	return best

func _apply_skill_effect(result: Dictionary, target: Node2D, enemies: Array) -> void:
	var skill: Dictionary = result["skill"]
	var cast_time: float = float(skill.get("cast_time", 0.0))
	if cast_time > 0.0:
		weapon.begin_cast(cast_time)
	var cost: float = float(skill["cost"])
	var power: float = float(result["power"])
	var school: int = int(skill["school"])
	var radius: float = float(skill["radius"])
	var dot_mult: float = float(skill["dot"])
	var stype: String = skill["type"]

	if _is_rage_class():
		if cost == 0.0:
			current_resource = minf(max_resource, current_resource + 25.0)
		else:
			current_resource = maxf(0.0, current_resource - cost)
	else:
		current_resource = maxf(0.0, current_resource - cost)

	visuals.trigger_attack_swing()

	if stype == "buff_dr":
		dr_buff_timer = 4.0
		return
	elif stype == "buff_haste":
		haste_buff_timer = 4.5
		return
	elif stype == "escape":
		var away_dir: float = signf(global_position.x - target.global_position.x)
		if away_dir == 0.0:
			away_dir = -1.0
		global_position.x = clampf(global_position.x + away_dir * 165.0, 60.0, 660.0)
		return
	elif stype == "dash":
		global_position.x = lerpf(global_position.x, target.global_position.x, 0.78)
		global_position.y = target.global_position.y - 8.0

	var center: Vector2 = target.global_position if stype in ["ranged", "aoe"] else global_position
	var total_dealt: float = 0.0

	for e in enemies:
		if not is_instance_valid(e):
			continue
		if e.global_position.distance_to(center) <= radius:
			var dealt: float = e.receive_damage(power, school, false)
			total_dealt += dealt
			if dot_mult > 0.0:
				e.apply_dot(power * dot_mult, school, 3.0)

	if stype == "leech" and total_dealt > 0.0:
		current_hp = minf(max_hp, current_hp + total_dealt * 0.35)

func receive_damage(raw_amount: float, school: int) -> void:
	var dmg: float = CombatMath.calculate_mitigated_damage(raw_amount, school, armor, resistances, false)
	if dr_buff_timer > 0.0:
		dmg *= 0.55
	current_hp = maxf(0.0, current_hp - dmg)
	if _is_rage_class():
		current_resource = minf(max_resource, current_resource + 12.0)

	var arena := get_parent()
	if arena and arena.has_method("spawn_floating_text"):
		arena.spawn_floating_text(global_position + Vector2(0, -48), "-%d" % int(dmg), Color(1.0, 0.28, 0.28))

	_emit_vitals()
	if current_hp <= 0.0:
		hero_died.emit()

func _emit_vitals() -> void:
	health_changed.emit(current_hp, max_hp)
	resource_changed.emit(current_resource, max_resource, _is_rage_class())
