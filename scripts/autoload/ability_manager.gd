extends Node

signal ability_leveled(ability: Ability, new_level: int)
signal ability_progress_updated(ability: Ability)
signal ability_toggled(ability: Ability)
signal total_dps_changed(total_dps: float)
signal total_drain_changed(total_drain: float)

var abilities: Dictionary = {}  # id -> Ability
var ability_order: Array[String] = []  # Order for display

func _ready() -> void:
	_initialize_abilities()

func _process(delta: float) -> void:
	_tick_progress(delta)

func _initialize_abilities() -> void:
	# Create Unarmed Strike (starter ability)
	var unarmed_strike = Ability.new()
	unarmed_strike.id = "unarmed_strike"
	unarmed_strike.name = "Unarmed Strike"
	unarmed_strike.icon = "[A1]"
	unarmed_strike.level = 0
	unarmed_strike.max_level = 100
	unarmed_strike.base_damage = 5.0
	unarmed_strike.attack_speed = 1.2
	unarmed_strike.energy_drain = 5.0
	unarmed_strike.is_unlocked = true
	unarmed_strike.is_auto_cast_enabled = true

	abilities[unarmed_strike.id] = unarmed_strike
	ability_order.append(unarmed_strike.id)

	# Placeholder locked abilities
	for i in range(2, 4):
		var locked_ability = Ability.new()
		locked_ability.id = "locked_%d" % i
		locked_ability.name = "???"
		locked_ability.icon = "[?]"
		locked_ability.is_unlocked = false

		abilities[locked_ability.id] = locked_ability
		ability_order.append(locked_ability.id)

func _tick_progress(delta: float) -> void:
	"""Generate progress for all abilities based on their allocations."""
	if not has_node("/root/ProgressionManager"):
		return

	for ability_id in abilities:
		var ability = abilities[ability_id]

		if not ability.is_unlocked or ability.is_max_level():
			continue

		var allocation = ProgressionManager.get_allocation(ability_id)
		if allocation <= 0:
			continue

		# 1 progress/sec per Potential allocated
		var progress_gain = allocation * delta
		_add_progress(ability, progress_gain)

func _add_progress(ability: Ability, amount: float) -> void:
	"""Add progress to an ability and handle level ups."""
	if ability.is_max_level():
		return

	ability.current_progress += amount

	# Check for level ups
	var leveled_up = false
	while not ability.is_max_level():
		var required = ability.get_total_progress_for_level(ability.level + 1)
		if ability.current_progress >= required:
			ability.level += 1
			leveled_up = true
		else:
			break

	# Cap progress at max level
	if ability.is_max_level():
		ability.current_progress = ability.get_total_progress_for_level(ability.max_level)

	# Emit signals
	if leveled_up:
		ability_leveled.emit(ability, ability.level)
		total_dps_changed.emit(get_total_dps())
		total_drain_changed.emit(get_total_drain())

		# Update game manager's DPS
		if has_node("/root/Main/MarginContainer/VBoxContainer/GameManager"):
			var game_mgr = get_node("/root/Main/MarginContainer/VBoxContainer/GameManager")
			game_mgr.dps_raw = get_total_dps()
			game_mgr.recalculate_loop_duration()

	ability_progress_updated.emit(ability)

func get_all_abilities() -> Array[Ability]:
	var result: Array[Ability] = []
	for id in ability_order:
		result.append(abilities[id])
	return result

func get_ability(id: String) -> Ability:
	return abilities.get(id)

func toggle_auto_cast(ability_id: String) -> void:
	var ability = abilities.get(ability_id)
	if not ability or not ability.is_unlocked:
		return

	ability.is_auto_cast_enabled = not ability.is_auto_cast_enabled
	ability_toggled.emit(ability)

	# Recalculate total DPS and drain
	total_dps_changed.emit(get_total_dps())
	total_drain_changed.emit(get_total_drain())

	# Update game manager's DPS
	if has_node("/root/Main/MarginContainer/VBoxContainer/GameManager"):
		var game_mgr = get_node("/root/Main/MarginContainer/VBoxContainer/GameManager")
		game_mgr.dps_raw = get_total_dps()
		game_mgr.recalculate_loop_duration()

func get_total_dps() -> float:
	var total: float = 0.0
	for ability in abilities.values():
		if ability.is_unlocked and ability.is_auto_cast_enabled:
			total += ability.get_dps()
	return total

func get_total_drain() -> float:
	var total: float = 0.0
	for ability in abilities.values():
		if ability.is_unlocked:
			total += ability.get_drain()
	return total

func reset_all() -> void:
	abilities.clear()
	ability_order.clear()
	_initialize_abilities()
