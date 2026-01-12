extends Node

# Survivability Manager - handles player health, armor, and death drag calculation

signal survivability_changed()
signal death_status_changed(is_dying: bool)

# -----------------------------------------------------------------------------
# CONSTANTS
# -----------------------------------------------------------------------------
const T_RESPAWN: float = 5.0  # Time penalty per death (seconds)
const BASE_ARMOR_ABSORPTION: float = 0.70  # 70% damage reduction when armor covers damage

# -----------------------------------------------------------------------------
# BASE STATS (starting values)
# -----------------------------------------------------------------------------
var base_max_health: float = 100.0
var base_health_regen: float = 0.0

# -----------------------------------------------------------------------------
# BONUS STATS (from talents, gear, shrines, aspects)
# -----------------------------------------------------------------------------
var bonus_max_health: float = 0.0
var bonus_health_regen_flat: float = 0.0
var bonus_health_regen_percent: float = 0.0  # Multiplicative (stored as decimal)

var bonus_armor_protection: float = 0.0
var bonus_armor_absorption: float = 0.0  # Additive bonus to absorption rate

# -----------------------------------------------------------------------------
# PLAYER STAT GETTERS
# -----------------------------------------------------------------------------

func get_player_max_health() -> float:
	return base_max_health + bonus_max_health

func get_player_health_regen() -> float:
	return (base_health_regen + bonus_health_regen_flat) * (1.0 + bonus_health_regen_percent)

# -----------------------------------------------------------------------------
# ARMOR SYSTEM
# -----------------------------------------------------------------------------

func _get_equipment_armor() -> float:
	# Get armor bonus from GoldShopManager
	if has_node("/root/GoldShopManager"):
		var shop_mgr = get_node("/root/GoldShopManager")
		return shop_mgr.get_armor_value()
	return 0.0

func get_armor_protection() -> float:
	# Sum of all armor sources (gear, talents, buffs)
	return bonus_armor_protection + _get_equipment_armor()

func get_armor_absorption() -> float:
	# Absorption rate: how much damage is blocked when armor covers it
	return BASE_ARMOR_ABSORPTION * (1.0 + bonus_armor_absorption)

func calculate_damage_after_armor(incoming_dps: float) -> float:
	var armor = get_armor_protection()
	var absorption = get_armor_absorption()

	# Armor protects up to its value, absorbing a percentage of that
	var protected_portion = minf(incoming_dps, armor)
	var unprotected_portion = maxf(0.0, incoming_dps - armor)
	var protected_damage_through = protected_portion * (1.0 - absorption)

	return protected_damage_through + unprotected_portion

# -----------------------------------------------------------------------------
# ENEMY DPS (damage to player)
# -----------------------------------------------------------------------------

func get_generator_dps() -> float:
	# TODO: Get from current generator's enemy damage stats
	# For now, returns 0 so death_drag = 0 until enemies deal damage
	return 0.0

# -----------------------------------------------------------------------------
# DEATH DRAG CALCULATION
# -----------------------------------------------------------------------------

func calculate_death_drag(base_t_clear: float) -> float:
	var result = get_death_drag_breakdown(base_t_clear)
	return result.get("death_drag", 0.0)

func get_death_drag_breakdown(base_t_clear: float) -> Dictionary:
	var enemy_dps = get_generator_dps()
	var incoming_dps = calculate_damage_after_armor(enemy_dps)
	var health_regen = get_player_health_regen()
	var max_health = get_player_max_health()

	# SUSTAINED: Regen outpaces incoming damage
	if health_regen >= incoming_dps:
		return {
			"death_drag": 0.0,
			"is_sustained": true,
			"is_surviving": true,
			"is_dying": false,
			"time_until_death": INF,
			"deaths_per_loop": 0.0,
			"incoming_dps": incoming_dps,
			"net_damage_rate": 0.0,
			"enemy_dps": enemy_dps,
			"armor_protection": get_armor_protection(),
			"armor_absorption": get_armor_absorption(),
			"max_health": max_health,
			"health_regen": health_regen
		}

	var net_damage_rate = incoming_dps - health_regen
	var time_until_death = max_health / net_damage_rate if net_damage_rate > 0 else INF

	# SURVIVING: Can complete the loop before dying
	if time_until_death >= base_t_clear:
		return {
			"death_drag": 0.0,
			"is_sustained": false,
			"is_surviving": true,
			"is_dying": false,
			"time_until_death": time_until_death,
			"deaths_per_loop": 0.0,
			"incoming_dps": incoming_dps,
			"net_damage_rate": net_damage_rate,
			"enemy_dps": enemy_dps,
			"armor_protection": get_armor_protection(),
			"armor_absorption": get_armor_absorption(),
			"max_health": max_health,
			"health_regen": health_regen
		}

	# DYING: Will die during the loop, incurring respawn penalties
	var dying_time = base_t_clear - time_until_death
	var deaths = dying_time / time_until_death
	var death_drag = deaths * T_RESPAWN

	return {
		"death_drag": death_drag,
		"is_sustained": false,
		"is_surviving": false,
		"is_dying": true,
		"time_until_death": time_until_death,
		"deaths_per_loop": deaths,
		"incoming_dps": incoming_dps,
		"net_damage_rate": net_damage_rate,
		"enemy_dps": enemy_dps,
		"armor_protection": get_armor_protection(),
		"armor_absorption": get_armor_absorption(),
		"max_health": max_health,
		"health_regen": health_regen
	}

# -----------------------------------------------------------------------------
# STATUS HELPERS
# -----------------------------------------------------------------------------

func is_sustained(base_t_clear: float) -> bool:
	var breakdown = get_death_drag_breakdown(base_t_clear)
	return breakdown.get("is_sustained", false)

func is_dying(base_t_clear: float) -> bool:
	var breakdown = get_death_drag_breakdown(base_t_clear)
	return breakdown.get("is_dying", false)

func get_status_text(base_t_clear: float) -> String:
	var breakdown = get_death_drag_breakdown(base_t_clear)
	if breakdown.get("is_sustained", false):
		return "SUSTAINED"
	elif breakdown.get("is_surviving", false):
		return "SURVIVING"
	else:
		return "DYING"

# -----------------------------------------------------------------------------
# STAT MODIFICATION
# -----------------------------------------------------------------------------

func add_bonus_max_health(amount: float) -> void:
	bonus_max_health += amount
	survivability_changed.emit()

func add_bonus_health_regen_flat(amount: float) -> void:
	bonus_health_regen_flat += amount
	survivability_changed.emit()

func add_bonus_health_regen_percent(amount: float) -> void:
	bonus_health_regen_percent += amount
	survivability_changed.emit()

func add_bonus_armor_protection(amount: float) -> void:
	bonus_armor_protection += amount
	survivability_changed.emit()

func add_bonus_armor_absorption(amount: float) -> void:
	bonus_armor_absorption += amount
	survivability_changed.emit()

func set_bonus_max_health(amount: float) -> void:
	bonus_max_health = amount
	survivability_changed.emit()

func set_bonus_health_regen_flat(amount: float) -> void:
	bonus_health_regen_flat = amount
	survivability_changed.emit()

func set_bonus_health_regen_percent(amount: float) -> void:
	bonus_health_regen_percent = amount
	survivability_changed.emit()

func set_bonus_armor_protection(amount: float) -> void:
	bonus_armor_protection = amount
	survivability_changed.emit()

func set_bonus_armor_absorption(amount: float) -> void:
	bonus_armor_absorption = amount
	survivability_changed.emit()

# -----------------------------------------------------------------------------
# RECALCULATE (called when equipment changes)
# -----------------------------------------------------------------------------

func recalculate() -> void:
	survivability_changed.emit()

# -----------------------------------------------------------------------------
# RESET
# -----------------------------------------------------------------------------

func reset_all() -> void:
	bonus_max_health = 0.0
	bonus_health_regen_flat = 0.0
	bonus_health_regen_percent = 0.0
	bonus_armor_protection = 0.0
	bonus_armor_absorption = 0.0
	survivability_changed.emit()
