extends Panel

@onready var icon_label: Label = $MarginContainer/Content/IconLabel
@onready var name_label: Label = $MarginContainer/Content/NameLabel
@onready var level_label: Label = $MarginContainer/Content/LevelLabel
@onready var stat_label: Label = $MarginContainer/Content/StatLabel
@onready var progress_bar: ProgressBar = $MarginContainer/Content/ProgressContainer/ProgressBar
@onready var progress_label: Label = $MarginContainer/Content/ProgressLabel
@onready var minus_button: Button = $MarginContainer/Content/MinusButton
@onready var allocation_label: Label = $MarginContainer/Content/AllocationLabel
@onready var plus_button: Button = $MarginContainer/Content/PlusButton
@onready var max_button: Button = $MarginContainer/Content/MaxButton

var ability: Ability = null
var is_selected: bool = false
var updating_state: bool = false  # Prevent recursion

signal row_selected(ability: Ability)

func _ready() -> void:
	# Connect allocation buttons
	if minus_button:
		minus_button.pressed.connect(_on_minus_pressed)
	if plus_button:
		plus_button.pressed.connect(_on_plus_pressed)
	if max_button:
		max_button.pressed.connect(_on_max_pressed)

	# Make the panel clickable
	gui_input.connect(_on_gui_input)

	# Connect to ProgressionManager signals
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.allocation_changed.connect(_on_allocation_changed)
		prog_mgr.potential_changed.connect(_on_potential_changed)

	# Connect to AbilityManager signals
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.ability_progress_updated.connect(_on_ability_progress_updated)

func set_ability(p_ability: Ability) -> void:
	ability = p_ability
	update_display()

func update_display() -> void:
	if not ability:
		return

	if icon_label:
		icon_label.text = ability.icon

	if name_label:
		name_label.text = ability.name

	if level_label:
		level_label.text = "Lv.%d" % ability.level

	if stat_label:
		stat_label.text = "DPS:%.0f" % ability.get_dps()

	update_progress_bar()
	update_allocation_display()

func update_progress_bar() -> void:
	if not ability or not progress_bar or not progress_label:
		return

	if ability.is_max_level():
		progress_bar.value = 1.0
		progress_label.text = "MAX"
	else:
		progress_bar.value = ability.get_progress_percent()
		var current = int(ability.get_progress_in_current_level())
		var required = ability.get_progress_for_current_level()
		progress_label.text = "%d/%d" % [current, required]

func update_allocation_display() -> void:
	if not ability or not allocation_label:
		return

	var allocation = 0
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		allocation = prog_mgr.get_allocation(ability.id)

	allocation_label.text = "%d" % allocation

	# Update button states
	update_button_states()

func update_button_states() -> void:
	if not ability:
		return

	var available_potential = 0
	var current_allocation = 0

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		available_potential = prog_mgr.get_available_potential()
		current_allocation = prog_mgr.get_allocation(ability.id)

	# Disable all buttons if ability is locked or maxed
	if not ability.is_unlocked or ability.is_max_level():
		if minus_button:
			minus_button.disabled = true
		if plus_button:
			plus_button.disabled = true
		if max_button:
			max_button.disabled = true
		return

	# Minus button: enabled if there's allocation
	if minus_button:
		minus_button.disabled = (current_allocation <= 0)

	# Plus button: enabled if there's available potential
	if plus_button:
		plus_button.disabled = (available_potential <= 0)

	# Max button: enabled if there's available potential
	if max_button:
		max_button.disabled = (available_potential <= 0)

func set_selected(selected: bool) -> void:
	if updating_state:
		return

	updating_state = true
	is_selected = selected
	if is_selected:
		add_theme_stylebox_override("panel", _get_selected_style())
	else:
		add_theme_stylebox_override("panel", _get_normal_style())
	updating_state = false

func _get_selected_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 1)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0, 0, 0, 1)
	return style

func _get_normal_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 1)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.7, 0.7, 0.7, 1)
	return style

func _on_gui_input(event: InputEvent) -> void:
	if updating_state:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			row_selected.emit(ability)

func _on_minus_pressed() -> void:
	if not ability:
		return

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.deallocate(ability.id, 1)

func _on_plus_pressed() -> void:
	if not ability:
		return

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.allocate(ability.id, 1)

func _on_max_pressed() -> void:
	if not ability:
		return

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.allocate_max(ability.id)

func _on_allocation_changed(talent_id: String, _amount: int) -> void:
	if ability and talent_id == ability.id:
		update_allocation_display()

func _on_potential_changed(_available: int, _total: int) -> void:
	update_button_states()

func _on_ability_progress_updated(updated_ability: Ability) -> void:
	if ability and updated_ability.id == ability.id:
		update_progress_bar()
		update_display()
