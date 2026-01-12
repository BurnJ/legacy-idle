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
	var is_sustained = energy_regen >= energy_drain
	add_variable("Status", "SUSTAINED" if is_sustained else "DEFICIT")
	if not is_sustained:
		var net_drain = energy_drain - energy_regen
		add_variable("Net Drain", "%.2f/sec" % net_drain)

	# Death Drag Breakdown - extract survivability data
	var surv = game_state.get("survivability", {})
	var enemy_dps = surv.get("enemy_dps", 0.0)
	var armor_protection = surv.get("armor_protection", 0.0)
	var armor_absorption = surv.get("armor_absorption", 0.7)
	var incoming_dps = surv.get("incoming_dps", 0.0)
	var health_regen = surv.get("health_regen", 0.0)
	var net_damage_rate = surv.get("net_damage_rate", 0.0)
	var max_health = surv.get("max_health", 100.0)
	var time_until_death = surv.get("time_until_death", INF)
	var deaths_per_loop = surv.get("deaths_per_loop", 0.0)
	var death_drag = surv.get("death_drag", 0.0)
	var surv_is_sustained = surv.get("is_sustained", false)
	var surv_is_dying = surv.get("is_dying", false)

	# Calculate armor math for display
	var protected_portion = minf(enemy_dps, armor_protection)
	var after_absorb = protected_portion * (1.0 - armor_absorption)
	var unprotected_portion = maxf(0.0, enemy_dps - armor_protection)

	# DAMAGE INTAKE
	add_section_header("DAMAGE INTAKE")
	add_variable("Enemy DPS", "%.1f/sec" % enemy_dps)

	# ARMOR
	add_section_header("ARMOR")
	add_variable("Protection", "%.1f" % armor_protection)
	add_variable("Absorption", "%.0f%%" % (armor_absorption * 100))
	add_variable("  Protected", "%.1f → %.1f after absorb" % [protected_portion, after_absorb])
	add_variable("  Unprotected", "%.1f" % unprotected_portion)
	add_variable("After Armor DPS", "%.1f/sec" % incoming_dps)

	# SURVIVABILITY
	add_section_header("SURVIVABILITY")
	add_variable("Health Regen", "%.1f/sec" % health_regen)
	add_variable("Net Damage", "%.1f/sec" % net_damage_rate)
	add_variable("Max Health", "%.1f" % max_health)
	if time_until_death == INF:
		add_variable("Time to Death", "∞")
	else:
		add_variable("Time to Death", "%.1fs" % time_until_death)

	# LOOP IMPACT
	add_section_header("LOOP IMPACT")
	# Need base_t_clear - calculate it here for reference
	var ref_base_t_clear = (hp_base * n_enemies * omega) / dps if dps > 0 else 0.0
	add_variable("Base Clear Time", "%.1fs" % ref_base_t_clear)
	add_variable("Deaths per Loop", "%.1f" % deaths_per_loop)
	add_variable("Death Drag", "+%.1fs" % death_drag)
	if surv_is_sustained:
		add_variable("Status", "SUSTAINED")
	elif surv_is_dying:
		add_variable("Status", "DYING")
	else:
		add_variable("Status", "SURVIVING")

	# Loop System Constants
	add_section_header("LOOP SYSTEM CONSTANTS")
	add_variable("D_inter (Distance Between Packs)", d_inter)
	add_variable("V_base (Base Velocity)", v_base)
	add_variable("T_windup (Windup Time)", t_windup)
	add_variable("P_base (Base Potential)", p_base)

	# Loop Tick Formula (3 Phases)
	add_section_header("LOOP TICK FORMULA")
	add_formula_header("T_tick = T_traverse + T_engage + T_clear")
	add_formula_header("where: T_clear = Base_T_clear + T_Drag")

	var t_traverse = d_inter / v_base
	var t_engage = t_windup
	var base_t_clear = (hp_base * n_enemies * omega) / dps if dps > 0 else 0.0

	# Calculate T_Drag (Energy contribution)
	var energy_drag = 0.0
	var sustain_duration = INF
	var starved_time = 0.0
	var net_rate = energy_drain - energy_regen

	if energy_regen < energy_drain and net_rate > 0:
		sustain_duration = energy_capacity / net_rate
		if sustain_duration < base_t_clear:
			starved_time = base_t_clear - sustain_duration
			energy_drag = starved_time * (net_rate / energy_regen) if energy_regen > 0 else 0.0

	# Note: t_clear calculated at bottom after Death_Drag section

	add_formula_line("T_traverse", "D_inter / V_base", "%.1f / %.1f" % [d_inter, v_base], t_traverse)
	add_formula_line("T_engage", "T_windup", "%.1f" % t_windup, t_engage)
	add_formula_line("Base_T_clear", "(HP × N × Ω) / DPS", "(%.0f × %d × %.1f) / %.1f" % [hp_base, n_enemies, omega, dps], base_t_clear)

	# Show T_Drag breakdown
	add_section_header("T_DRAG (Combat Inefficiencies)")
	add_formula_header("T_Drag = Energy_Drag + Death_Drag")
	add_variable("  Optimization Goal", "Reduce T_Drag → 0")

	# Energy Drag breakdown
	add_formula_header("Energy_Drag Calculation:")
	add_variable("  Net Rate", "%.2f - %.2f = %.2f/s" % [energy_drain, energy_regen, net_rate])
	if energy_regen >= energy_drain:
		add_variable("  Status", "SUSTAINED (no drag)")
		add_formula_line("Energy_Drag", "0 (sustained)", "", 0.0)
	else:
		add_variable("  Sustain Duration", "%.1f / %.2f = %.2fs" % [energy_capacity, net_rate, sustain_duration])
		if sustain_duration >= base_t_clear:
			add_variable("  Status", "Capacity covers clear (no drag)")
			add_formula_line("Energy_Drag", "0 (capacity sufficient)", "", 0.0)
		else:
			add_variable("  Starved Time", "%.2f - %.2f = %.2fs" % [base_t_clear, sustain_duration, starved_time])
			add_variable("  Status", "ENERGY STARVED during combat")
			add_formula_line("Energy_Drag", "%.2f × (%.2f / %.2f)" % [starved_time, net_rate, energy_regen], "", energy_drag)

	# Death Drag breakdown (details in LOOP IMPACT section above)
	add_formula_header("Death_Drag Calculation:")
	if surv_is_sustained or not surv_is_dying:
		var status_text = "sustained" if surv_is_sustained else "surviving"
		add_formula_line("Death_Drag", "0 (%s)" % status_text, "", 0.0)
	else:
		add_formula_line("Death_Drag", "Deaths × T_respawn", "%.1f × 5.0" % deaths_per_loop, death_drag)

	var total_t_drag = energy_drag + death_drag
	add_formula_line("T_Drag (total)", "Energy + Death", "%.2f + %.2f" % [energy_drag, death_drag], total_t_drag)
	var actual_t_clear = base_t_clear + total_t_drag
	add_formula_line("T_clear", "Base + T_Drag", "%.2f + %.2f" % [base_t_clear, total_t_drag], actual_t_clear)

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
