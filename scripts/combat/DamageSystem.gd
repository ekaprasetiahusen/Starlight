class_name DamageSystem
extends RefCounted


static func compute_damage(
	attacker_stats: Dictionary,
	target_def: float,
	skill_multiplier: float = 1.0,
	is_magic: bool = false,
	extra_crit_rate: float = 0.0,
	force_crit: bool = false,
	target_evasion: float = 0.0,
	rng: RandomNumberGenerator = null
) -> Dictionary:
	var roll_evade: float = rng.randf() * 100.0 if rng != null else randf() * 100.0
	if target_evasion > 0.0 and roll_evade < target_evasion:
		return {
			"damage": 0,
			"is_crit": false,
			"is_evaded": true,
			"mitigation": 1.0,
		}

	var passives: Dictionary = attacker_stats.get("passives", {})
	var atk_val: float = float(attacker_stats.get("matk", 14)) if is_magic else float(attacker_stats.get("patk", 14))
	var job_dmg_bonus: float = float(passives.get("job_dmg_bonus", 0.0))
	var armor_pen_pct: float = clampf(float(passives.get("armor_penetration_pct", 0.0)), 0.0, 0.75)

	var eff_def: float = maxf(0.0, target_def * (1.0 - armor_pen_pct))
	var raw_dmg: float = atk_val * maxf(0.0, skill_multiplier) * (1.0 + job_dmg_bonus)
	var mitigation: float = 150.0 / (150.0 + eff_def)
	var variance: float = rng.randf_range(0.93, 1.07) if rng != null else randf_range(0.93, 1.07)

	var crit_rate: float = float(attacker_stats.get("crit_rate", 5.0)) + extra_crit_rate
	var crit_mult: float = float(attacker_stats.get("crit_mult", 1.75))
	var roll_crit: float = rng.randf() * 100.0 if rng != null else randf() * 100.0
	var is_crit: bool = force_crit or (roll_crit < crit_rate)

	var final_dmg: int = maxi(1, int(round(raw_dmg * mitigation * variance * (crit_mult if is_crit else 1.0))))
	return {
		"damage": final_dmg,
		"is_crit": is_crit,
		"is_evaded": false,
		"mitigation": mitigation,
	}


static func compute_heal(matk: float, multiplier: float, heal_power_pct: float = 0.0) -> int:
	return maxi(1, int(round(matk * maxf(0.1, multiplier) * (1.0 + maxf(0.0, heal_power_pct)))))
