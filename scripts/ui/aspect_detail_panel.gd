extends PanelContainer

@onready var title_label: Label = $MarginContainer/VBoxContainer/TitleLabel
@onready var stats_label: Label = $MarginContainer/VBoxContainer/StatsLabel
@onready var progress_bar: ProgressBar = $MarginContainer/VBoxContainer/ProgressionContainer/ProgressBar
@onready var progress_info_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/InfoRow/ProgressInfoLabel
@onready var generating_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/InfoRow/GeneratingLabel
@onready var allocated_label: Label = $MarginContainer/VBoxContainer/ProgressionContainer/AllocationRow/AllocatedLabel
@onready var refund_button: Button = $MarginContainer/VBoxContainer/ProgressionContainer/AllocationRow/RefundButton

var current_aspect: Aspect = null
var updating_ui: bool = false  # Prevent recursion

func _ready() -> void:
	if refund_button:
		refund_button.pressed.connect(_on_refund_pressed)

	# Connect to ProgressionManager signals
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.allocation_changed.connect(_on_allocation_changed)

	# Connect to AspectManager signals
	if has_node("/root/AspectManager"):
		var aspect_mgr = get_node("/root/AspectManager")
		aspect_mgr.aspect_progress_updated.connect(_on_aspect_progress_updated)

func show_aspect(aspect: Aspect) -> void:
	if updating_ui:
		return

	updating_ui = true
	current_aspect = aspect
	visible = true

	if title_label:
		title_label.text = aspect.name.to_upper()

	if stats_label:
		var energy_cap = aspect.get_total_energy_capacity()
		var energy_flat = aspect.get_total_energy_regen_flat()
		var energy_percent = aspect.get_total_energy_regen_percent() * 100.0  # Convert to percentage
		stats_label.text = "Level: %d || Energy Capacity: +%.0f || Energy Regen: +%.2f/sec (+%.2f%%)" % [
			aspect.level,
			energy_cap,
			energy_flat,
			energy_percent
		]

	# Update progression display
	update_progression_display()

	updating_ui = false

func update_progression_display() -> void:
	if not current_aspect:
		return

	var allocation = 0
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		allocation = prog_mgr.get_allocation(current_aspect.id)

	# Progress bar
	if progress_bar:
		if current_aspect.is_max_level():
			progress_bar.value = 1.0
		else:
			progress_bar.value = current_aspect.get_progress_percent()

	# Progress info
	if progress_info_label:
		if current_aspect.is_max_level():
			progress_info_label.text = "Progress: MAX"
		else:
			var current = int(current_aspect.get_progress_in_current_level())
			var required = current_aspect.get_progress_for_current_level()
			progress_info_label.text = "Progress: %d/%d" % [current, required]

	# Generating label
	if generating_label:
		if allocation > 0 and not current_aspect.is_max_level():
			generating_label.text = "Generating: +%d/sec" % allocation
			generating_label.visible = true
		else:
			generating_label.visible = false

	# Allocated label
	if allocated_label:
		allocated_label.text = "Allocated: %d Potential" % allocation

	# Refund button
	if refund_button:
		refund_button.disabled = (allocation <= 0)

func hide_panel() -> void:
	visible = false
	current_aspect = null

func _on_refund_pressed() -> void:
	if not current_aspect:
		return

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.refund_all(current_aspect.id)

func _on_allocation_changed(talent_id: String, _amount: int) -> void:
	if current_aspect and talent_id == current_aspect.id:
		update_progression_display()

func _on_aspect_progress_updated(updated_aspect: Aspect) -> void:
	if current_aspect and updated_aspect.id == current_aspect.id:
		update_progression_display()
		# Also update stats label
		if stats_label:
			var energy_cap = updated_aspect.get_total_energy_capacity()
			var energy_flat = updated_aspect.get_total_energy_regen_flat()
			var energy_percent = updated_aspect.get_total_energy_regen_percent() * 100.0
			stats_label.text = "Level: %d || Energy Capacity: +%.0f || Energy Regen: +%.2f/sec (+%.2f%%)" % [
				updated_aspect.level,
				energy_cap,
				energy_flat,
				energy_percent
			]
