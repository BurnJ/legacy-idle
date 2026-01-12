extends Panel

signal back_pressed

@onready var gold_label: Label = $VBox/Header/GoldLabel
@onready var back_button: Button = $VBox/Header/BackButton
@onready var equipment_list: VBoxContainer = $VBox/ScrollContainer/EquipmentList

var equipment_rows: Dictionary = {}  # equipment_id -> row nodes

func _get_shop_manager():
	if has_node("/root/GoldShopManager"):
		return get_node("/root/GoldShopManager")
	return null

func _ready() -> void:
	if back_button:
		back_button.pressed.connect(_on_back_pressed)

	var shop_mgr = _get_shop_manager()
	if shop_mgr:
		shop_mgr.equipment_upgraded.connect(_on_equipment_upgraded)

	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.gold_changed.connect(_on_gold_changed)

	_populate_equipment_list()
	_update_gold_display()

func _on_back_pressed() -> void:
	visible = false
	back_pressed.emit()

func _on_gold_changed(_amount: int) -> void:
	_update_gold_display()
	_update_all_buttons()

func _on_equipment_upgraded(_equipment_id: String, _new_quality: int) -> void:
	_update_equipment_row(_equipment_id)
	_update_gold_display()
	_update_all_buttons()

func _update_gold_display() -> void:
	var shop_mgr = _get_shop_manager()
	if gold_label and shop_mgr:
		gold_label.text = "Gold: %d" % shop_mgr.get_gold()

func _populate_equipment_list() -> void:
	var shop_mgr = _get_shop_manager()
	if not equipment_list or not shop_mgr:
		return

	# Clear existing
	for child in equipment_list.get_children():
		child.queue_free()
	equipment_rows.clear()

	# Create rows for each equipment
	for equip_id in ["mount", "weapon", "armor"]:
		var row = _create_equipment_row(equip_id)
		equipment_list.add_child(row)
		equipment_rows[equip_id] = row

func _create_equipment_row(equipment_id: String) -> HBoxContainer:
	var shop_mgr = _get_shop_manager()
	if not shop_mgr:
		return HBoxContainer.new()

	var equip = shop_mgr.equipment.get(equipment_id)
	if not equip:
		return HBoxContainer.new()

	var row = HBoxContainer.new()
	row.name = equipment_id + "_row"
	row.add_theme_constant_override("separation", 8)

	# Name label
	var name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.text = equip.name
	name_label.custom_minimum_size = Vector2(60, 0)
	name_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	name_label.add_theme_font_size_override("font_size", 11)
	row.add_child(name_label)

	# Quality label
	var quality_label = Label.new()
	quality_label.name = "QualityLabel"
	quality_label.text = shop_mgr.get_quality_display(equipment_id)
	quality_label.custom_minimum_size = Vector2(30, 0)
	quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quality_label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
	quality_label.add_theme_font_size_override("font_size", 11)
	row.add_child(quality_label)

	# Stat label
	var stat_label = Label.new()
	stat_label.name = "StatLabel"
	stat_label.text = shop_mgr.get_stat_display(equipment_id)
	stat_label.custom_minimum_size = Vector2(70, 0)
	stat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
	stat_label.add_theme_font_size_override("font_size", 10)
	row.add_child(stat_label)

	# Spacer
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	# Upgrade button
	var upgrade_btn = Button.new()
	upgrade_btn.name = "UpgradeButton"
	var cost = shop_mgr.get_upgrade_cost(equip.quality)
	upgrade_btn.text = "Upgrade %dg" % cost
	upgrade_btn.custom_minimum_size = Vector2(90, 28)
	upgrade_btn.add_theme_font_size_override("font_size", 10)
	upgrade_btn.disabled = not shop_mgr.can_upgrade(equipment_id)
	upgrade_btn.pressed.connect(_on_upgrade_pressed.bind(equipment_id))
	row.add_child(upgrade_btn)

	return row

func _update_equipment_row(equipment_id: String) -> void:
	var shop_mgr = _get_shop_manager()
	var row = equipment_rows.get(equipment_id)
	if not row or not shop_mgr:
		return

	var equip = shop_mgr.equipment.get(equipment_id)
	if not equip:
		return

	var quality_label = row.get_node_or_null("QualityLabel")
	if quality_label:
		quality_label.text = shop_mgr.get_quality_display(equipment_id)

	var stat_label = row.get_node_or_null("StatLabel")
	if stat_label:
		stat_label.text = shop_mgr.get_stat_display(equipment_id)

	var upgrade_btn = row.get_node_or_null("UpgradeButton")
	if upgrade_btn:
		var cost = shop_mgr.get_upgrade_cost(equip.quality)
		upgrade_btn.text = "Upgrade %dg" % cost
		upgrade_btn.disabled = not shop_mgr.can_upgrade(equipment_id)

func _update_all_buttons() -> void:
	var shop_mgr = _get_shop_manager()
	if not shop_mgr:
		return
	for equip_id in equipment_rows:
		var row = equipment_rows[equip_id]
		var upgrade_btn = row.get_node_or_null("UpgradeButton")
		if upgrade_btn:
			upgrade_btn.disabled = not shop_mgr.can_upgrade(equip_id)

func _on_upgrade_pressed(equipment_id: String) -> void:
	var shop_mgr = _get_shop_manager()
	if shop_mgr:
		shop_mgr.upgrade_equipment(equipment_id)

func show_shop() -> void:
	visible = true
	_update_gold_display()
	_update_all_buttons()
