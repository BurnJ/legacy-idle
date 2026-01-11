extends Control

# Grid-based Atlas Tree Screen

signal back_pressed()

# Current generator
var current_generator_id: String = ""
var tree_grid: Array = []

# Debug
var show_grid: bool = false

# UI elements
@onready var header_title: Label = $VBox/Header/Title
@onready var back_button: Button = $VBox/Header/BackButton
@onready var export_button: Button = $VBox/Header/ExportButton
@onready var clear_button: Button = $VBox/Header/ClearButton
@onready var tree_canvas: Control = $VBox/TreeCanvas
@onready var footer_juicers: Label = $VBox/Footer/JuicersLabel
@onready var footer_tooltip: Label = $VBox/Footer/TooltipLabel

func _ready() -> void:
	if back_button:
		back_button.pressed.connect(_on_back_pressed)

	if export_button:
		export_button.pressed.connect(_on_export_pressed)

	if clear_button:
		clear_button.pressed.connect(_on_clear_pressed)

	if tree_canvas:
		tree_canvas.draw.connect(_draw_tree_canvas)

	if GeneratorManager:
		GeneratorManager.node_purchased.connect(_on_node_purchased)
		GeneratorManager.generator_stats_changed.connect(_on_generator_stats_changed)

	if JuicerManager:
		JuicerManager.juicers_changed.connect(_on_juicers_changed)

func show_tree(generator_id: String) -> void:
	current_generator_id = generator_id
	tree_grid = GeneratorManager.get_atlas_tree(generator_id)
	_update_display()
	visible = true

func _update_display() -> void:
	if header_title:
		var gen = GeneratorManager.get_generator(current_generator_id)
		var title_text = gen.get("name", "Atlas Tree")
		if show_grid:
			title_text += " [GRID]"
		header_title.text = title_text

	# Show/hide edit mode buttons based on grid mode
	if export_button:
		export_button.visible = show_grid
	if clear_button:
		clear_button.visible = show_grid

	if footer_juicers and JuicerManager:
		footer_juicers.text = "Juicers: %d" % JuicerManager.get_juicers()

	if tree_canvas:
		tree_canvas.queue_redraw()

func _on_back_pressed() -> void:
	visible = false
	back_pressed.emit()

func _on_export_pressed() -> void:
	# Serialize tree_grid to a readable format and print to console
	print("\n========== ATLAS TREE EXPORT ==========")
	print("Generator: ", current_generator_id)
	print("Grid Size: %d cols x %d rows" % [GeneratorManager.GRID_COLS, GeneratorManager.GRID_ROWS])
	print("\n--- NON-BLANK CELLS ---")

	var export_data = []

	for col in range(GeneratorManager.GRID_COLS):
		for row in range(GeneratorManager.GRID_ROWS):
			var cell = tree_grid[col][row]
			var cell_type = cell.get("type")

			if cell_type != GeneratorManager.CellType.BLANK:
				var cell_data = {
					"col": col,
					"row": row,
					"type": _cell_type_to_string(cell_type)
				}

				if cell_type == GeneratorManager.CellType.CONNECTOR:
					cell_data["dirs"] = cell.get("dirs", [])
				elif cell_type == GeneratorManager.CellType.NODE:
					cell_data["id"] = cell.get("id", "")
					cell_data["name"] = cell.get("name", "")
					cell_data["node_type"] = cell.get("node_type", "")
					if cell.has("value"):
						cell_data["value"] = cell.get("value")
					if cell.has("is_major"):
						cell_data["is_major"] = cell.get("is_major")

				export_data.append(cell_data)

	# Print as JSON
	print(JSON.stringify(export_data, "\t"))
	print("\n--- TOTAL CELLS: %d ---" % export_data.size())
	print("========== END EXPORT ==========\n")

	# Also show notification to user
	if footer_tooltip:
		footer_tooltip.text = "Tree exported to console! (F3 to view)"

func _cell_type_to_string(cell_type: int) -> String:
	match cell_type:
		GeneratorManager.CellType.BLANK:
			return "BLANK"
		GeneratorManager.CellType.CONNECTOR:
			return "CONNECTOR"
		GeneratorManager.CellType.NODE:
			return "NODE"
	return "UNKNOWN"

func _on_clear_pressed() -> void:
	# Clear all connectors and intermediate nodes, keep start and end
	for col in range(GeneratorManager.GRID_COLS):
		for row in range(GeneratorManager.GRID_ROWS):
			var cell = tree_grid[col][row]
			var cell_type = cell.get("type")

			# Keep start and end nodes
			if cell_type == GeneratorManager.CellType.NODE:
				var node_type = cell.get("node_type", "")
				if node_type == "root" or node_type == "unlock_generator":
					continue

			# Clear everything else
			tree_grid[col][row] = {"type": GeneratorManager.CellType.BLANK}

	_update_display()

func _on_node_purchased(_generator_id: String, _node_id: String) -> void:
	if _generator_id == current_generator_id:
		tree_grid = GeneratorManager.get_atlas_tree(current_generator_id)
		_update_display()

func _on_generator_stats_changed(_generator_id: String) -> void:
	if _generator_id == current_generator_id:
		_update_display()

func _on_juicers_changed(_amount: int) -> void:
	if footer_juicers and JuicerManager:
		footer_juicers.text = "Juicers: %d" % JuicerManager.get_juicers()

func _input(event: InputEvent) -> void:
	if not visible:
		return

	# Toggle grid visibility with G key
	if event is InputEventKey:
		var key_event = event as InputEventKey
		if key_event.keycode == KEY_G and key_event.pressed and not key_event.echo:
			show_grid = !show_grid
			_update_display()
			get_viewport().set_input_as_handled()

	if event is InputEventMouseButton:
		var mouse_event = event as InputEventMouseButton

		# Only handle if click is within tree canvas
		if not tree_canvas:
			return

		var canvas_rect = tree_canvas.get_global_rect()
		if not canvas_rect.has_point(mouse_event.global_position):
			return  # Let UI buttons handle the click

		# Edit mode when grid is visible
		if show_grid:
			if mouse_event.pressed:
				if mouse_event.button_index == MOUSE_BUTTON_LEFT:
					_handle_edit_cycle(mouse_event.global_position)
				elif mouse_event.button_index == MOUSE_BUTTON_RIGHT:
					_handle_edit_rotate(mouse_event.global_position)
				elif mouse_event.button_index == MOUSE_BUTTON_MIDDLE:
					_handle_edit_toggle_node(mouse_event.global_position)
		else:
			# Normal play mode
			if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
				_handle_node_click(mouse_event.global_position)

	elif event is InputEventMouseMotion:
		_handle_mouse_hover(event.global_position)

func _handle_mouse_hover(global_mouse_pos: Vector2) -> void:
	if not tree_canvas or not footer_tooltip or tree_grid.is_empty():
		return

	var canvas_rect = tree_canvas.get_global_rect()
	var local_pos = global_mouse_pos - Vector2(canvas_rect.position.x, canvas_rect.position.y)

	var grid_pos = _pixel_to_grid(local_pos)
	if grid_pos == Vector2i(-1, -1):
		footer_tooltip.text = ""
		return

	var cell = GeneratorManager.get_grid_cell(current_generator_id, grid_pos.x, grid_pos.y)
	if cell.get("type") == GeneratorManager.CellType.NODE:
		_show_node_tooltip(cell, grid_pos.x, grid_pos.y)
	else:
		footer_tooltip.text = ""

func _show_node_tooltip(node: Dictionary, col: int, row: int) -> void:
	var node_name = node.get("name", "")
	var is_unlocked = node.get("is_unlocked", false)
	var is_unlockable = GeneratorManager.is_node_unlockable(current_generator_id, col, row)

	if is_unlocked:
		footer_tooltip.text = node_name + " [UNLOCKED]"
	elif is_unlockable:
		footer_tooltip.text = node_name + " (1 Juicer)"
	else:
		footer_tooltip.text = node_name + " [LOCKED]"

func _handle_node_click(global_mouse_pos: Vector2) -> void:
	if not tree_canvas or tree_grid.is_empty():
		return

	var canvas_rect = tree_canvas.get_global_rect()
	var local_pos = global_mouse_pos - Vector2(canvas_rect.position.x, canvas_rect.position.y)

	var grid_pos = _pixel_to_grid(local_pos)
	if grid_pos == Vector2i(-1, -1):
		return

	var cell = GeneratorManager.get_grid_cell(current_generator_id, grid_pos.x, grid_pos.y)
	if cell.get("type") != GeneratorManager.CellType.NODE:
		return

	# Don't click unlocked nodes
	if cell.get("is_unlocked", false):
		return

	# Try to unlock
	if GeneratorManager.is_node_unlockable(current_generator_id, grid_pos.x, grid_pos.y):
		if JuicerManager and JuicerManager.get_juicers() >= 1:
			if JuicerManager.spend_juicers(1):
				GeneratorManager.unlock_node(current_generator_id, grid_pos.x, grid_pos.y)
				get_viewport().set_input_as_handled()

func _pixel_to_grid(pixel_pos: Vector2) -> Vector2i:
	var col = int(pixel_pos.x / GeneratorManager.CELL_SIZE)
	var row = int(pixel_pos.y / GeneratorManager.CELL_SIZE)

	if col < 0 or col >= GeneratorManager.GRID_COLS or row < 0 or row >= GeneratorManager.GRID_ROWS:
		return Vector2i(-1, -1)

	return Vector2i(col, row)

# Draw the tree on tree_canvas
func _draw_tree_canvas() -> void:
	if tree_grid.is_empty() or not tree_canvas:
		return

	var cell_size = GeneratorManager.CELL_SIZE

	# Draw grid lines if enabled
	if show_grid:
		_draw_grid(cell_size)

	# Draw connectors first (only visible ones)
	for col in range(GeneratorManager.GRID_COLS):
		for row in range(GeneratorManager.GRID_ROWS):
			var cell = tree_grid[col][row]
			if cell.get("type") == GeneratorManager.CellType.CONNECTOR:
				if show_grid or cell.get("is_visible", false):
					_draw_connector(col, row, cell, cell_size)

	# Draw nodes on top (only visible ones)
	for col in range(GeneratorManager.GRID_COLS):
		for row in range(GeneratorManager.GRID_ROWS):
			var cell = tree_grid[col][row]
			if cell.get("type") == GeneratorManager.CellType.NODE:
				if show_grid or cell.get("is_visible", false):
					_draw_node(col, row, cell, cell_size)

func _draw_connector(col: int, row: int, connector: Dictionary, cell_size: float) -> void:
	var dirs = connector.get("dirs", [])
	var center = Vector2(col * cell_size + cell_size / 2, row * cell_size + cell_size / 2)

	var line_color = Color.BLACK
	var line_width = 2.0

	# Classify connector type based on direction count and pattern
	var dir_count = dirs.size()

	if dir_count == 2:
		var has_vertical = "up" in dirs or "down" in dirs
		var has_horizontal = "left" in dirs or "right" in dirs

		if has_vertical and has_horizontal:
			# L-shaped connector (corner turn)
			for dir in dirs:
				var end_pos = _get_edge_pos(dir, center, col, row, cell_size)
				tree_canvas.draw_line(center, end_pos, line_color, line_width)
			return

	elif dir_count == 3:
		# T-junction - draw all three directions
		for dir in dirs:
			var end_pos = _get_edge_pos(dir, center, col, row, cell_size)
			tree_canvas.draw_line(center, end_pos, line_color, line_width)
		return

	# Straight connector (1 or 2 opposite dirs) or Cross (4 dirs) - draw all directions
	for dir in dirs:
		var end_pos = _get_edge_pos(dir, center, col, row, cell_size)
		tree_canvas.draw_line(center, end_pos, line_color, line_width)

func _get_edge_pos(dir: String, center: Vector2, col: int, row: int, cell_size: float) -> Vector2:
	match dir:
		"up":
			return Vector2(center.x, row * cell_size)
		"down":
			return Vector2(center.x, (row + 1) * cell_size)
		"left":
			return Vector2(col * cell_size, center.y)
		"right":
			return Vector2((col + 1) * cell_size, center.y)
	return center

func _draw_node(col: int, row: int, node: Dictionary, cell_size: float) -> void:
	var is_unlocked = node.get("is_unlocked", false)
	var is_major = node.get("is_major", false)

	# Calculate node rect (smaller than full cell for padding)
	var padding = cell_size * 0.15
	if is_major:
		padding = cell_size * 0.05  # Major nodes use more space

	var node_rect = Rect2(
		col * cell_size + padding,
		row * cell_size + padding,
		cell_size - padding * 2,
		cell_size - padding * 2
	)

	# Draw node: black fill with white text if unlocked, white fill with black text if locked
	if is_unlocked:
		tree_canvas.draw_rect(node_rect, Color.BLACK, true)
		tree_canvas.draw_rect(node_rect, Color.BLACK, false, 2.0)
	else:
		tree_canvas.draw_rect(node_rect, Color.WHITE, true)
		tree_canvas.draw_rect(node_rect, Color.BLACK, false, 2.0)

	# Draw node name (small text inside)
	var node_name = node.get("name", "")
	if not node_name.is_empty():
		var font = ThemeDB.fallback_font
		var font_size = 8
		if is_major:
			font_size = 10

		# Text color: white for unlocked, black for locked
		var text_color = Color.WHITE if is_unlocked else Color.BLACK

		# Word wrap for long names
		var words = node_name.split(" ")
		var line = ""
		var lines = []

		for word in words:
			var test_line = line + word + " " if line != "" else word
			var text_size = font.get_string_size(test_line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)

			if text_size.x > node_rect.size.x - 4:
				if line != "":
					lines.append(line.strip_edges())
				line = word + " "
			else:
				line = test_line

		if line != "":
			lines.append(line.strip_edges())

		# Draw centered text lines
		var total_height = lines.size() * (font_size + 2)
		var start_y = node_rect.position.y + (node_rect.size.y - total_height) / 2 + font_size

		for i in range(lines.size()):
			var text = lines[i]
			var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var text_x = node_rect.position.x + (node_rect.size.x - text_size.x) / 2
			var text_y = start_y + i * (font_size + 2)
			tree_canvas.draw_string(font, Vector2(text_x, text_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)

func _draw_grid(cell_size: float) -> void:
	var grid_color = Color(0.8, 0.8, 0.8, 1.0)  # Light gray
	var grid_width = 1.0

	# Draw vertical lines
	for col in range(GeneratorManager.GRID_COLS + 1):
		var x = col * cell_size
		tree_canvas.draw_line(
			Vector2(x, 0),
			Vector2(x, GeneratorManager.GRID_ROWS * cell_size),
			grid_color,
			grid_width
		)

	# Draw horizontal lines
	for row in range(GeneratorManager.GRID_ROWS + 1):
		var y = row * cell_size
		tree_canvas.draw_line(
			Vector2(0, y),
			Vector2(GeneratorManager.GRID_COLS * cell_size, y),
			grid_color,
			grid_width
		)

	# Draw cell coordinates (optional, helps debugging)
	var font = ThemeDB.fallback_font
	var font_size = 8
	for col in range(GeneratorManager.GRID_COLS):
		for row in range(GeneratorManager.GRID_ROWS):
			var coord_text = "[%d,%d]" % [col, row]
			var pos = Vector2(col * cell_size + 2, row * cell_size + font_size + 2)
			tree_canvas.draw_string(font, pos, coord_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.6, 0.6, 0.6, 1.0))

# ===== EDIT MODE FUNCTIONS =====

func _handle_edit_cycle(global_mouse_pos: Vector2) -> void:
	if tree_grid.is_empty() or not tree_canvas:
		return

	var canvas_rect = tree_canvas.get_global_rect()
	var local_pos = global_mouse_pos - Vector2(canvas_rect.position.x, canvas_rect.position.y)
	var grid_pos = _pixel_to_grid(local_pos)

	if grid_pos == Vector2i(-1, -1):
		return

	var cell = tree_grid[grid_pos.x][grid_pos.y]
	var cell_type = cell.get("type")

	# Don't edit start/end nodes
	if cell_type == GeneratorManager.CellType.NODE:
		var node_type = cell.get("node_type", "")
		if node_type == "root" or node_type == "unlock_generator":
			return

	# Cycle: Blank -> Straight -> L-corner -> T-junction -> Cross -> Blank
	if cell_type == GeneratorManager.CellType.BLANK:
		# Create straight vertical connector
		tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.CONNECTOR, "dirs": ["up", "down"]}
	elif cell_type == GeneratorManager.CellType.CONNECTOR:
		var dirs = cell.get("dirs", [])
		var dir_count = dirs.size()

		if dir_count == 2:
			# Check if straight or L-corner
			var is_straight = (("up" in dirs and "down" in dirs) or ("left" in dirs and "right" in dirs))
			if is_straight:
				# Straight -> L-corner (up-right)
				tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.CONNECTOR, "dirs": ["up", "right"]}
			else:
				# L-corner -> T-junction (add third direction)
				tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.CONNECTOR, "dirs": ["up", "down", "right"]}
		elif dir_count == 3:
			# T-junction -> Cross
			tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.CONNECTOR, "dirs": ["up", "down", "left", "right"]}
		elif dir_count == 4:
			# Cross -> Blank
			tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.BLANK}
		else:
			# Invalid state, reset to blank
			tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.BLANK}

	_update_display()
	get_viewport().set_input_as_handled()

func _handle_edit_rotate(global_mouse_pos: Vector2) -> void:
	if tree_grid.is_empty() or not tree_canvas:
		return

	var canvas_rect = tree_canvas.get_global_rect()
	var local_pos = global_mouse_pos - Vector2(canvas_rect.position.x, canvas_rect.position.y)
	var grid_pos = _pixel_to_grid(local_pos)

	if grid_pos == Vector2i(-1, -1):
		return

	var cell = tree_grid[grid_pos.x][grid_pos.y]
	var cell_type = cell.get("type")

	if cell_type != GeneratorManager.CellType.CONNECTOR:
		return

	var dirs = cell.get("dirs", [])
	var new_dirs = _rotate_dirs(dirs)
	tree_grid[grid_pos.x][grid_pos.y]["dirs"] = new_dirs

	_update_display()
	get_viewport().set_input_as_handled()

func _rotate_dirs(dirs: Array) -> Array:
	# Rotate 90 degrees clockwise: up->right, right->down, down->left, left->up
	var rotation_map = {
		"up": "right",
		"right": "down",
		"down": "left",
		"left": "up"
	}

	var rotated = []
	for dir in dirs:
		rotated.append(rotation_map.get(dir, dir))

	return rotated

func _handle_edit_toggle_node(global_mouse_pos: Vector2) -> void:
	if tree_grid.is_empty() or not tree_canvas:
		return

	var canvas_rect = tree_canvas.get_global_rect()
	var local_pos = global_mouse_pos - Vector2(canvas_rect.position.x, canvas_rect.position.y)
	var grid_pos = _pixel_to_grid(local_pos)

	if grid_pos == Vector2i(-1, -1):
		return

	var cell = tree_grid[grid_pos.x][grid_pos.y]
	var cell_type = cell.get("type")

	# Don't edit start/end nodes
	if cell_type == GeneratorManager.CellType.NODE:
		var node_type = cell.get("node_type", "")
		if node_type == "root" or node_type == "unlock_generator":
			return
		# Remove node -> blank
		tree_grid[grid_pos.x][grid_pos.y] = {"type": GeneratorManager.CellType.BLANK}
	elif cell_type == GeneratorManager.CellType.BLANK:
		# Add node
		var node_id = "node_%d_%d" % [grid_pos.x, grid_pos.y]
		tree_grid[grid_pos.x][grid_pos.y] = {
			"type": GeneratorManager.CellType.NODE,
			"id": node_id,
			"name": "New Node",
			"node_type": "chest_chance",
			"value": 0.15,
			"is_unlocked": false
		}

	_update_display()
	get_viewport().set_input_as_handled()
