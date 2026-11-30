extends CharacterBody2D
class_name EnemyController

signal enemy_defeated(enemy: EnemyController)

@onready var body_poly: Polygon2D = $BodyPoly
@onready var hp_bar: ColorRect = $HPBarFG
@onready var target_ring: Polygon2D = $TargetRing

@export var enemy_name: String = "Scorched Hellhound"
@export var max_hp: float = 110.0
@export var move_speed: float = 135.0
@export var attack_range: float = 65.0
@export var attack_damage: float = 18.0
@export var attack_cooldown: float = 1.6
@export var damage_school: int = CombatMath.DamageSchool.FIRE
@export var is_boss: bool = false

var current_hp: float = 110.0
var armor: float = 20.0
var resistances: Dictionary = {"Fire": 0.25, "Cold": 0.0, "Lightning": 0.0, "Chaos": 0.10}
var atk_timer: float = 0.8
var active_dots: Array[Dictionary] = []
var is_priority_marked: bool = false

const GRAVITY := 1150.0

func _ready() -> void:
	add_to_group("enemies")
	current_hp = max_hp
	if is_boss:
		scale = Vector2(1.45, 1.45)
		body_poly.color = Color(0.92, 0.26, 0.12)
	target_ring.visible = false
	_update_hp_bar()

func set_marked(marked: bool) -> void:
	is_priority_marked = marked
	target_ring.visible = marked

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	_process_dots(delta)

	var hero: Node2D = get_tree().get_first_node_in_group("hero")
	if hero == null or not is_instance_valid(hero):
		move_and_slide()
		return

	var dx: float = hero.global_position.x - global_position.x
	var dy: float = hero.global_position.y - global_position.y
	var dist: float = global_position.distance_to(hero.global_position)

	if dist > attack_range:
		velocity.x = signf(dx) * move_speed
		if is_on_floor() and dy < -85.0 and absf(dx) < 220.0:
			velocity.y = -580.0
	else:
		velocity.x = 0.0
		atk_timer -= delta
		if atk_timer <= 0.0:
			atk_timer = attack_cooldown
			if hero.has_method("receive_damage"):
				hero.receive_damage(attack_damage, damage_school)

	move_and_slide()

func receive_damage(raw_amount: float, school: int, is_dot: bool = false) -> float:
	var dmg: float = CombatMath.calculate_mitigated_damage(raw_amount, school, armor, resistances, is_dot)
	current_hp = maxf(0.0, current_hp - dmg)
	_update_hp_bar()

	var arena := get_parent()
	if arena and arena.has_method("spawn_floating_text"):
		var col: Color = CombatMath.get_school_color(school)
		arena.spawn_floating_text(global_position + Vector2(randf_range(-14, 14), -42), "%d" % int(dmg), col)

	if current_hp <= 0.0:
		_die()
	return dmg

func apply_dot(dps: float, school: int, duration: float) -> void:
	active_dots.append({
		"dps": dps,
		"school": school,
		"remaining": duration,
		"tick_cd": CombatMath.get_dot_tick_rate(school)
	})

func _process_dots(delta: float) -> void:
	for i in range(active_dots.size() - 1, -1, -1):
		var d: Dictionary = active_dots[i]
		d["remaining"] -= delta
		d["tick_cd"] -= delta
		if d["tick_cd"] <= 0.0:
			var interval: float = CombatMath.get_dot_tick_rate(int(d["school"]))
			d["tick_cd"] = interval
			receive_damage(float(d["dps"]) * interval, int(d["school"]), true)
		if d["remaining"] <= 0.0:
			active_dots.remove_at(i)

func _update_hp_bar() -> void:
	var ratio: float = clampf(current_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	hp_bar.size.x = 44.0 * ratio

func _die() -> void:
	remove_from_group("enemies")
	GameState.refill_flask_on_kill()
	GameState.add_xp(45 if is_boss else 20)
	if randf() < (1.0 if is_boss else 0.45):
		LootManager.generate_drop()
	enemy_defeated.emit(self)
	queue_free()
