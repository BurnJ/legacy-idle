extends Panel

@onready var header_container: HBoxContainer = $Content/Header
@onready var task_name_label: Label = $Content/Header/NameLabel
@onready var xp_label: Label = $Content/Header/XPLabel
@onready var description_label: Label = $Content/Description
@onready var progress_bar: ProgressBar = $Content/ProgressBar
@onready var progress_label: Label = $Content/ProgressLabel

var task: Task = null

func _ready() -> void:
	pass

func set_task(p_task: Task) -> void:
	task = p_task
	update_display()

func update_display() -> void:
	if not task:
		return

	# Set task name with tier
	if task_name_label:
		var icon = task.get_icon()
		var name = task.get_display_name()
		var tier_roman = _to_roman(task.tier)
		task_name_label.text = "%s %s %s" % [icon, name.to_upper(), tier_roman]

	# Set XP reward
	if xp_label:
		xp_label.text = "%d XP" % task.xp_reward

	# Set description
	if description_label:
		description_label.text = task.get_description()

	# Update progress
	update_progress()

func update_progress() -> void:
	if not task:
		return

	# Progress bar
	if progress_bar:
		progress_bar.value = task.get_progress_percent()

	# Progress text
	if progress_label:
		progress_label.text = task.get_progress_text()

func _to_roman(num: int) -> String:
	var values = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var numerals = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]

	var result = ""
	for i in range(values.size()):
		while num >= values[i]:
			result += numerals[i]
			num -= values[i]
	return result
