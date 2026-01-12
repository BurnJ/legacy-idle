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

func get_weapon_bonus() -> float:
	# Get weapon DPS bonus from GoldShopManager
	var tree = Engine.get_main_loop()
	if tree == null:
		return 0.0
	var root = tree.root
	if root == null or not root.has_node("/root/GoldShopManager"):
		return 0.0
	var shop_mgr = root.get_node("/root/GoldShopManager")
	return shop_mgr.get_weapon_dps()

func get_dps() -> float:
	return (get_base_damage() + get_weapon_bonus()) * attack_speed

func get_drain() -> float:
	if is_auto_cast_enabled:
		return energy_drain
	return 0.0
