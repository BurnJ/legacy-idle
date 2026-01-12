extends PanelContainer

@onready var title_label: Label = $MarginContainer/VBoxContainer/TitleLabel
@onready var stats_label: Label = $MarginContainer/VBoxContainer/StatsLabel
@onready var progress_bar: ProgressBar = $MarginContainer/VBoxContainer/ProgressionContainer/ProgressBar
@onready var progress_info_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/InfoRow/ProgressInfoLabel
@onready var generating_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/InfoRow/GeneratingLabel
@onready var allocated_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/AllocationRow/AllocatedLabel
@onready var refund_button: Button = $MarginContainer/VBoxContainer/ProgressionContainer/AllocationRow/RefundButton
@onready var autocast_toggle: CheckButton = $MarginContainer/VBoxContainer/AutoCastContainer/AutoCastToggle
@onready var techniques_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/TechniquesButton
@onready var mastery_button: Button = $MarginContainer/VBoxContainer/ButtonsContainer/MasteryButton

var current_ability: Ability = null
var updating_ui: bool = false  # Prevent recursion

signal autocast_toggled(ability: Ability)

func _ready() -> void:
	if autocast_toggle:
		autocast_toggle.toggled.connect(_on_autocast_toggled)

	if refund_button:
		refund_button.pressed.connect(_on_refund_pressed)

	# Connect to ProgressionManager signals
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.allocation_changed.connect(_on_allocation_changed)

	# Connect to AbilityManager signals
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.ability_progress_updated.connect(_on_ability_progress_updated)

func show_ability(ability: Ability) -> void:
	if updating_ui:
		return

	updating_ui = true
	current_ability = ability
	visible = true

	if title_label:
		title_label.text = ability.name.to_upper()

	if stats_label:
		stats_label.text = "Level: %d || Base Damage: %s || Attack Speed: %.1f/sec || DPS: %s || Energy Drain: %s/sec" % [
			ability.level,
			NumberFormatter.format_number(ability.get_base_damage()),
			ability.attack_speed,
			NumberFormatter.format_number(ability.get_dps()),
			NumberFormatter.format_number(ability.energy_drain)
		]

	# Update progression display
	update_progression_display()

	if autocast_toggle:
		autocast_toggle.set_pressed_no_signal(ability.is_auto_cast_enabled)

	updating_ui = false

func update_progression_display() -> void:
	if not current_ability:
		return

	var allocation = 0
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		allocation = prog_mgr.get_allocation(current_ability.id)

	# Progress bar
	if progress_bar:
		if current_ability.is_max_level():
			progress_bar.value = 1.0
		else:
			progress_bar.value = current_ability.get_progress_percent()

	# Progress info
	if progress_info_label:
		if current_ability.is_max_level():
			progress_info_label.text = "Progress: MAX"
		else:
			var current = current_ability.get_progress_in_current_level()
			var required = current_ability.get_progress_for_current_level()
			progress_info_label.text = "Progress: " + NumberFormatter.format_progress(current, required)

	# Generating label
	if generating_label:
		if allocation > 0 and not current_ability.is_max_level():
			generating_label.text = "Generating: +" + NumberFormatter.format_number(allocation) + "/sec"
			generating_label.visible = true
		else:
			generating_label.visible = false

	# Allocated label
	if allocated_label:
		allocated_label.text = "Allocated: " + NumberFormatter.format_number(allocation) + " Potential"

	# Refund button
	if refund_button:
		refund_button.disabled = (allocation <= 0)

func hide_panel() -> void:
	visible = false
	current_ability = null

func _on_autocast_toggled(button_pressed: bool) -> void:
	if updating_ui:
		return

	if current_ability and has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.toggle_auto_cast(current_ability.id)

func _on_refund_pressed() -> void:
	if not current_ability:
		return

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.refund_all(current_ability.id)

func _on_allocation_changed(talent_id: String, _amount: int) -> void:
	if current_ability and talent_id == current_ability.id:
		update_progression_display()

func _on_ability_progress_updated(updated_ability: Ability) -> void:
	if current_ability and updated_ability.id == current_ability.id:
		update_progression_display()
		# Also update stats label
		if stats_label:
			stats_label.text = "Level: %d || Base Damage: %s || Attack Speed: %.1f/sec || DPS: %s || Energy Drain: %s/sec" % [
				updated_ability.level,
				NumberFormatter.format_number(updated_ability.get_base_damage()),
				updated_ability.attack_speed,
				NumberFormatter.format_number(updated_ability.get_dps()),
				NumberFormatter.format_number(updated_ability.energy_drain)
			]
