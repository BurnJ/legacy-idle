extends Node

signal energy_changed(current: float, maximum: float)
signal sustain_changed(is_sustained: bool)
signal energy_stats_changed()

# Base stats (starting values)
var base_capacity: float = 30.0
var base_regen: float = 2.0

# Bonus stats (from talents, gear, shrines)
var bonus_capacity: float = 0.0
var bonus_regen_flat: float = 0.0
var bonus_regen_percent: float = 0.0  # Multiplicative (stored as decimal, e.g., 0.25 = 25%)

# Current state
var current_energy: float = 0.0

func _ready() -> void:
	current_energy = get_max_capacity()

# --- Getters ---

func get_max_capacity() -> float:
	return base_capacity + bonus_capacity

func get_regen_rate() -> float:
	return (base_regen + bonus_regen_flat) * (1.0 + bonus_regen_percent)

func get_total_drain() -> float:
	if has_node("/root/AbilityManager"):
		return AbilityManager.get_total_drain()
	return 0.0

func is_sustained() -> bool:
	return get_regen_rate() >= get_total_drain()

# --- Energy Drag Calculation (T_Drag contribution from Energy) ---

func calculate_energy_drag(base_t_clear: float) -> float:
	var capacity = get_max_capacity()
	var regen = get_regen_rate()
	var drain = get_total_drain()

	# If sustained, no drag
	if regen >= drain:
		return 0.0

	var net_rate = drain - regen  # Positive when draining faster than regenerating
	var sustain_duration = capacity / net_rate if net_rate > 0 else INF

	# If capacity covers the full clear, no drag
	if sustain_duration >= base_t_clear:
		return 0.0

	# Time spent energy-starved during combat
	var starved_time = base_t_clear - sustain_duration

	# Drag = time waiting on regen trickle between attacks
	return starved_time * (net_rate / regen) if regen > 0 else 0.0

# --- Energy Drag Breakdown (for UI display) ---

func get_energy_drag_breakdown(base_t_clear: float) -> Dictionary:
	var capacity = get_max_capacity()
	var regen = get_regen_rate()
	var drain = get_total_drain()
	var net_rate = drain - regen

	var breakdown = {
		"capacity": capacity,
		"regen": regen,
		"drain": drain,
		"net_rate": net_rate,
		"is_sustained": regen >= drain,
		"sustain_duration": 0.0,
		"starved_time": 0.0,
		"energy_drag": 0.0
	}

	if regen >= drain:
		breakdown.sustain_duration = INF
		return breakdown

	breakdown.sustain_duration = capacity / net_rate if net_rate > 0 else INF

	if breakdown.sustain_duration >= base_t_clear:
		return breakdown

	breakdown.starved_time = base_t_clear - breakdown.sustain_duration
	breakdown.energy_drag = breakdown.starved_time * (net_rate / regen) if regen > 0 else 0.0

	return breakdown

# --- Runtime Energy Simulation (for UI) ---

func reset_to_full() -> void:
	current_energy = get_max_capacity()
	energy_changed.emit(current_energy, get_max_capacity())

func simulate_tick(delta: float) -> void:
	var drain = get_total_drain()
	var regen = get_regen_rate()
	var net = regen - drain

	current_energy = clamp(current_energy + (net * delta), 0.0, get_max_capacity())
	energy_changed.emit(current_energy, get_max_capacity())

# --- Stat Modification ---

func add_bonus_capacity(amount: float) -> void:
	bonus_capacity += amount
	current_energy = min(current_energy, get_max_capacity())  # Cap current energy if max decreased
	energy_changed.emit(current_energy, get_max_capacity())
	energy_stats_changed.emit()

func add_bonus_regen_flat(amount: float) -> void:
	bonus_regen_flat += amount
	_check_sustain_change()
	energy_stats_changed.emit()

func add_bonus_regen_percent(amount: float) -> void:
	bonus_regen_percent += amount
	_check_sustain_change()
	energy_stats_changed.emit()

func set_bonus_capacity(amount: float) -> void:
	bonus_capacity = amount
	current_energy = min(current_energy, get_max_capacity())
	energy_changed.emit(current_energy, get_max_capacity())
	energy_stats_changed.emit()

func set_bonus_regen_flat(amount: float) -> void:
	bonus_regen_flat = amount
	_check_sustain_change()
	energy_stats_changed.emit()

func set_bonus_regen_percent(amount: float) -> void:
	bonus_regen_percent = amount
	_check_sustain_change()
	energy_stats_changed.emit()

func _check_sustain_change() -> void:
	sustain_changed.emit(is_sustained())

func reset_all() -> void:
	bonus_capacity = 0.0
	bonus_regen_flat = 0.0
	bonus_regen_percent = 0.0
	current_energy = get_max_capacity()
	energy_changed.emit(current_energy, get_max_capacity())
	energy_stats_changed.emit()
