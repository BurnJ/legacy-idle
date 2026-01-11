class_name Ability
extends Talent

# Base stats (not level-dependent yet)
var base_damage: float = 5.0

# Fixed stats
var attack_speed: float = 1.2
var energy_drain: float = 5.0

# State
var is_auto_cast_enabled: bool = false

# --- Calculated Properties ---

func get_base_damage() -> float:
	# TODO: Level scaling to be determined
	return base_damage

func get_dps() -> float:
	return get_base_damage() * attack_speed

func get_drain() -> float:
	if is_auto_cast_enabled:
		return energy_drain
	return 0.0
