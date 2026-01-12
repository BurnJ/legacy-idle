extends Panel

signal chest_clicked
signal shrine_clicked

@onready var chests_label: Label = $MidContent/LeftSquare/VBox/ChestsCount
@onready var shrines_label: Label = $MidContent/RightSquare/VBox/ShrinesCount
@onready var chest_button: Button = $MidContent/LeftSquare/ChestButton
@onready var shrine_button: Button = $MidContent/RightSquare/ShrineButton
@onready var timer_bar: ProgressBar = $MidContent/CenterTimer/BarContainer/TimerBar
@onready var timer_label: Label = $MidContent/CenterTimer/TimerLabel
@onready var timer_button: Button = $MidContent/CenterTimer/BarContainer/TimerButton

var show_formula: bool = false
var current_duration: float = 0.0
var formula_breakdown: Dictionary = {}

# Chest/Shrine state
var chest_available: bool = false
var shrine_available: bool = false

# Proc rates (tunable)
const CHEST_PROC_CHANCE: float = 0.25  # 25%
const SHRINE_PROC_CHANCE: float = 0.10  # 10%

func _ready() -> void:
	timer_bar.min_value = 0
	timer_bar.max_value = 100

	if timer_button:
		timer_button.pressed.connect(_on_timer_clicked)

	if chest_button:
		chest_button.pressed.connect(_on_chest_clicked)

	if shrine_button:
		shrine_button.pressed.connect(_on_shrine_clicked)

	_update_chest_button_state()
	_update_shrine_button_state()

func _on_timer_clicked() -> void:
	show_formula = !show_formula
	update_timer_display()

func update_tick_progress(percent: float) -> void:
	timer_bar.value = percent

func _on_chest_clicked() -> void:
	if chest_available:
		chest_clicked.emit()
		# Check for juicer drop from chest
		if JuicerManager:
			JuicerManager._on_chest_opened_for_juicers()
		chest_available = false
		_update_chest_button_state()

func _on_shrine_clicked() -> void:
	if shrine_available:
		shrine_clicked.emit()
		shrine_available = false
		_update_shrine_button_state()

func proc_chest_shrine() -> void:
	# Calculate effective proc chances with GeneratorManager bonuses
	var chest_chance = CHEST_PROC_CHANCE
	var shrine_chance = SHRINE_PROC_CHANCE
	
	if GeneratorManager:
		chest_chance += GeneratorManager.chest_chance_bonus
		shrine_chance += GeneratorManager.shrine_chance_bonus
	
	# Roll for chest proc
	if randf() < chest_chance:
		chest_available = true
		_update_chest_button_state()

	# Roll for shrine proc
	if randf() < shrine_chance:
		shrine_available = true
		_update_shrine_button_state()

func _update_chest_button_state() -> void:
	if chest_available:
		chests_label.text = "READY"
		chests_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
		if chest_button:
			chest_button.disabled = false
	else:
		chests_label.text = "---"
		chests_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))
		if chest_button:
			chest_button.disabled = true

func _update_shrine_button_state() -> void:
	if shrine_available:
		shrines_label.text = "READY"
		shrines_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
		if shrine_button:
			shrine_button.disabled = false
	else:
		shrines_label.text = "---"
		shrines_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))
		if shrine_button:
			shrine_button.disabled = true

func update_chests(_count: int) -> void:
	# Now handled by chest_available state
	pass

func update_shrines(_count: int) -> void:
	# Now handled by shrine_available state
	pass

func update_loop_time(duration: float, breakdown: Dictionary = {}) -> void:
	current_duration = duration
	formula_breakdown = breakdown
	update_timer_display()

func update_timer_display() -> void:
	if show_formula and not formula_breakdown.is_empty():
		# Show 3-phase formula breakdown: T_tick = T_traverse + T_engage + T_clear
		# where T_clear = Base_T_clear + T_Drag
		var t_traverse = formula_breakdown.get("t_traverse", 0.0)
		var t_engage = formula_breakdown.get("t_engage", 0.0)
		var base_t_clear = formula_breakdown.get("base_t_clear", 0.0)
		var t_drag = formula_breakdown.get("t_drag", 0.0)
		var t_clear = formula_breakdown.get("t_clear", base_t_clear + t_drag)

		if t_drag > 0:
			# Show T_clear with drag breakdown
			timer_label.text = "%.1fs + %.1fs + (%.1fs + %.1fs) = %.2fs" % [t_traverse, t_engage, base_t_clear, t_drag, current_duration]
		else:
			# No drag - show simple 3-phase formula
			timer_label.text = "%.1fs + %.1fs + %.1fs = %.2fs" % [t_traverse, t_engage, t_clear, current_duration]
	else:
		# Show normal time
		timer_label.text = "Loop: %.2fs" % current_duration
