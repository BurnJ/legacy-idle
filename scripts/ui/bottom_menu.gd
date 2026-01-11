extends HBoxContainer

signal menu_button_pressed(button_id: int)

func _ready() -> void:
	# Connect all button signals
	for i in range(get_child_count()):
		var button = get_child(i)
		if button is Button:
			button.pressed.connect(_on_button_pressed.bind(i + 1))

func _on_button_pressed(button_id: int) -> void:
	menu_button_pressed.emit(button_id)
