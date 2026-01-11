extends Node

# Juicer currency - used to purchase atlas tree nodes
# Dropped from chests alongside Gold

signal juicers_changed(amount: int)

var total_juicers: int = 0

func _ready() -> void:
	pass

func add_juicers(amount: int) -> void:
	total_juicers += amount
	juicers_changed.emit(total_juicers)

func spend_juicers(amount: int) -> bool:
	if total_juicers >= amount:
		total_juicers -= amount
		juicers_changed.emit(total_juicers)
		return true
	return false

func get_juicers() -> int:
	return total_juicers

func reset_all() -> void:
	total_juicers = 0
	juicers_changed.emit(total_juicers)

# --- Save/Load ---

func get_save_data() -> Dictionary:
	return {
		"total_juicers": total_juicers
	}

func load_save_data(data: Dictionary) -> void:
	total_juicers = data.get("total_juicers", 0)
	juicers_changed.emit(total_juicers)

# --- Chest Integration ---

const BASE_JUICER_DROP_CHANCE: float = 0.30  # 30% base chance
const MIN_JUICER_DROP: int = 1
const MAX_JUICER_DROP: int = 2

func _on_chest_opened_for_juicers() -> void:
	# Calculate effective drop chance with GeneratorManager bonus
	var drop_chance = BASE_JUICER_DROP_CHANCE
	if GeneratorManager:
		drop_chance += GeneratorManager.juicer_drop_bonus
	
	# Roll for juicer drop
	if randf() < drop_chance:
		var amount = randi_range(MIN_JUICER_DROP, MAX_JUICER_DROP)
		add_juicers(amount)
		print("[JuicerManager] Dropped %d Juicer(s)!" % amount)
