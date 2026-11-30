extends Node

enum DamageSchool {
	PHYSICAL,
	FIRE,
	COLD,
	LIGHTNING,
	CHAOS
}

const SCHOOL_NAMES := {
	DamageSchool.PHYSICAL: "Physical",
	DamageSchool.FIRE: "Fire",
	DamageSchool.COLD: "Cold",
	DamageSchool.LIGHTNING: "Lightning",
	DamageSchool.CHAOS: "Chaos"
}

const SCHOOL_COLORS := {
	DamageSchool.PHYSICAL: Color(0.88, 0.86, 0.82),
	DamageSchool.FIRE: Color(1.0, 0.42, 0.15),
	DamageSchool.COLD: Color(0.35, 0.80, 1.0),
	DamageSchool.LIGHTNING: Color(1.0, 0.90, 0.25),
	DamageSchool.CHAOS: Color(0.76, 0.30, 0.95)
}

const DOT_TICK_INTERVALS := {
	DamageSchool.PHYSICAL: 0.50, # Bleed ticks fast
	DamageSchool.FIRE: 0.40,     # Ignite ticks rapidly
	DamageSchool.COLD: 0.75,     # Frostbite slow pulse
	DamageSchool.LIGHTNING: 0.30,# Shock arc pulse
	DamageSchool.CHAOS: 0.60     # Corruption wither
}

const MAX_RESISTANCE := 0.75

func calculate_mitigated_damage(
	raw_amount: float,
	school: int,
	target_armor: float,
	target_resistances: Dictionary,
	is_dot: bool = false
) -> float:
	if raw_amount <= 0.0:
		return 0.0

	var final_damage: float = raw_amount

	if school == DamageSchool.PHYSICAL:
		if not is_dot:
			# PoE-inspired armor mitigation curve
			var reduction: float = target_armor / (target_armor + 10.0 * maxf(raw_amount, 1.0))
			reduction = clampf(reduction, 0.0, 0.75)
			final_damage *= (1.0 - reduction)
	else:
		var res_key: String = SCHOOL_NAMES.get(school, "Fire")
		var res_val: float = float(target_resistances.get(res_key, 0.0))
		res_val = clampf(res_val, -0.50, MAX_RESISTANCE)
		final_damage *= (1.0 - res_val)

	return maxf(1.0, snappedf(final_damage, 0.1))

func get_dot_tick_rate(school: int) -> float:
	return float(DOT_TICK_INTERVALS.get(school, 0.5))

func get_school_color(school: int) -> Color:
	return SCHOOL_COLORS.get(school, Color.WHITE)
