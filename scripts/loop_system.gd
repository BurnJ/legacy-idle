class_name LoopSystem
extends RefCounted

# ============================================
# TICK FORMULA: T_tick = T_traverse + T_engage + T_clear + T_recovery
# ============================================

# Traversal constants
const D_INTER: float = 150.0  # Distance between packs
const V_BASE: float = 10.0   # Base velocity

# Engagement constants
const T_WINDUP: float = 10.0  # Engage time (seconds)

# Recovery constants (deprecated - now calculated dynamically)
const T_COOLDOWN: float = 0.3  # Legacy constant, no longer used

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

# T_traverse = D_inter / V_base
static func calc_traverse_time() -> float:
	return D_INTER / V_BASE

# T_engage = T_windup
static func calc_engage_time() -> float:
	return T_WINDUP

# T_clear = (HP_base × N_enemies × Ω) / DPS_raw
static func calc_clear_time(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> float:
	if dps_raw <= 0:
		return INF
	return (hp_base * n_enemies * omega) / dps_raw

# T_recovery = Energy_Deficit / Energy_Regen (dynamic calculation)
static func calc_recovery_time(t_clear: float) -> float:
	# EnergyManager is an autoload, access it directly via the scene tree root
	var tree = Engine.get_main_loop()
	if tree == null:
		return 0.0

	var root = tree.root
	if root == null or not root.has_node("/root/EnergyManager"):
		return 0.0

	var energy_mgr = root.get_node("/root/EnergyManager")
	return energy_mgr.calculate_t_recovery(t_clear)

# Full tick time calculation
static func calc_tick_time(hp_base: float, n_enemies: int, omega: float, dps_raw: float) -> float:
	var t_traverse = calc_traverse_time()
	var t_engage = calc_engage_time()
	var t_clear = calc_clear_time(hp_base, n_enemies, omega, dps_raw)
	var t_recovery = calc_recovery_time(t_clear)
	return t_traverse + t_engage + t_clear + t_recovery

# ============================================
# Reward calculations
# ============================================

# X = P_base × Ρ
static func calc_potential_reward(rho: float) -> float:
	return P_BASE * rho
