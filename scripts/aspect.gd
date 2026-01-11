class_name Aspect
extends Talent

# Energy stats
var energy_capacity_bonus: float = 2.0
var energy_regen_flat: float = 0.01
var energy_regen_percent: float = 0.0025  # 0.25%

# --- Calculated Properties ---

func get_total_energy_capacity() -> float:
	# Bonuses scale with level (level 0 = no bonus)
	return energy_capacity_bonus * level

func get_total_energy_regen_flat() -> float:
	# Bonuses scale with level (level 0 = no bonus)
	return energy_regen_flat * level

func get_total_energy_regen_percent() -> float:
	# Bonuses scale with level (level 0 = no bonus)
	return energy_regen_percent * level
