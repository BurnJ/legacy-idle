extends Control

@onready var category_title: Label = $VBoxContainer/CategoryTitle
@onready var summary_list: VBoxContainer = $VBoxContainer/ScrollContainer/SummaryList
@onready var ability_detail_panel: PanelContainer = $VBoxContainer/AbilityDetailPanel
@onready var aspect_detail_panel: PanelContainer = $VBoxContainer/AspectDetailPanel
@onready var empty_detail: Label = $VBoxContainer/EmptyDetail
@onready var abilities_button: Button = $VBoxContainer/CategorySubMenu/AbilitiesButton
@onready var aspects_button: Button = $VBoxContainer/CategorySubMenu/AspectsButton

var ability_summary_row_scene = preload("res://scenes/ui/ability_summary_row.tscn")
var aspect_summary_row_scene = preload("res://scenes/ui/aspect_summary_row.tscn")
var locked_summary_row_scene = preload("res://scenes/ui/locked_summary_row.tscn")

var current_category: String = "abilities"
var summary_rows: Array = []
var selected_talent = null  # Can be Ability or Aspect
var updating_selection: bool = false  # Prevent recursion

func _ready() -> void:
	# Connect category buttons
	if abilities_button:
		abilities_button.toggle_mode = false
		abilities_button.pressed.connect(_on_abilities_pressed)
	if aspects_button:
		aspects_button.toggle_mode = false
		aspects_button.pressed.connect(_on_aspects_pressed)

	# Connect to AbilityManager signals
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.ability_leveled.connect(_on_ability_leveled)
		ability_mgr.ability_toggled.connect(_on_ability_toggled)

	# Connect to AspectManager signals
	if has_node("/root/AspectManager"):
		var aspect_mgr = get_node("/root/AspectManager")
		aspect_mgr.aspect_leveled.connect(_on_aspect_leveled)

	# Show abilities category by default
	show_abilities_category()

func _on_abilities_pressed() -> void:
	show_abilities_category()

func _on_aspects_pressed() -> void:
	show_aspects_category()

func show_abilities_category() -> void:
	current_category = "abilities"

	if category_title:
		category_title.text = "ABILITIES"

	# Update button states
	if abilities_button:
		abilities_button.disabled = true
		abilities_button.release_focus()
	if aspects_button:
		aspects_button.disabled = false
		aspects_button.release_focus()

	# Populate summary list
	_populate_abilities_list()

	# Clear selection
	selected_talent = null
	if ability_detail_panel:
		ability_detail_panel.visible = false
	if aspect_detail_panel:
		aspect_detail_panel.visible = false
	if empty_detail:
		empty_detail.visible = true

func show_aspects_category() -> void:
	current_category = "aspects"

	if category_title:
		category_title.text = "ASPECTS"

	# Update button states
	if abilities_button:
		abilities_button.disabled = false
		abilities_button.release_focus()
	if aspects_button:
		aspects_button.disabled = true
		aspects_button.release_focus()

	# Populate summary list
	_populate_aspects_list()

	# Clear selection
	selected_talent = null
	if ability_detail_panel:
		ability_detail_panel.visible = false
	if aspect_detail_panel:
		aspect_detail_panel.visible = false
	if empty_detail:
		empty_detail.visible = true

func _populate_abilities_list() -> void:
	_clear_summary_list()

	if not has_node("/root/AbilityManager"):
		return

	var ability_mgr = get_node("/root/AbilityManager")
	var abilities = ability_mgr.get_all_abilities()

	for ability in abilities:
		if ability.is_unlocked:
			var row = ability_summary_row_scene.instantiate()
			summary_list.add_child(row)
			row.set_ability(ability)
			row.row_selected.connect(_on_ability_row_selected)
			summary_rows.append(row)
		else:
			var locked_row = locked_summary_row_scene.instantiate()
			summary_list.add_child(locked_row)
			locked_row.set_locked_display()
			summary_rows.append(locked_row)

func _populate_aspects_list() -> void:
	_clear_summary_list()

	if not has_node("/root/AspectManager"):
		return

	var aspect_mgr = get_node("/root/AspectManager")
	var aspects = aspect_mgr.get_all_aspects()

	for aspect in aspects:
		if aspect.is_unlocked:
			var row = aspect_summary_row_scene.instantiate()
			summary_list.add_child(row)
			row.set_aspect(aspect)
			row.row_selected.connect(_on_aspect_row_selected)
			summary_rows.append(row)
		else:
			var locked_row = locked_summary_row_scene.instantiate()
			summary_list.add_child(locked_row)
			locked_row.set_locked_display()
			summary_rows.append(locked_row)

func _clear_summary_list() -> void:
	for child in summary_list.get_children():
		child.queue_free()
	summary_rows.clear()

func _on_ability_row_selected(ability: Ability) -> void:
	if updating_selection:
		return

	updating_selection = true
	selected_talent = ability

	# Update selection visual state
	for row in summary_rows:
		if row.has_method("set_selected"):
			if "ability" in row and row.ability == ability:
				row.set_selected(true)
			else:
				row.set_selected(false)

	# Show ability detail panel
	if ability_detail_panel and ability_detail_panel.has_method("show_ability"):
		ability_detail_panel.show_ability(ability)
		ability_detail_panel.visible = true
	if aspect_detail_panel:
		aspect_detail_panel.visible = false
	if empty_detail:
		empty_detail.visible = false

	updating_selection = false

func _on_aspect_row_selected(aspect: Aspect) -> void:
	if updating_selection:
		return

	updating_selection = true
	selected_talent = aspect

	# Update selection visual state
	for row in summary_rows:
		if row.has_method("set_selected"):
			if "aspect" in row and row.aspect == aspect:
				row.set_selected(true)
			else:
				row.set_selected(false)

	# Show aspect detail panel
	if aspect_detail_panel and aspect_detail_panel.has_method("show_aspect"):
		aspect_detail_panel.show_aspect(aspect)
		aspect_detail_panel.visible = true
	if ability_detail_panel:
		ability_detail_panel.visible = false
	if empty_detail:
		empty_detail.visible = false

	updating_selection = false

func _on_ability_leveled(ability: Ability, _new_level: int) -> void:
	# Refresh the summary row
	for row in summary_rows:
		if "ability" in row and row.ability == ability:
			row.update_display()

	# Refresh detail panel if this ability is selected
	if selected_talent == ability and ability_detail_panel and ability_detail_panel.has_method("show_ability"):
		ability_detail_panel.show_ability(ability)

func _on_ability_toggled(ability: Ability) -> void:
	# Refresh detail panel if this ability is selected
	if selected_talent == ability and ability_detail_panel and ability_detail_panel.has_method("show_ability"):
		ability_detail_panel.show_ability(ability)

func _on_aspect_leveled(aspect: Aspect, _new_level: int) -> void:
	# Refresh the summary row
	for row in summary_rows:
		if "aspect" in row and row.aspect == aspect:
			row.update_display()

	# Refresh detail panel if this aspect is selected
	if selected_talent == aspect and aspect_detail_panel and aspect_detail_panel.has_method("show_aspect"):
		aspect_detail_panel.show_aspect(aspect)
