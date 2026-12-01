extends Node
class_name WeaponAutoAttack

## Weapon auto-attack engine. One swing timer per weapon, separate from class skills.
## Melee swings while the hero moves; ranged only fires when the hero is standing still.
## Haste shortens the swing interval: 1.0 / (aps * (1.0 + haste)).

signal attack_fired(target_count: int, is_ranged: bool, is_crit: bool)

const TILE_PX := 48.0
const WEAPON_DIR := "res://data/weapons/"
const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")
const CONE_DOT := 0.17          # ~80 degrees either side of facing
const CRIT_MULT_DEFAULT := 2.0
const PRIMARY_SCALE := 0.01     # 1 primary stat = +1% weapon damage
const MIN_INTERVAL := 0.05

const SCHOOLS := {
	"physical": CombatMath.DamageSchool.PHYSICAL,
	"fire": CombatMath.DamageSchool.FIRE,
	"frost": CombatMath.DamageSchool.COLD,
	"cold": CombatMath.DamageSchool.COLD,
	"arcane": CombatMath.DamageSchool.LIGHTNING,
	"lightning": CombatMath.DamageSchool.LIGHTNING,
	"shadow": CombatMath.DamageSchool.CHAOS,
	"chaos": CombatMath.DamageSchool.CHAOS
}

const DEFAULT_BY_CLASS := {
	"Vanguard": "guardian_sword",
	"Arcanist": "fire_mage_staff"
}

## Used when a definition cannot be read (for example a bad export filter), so the
## hero never ends up swinging for 1 damage.
const FALLBACK := {
	"Vanguard": {
		"id": "guardian_sword", "name": "Runed Arming Sword", "primary_stat": "strength",
		"damage_min": 9.0, "damage_max": 14.0, "aps": 1.9, "range_tiles": 1.0,
		"damage_school": "physical", "is_ranged": false, "cleave_targets": 2, "cleave_range_mult": 1.5
	},
	"Arcanist": {
		"id": "fire_mage_staff", "name": "Emberwood Staff", "primary_stat": "intellect",
		"damage_min": 12.0, "damage_max": 18.0, "aps": 1.4, "range_tiles": 6.0,
		"damage_school": "fire", "is_ranged": true, "cleave_targets": 1, "cleave_range_mult": 1.0
	}
}

var damage_min: float = 1.0
var damage_max: float = 2.0
var aps: float = 1.0
var range_tiles: float = 1.0
var damage_school: int = CombatMath.DamageSchool.PHYSICAL
var is_ranged: bool = false
var cleave_targets: int = 1
var cleave_range_mult: float = 1.0
var primary_stat: String = "strength"
var weapon_id: String = ""
var weapon_name: String = ""

var swing_timer: float = 0.0
var is_casting: bool = false
var auto_target_enabled: bool = true

func range_px() -> float:
	return range_tiles * TILE_PX

func swing_interval(stats: Dictionary) -> float:
	var haste: float = float(stats.get("haste_pct", 0.0))
	return 1.0 / maxf(MIN_INTERVAL, aps * (1.0 + haste))

static func load_definition(id: String) -> Dictionary:
	var path: String = WEAPON_DIR + id + ".json"
	if not FileAccess.file_exists(path):
		push_warning("WeaponAutoAttack: missing weapon definition %s" % path)
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_warning("WeaponAutoAttack: bad JSON in %s" % path)
	return {}

func configure(weapon: Dictionary) -> void:
	if weapon.is_empty():
		return
	weapon_id = String(weapon.get("id", weapon_id))
	weapon_name = String(weapon.get("name", weapon_name))
	damage_min = float(weapon.get("damage_min", damage_min))
	damage_max = maxf(damage_min, float(weapon.get("damage_max", damage_max)))
	aps = maxf(MIN_INTERVAL, float(weapon.get("aps", aps)))
	range_tiles = float(weapon.get("range_tiles", range_tiles))
	damage_school = SCHOOLS.get(String(weapon.get("damage_school", "physical")), CombatMath.DamageSchool.PHYSICAL)
	is_ranged = bool(weapon.get("is_ranged", is_ranged))
	cleave_targets = maxi(1, int(weapon.get("cleave_targets", cleave_targets)))
	cleave_range_mult = float(weapon.get("cleave_range_mult", cleave_range_mult))
	primary_stat = String(weapon.get("primary_stat", primary_stat))

## Equipped main-hand weapon wins when it is a real weapon this class may use;
## otherwise the class preset applies.
func refresh_from_gear(class_id: String) -> void:
	var equipped: Dictionary = GameState.equipped_gear.get("MainHand", {})
	var candidate: Dictionary = {}
	var equipped_id: String = String(equipped.get("weapon_id", ""))
	if equipped_id != "":
		candidate = load_definition(equipped_id)
	elif equipped.has("aps"):
		candidate = equipped

	if not candidate.is_empty() and _class_may_use(candidate, class_id):
		configure(candidate)
		return

	var preset_id: String = String(DEFAULT_BY_CLASS.get(class_id, "guardian_sword"))
	var preset: Dictionary = load_definition(preset_id)
	if preset.is_empty():
		preset = FALLBACK.get(class_id, FALLBACK["Vanguard"])
	configure(preset)

func _class_may_use(weapon: Dictionary, class_id: String) -> bool:
	var allowed: Array = weapon.get("allowed_classes", [])
	return allowed.is_empty() or allowed.has(class_id)

func begin_cast(duration: float) -> void:
	if duration <= 0.0:
		return
	is_casting = true
	await get_tree().create_timer(duration).timeout
	is_casting = false

func tick(delta: float, hero: CharacterBody2D, stats: Dictionary, facing: float, target_override: Node2D = null) -> void:
	if is_casting:
		return
	# Ranged weapons require the hero to stand still to fire.
	if is_ranged and not hero.velocity.is_zero_approx():
		return

	swing_timer -= delta
	if swing_timer > 0.0:
		return

	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	var target: Node2D = null
	var override_in_reach: bool = is_instance_valid(target_override) \
		and target_override.is_inside_tree() \
		and hero.global_position.distance_to(target_override.global_position) <= range_px()
	if override_in_reach:
		target = target_override
	elif auto_target_enabled:
		target = _find_target(hero, enemies, facing)

	if target == null:
		if not auto_target_enabled:
			_swing(hero, null, facing, stats, enemies)
			swing_timer = swing_interval(stats)
		return

	_swing(hero, target, facing, stats, enemies)
	swing_timer = swing_interval(stats)

func _find_target(hero: CharacterBody2D, enemies: Array, facing: float) -> Node2D:
	var best: Node2D = null
	var best_dist: float = range_px() + 1.0
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var to_enemy: Vector2 = e.global_position - hero.global_position
		var dist: float = to_enemy.length()
		if dist > range_px() or dist < 0.001:
			continue
		if to_enemy.normalized().x * facing < CONE_DOT:
			continue
		if dist < best_dist:
			best_dist = dist
			best = e
	return best

func _swing(hero: CharacterBody2D, target: Node2D, facing: float, stats: Dictionary, enemies: Array) -> void:
	var roll: Dictionary = _roll(stats)
	var visuals: Node = hero.get_node_or_null("PaperDollVisuals")
	if visuals and visuals.has_method("trigger_attack_swing"):
		visuals.trigger_attack_swing()

	if is_ranged:
		var origin: Vector2 = hero.global_position + Vector2(0, -34)
		if target != null:
			_launch(hero, origin, target, roll)
			attack_fired.emit(1, true, roll["crit"])
		elif not auto_target_enabled:
			_launch_direction(hero, origin, Vector2(facing, 0), roll)
			attack_fired.emit(0, true, roll["crit"])
		return

	var victims: Array = _cleave_victims(hero, target, facing, enemies)
	if victims.is_empty():
		return
	for e in victims:
		if e.has_method("receive_damage"):
			e.receive_damage(roll["damage"], damage_school, false)
	attack_fired.emit(victims.size(), false, roll["crit"])

func _cleave_victims(hero: CharacterBody2D, target: Node2D, facing: float, enemies: Array) -> Array:
	if target == null:
		return []
	var hits: Array = [target]
	if cleave_targets <= 1:
		return hits
	var reach: float = range_px() * cleave_range_mult
	for e in enemies:
		if hits.size() >= cleave_targets:
			break
		if not is_instance_valid(e) or e == target:
			continue
		var to_enemy: Vector2 = e.global_position - hero.global_position
		if to_enemy.length() > reach:
			continue
		if to_enemy.normalized().x * facing < CONE_DOT:
			continue
		hits.append(e)
	return hits

func _roll(stats: Dictionary) -> Dictionary:
	var damage: float = randf_range(damage_min, damage_max)
	var primary: float = float(stats.get("primary_stat", 0.0))
	damage *= 1.0 + primary * PRIMARY_SCALE
	var crit: bool = randf() < float(stats.get("crit_chance", 0.05))
	if crit:
		damage *= float(stats.get("crit_damage", CRIT_MULT_DEFAULT))
	return {"damage": damage, "crit": crit}

func _launch(hero: CharacterBody2D, origin: Vector2, target: Node2D, roll: Dictionary) -> void:
	var arena: Node = hero.get_parent()
	if arena == null:
		return
	var shot: Node2D = PROJECTILE_SCENE.instantiate()
	arena.add_child(shot)
	shot.launch(origin, target, roll["damage"], damage_school, roll["crit"])

func _launch_direction(hero: CharacterBody2D, origin: Vector2, dir: Vector2, roll: Dictionary) -> void:
	var arena: Node = hero.get_parent()
	if arena == null:
		return
	var shot: Node2D = PROJECTILE_SCENE.instantiate()
	arena.add_child(shot)
	shot.global_position = origin
	shot.direction = dir.normalized()
	shot.damage = roll["damage"]
	shot.school = damage_school
	shot.is_crit = roll["crit"]
