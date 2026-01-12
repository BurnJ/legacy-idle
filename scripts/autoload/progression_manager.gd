extends Node

# Signals
signal potential_changed(available: int, total: int)
signal allocation_changed(talent_id: String, amount: int)
signal experience_gained(amount: int, total: int)
signal phase_unlocked(phase: int, phase_name: String)
signal gold_changed(new_amount: int)

# Currencies
var total_potential: int = 0
var total_experience: int = 0
var total_gold: int = 0

# Allocations (talent_id -> amount)
var allocations: Dictionary = {}

# Phase progression
var current_phase: int = 0

# Phase thresholds
const PHASE_XP_REQUIREMENTS = {
	0: 0,
	1: 5000,
	2: 25000,
	3: 75000,
	4: 175000,
	5: 350000,
	6: 650000
}

const PHASE_NAMES = {
	0: "Foundation",
	1: "Momentum",
	2: "Engagement",
	3: "Devastation",
	4: "Sustain",
	5: "Collapse",
	6: "Transcendence"
}

# --- Potential (Vertical Progression) ---

func add_potential(amount: int) -> void:
	total_potential += amount
	potential_changed.emit(get_available_potential(), total_potential)

func get_total_potential() -> int:
	return total_potential

func get_allocated_potential() -> int:
	var sum = 0
	for amount in allocations.values():
		sum += amount
	return sum

func get_available_potential() -> int:
	return total_potential - get_allocated_potential()

# --- Allocation System ---

func allocate(talent_id: String, amount: int) -> bool:
	if amount <= 0:
		return false

	var available = get_available_potential()
	var to_allocate = mini(amount, available)

	if to_allocate <= 0:
		return false

	if not allocations.has(talent_id):
		allocations[talent_id] = 0

	allocations[talent_id] += to_allocate

	allocation_changed.emit(talent_id, allocations[talent_id])
	potential_changed.emit(get_available_potential(), total_potential)

	return true

func deallocate(talent_id: String, amount: int) -> bool:
	if amount <= 0:
		return false

	if not allocations.has(talent_id):
		return false

	var current = allocations[talent_id]
	var to_remove = mini(amount, current)

	if to_remove <= 0:
		return false

	allocations[talent_id] -= to_remove

	if allocations[talent_id] <= 0:
		allocations.erase(talent_id)

	allocation_changed.emit(talent_id, allocations.get(talent_id, 0))
	potential_changed.emit(get_available_potential(), total_potential)

	return true

func allocate_max(talent_id: String) -> bool:
	return allocate(talent_id, get_available_potential())

func refund_all(talent_id: String) -> bool:
	if not allocations.has(talent_id):
		return false

	var amount = allocations[talent_id]
	allocations.erase(talent_id)

	allocation_changed.emit(talent_id, 0)
	potential_changed.emit(get_available_potential(), total_potential)

	return true

func get_allocation(talent_id: String) -> int:
	return allocations.get(talent_id, 0)

# --- Experience (Horizontal Progression) ---

func add_experience(amount: int) -> void:
	total_experience += amount
	experience_gained.emit(amount, total_experience)
	_check_phase_unlocks()

func get_experience() -> int:
	return total_experience

func get_xp_to_next_phase() -> int:
	if current_phase >= 6:
		return 0
	return PHASE_XP_REQUIREMENTS[current_phase + 1] - total_experience

func get_xp_progress_to_next_phase() -> float:
	if current_phase >= 6:
		return 1.0
	var current_threshold = PHASE_XP_REQUIREMENTS[current_phase]
	var next_threshold = PHASE_XP_REQUIREMENTS[current_phase + 1]
	var xp_in_phase = total_experience - current_threshold
	var xp_needed = next_threshold - current_threshold
	return float(xp_in_phase) / float(xp_needed)

func _check_phase_unlocks() -> void:
	while current_phase < 6:
		var next_phase = current_phase + 1
		if total_experience >= PHASE_XP_REQUIREMENTS[next_phase]:
			current_phase = next_phase
			phase_unlocked.emit(current_phase, PHASE_NAMES[current_phase])
			_on_phase_unlocked(current_phase)
		else:
			break

func _on_phase_unlocked(phase: int) -> void:
	# Hook for phase-specific unlock logic
	print("Phase %d unlocked: %s" % [phase, PHASE_NAMES[phase]])

# --- Gold (Lateral Progression) ---

func add_gold(amount: int) -> void:
	total_gold += amount
	gold_changed.emit(total_gold)

func get_gold() -> int:
	return total_gold

func spend_gold(amount: int) -> bool:
	if total_gold >= amount:
		total_gold -= amount
		gold_changed.emit(total_gold)
		return true
	return false

# --- Phase Queries ---

func get_current_phase() -> int:
	return current_phase

func get_phase_name(phase: int = -1) -> String:
	if phase == -1:
		phase = current_phase
	return PHASE_NAMES.get(phase, "Unknown")

func is_phase_unlocked(phase: int) -> bool:
	return current_phase >= phase

# --- Reset ---

func reset_all() -> void:
	total_potential = 0
	total_experience = 0
	total_gold = 0
	allocations.clear()
	current_phase = 0
	potential_changed.emit(0, 0)
	experience_gained.emit(0, 0)
	gold_changed.emit(0)
