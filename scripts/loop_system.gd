class_name LoopSystem
extends RefCounted

# ============================================
# TICK FORMULA: T_tick = T_traverse + T_engage + T_clear
# where: T_clear = Base_T_clear + T_Drag
#
# T_Drag is the sum of all inefficiency burdens during combat.
# Optimization goal: Reduce T_Drag → 0
# ============================================

# Traversal constants
const D_INTER: float = 150.0  # Distance between packs
const V_BASE: float = 10.0   # Base velocity

# Engagement constants
const T_WINDUP: float = 10.0  # Engage time (seconds)

# Reward constants
const P_BASE: float = 1.0  # Base potential per loop

# ============================================
# Generator data structure
# ============================================
class GeneratorData:
	var name: String
	var hp_base: float      # Enemy Health
	var n_enemies: int      # Pack Size
	var omega: float        # Difficulty multiplier (Ω)
	var rho: float          # Reward multiplier (Ρ)

	func _init(p_name: String, p_hp: float, p_enemies: int, p_omega: float, p_rho: float):
		name = p_name
		hp_base = p_hp
		n_enemies = p_enemies
		omega = p_omega
		rho = p_rho

# ============================================
# Tick time calculations
# ============================================

# Get mount roam reduction from GoldShopManager
static func _get_mount_bonus() -> float:
	var tree = Engine.get_main_loop()
	if tree == null:
		return 0.0
	var root = tree.root
	if root == null or not root.has_node("/root/GoldShopManager"):
		return 0.0
	var shop_mgr = root.get_node("/root/GoldShopManager")
	return shop_mgr.get_mount_roam_reduction()

# T_traverse = D_inter / V_base
static func calc_traverse_time() -> float:
	return D_INTER / V_BASE

# T_engage = T_windup
static func calc_engage_time() -> float:
	return T_WINDUP

# Roam time = T_traverse + T_engage - mount_bonus (minimum 0)
static func calc_roam_time() -> float:
	var base_roam = calc_traverse_time() + calc_engage_time()
	var mount_bonus = _get_mount_bonus()
	return maxf(base_roam - mount_bonus, 0.0)

# Base_T_clear = (HP_base × N_enemies × Ω) / DPS_raw
static func calc_base_clear_time(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> float:
	if dps_raw <= 0:
		return INF
	return (hp_base * n_enemies * omega) / dps_raw

# T_Drag = Sum of all inefficiency burdens
static func calc_t_drag(base_t_clear: float) -> float:
	var energy_drag = _calc_energy_drag(base_t_clear)
	var death_drag = _calc_death_drag(base_t_clear)
	return energy_drag + death_drag

# Energy_Drag calculation (delegates to EnergyManager)
static func _calc_energy_drag(base_t_clear: float) -> float:
	var tree = Engine.get_main_loop()
	if tree == null:
		return 0.0

	var root = tree.root
	if root == null or not root.has_node("/root/EnergyManager"):
		return 0.0

	var energy_mgr = root.get_node("/root/EnergyManager")
	return energy_mgr.calculate_energy_drag(base_t_clear)

# Death_Drag calculation (delegates to SurvivabilityManager)
static func _calc_death_drag(base_t_clear: float) -> float:
	var tree = Engine.get_main_loop()
	if tree == null:
		return 0.0

	var root = tree.root
	if root == null or not root.has_node("/root/SurvivabilityManager"):
		return 0.0

	var surv_mgr = root.get_node("/root/SurvivabilityManager")
	return surv_mgr.calculate_death_drag(base_t_clear)

# T_clear = Base_T_clear + T_Drag
static func calc_clear_time(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> float:
	var base_t_clear = calc_base_clear_time(hp_base, n_enemies, omega, dps_raw)
	var t_drag = calc_t_drag(base_t_clear)
	return base_t_clear + t_drag

# Full tick time calculation: T_tick = T_roam + T_clear
# where T_roam = (T_traverse + T_engage) - mount_bonus
static func calc_tick_time(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> float:
	var t_roam = calc_roam_time()
	var t_clear = calc_clear_time(hp_base, n_enemies, omega, dps_raw)
	return t_roam + t_clear

# Get breakdown of tick time components (for UI display)
static func get_tick_breakdown(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> Dictionary:
	var t_traverse = calc_traverse_time()
	var t_engage = calc_engage_time()
	var mount_bonus = _get_mount_bonus()
	var t_roam = calc_roam_time()
	var base_t_clear = calc_base_clear_time(hp_base, n_enemies, omega, dps_raw)
	var energy_drag = _calc_energy_drag(base_t_clear)
	var death_drag = _calc_death_drag(base_t_clear)
	var t_drag = energy_drag + death_drag
	var t_clear = base_t_clear + t_drag
	var t_tick = t_roam + t_clear

	return {
		"t_traverse": t_traverse,
		"t_engage": t_engage,
		"mount_bonus": mount_bonus,
		"t_roam": t_roam,
		"base_t_clear": base_t_clear,
		"energy_drag": energy_drag,
		"death_drag": death_drag,
		"t_drag": t_drag,
		"t_clear": t_clear,
		"t_tick": t_tick
	}

# ============================================
# Reward calculations
# ============================================

# X = P_base × Ρ
static func calc_potential_reward(rho: float) -> float:
	return P_BASE * rho
