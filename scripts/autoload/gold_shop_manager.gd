extends Node

signal equipment_upgraded(equipment_id: String, new_quality: int)
signal gold_changed(new_amount: int)

# Equipment definitions
enum EquipmentType { MOUNT, WEAPON, ARMOR }

# Equipment data
var equipment: Dictionary = {
	"mount": {
		"id": "mount",
		"name": "Mount",
		"type": EquipmentType.MOUNT,
		"quality": 0,
		"base_value": 0.0,
		"per_quality": -0.5,  # Seconds off roam time
		"display_format": "%.1fs roam"
	},
	"weapon": {
		"id": "weapon",
		"name": "Weapon",
		"type": EquipmentType.WEAPON,
		"quality": 0,
		"base_value": 1.0,
		"per_quality": 1.0,  # +1 DPS per quality
		"display_format": "%.0f DPS"
	},
	"armor": {
		"id": "armor",
		"name": "Armor",
		"type": EquipmentType.ARMOR,
		"quality": 0,
		"base_value": 1.0,
		"per_quality": 1.0,  # +1 Armor per quality
		"display_format": "%.0f Armor"
	}
}

# Gold tracking (reference to ProgressionManager)
func get_gold() -> int:
	if has_node("/root/ProgressionManager"):
		return ProgressionManager.get_gold()
	return 0

func spend_gold(amount: int) -> bool:
	if has_node("/root/ProgressionManager"):
		return ProgressionManager.spend_gold(amount)
	return false

# --- Cost Formula ---

func get_upgrade_cost(current_quality: int) -> int:
	# cost = floor(10 * 1.25^N)
	return int(floor(10.0 * pow(1.25, current_quality)))

# --- Stat Calculations ---

func get_stat_value(equipment_id: String) -> float:
	var equip = equipment.get(equipment_id)
	if not equip:
		return 0.0
	return equip.base_value + (equip.quality * equip.per_quality)

func get_mount_roam_reduction() -> float:
	# Returns seconds to subtract from roam time (traverse + engage)
	return -get_stat_value("mount")  # Negative because per_quality is -0.5

func get_weapon_dps() -> float:
	return get_stat_value("weapon")

func get_armor_value() -> float:
	return get_stat_value("armor")

# --- Display Helpers ---

func get_stat_display(equipment_id: String) -> String:
	var equip = equipment.get(equipment_id)
	if not equip:
		return ""
	var value = get_stat_value(equipment_id)

	match equipment_id:
		"mount":
			if value == 0:
				return "0s roam"
			return "%.1fs roam" % value
		"weapon":
			return "%.0f DPS" % value
		"armor":
			return "%.0f Armor" % value

	return ""

func get_quality_display(equipment_id: String) -> String:
	var equip = equipment.get(equipment_id)
	if not equip:
		return "+0"
	return "+%d" % equip.quality

# --- Upgrade Logic ---

func can_upgrade(equipment_id: String) -> bool:
	var equip = equipment.get(equipment_id)
	if not equip:
		return false
	var cost = get_upgrade_cost(equip.quality)
	return get_gold() >= cost

func upgrade_equipment(equipment_id: String) -> bool:
	var equip = equipment.get(equipment_id)
	if not equip:
		return false

	var cost = get_upgrade_cost(equip.quality)
	if not spend_gold(cost):
		return false

	equip.quality += 1
	equipment_upgraded.emit(equipment_id, equip.quality)

	# Apply stat changes to relevant systems
	_apply_equipment_effects()

	return true

func _apply_equipment_effects() -> void:
	# Weapon DPS is checked by AbilityManager
	# Mount reduction is checked by LoopSystem
	# Armor is checked by SurvivabilityManager

	# Notify systems that need to recalculate
	if has_node("/root/SurvivabilityManager"):
		var surv_mgr = get_node("/root/SurvivabilityManager")
		surv_mgr.recalculate()

	# Notify AbilityManager to update DPS (for weapon changes)
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.total_dps_changed.emit(ability_mgr.get_total_dps())

	# Update game manager's DPS for loop recalculation
	if has_node("/root/Main/MarginContainer/VBoxContainer/GameManager"):
		var game_mgr = get_node("/root/Main/MarginContainer/VBoxContainer/GameManager")
		if has_node("/root/AbilityManager"):
			var ability_mgr = get_node("/root/AbilityManager")
			game_mgr.dps_raw = ability_mgr.get_total_dps()
		game_mgr.recalculate_loop_duration()

# --- Save/Load ---

func get_save_data() -> Dictionary:
	var save_data = {}
	for equip_id in equipment:
		save_data[equip_id] = equipment[equip_id].quality
	return save_data

func load_save_data(data: Dictionary) -> void:
	for equip_id in data:
		if equipment.has(equip_id):
			equipment[equip_id].quality = data[equip_id]
	_apply_equipment_effects()

func reset_all() -> void:
	for equip_id in equipment:
		equipment[equip_id].quality = 0
	_apply_equipment_effects()
