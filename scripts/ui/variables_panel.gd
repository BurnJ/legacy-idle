extends Panel

@onready var variables_list: VBoxContainer = $MarginContainer/VBoxContainer/ScrollContainer/VariablesList
@onready var close_button: Button = $MarginContainer/VBoxContainer/Header/CloseButton

signal panel_closed

func _ready() -> void:
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	visible = false

func _on_close_pressed() -> void:
	visible = false
	panel_closed.emit()

func show_variables(game_state: Dictionary) -> void:
	visible = true
	update_variables(game_state)

func update_variables(game_state: Dictionary) -> void:
	# Clear existing labels
	for child in variables_list.get_children():
		child.queue_free()

	# Extract values
	var dps = game_state.get("dps_raw", 5.0)
	var d_inter = game_state.get("d_inter", 100.0)
	var v_base = game_state.get("v_base", 10.0)
	var t_windup = game_state.get("t_windup", 0.5)
	var hp_base = game_state.get("g1_hp_base", 50.0)
	var n_enemies = game_state.get("g1_n_enemies", 3)
	var omega = game_state.get("g1_omega", 1.0)
	var rho = game_state.get("g1_rho", 1.0)
	var p_base = game_state.get("p_base", 1.0)
	var loop_duration = game_state.get("loop_duration", 0.0)
	var potential_per_tick = game_state.get("potential_per_tick", 1.0)

	# Energy system values
	var energy_capacity = game_state.get("energy_capacity", 30.0)
	var energy_regen = game_state.get("energy_regen", 2.0)
	var energy_drain = game_state.get("energy_drain", 5.0)

	# Current Game State
	add_section_header("CURRENT GAME STATE")
	add_variable("Current DPS", dps)
	add_variable("Current Loop Time", "%.2fs" % loop_duration)
	add_variable("Potential per Loop", potential_per_tick)

	# Energy System
	add_section_header("ENERGY SYSTEM")
	add_variable("Energy Capacity", energy_capacity)
	add_variable("Energy Regen", "%.2f/sec" % energy_regen)
	add_variable("Energy Drain (Active Abilities)", "%.2f/sec" % energy_drain)
	# "is_sustained" checks instantaneous rates (regen >= drain). This
	# can be false (DEFICIT) while a single pack/clear is covered by the
	# energy buffer (capacity + regen during clear), making T_recovery = 0.
	var is_sustained = energy_regen >= energy_drain
	add_variable("Status (instant)", "SUSTAINED" if is_sustained else "DEFICIT")
	# We'll additionally show whether the current loop clear is covered by
	# the capacity buffer below when calculating T_recovery.
	if not is_sustained:
		var net_drain = energy_drain - energy_regen
		add_variable("Net Drain", "%.2f/sec" % net_drain)

	# Loop System Constants
	add_section_header("LOOP SYSTEM CONSTANTS")
	add_variable("D_inter (Distance Between Packs)", d_inter)
	add_variable("V_base (Base Velocity)", v_base)
	add_variable("T_windup (Windup Time)", t_windup)
	add_variable("P_base (Base Potential)", p_base)

	# Loop Tick Formula
	add_section_header("LOOP TICK FORMULA")
	add_formula_header("T_tick = T_traverse + T_engage + T_clear + T_recovery")

	var t_traverse = d_inter / v_base
	var t_engage = t_windup
	var t_clear = (hp_base * n_enemies * omega) / dps if dps > 0 else 0.0

	# Calculate T_recovery dynamically
	var t_recovery = 0.0
	if energy_regen >= energy_drain:
		t_recovery = 0.0
	else:
		var energy_available = energy_capacity + (energy_regen * t_clear)
		var energy_needed = energy_drain * t_clear
		if energy_available >= energy_needed:
			t_recovery = 0.0
		else:
			var deficit = energy_needed - energy_available
			t_recovery = deficit / energy_regen if energy_regen > 0 else 0.0

	add_formula_line("T_traverse", "D_inter / V_base", "%.1f / %.1f" % [d_inter, v_base], t_traverse)
	add_formula_line("T_engage", "T_windup", "%.1f" % t_windup, t_engage)
	add_formula_line("T_clear", "(HP × N × Ω) / DPS", "(%.0f × %d × %.1f) / %.1f" % [hp_base, n_enemies, omega, dps], t_clear)

	# Show T_recovery breakdown
	add_formula_header("T_recovery = Energy_Deficit / Energy_Regen")
	var energy_available = energy_capacity + (energy_regen * t_clear)
	var energy_needed = energy_drain * t_clear
	add_variable("  Energy Available", "%.1f + (%.2f × %.1fs) = %.1f" % [energy_capacity, energy_regen, t_clear, energy_available])
	add_variable("  Energy Needed", "%.2f × %.1fs = %.1f" % [energy_drain, t_clear, energy_needed])
	if energy_available >= energy_needed:
		add_variable("  Energy Deficit", "0 (Sustained!)")
		add_formula_line("T_recovery", "0 (no deficit)", "", 0.0)
	else:
		var deficit = energy_needed - energy_available
		add_variable("  Energy Deficit", "%.1f" % deficit)
		add_formula_line("T_recovery", "%.1f / %.2f" % [deficit, energy_regen], "", t_recovery)

	add_formula_result("T_tick", loop_duration)

	# Generator 1 Constants
	add_section_header("GENERATOR 1 (NORMAL PACKS)")
	add_variable("HP_base (Enemy Health)", hp_base)
	add_variable("N_enemies (Pack Size)", n_enemies)
	add_variable("Ω (Difficulty Multiplier)", omega)
	add_variable("Ρ (Reward Multiplier)", rho)

	# Generator 1 Formulas
	add_section_header("GENERATOR 1 FORMULAS")
	add_formula_header("Potential per Loop = P_base × Ρ")
	var g1_potential = p_base * rho
	add_formula_line("Result", "%.1f × %.1f" % [p_base, rho], "", g1_potential)

	# Rewards
	add_section_header("REWARD SYSTEM")
	add_variable("Gold per Chest", game_state.get("gold_per_chest", 10))
	add_variable("Chest Proc Chance", "%.0f%%" % (game_state.get("chest_proc_chance", 0.25) * 100))
	add_variable("Shrine Proc Chance", "%.0f%%" % (game_state.get("shrine_proc_chance", 0.10) * 100))

func add_section_header(title: String) -> void:
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	variables_list.add_child(spacer)

	var label = Label.new()
	label.text = title
	label.add_theme_color_override("font_color", Color(0.2, 0.2, 0.2, 1))
	label.add_theme_font_size_override("font_size", 11)
	variables_list.add_child(label)

	# Separator line
	var separator = ColorRect.new()
	separator.custom_minimum_size = Vector2(0, 1)
	separator.color = Color(0.7, 0.7, 0.7, 1)
	variables_list.add_child(separator)

func add_formula_header(formula: String) -> void:
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	variables_list.add_child(spacer)

	var label = Label.new()
	label.text = formula
	label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	label.add_theme_font_size_override("font_size", 10)
	variables_list.add_child(label)

func add_formula_line(term: String, formula: String, substitution: String, result: float) -> void:
	var container = HBoxContainer.new()
	container.add_theme_constant_override("separation", 6)

	# Term name
	var term_label = Label.new()
	term_label.text = "  " + term + " ="
	term_label.custom_minimum_size = Vector2(80, 0)
	term_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
	term_label.add_theme_font_size_override("font_size", 9)
	container.add_child(term_label)

	# Formula
	var formula_label = Label.new()
	if substitution != "":
		formula_label.text = formula + " = " + substitution
	else:
		formula_label.text = formula
	formula_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4, 1))
	formula_label.add_theme_font_size_override("font_size", 9)
	container.add_child(formula_label)

	# Result
	var result_label = Label.new()
	result_label.text = "%.2fs" % result
	result_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	result_label.add_theme_font_size_override("font_size", 9)
	container.add_child(result_label)

	variables_list.add_child(container)

func add_formula_result(term: String, result: float) -> void:
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 2)
	variables_list.add_child(spacer)

	var container = HBoxContainer.new()
	container.add_theme_constant_override("separation", 8)

	var label = Label.new()
	label.text = term + " ="
	label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	label.add_theme_font_size_override("font_size", 10)
	container.add_child(label)

	var value_label = Label.new()
	value_label.text = "%.2fs" % result
	value_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	value_label.add_theme_font_size_override("font_size", 10)
	container.add_child(value_label)

	variables_list.add_child(container)

func add_variable(name: String, value) -> void:
	var container = HBoxContainer.new()
	container.add_theme_constant_override("separation", 8)

	var name_label = Label.new()
	name_label.text = name + ":"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.3, 1))
	name_label.add_theme_font_size_override("font_size", 10)
	container.add_child(name_label)

	var value_label = Label.new()
	if value is String:
		value_label.text = value
	elif value is float:
		value_label.text = "%.2f" % value
	else:
		value_label.text = str(value)
	value_label.add_theme_color_override("font_color", Color(0, 0, 0, 1))
	value_label.add_theme_font_size_override("font_size", 10)
	container.add_child(value_label)

	variables_list.add_child(container)
