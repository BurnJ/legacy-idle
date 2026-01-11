extends Node

signal aspect_leveled(aspect: Aspect, new_level: int)
signal aspect_progress_updated(aspect: Aspect)

var aspects: Dictionary = {}  # id -> Aspect
var aspect_order: Array[String] = []  # Order for display

func _ready() -> void:
	_initialize_aspects()
	_apply_energy_bonuses()

func _process(delta: float) -> void:
	_tick_progress(delta)

func _initialize_aspects() -> void:
	# Create Spirit (starter aspect)
	var spirit = Aspect.new()
	spirit.id = "spirit"
	spirit.name = "Spirit"
	spirit.icon = "[S1]"
	spirit.level = 0
	spirit.max_level = 100
	spirit.energy_capacity_bonus = 2.0
	spirit.energy_regen_flat = 0.01
	spirit.energy_regen_percent = 0.0025  # 0.25%
	spirit.is_unlocked = true

	aspects[spirit.id] = spirit
	aspect_order.append(spirit.id)

	# Placeholder locked aspects
	for i in range(2, 4):
		var locked_aspect = Aspect.new()
		locked_aspect.id = "locked_%d" % i
		locked_aspect.name = "???"
		locked_aspect.icon = "[?]"
		locked_aspect.is_unlocked = false

		aspects[locked_aspect.id] = locked_aspect
		aspect_order.append(locked_aspect.id)

func _tick_progress(delta: float) -> void:
	"""Generate progress for all aspects based on their allocations."""
	if not has_node("/root/ProgressionManager"):
		return

	for aspect_id in aspects:
		var aspect = aspects[aspect_id]

		if not aspect.is_unlocked or aspect.is_max_level():
			continue

		var allocation = ProgressionManager.get_allocation(aspect_id)
		if allocation <= 0:
			continue

		# 1 progress/sec per Potential allocated
		var progress_gain = allocation * delta
		_add_progress(aspect, progress_gain)

func _add_progress(aspect: Aspect, amount: float) -> void:
	"""Add progress to an aspect and handle level ups."""
	if aspect.is_max_level():
		return

	aspect.current_progress += amount

	# Check for level ups
	var leveled_up = false
	while not aspect.is_max_level():
		var required = aspect.get_total_progress_for_level(aspect.level + 1)
		if aspect.current_progress >= required:
			aspect.level += 1
			leveled_up = true
		else:
			break

	# Cap progress at max level
	if aspect.is_max_level():
		aspect.current_progress = aspect.get_total_progress_for_level(aspect.max_level)

	# Emit signals
	if leveled_up:
		aspect_leveled.emit(aspect, aspect.level)
		_apply_energy_bonuses()

	aspect_progress_updated.emit(aspect)

func get_all_aspects() -> Array[Aspect]:
	var result: Array[Aspect] = []
	for id in aspect_order:
		result.append(aspects[id])
	return result

func get_aspect(id: String) -> Aspect:
	return aspects.get(id)

func reset_all() -> void:
	aspects.clear()
	aspect_order.clear()
	_initialize_aspects()
	_apply_energy_bonuses()

func _apply_energy_bonuses() -> void:
	"""Recalculate and apply energy bonuses from all aspects to EnergyManager."""
	if not has_node("/root/EnergyManager"):
		return

	var energy_mgr = get_node("/root/EnergyManager")

	# Calculate total bonuses from all aspects
	var total_capacity: float = 0.0
	var total_regen_flat: float = 0.0
	var total_regen_percent: float = 0.0

	for aspect in aspects.values():
		if not aspect.is_unlocked:
			continue

		total_capacity += aspect.get_total_energy_capacity()
		total_regen_flat += aspect.get_total_energy_regen_flat()
		total_regen_percent += aspect.get_total_energy_regen_percent()

	# Apply bonuses to EnergyManager
	energy_mgr.set_bonus_capacity(total_capacity)
	energy_mgr.set_bonus_regen_flat(total_regen_flat)
	energy_mgr.set_bonus_regen_percent(total_regen_percent)
