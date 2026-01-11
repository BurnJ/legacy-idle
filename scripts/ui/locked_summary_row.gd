extends Panel

@onready var icon_label: Label = $Content/IconLabel
@onready var name_label: Label = $Content/NameLabel

func _ready() -> void:
	pass

func set_locked_display() -> void:
	if icon_label:
		icon_label.text = "🔒"

	if name_label:
		name_label.text = "???"
