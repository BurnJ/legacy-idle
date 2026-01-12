extends Node

# Generator Manager - handles generator stats, atlas tree, and reward calculations

signal generator_stats_changed(generator_id: String)
signal node_purchased(generator_id: String, node_id: String)
signal generator_unlocked(generator_id: String)

# Generator base stats (original values for reward calculation)
const ORIGINAL_STATS = {
	"normal_packs": {
		"hp_base": 40.0,
		"pack_size": 3
	},
	"magic_packs": {
		"hp_base": 60.0,
		"pack_size": 4
	}
}

# Current generator stats (modified by atlas nodes)
var generators: Dictionary = {
	"normal_packs": {
		"id": "normal_packs",
		"name": "Normal Packs",
		"hp_base": 40.0,
		"pack_size": 3,
		"omega": 1.0,
		"is_unlocked": true
	},
	"magic_packs": {
		"id": "magic_packs",
		"name": "Magic Packs",
		"hp_base": 60.0,
		"pack_size": 4,
		"omega": 1.5,
		"is_unlocked": false
	}
}

# Bonus stats from atlas nodes (applied globally)
var chest_chance_bonus: float = 0.0
var shrine_chance_bonus: float = 0.0
var juicer_drop_bonus: float = 0.0

# Grid-based Atlas Tree System
const GRID_COLS = 7  # Odd number for center alignment
const GRID_ROWS = 13  # Calculated from playable height (800px / 60px cells)
const CELL_SIZE = 60  # Square cells

# Cell types
enum CellType { BLANK, CONNECTOR, NODE }

# Atlas tree data - Normal Packs tree (grid-based)
# Design: Center path = Burden nodes only (required to progress)
#         Branch paths = Chest/Shrine bonuses only (optional rewards)
# Returns 2D array [col][row] where each cell is { type, data }
static func generate_normal_packs_grid() -> Array:
	# Initialize grid with blanks
	var grid = []
	for col in range(GRID_COLS):
		var column = []
		for row in range(GRID_ROWS):
			column.append({"type": CellType.BLANK})
		grid.append(column)

	# === BURDEN PATH DESIGN ===
	# Center column (3) = ONLY burden nodes (HP, Pack Size)
	# Branches = ONLY Chest and Shrine bonuses
	# Must travel the burden path to reach next generator
	# Note: Omega scaling reserved for later generators to justify higher rewards

	# ============================================
	# COLUMN 3 - CENTER BURDEN PATH (Required)
	# Normal Packs: HP and Pack Size only
	# (Omega scaling reserved for later generators)
	# ============================================

	# Row 12: START - Normal Packs root
	grid[3][12] = {"type": CellType.NODE, "id": "start", "name": "Normal Packs", "node_type": "root", "is_unlocked": true, "is_visible": true}

	# Row 11: Connector
	grid[3][11] = {"type": CellType.CONNECTOR, "dirs": ["up", "down"], "is_visible": true}

	# Row 10: First burden - HP +10
	grid[3][10] = {"type": CellType.NODE, "id": "burden_1", "name": "HP +10", "node_type": "hp_base", "value": 10.0, "is_unlocked": false, "is_visible": true}

	# Row 9: Connector with left/right branches
	grid[3][9] = {"type": CellType.CONNECTOR, "dirs": ["up", "down", "left", "right"], "is_visible": false}

	# Row 8: Second burden - Pack Size +1
	grid[3][8] = {"type": CellType.NODE, "id": "burden_2", "name": "Pack +1", "node_type": "pack_size", "value": 1, "is_unlocked": false, "is_visible": false}

	# Row 7: Connector with left/right branches
	grid[3][7] = {"type": CellType.CONNECTOR, "dirs": ["up", "down", "left", "right"], "is_visible": false}

	# Row 6: MAJOR BURDEN - Biggest jump (HP +30, Pack +2)
	grid[3][6] = {"type": CellType.NODE, "id": "burden_major", "name": "HP +30 Pack +2", "node_type": "hp_pack_major", "value": {"hp": 30.0, "pack": 2}, "is_unlocked": false, "is_visible": false, "is_major": true}

	# Row 5: Connector with left/right branches
	grid[3][5] = {"type": CellType.CONNECTOR, "dirs": ["up", "down", "left", "right"], "is_visible": false}

	# Row 4: Fourth burden - HP +15
	grid[3][4] = {"type": CellType.NODE, "id": "burden_3", "name": "HP +15", "node_type": "hp_base", "value": 15.0, "is_unlocked": false, "is_visible": false}

	# Row 3: Connector with left/right branches
	grid[3][3] = {"type": CellType.CONNECTOR, "dirs": ["up", "down", "left", "right"], "is_visible": false}

	# Row 2: Fifth burden - Pack Size +1
	grid[3][2] = {"type": CellType.NODE, "id": "burden_4", "name": "Pack +1", "node_type": "pack_size", "value": 1, "is_unlocked": false, "is_visible": false}

	# Row 1: Connector
	grid[3][1] = {"type": CellType.CONNECTOR, "dirs": ["up", "down"], "is_visible": false}

	# Row 0: END - Next generator unlock
	grid[3][0] = {"type": CellType.NODE, "id": "end", "name": "Rare Packs", "node_type": "unlock_generator", "value": "rare_packs", "is_unlocked": false, "is_visible": false, "is_major": true}

	# ============================================
	# LEFT BRANCHES - CHEST NODES (Columns 0-2)
	# ============================================

	# Branch from Row 9 (after burden_1)
	grid[2][9] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[1][9] = {"type": CellType.NODE, "id": "chest_1", "name": "Chest +10%", "node_type": "chest_chance", "value": 0.10, "is_unlocked": false, "is_visible": false}

	# Branch from Row 7 (after burden_2)
	grid[2][7] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[1][7] = {"type": CellType.NODE, "id": "shrine_1", "name": "Shrine +5%", "node_type": "shrine_chance", "value": 0.05, "is_unlocked": false, "is_visible": false}

	# Branch from Row 5 (after burden_major) - BIGGER REWARD
	grid[2][5] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[1][5] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[0][5] = {"type": CellType.NODE, "id": "chest_major", "name": "Chest +20%", "node_type": "chest_chance", "value": 0.20, "is_unlocked": false, "is_visible": false, "is_major": true}

	# Branch from Row 3 (after burden_3)
	grid[2][3] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[1][3] = {"type": CellType.NODE, "id": "shrine_2", "name": "Shrine +10%", "node_type": "shrine_chance", "value": 0.10, "is_unlocked": false, "is_visible": false}

	# ============================================
	# RIGHT BRANCHES - SHRINE NODES (Columns 4-6)
	# ============================================

	# Branch from Row 9 (after burden_1)
	grid[4][9] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[5][9] = {"type": CellType.NODE, "id": "shrine_3", "name": "Shrine +5%", "node_type": "shrine_chance", "value": 0.05, "is_unlocked": false, "is_visible": false}

	# Branch from Row 7 (after burden_2)
	grid[4][7] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[5][7] = {"type": CellType.NODE, "id": "chest_2", "name": "Chest +10%", "node_type": "chest_chance", "value": 0.10, "is_unlocked": false, "is_visible": false}

	# Branch from Row 5 (after burden_major) - BIGGER REWARD
	grid[4][5] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[5][5] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[6][5] = {"type": CellType.NODE, "id": "shrine_major", "name": "Shrine +15%", "node_type": "shrine_chance", "value": 0.15, "is_unlocked": false, "is_visible": false, "is_major": true}

	# Branch from Row 3 (after burden_3)
	grid[4][3] = {"type": CellType.CONNECTOR, "dirs": ["left", "right"], "is_visible": false}
	grid[5][3] = {"type": CellType.NODE, "id": "chest_3", "name": "Chest +10%", "node_type": "chest_chance", "value": 0.10, "is_unlocked": false, "is_visible": false}

	return grid

# Old tree format (kept for reference during transition)
const NORMAL_PACKS_TREE_OLD = [
	# ===== TIER 0: Root (y=0) =====
	{
		"id": "root",
		"name": "NORMAL PACKS",
		"type": "root",
		"is_purchased": true,
		"connections": ["hp_path_1", "potential_1", "shrine_path_1"],
		"position": Vector2(0, 0)
	},

	# ===== TIER 1: Initial Split (y=-100) =====
	{
		"id": "hp_path_1",
		"name": "+5% HP",
		"type": "enemy_hp",
		"value": 0.05,
		"is_purchased": false,
		"connections": ["root", "hp_2", "chest_1"],
		"position": Vector2(-90, -100)
	},
	{
		"id": "potential_1",
		"name": "+10% Potential",
		"type": "potential_reward",
		"value": 0.10,
		"is_purchased": false,
		"connections": ["root", "chest_1", "gold_1", "juicer_1"],
		"position": Vector2(0, -100)
	},
	{
		"id": "shrine_path_1",
		"name": "+10% Shrine",
		"type": "shrine_chance",
		"value": 0.10,
		"is_purchased": false,
		"connections": ["root", "juicer_1", "shrine_2"],
		"position": Vector2(90, -100)
	},

	# ===== TIER 2: Expansion (y=-200) =====
	{
		"id": "hp_2",
		"name": "+10% HP",
		"type": "enemy_hp",
		"value": 0.10,
		"is_purchased": false,
		"connections": ["hp_path_1", "hp_3", "pack_1"],
		"position": Vector2(-120, -200)
	},
	{
		"id": "chest_1",
		"name": "+15% Chest",
		"type": "chest_chance",
		"value": 0.15,
		"is_purchased": false,
		"connections": ["hp_path_1", "potential_1", "pack_1", "potential_2"],
		"position": Vector2(-50, -200)
	},
	{
		"id": "gold_1",
		"name": "+25% Gold",
		"type": "gold_reward",
		"value": 0.25,
		"is_purchased": false,
		"connections": ["potential_1", "potential_2", "exp_1"],
		"position": Vector2(0, -200)
	},
	{
		"id": "juicer_1",
		"name": "+15% Juicer",
		"type": "juicer_drop",
		"value": 0.15,
		"is_purchased": false,
		"connections": ["potential_1", "shrine_path_1", "exp_1", "chest_major"],
		"position": Vector2(50, -200)
	},
	{
		"id": "shrine_2",
		"name": "+20% Shrine",
		"type": "shrine_chance",
		"value": 0.20,
		"is_purchased": false,
		"connections": ["shrine_path_1", "chest_major", "shrine_3"],
		"position": Vector2(120, -200)
	},

	# ===== TIER 3: Widest Point (y=-300) =====
	{
		"id": "hp_3",
		"name": "+15% HP",
		"type": "enemy_hp",
		"value": 0.15,
		"is_purchased": false,
		"connections": ["hp_2", "pack_1", "hp_major"],
		"position": Vector2(-120, -300)
	},
	{
		"id": "pack_1",
		"name": "+1 Pack Size",
		"type": "pack_size",
		"value": 1,
		"is_purchased": false,
		"connections": ["hp_2", "chest_1", "hp_3", "potential_2", "dps_1"],
		"position": Vector2(-70, -300)
	},
	{
		"id": "potential_2",
		"name": "+20% Potential",
		"type": "potential_reward",
		"value": 0.20,
		"is_purchased": false,
		"connections": ["chest_1", "gold_1", "pack_1", "dps_1", "potential_3"],
		"position": Vector2(-20, -300)
	},
	{
		"id": "exp_1",
		"name": "+50% Exp",
		"type": "experience_reward",
		"value": 0.50,
		"is_purchased": false,
		"connections": ["gold_1", "juicer_1", "potential_3", "exp_major"],
		"position": Vector2(20, -300)
	},
	{
		"id": "chest_major",
		"name": "+50% Chest",
		"type": "chest_chance",
		"value": 0.50,
		"is_major": true,
		"is_purchased": false,
		"connections": ["juicer_1", "shrine_2", "exp_major", "gold_major"],
		"position": Vector2(70, -300)
	},
	{
		"id": "shrine_3",
		"name": "+30% Shrine",
		"type": "shrine_chance",
		"value": 0.30,
		"is_purchased": false,
		"connections": ["shrine_2", "gold_major", "juicer_major"],
		"position": Vector2(120, -300)
	},

	# ===== TIER 4: Convergence Begins (y=-400) =====
	{
		"id": "hp_major",
		"name": "+50% HP",
		"type": "enemy_hp",
		"value": 0.50,
		"is_major": true,
		"is_purchased": false,
		"connections": ["hp_3", "dps_1", "hp_final"],
		"position": Vector2(-105, -400)
	},
	{
		"id": "dps_1",
		"name": "+5% DPS",
		"type": "dps_bonus",
		"value": 0.05,
		"is_purchased": false,
		"connections": ["pack_1", "potential_2", "hp_major", "potential_3", "dps_2"],
		"position": Vector2(-50, -400)
	},
	{
		"id": "potential_3",
		"name": "+30% Potential",
		"type": "potential_reward",
		"value": 0.30,
		"is_purchased": false,
		"connections": ["potential_2", "exp_1", "dps_1", "burden_1", "dps_2"],
		"position": Vector2(0, -400)
	},
	{
		"id": "exp_major",
		"name": "+150% Exp",
		"type": "experience_reward",
		"value": 1.50,
		"is_major": true,
		"is_purchased": false,
		"connections": ["exp_1", "chest_major", "burden_1", "gold_final"],
		"position": Vector2(50, -400)
	},
	{
		"id": "gold_major",
		"name": "+100% Gold",
		"type": "gold_reward",
		"value": 1.00,
		"is_major": true,
		"is_purchased": false,
		"connections": ["chest_major", "shrine_3", "gold_final", "juicer_major"],
		"position": Vector2(105, -400)
	},

	# ===== TIER 5: Further Convergence (y=-500) =====
	{
		"id": "hp_final",
		"name": "+25% HP",
		"type": "enemy_hp",
		"value": 0.25,
		"is_purchased": false,
		"connections": ["hp_major", "dps_2", "power_capstone"],
		"position": Vector2(-80, -500)
	},
	{
		"id": "dps_2",
		"name": "+10% DPS",
		"type": "dps_bonus",
		"value": 0.10,
		"is_purchased": false,
		"connections": ["dps_1", "potential_3", "hp_final", "burden_1", "power_capstone"],
		"position": Vector2(-35, -500)
	},
	{
		"id": "burden_1",
		"name": "Burden +0.5",
		"type": "burden_increase",
		"value": 0.5,
		"is_purchased": false,
		"connections": ["potential_3", "exp_major", "dps_2", "gold_final", "wealth_capstone"],
		"position": Vector2(0, -500)
	},
	{
		"id": "gold_final",
		"name": "+50% Gold",
		"type": "gold_reward",
		"value": 0.50,
		"is_purchased": false,
		"connections": ["exp_major", "gold_major", "burden_1", "juicer_major", "wealth_capstone"],
		"position": Vector2(35, -500)
	},
	{
		"id": "juicer_major",
		"name": "+75% Juicer",
		"type": "juicer_drop",
		"value": 0.75,
		"is_major": true,
		"is_purchased": false,
		"connections": ["shrine_3", "gold_major", "gold_final", "speed_capstone"],
		"position": Vector2(80, -500)
	},

	# ===== TIER 6: Major Capstones (y=-600) =====
	{
		"id": "power_capstone",
		"name": "+3 Pack Size",
		"type": "pack_size",
		"value": 3,
		"is_major": true,
		"is_purchased": false,
		"connections": ["hp_final", "dps_2", "wealth_capstone", "final"],
		"position": Vector2(-70, -600)
	},
	{
		"id": "wealth_capstone",
		"name": "Double Rewards",
		"type": "reward_multiplier",
		"value": 2.0,
		"is_major": true,
		"is_purchased": false,
		"connections": ["burden_1", "gold_final", "power_capstone", "speed_capstone", "final"],
		"position": Vector2(0, -600)
	},
	{
		"id": "speed_capstone",
		"name": "-10% Loop Time",
		"type": "loop_time_reduction",
		"value": 0.10,
		"is_major": true,
		"is_purchased": false,
		"connections": ["juicer_major", "wealth_capstone", "final"],
		"position": Vector2(70, -600)
	},

	# ===== TIER 7: Final Unlock (y=-680) =====
	{
		"id": "final",
		"name": "UNLOCK MAGIC PACKS",
		"type": "unlock_generator",
		"value": "magic_packs",
		"is_major": true,
		"is_purchased": false,
		"connections": ["power_capstone", "wealth_capstone", "speed_capstone"],
		"position": Vector2(0, -680)
	}
]

# Runtime tree state (copy of NORMAL_PACKS_TREE with purchase states)
var atlas_trees: Dictionary = {}

func _ready() -> void:
	_initialize_trees()

func _initialize_trees() -> void:
	# Generate grid-based tree
	atlas_trees["normal_packs"] = generate_normal_packs_grid()

# --- Generator Queries ---

func get_generator(generator_id: String) -> Dictionary:
	return generators.get(generator_id, {})

func is_generator_unlocked(generator_id: String) -> bool:
	var gen = generators.get(generator_id)
	if gen:
		return gen.get("is_unlocked", false)
	return false

func get_hp_base(generator_id: String) -> float:
	var gen = generators.get(generator_id)
	if gen:
		return gen.get("hp_base", 40.0)
	return 40.0

func get_pack_size(generator_id: String) -> int:
	var gen = generators.get(generator_id)
	if gen:
		return gen.get("pack_size", 3)
	return 3

func get_omega(generator_id: String) -> float:
	var gen = generators.get(generator_id)
	if gen:
		return gen.get("omega", 1.0)
	return 1.0

# --- Reward Auto-Scaling ---

func get_reward_multiplier(generator_id: String) -> float:
	var gen = generators.get(generator_id)
	var original = ORIGINAL_STATS.get(generator_id)
	
	if not gen or not original:
		return 1.0
	
	var current_hp = gen.get("hp_base", 40.0)
	var current_size = gen.get("pack_size", 3)
	var original_hp = original.get("hp_base", 40.0)
	var original_size = original.get("pack_size", 3)
	
	var hp_ratio = float(current_hp) / float(original_hp)
	var size_ratio = float(current_size) / float(original_size)
	var burden = hp_ratio * size_ratio
	
	# Exponent 1.15 means reward slightly overcompensates for burden
	return pow(burden, 1.15)

# --- Atlas Tree Queries ---

func get_atlas_tree(generator_id: String) -> Array:
	return atlas_trees.get(generator_id, [])

# Grid-based tree helpers
func get_grid_cell(generator_id: String, col: int, row: int) -> Dictionary:
	var grid = atlas_trees.get(generator_id, [])
	if grid.is_empty() or col < 0 or col >= GRID_COLS or row < 0 or row >= GRID_ROWS:
		return {}
	return grid[col][row]

func is_node_unlockable(generator_id: String, col: int, row: int) -> bool:
	var cell = get_grid_cell(generator_id, col, row)
	if cell.is_empty() or cell.get("type") != CellType.NODE:
		return false

	# Already unlocked?
	if cell.get("is_unlocked", false):
		return false

	# Check if adjacent to an unlocked node
	var adjacent_dirs = [
		Vector2i(0, 1),   # down
		Vector2i(0, -1),  # up
		Vector2i(-1, 0),  # left
		Vector2i(1, 0)    # right
	]

	for dir in adjacent_dirs:
		var check_col = col + dir.x
		var check_row = row + dir.y
		var adjacent_cell = get_grid_cell(generator_id, check_col, check_row)

		# If adjacent cell is a connector, trace it to find connected nodes
		if adjacent_cell.get("type") == CellType.CONNECTOR:
			if _is_connected_to_unlocked(generator_id, check_col, check_row, col, row):
				return true

	return false

func _is_connected_to_unlocked(generator_id: String, conn_col: int, conn_row: int, from_col: int, from_row: int) -> bool:
	# Trace connector path to see if it leads to an unlocked node
	var connector = get_grid_cell(generator_id, conn_col, conn_row)
	var dirs = connector.get("dirs", [])

	# Map direction strings to vectors
	var dir_map = {
		"up": Vector2i(0, -1),
		"down": Vector2i(0, 1),
		"left": Vector2i(-1, 0),
		"right": Vector2i(1, 0)
	}

	# Check each direction the connector points
	for dir_name in dirs:
		var dir_vec = dir_map.get(dir_name, Vector2i(0, 0))
		var next_col = conn_col + dir_vec.x
		var next_row = conn_row + dir_vec.y

		# Don't go back to where we came from
		if next_col == from_col and next_row == from_row:
			continue

		var next_cell = get_grid_cell(generator_id, next_col, next_row)

		# If we found an unlocked node, success!
		if next_cell.get("type") == CellType.NODE and next_cell.get("is_unlocked", false):
			return true

		# If another connector, keep tracing (simple depth check to avoid infinite loops)
		if next_cell.get("type") == CellType.CONNECTOR:
			if _is_connected_to_unlocked(generator_id, next_col, next_row, conn_col, conn_row):
				return true

	return false

func unlock_node(generator_id: String, col: int, row: int) -> bool:
	if not is_node_unlockable(generator_id, col, row):
		return false

	var grid = atlas_trees.get(generator_id, [])
	if grid.is_empty():
		return false

	grid[col][row]["is_unlocked"] = true

	# Reveal connected nodes (fog of war)
	_reveal_connected_nodes(generator_id, col, row)

	# Apply node effect - convert node_type to type for compatibility
	var node = grid[col][row].duplicate()
	node["type"] = node.get("node_type", "")
	_apply_node_effect(generator_id, node)

	# Emit signal
	node_purchased.emit(generator_id, node.get("id", ""))
	generator_stats_changed.emit(generator_id)

	return true

func _reveal_connected_nodes(generator_id: String, col: int, row: int) -> void:
	# Reveal all nodes connected via connectors to this position
	var grid = atlas_trees.get(generator_id, [])
	if grid.is_empty():
		return

	var directions = [
		{"dir": "up", "dcol": 0, "drow": -1},
		{"dir": "down", "dcol": 0, "drow": 1},
		{"dir": "left", "dcol": -1, "drow": 0},
		{"dir": "right", "dcol": 1, "drow": 0}
	]

	for dir_data in directions:
		var next_col = col + dir_data.dcol
		var next_row = row + dir_data.drow

		if next_col < 0 or next_col >= GRID_COLS or next_row < 0 or next_row >= GRID_ROWS:
			continue

		var next_cell = grid[next_col][next_row]
		var cell_type = next_cell.get("type")

		# If there's a connector, follow it to find nodes
		if cell_type == CellType.CONNECTOR:
			var connector_dirs = next_cell.get("dirs", [])
			# Check if connector connects back to us
			var opposite_dir = _get_opposite_direction(dir_data.dir)
			if opposite_dir in connector_dirs:
				# Mark connector as visible
				grid[next_col][next_row]["is_visible"] = true
				# Follow connector in all other directions
				for conn_dir in connector_dirs:
					if conn_dir != opposite_dir:
						_reveal_from_connector(generator_id, next_col, next_row, conn_dir)
		# If there's a node directly adjacent, reveal it
		elif cell_type == CellType.NODE:
			grid[next_col][next_row]["is_visible"] = true

func _reveal_from_connector(generator_id: String, conn_col: int, conn_row: int, direction: String) -> void:
	var grid = atlas_trees.get(generator_id, [])
	if grid.is_empty():
		return

	var dcol = 0
	var drow = 0

	match direction:
		"up": drow = -1
		"down": drow = 1
		"left": dcol = -1
		"right": dcol = 1

	var target_col = conn_col + dcol
	var target_row = conn_row + drow

	if target_col < 0 or target_col >= GRID_COLS or target_row < 0 or target_row >= GRID_ROWS:
		return

	var target_cell = grid[target_col][target_row]
	var cell_type = target_cell.get("type")

	if cell_type == CellType.NODE:
		grid[target_col][target_row]["is_visible"] = true
	elif cell_type == CellType.CONNECTOR:
		# Mark connector visible and continue following
		grid[target_col][target_row]["is_visible"] = true
		var connector_dirs = target_cell.get("dirs", [])
		var opposite_dir = _get_opposite_direction(direction)
		for conn_dir in connector_dirs:
			if conn_dir != opposite_dir:
				_reveal_from_connector(generator_id, target_col, target_row, conn_dir)

func _get_opposite_direction(direction: String) -> String:
	match direction:
		"up": return "down"
		"down": return "up"
		"left": return "right"
		"right": return "left"
	return ""

func get_tree_node(generator_id: String, node_id: String) -> Dictionary:
	var tree = atlas_trees.get(generator_id, [])
	for node in tree:
		if node.get("id") == node_id:
			return node
	return {}

func is_node_purchased(generator_id: String, node_id: String) -> bool:
	var node = get_tree_node(generator_id, node_id)
	return node.get("is_purchased", false)

func is_node_available(generator_id: String, node_id: String) -> bool:
	var node = get_tree_node(generator_id, node_id)
	
	if node.is_empty():
		return false
	
	if node.get("is_purchased", false):
		return false
	
	# Check if any connected node is purchased
	var connections = node.get("connections", [])
	for connected_id in connections:
		var connected_node = get_tree_node(generator_id, connected_id)
		if connected_node.get("is_purchased", false):
			return true
	
	return false

func get_purchased_node_count(generator_id: String) -> int:
	var tree = atlas_trees.get(generator_id, [])
	var count = 0
	for node in tree:
		if node.get("is_purchased", false) and node.get("type") != "root":
			count += 1
	return count

# --- Node Purchase ---

func purchase_node(generator_id: String, node_id: String) -> bool:
	if not is_node_available(generator_id, node_id):
		return false
	
	if not JuicerManager.spend_juicers(1):
		return false
	
	# Find and mark node as purchased
	var tree = atlas_trees.get(generator_id, [])
	var node: Dictionary
	for n in tree:
		if n.get("id") == node_id:
			node = n
			break
	
	if node.is_empty():
		return false
	
	node["is_purchased"] = true
	
	# Apply node effect
	_apply_node_effect(generator_id, node)
	
	node_purchased.emit(generator_id, node_id)
	generator_stats_changed.emit(generator_id)
	
	return true

func _apply_node_effect(generator_id: String, node: Dictionary) -> void:
	var node_type = node.get("type", "")
	var value = node.get("value", 0)

	match node_type:
		"enemy_hp":
			# Percentage HP increase (legacy)
			var gen = generators.get(generator_id)
			if gen:
				gen["hp_base"] = gen["hp_base"] * (1.0 + value)
		"hp_base":
			# Flat HP increase (burden nodes)
			var gen = generators.get(generator_id)
			if gen:
				gen["hp_base"] = gen["hp_base"] + value
		"pack_size":
			var gen = generators.get(generator_id)
			if gen:
				gen["pack_size"] = gen["pack_size"] + int(value)
		"omega":
			# Difficulty multiplier increase (later generators only)
			var gen = generators.get(generator_id)
			if gen:
				gen["omega"] = gen["omega"] + value
		"hp_pack_major":
			# Major burden node - applies both HP and Pack Size
			var gen = generators.get(generator_id)
			if gen and value is Dictionary:
				gen["hp_base"] = gen["hp_base"] + value.get("hp", 0.0)
				gen["pack_size"] = gen["pack_size"] + int(value.get("pack", 0))
		"chest_chance":
			chest_chance_bonus += value
		"shrine_chance":
			shrine_chance_bonus += value
		"juicer_drop":
			juicer_drop_bonus += value
		"unlock_generator":
			unlock_generator(str(value))

func unlock_generator(generator_id: String) -> void:
	var gen = generators.get(generator_id)
	if gen:
		gen["is_unlocked"] = true
		generator_unlocked.emit(generator_id)

# --- Reset ---

func reset_all() -> void:
	# Reset generator stats
	generators["normal_packs"]["hp_base"] = ORIGINAL_STATS["normal_packs"]["hp_base"]
	generators["normal_packs"]["pack_size"] = ORIGINAL_STATS["normal_packs"]["pack_size"]
	generators["magic_packs"]["hp_base"] = ORIGINAL_STATS["magic_packs"]["hp_base"]
	generators["magic_packs"]["pack_size"] = ORIGINAL_STATS["magic_packs"]["pack_size"]
	generators["magic_packs"]["is_unlocked"] = false
	
	# Reset bonuses
	chest_chance_bonus = 0.0
	shrine_chance_bonus = 0.0
	juicer_drop_bonus = 0.0
	
	# Reset tree purchases
	_initialize_trees()
	
	generator_stats_changed.emit("normal_packs")

# --- Save/Load ---

func get_save_data() -> Dictionary:
	# Collect purchased node IDs for each tree
	var purchased_nodes: Dictionary = {}
	for gen_id in atlas_trees:
		purchased_nodes[gen_id] = []
		for node in atlas_trees[gen_id]:
			if node.get("is_purchased", false) and node.get("type") != "root":
				purchased_nodes[gen_id].append(node.get("id"))
	
	return {
		"generators": generators.duplicate(true),
		"chest_chance_bonus": chest_chance_bonus,
		"shrine_chance_bonus": shrine_chance_bonus,
		"juicer_drop_bonus": juicer_drop_bonus,
		"purchased_nodes": purchased_nodes
	}

func load_save_data(data: Dictionary) -> void:
	if data.has("generators"):
		generators = data.get("generators").duplicate(true)
	
	chest_chance_bonus = data.get("chest_chance_bonus", 0.0)
	shrine_chance_bonus = data.get("shrine_chance_bonus", 0.0)
	juicer_drop_bonus = data.get("juicer_drop_bonus", 0.0)
	
	# Rebuild tree state from purchased nodes
	_initialize_trees()
	var purchased_nodes = data.get("purchased_nodes", {})
	for gen_id in purchased_nodes:
		var node_ids = purchased_nodes[gen_id]
		for node_id in node_ids:
			for node in atlas_trees.get(gen_id, []):
				if node.get("id") == node_id:
					node["is_purchased"] = true
					break
	
	generator_stats_changed.emit("normal_packs")
