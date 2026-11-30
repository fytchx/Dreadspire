extends Node
class_name SkillExecutor

signal skills_updated(slots_data: Array)
signal skill_casted(skill_name: String, school: int)

var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]

func get_spec_kit(spec_name: String) -> Array[Dictionary]:
	match spec_name:
		"Juggernaut":
			return [
				{"name": "Shield Slam", "cd": 1.4, "cost": 10.0, "mult": 1.35, "radius": 85.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.0, "type": "melee"},
				{"name": "Seismic Wave", "cd": 3.2, "cost": 20.0, "mult": 1.65, "radius": 165.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.0, "type": "aoe"},
				{"name": "Iron Fortress", "cd": 6.0, "cost": 15.0, "mult": 0.0, "radius": 0.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.0, "type": "buff_dr"},
				{"name": "Charge", "cd": 4.5, "cost": 0.0, "mult": 1.10, "radius": 90.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.0, "type": "dash"}
			]
		"Berserker":
			return [
				{"name": "Rending Strike", "cd": 1.1, "cost": 10.0, "mult": 1.15, "radius": 85.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.65, "type": "melee"},
				{"name": "Whirlwind", "cd": 2.8, "cost": 25.0, "mult": 1.55, "radius": 150.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.45, "type": "aoe"},
				{"name": "Bloodlust", "cd": 6.5, "cost": 15.0, "mult": 0.0, "radius": 0.0, "school": CombatMath.DamageSchool.PHYSICAL, "dot": 0.0, "type": "buff_haste"},
				{"name": "Leap Slam", "cd": 4.0, "cost": 0.0, "mult": 1.40, "radius": 140.0, "school": CombatMath.DamageSchool.FIRE, "dot": 0.40, "type": "dash"}
			]
		"Pyromancer":
			return [
				{"name": "Fireball", "cd": 1.2, "cost": 12.0, "mult": 1.45, "radius": 95.0, "school": CombatMath.DamageSchool.FIRE, "dot": 0.55, "type": "ranged"},
				{"name": "Flame Pillar", "cd": 3.4, "cost": 24.0, "mult": 1.95, "radius": 160.0, "school": CombatMath.DamageSchool.FIRE, "dot": 0.70, "type": "aoe"},
				{"name": "Combustion", "cd": 5.0, "cost": 18.0, "mult": 1.30, "radius": 190.0, "school": CombatMath.DamageSchool.FIRE, "dot": 0.85, "type": "aoe"},
				{"name": "Blink", "cd": 4.5, "cost": 10.0, "mult": 0.0, "radius": 0.0, "school": CombatMath.DamageSchool.LIGHTNING, "dot": 0.0, "type": "escape"}
			]
		"Shadowweaver":
			return [
				{"name": "Void Bolt", "cd": 1.1, "cost": 10.0, "mult": 1.35, "radius": 80.0, "school": CombatMath.DamageSchool.CHAOS, "dot": 0.60, "type": "ranged"},
				{"name": "Blight Pool", "cd": 3.2, "cost": 22.0, "mult": 1.60, "radius": 175.0, "school": CombatMath.DamageSchool.CHAOS, "dot": 0.90, "type": "aoe"},
				{"name": "Soul Siphon", "cd": 4.2, "cost": 16.0, "mult": 1.25, "radius": 150.0, "school": CombatMath.DamageSchool.CHAOS, "dot": 0.0, "type": "leech"},
				{"name": "Phase Shift", "cd": 5.0, "cost": 12.0, "mult": 0.0, "radius": 0.0, "school": CombatMath.DamageSchool.CHAOS, "dot": 0.0, "type": "escape"}
			]
	return []

func tick_cooldowns(delta: float, haste_mult: float = 1.0) -> void:
	for i in range(cooldowns.size()):
		if cooldowns[i] > 0.0:
			cooldowns[i] = maxf(0.0, cooldowns[i] - delta * haste_mult)

func reset_cooldowns() -> void:
	cooldowns = [0.0, 0.0, 0.0, 0.0]

func try_execute_priority(
	hero: Node2D,
	target: Node2D,
	enemies: Array,
	spec_name: String,
	is_rage_class: bool,
	current_resource: float,
	base_power: float
) -> Dictionary:
	var kit: Array[Dictionary] = get_spec_kit(spec_name)
	var dist_to_target: float = hero.global_position.distance_to(target.global_position)

	# Priority check: defensive/escape first if enemy is right on top of ranged caster
	var order := [3, 2, 1, 0]
	for idx in order:
		if cooldowns[idx] > 0.0:
			continue
		var skill: Dictionary = kit[idx]
		var cost: float = float(skill["cost"])
		if not is_rage_class and current_resource < cost:
			continue
		if is_rage_class and cost > 0.0 and current_resource < cost:
			continue

		var stype: String = skill["type"]
		if stype == "escape" and dist_to_target > 95.0:
			continue
		if stype == "dash" and dist_to_target < 120.0:
			continue
		if stype == "melee" and dist_to_target > 105.0:
			continue
		if stype == "ranged" and dist_to_target > 420.0:
			continue
		if stype == "aoe" and dist_to_target > 220.0:
			continue

		cooldowns[idx] = float(skill["cd"])
		skill_casted.emit(skill["name"], int(skill["school"]))
		return {
			"casted": true,
			"skill": skill,
			"slot_index": idx,
			"power": base_power * float(skill["mult"])
		}

	return {"casted": false}
