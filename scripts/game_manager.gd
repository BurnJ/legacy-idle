extends Node

# Game state
var potential_per_tick: float = 1.0  # Earn rate - how much gained per loop (G1 = +1)
var experience_per_tick: float = 0.0
var gold: int = 0
var momentum: float = 1.0
var pressure: float = 1.0
var rank: int = 0  # Displayed in center circle

# Reward amounts (tunable)
const GOLD_PER_CHEST: int = 10

# Player stats
var dps_raw: float = 6.0  # "Damage" - player's raw DPS (Unarmed Strike level 0: 5.0 * 1.2)

# Loop/Tick system (Phase 0)
var loop_progress: float = 0.0
var loop_duration: float = 10.0  # Calculated from formula

# UI references
@onready var top_panel = $"../TopPanel"
@onready var mid_panel = $"../MidPanel"
@onready var bottom_menu = $"../BottomMenu"
@onready var menu1_generators = $"../ContentContainer/Menu1_Generators"
@onready var menu2_tasks = $"../ContentContainer/Menu2_Tasks"
@onready var menu3_empty = $"../ContentContainer/Menu3_Empty"
@onready var menu4_empty = $"../ContentContainer/Menu4_Empty"
@onready var menu5_systems = $"../ContentContainer/Menu5_Systems"
@onready var variables_panel = $"../../../VariablesPanel"
@onready var atlas_tree_screen = $"../../../AtlasTreeScreen"
@onready var gold_shop_panel = $"../../../GoldShopPanel"
@onready var autosave_timer = $AutosaveTimer

# Current menu
var current_menu: int = 1

# Save manager
var save_manager: SaveManager

func _ready() -> void:
	save_manager = SaveManager.new()
	load_game()

	# Initialize DPS from AbilityManager
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		dps_raw = ability_mgr.get_total_dps()

	# Connect to EnergyManager changes so loop duration updates when energy stats change
	if has_node("/root/EnergyManager"):
		var energy_mgr = get_node("/root/EnergyManager")
		# energy_mgr emits energy_stats_changed when bonuses or regen/capacity change
		var cb = Callable(self, "_on_energy_stats_changed")
		if not energy_mgr.is_connected("energy_stats_changed", cb):
			energy_mgr.connect("energy_stats_changed", cb)

	# Connect to GeneratorManager so potential_per_tick updates when rewards change
	if has_node("/root/GeneratorManager"):
		var gen_mgr = get_node("/root/GeneratorManager")
		var gcb = Callable(self, "_on_generator_stats_changed")
		if not gen_mgr.is_connected("generator_stats_changed", gcb):
			gen_mgr.connect("generator_stats_changed", gcb)

	# Connect to SurvivabilityManager changes so loop duration updates when survivability stats change
	if has_node("/root/SurvivabilityManager"):
		var surv_mgr = get_node("/root/SurvivabilityManager")
		var scb = Callable(self, "_on_survivability_changed")
		if not surv_mgr.is_connected("survivability_changed", scb):
			surv_mgr.connect("survivability_changed", scb)

	recalculate_loop_duration()
	update_ui()

	# Initialize potential_per_tick from generator stats (ensure UI reflects current reward)
	_on_generator_stats_changed("normal_packs")

	# Setup autosave timer
	autosave_timer.wait_time = 5.0
	autosave_timer.timeout.connect(save_game)
	autosave_timer.start()

	# Connect bottom menu buttons
	if bottom_menu:
		bottom_menu.menu_button_pressed.connect(_on_menu_button_pressed)

	# Connect mid panel signals
	if mid_panel:
		mid_panel.chest_clicked.connect(_on_chest_clicked)
		mid_panel.shrine_clicked.connect(_on_shrine_clicked)

	# Connect systems panel reset button and stats button (Menu 5)
	if menu5_systems:
		var reset_btn = menu5_systems.get_node_or_null("SystemsPanel/ResetButton")
		if reset_btn:
			reset_btn.pressed.connect(full_reset)

		var stats_btn = menu5_systems.get_node_or_null("SystemsPanel/StatsButton")
		if stats_btn:
			stats_btn.pressed.connect(open_variables_panel)

		var shop_btn = menu5_systems.get_node_or_null("SystemsPanel/ShopButton")
		if shop_btn:
			shop_btn.pressed.connect(open_gold_shop)

	# Connect gold shop panel back button
	if gold_shop_panel:
		gold_shop_panel.back_pressed.connect(_on_gold_shop_back_pressed)

	# Connect atlas tree screen back button
	if atlas_tree_screen:
		atlas_tree_screen.back_pressed.connect(_on_atlas_tree_back_pressed)

	# Connect G1 panel click to open atlas tree
	if menu1_generators:
		var g1_panel = menu1_generators.get_node_or_null("GeneratorPanels/G1")
		if g1_panel:
			g1_panel.gui_input.connect(_on_g1_gui_input)

func _on_menu_button_pressed(button_id: int) -> void:
	if button_id == 1:
		switch_to_menu(1)
	elif button_id == 2:
		switch_to_menu(2)
	elif button_id == 3:
		switch_to_menu(3)
	elif button_id == 4:
		switch_to_menu(4)
	elif button_id == 5:
		switch_to_menu(5)

func _on_energy_stats_changed() -> void:
	# Energy stat changes (capacity/regen) can affect T_recovery and loop duration
	recalculate_loop_duration()
	update_ui()

func _on_survivability_changed() -> void:
	# Survivability stat changes (health/armor/regen) can affect death_drag and loop duration
	recalculate_loop_duration()
	update_ui()

func switch_to_menu(menu_id: int) -> void:
	current_menu = menu_id

	# Hide all menus
	if menu1_generators:
		menu1_generators.visible = false
	if menu2_tasks:
		menu2_tasks.visible = false
	if menu3_empty:
		menu3_empty.visible = false
	if menu4_empty:
		menu4_empty.visible = false
	if menu5_systems:
		menu5_systems.visible = false

	# Show selected menu
	if menu_id == 1 and menu1_generators:
		menu1_generators.visible = true
	elif menu_id == 2 and menu2_tasks:
		menu2_tasks.visible = true
	elif menu_id == 3 and menu3_empty:
		menu3_empty.visible = true
	elif menu_id == 4 and menu4_empty:
		menu4_empty.visible = true
	elif menu_id == 5 and menu5_systems:
		menu5_systems.visible = true

func _on_chest_clicked() -> void:
	# Award gold
	gold += GOLD_PER_CHEST

	# Notify TaskManager
	if has_node("/root/TaskManager"):
		var task_mgr = get_node("/root/TaskManager")
		task_mgr.on_gold_earned(GOLD_PER_CHEST)
		task_mgr.on_chest_opened()

func _on_shrine_clicked() -> void:
	# Grant temporary buff (future implementation)
	# For now, just track the activation
	if has_node("/root/TaskManager"):
		var task_mgr = get_node("/root/TaskManager")
		task_mgr.on_shrine_activated()

func open_variables_panel() -> void:
	if variables_panel:
		var vars_data = get_all_variables()
		variables_panel.show_variables(vars_data)

func open_gold_shop() -> void:
	if gold_shop_panel:
		# Hide main UI
		if top_panel:
			top_panel.visible = false
		if mid_panel:
			mid_panel.visible = false
		if bottom_menu:
			bottom_menu.visible = false

		# Hide all menus
		if menu1_generators:
			menu1_generators.visible = false
		if menu2_tasks:
			menu2_tasks.visible = false
		if menu3_empty:
			menu3_empty.visible = false
		if menu4_empty:
			menu4_empty.visible = false
		if menu5_systems:
			menu5_systems.visible = false

		# Show gold shop
		gold_shop_panel.show_shop()

func _on_gold_shop_back_pressed() -> void:
	# Restore main UI
	if top_panel:
		top_panel.visible = true
	if mid_panel:
		mid_panel.visible = true
	if bottom_menu:
		bottom_menu.visible = true

	# Return to systems menu (Menu 5)
	switch_to_menu(5)

func _on_g1_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			open_atlas_tree("normal_packs")

func open_atlas_tree(generator_id: String) -> void:
	if atlas_tree_screen:
		# Hide main UI
		if top_panel:
			top_panel.visible = false
		if mid_panel:
			mid_panel.visible = false
		if bottom_menu:
			bottom_menu.visible = false

		# Hide all menus
		if menu1_generators:
			menu1_generators.visible = false
		if menu2_tasks:
			menu2_tasks.visible = false
		if menu3_empty:
			menu3_empty.visible = false
		if menu4_empty:
			menu4_empty.visible = false
		if menu5_systems:
			menu5_systems.visible = false

		# Show atlas tree screen
		atlas_tree_screen.show_tree(generator_id)

func _on_atlas_tree_back_pressed() -> void:
	# Restore main UI
	if top_panel:
		top_panel.visible = true
	if mid_panel:
		mid_panel.visible = true
	if bottom_menu:
		bottom_menu.visible = true

	# Return to generators menu (Menu 1)
	switch_to_menu(1)


func _on_generator_stats_changed(generator_id: String) -> void:
	# Update potential_per_tick when generator rewards change (we only use normal_packs for Phase 0)
	if generator_id != "normal_packs":
		return

	var rho = 1.0
	if GeneratorManager:
		rho = GeneratorManager.get_reward_multiplier("normal_packs")
	# Potential per loop = base P_BASE * rho
	potential_per_tick = LoopSystem.calc_potential_reward(rho)

	# Update UI and tasks
	recalculate_loop_duration()
	update_ui()

func get_all_variables() -> Dictionary:
	# Get energy stats from EnergyManager
	var energy_capacity = 30.0
	var energy_regen = 2.0
	var energy_drain = 5.0

	if has_node("/root/EnergyManager"):
		var energy_mgr = get_node("/root/EnergyManager")
		energy_capacity = energy_mgr.get_max_capacity()
		energy_regen = energy_mgr.get_regen_rate()
		energy_drain = energy_mgr.get_total_drain()

	# Get survivability stats from SurvivabilityManager
	var survivability_breakdown = {}
	if has_node("/root/SurvivabilityManager"):
		var surv_mgr = get_node("/root/SurvivabilityManager")
		# Calculate base_t_clear for breakdown (need generator stats)
		var hp_base = 40.0
		var n_enemies = 3
		var omega = 1.0
		if GeneratorManager:
			hp_base = GeneratorManager.get_hp_base("normal_packs")
			n_enemies = GeneratorManager.get_pack_size("normal_packs")
			omega = GeneratorManager.get_omega("normal_packs")
		var base_t_clear = (hp_base * n_enemies * omega) / dps_raw if dps_raw > 0 else 0.0
		survivability_breakdown = surv_mgr.get_death_drag_breakdown(base_t_clear)

	# Get generator stats from GeneratorManager
	var g1_hp_base = 40.0
	var g1_n_enemies = 3
	var g1_omega = 1.0
	var g1_reward_mult = 1.0
	
	if GeneratorManager:
		g1_hp_base = GeneratorManager.get_hp_base("normal_packs")
		g1_n_enemies = GeneratorManager.get_pack_size("normal_packs")
		g1_omega = GeneratorManager.get_omega("normal_packs")
		g1_reward_mult = GeneratorManager.get_reward_multiplier("normal_packs")

	# Get bonus stats from GeneratorManager
	var chest_bonus = 0.0
	var shrine_bonus = 0.0
	if GeneratorManager:
		chest_bonus = GeneratorManager.chest_chance_bonus
		shrine_bonus = GeneratorManager.shrine_chance_bonus

	return {
		# Player Stats
		"dps_raw": dps_raw,

		# Energy System
		"energy_capacity": energy_capacity,
		"energy_regen": energy_regen,
		"energy_drain": energy_drain,

		# Loop System Constants (from LoopSystem)
		"d_inter": LoopSystem.D_INTER,
		"v_base": LoopSystem.V_BASE,
		"t_windup": LoopSystem.T_WINDUP,

		# Generator 1 Values (from GeneratorManager)
		"g1_hp_base": g1_hp_base,
		"g1_n_enemies": g1_n_enemies,
		"g1_omega": g1_omega,
		"g1_rho": g1_reward_mult,

		# Rewards
		"p_base": LoopSystem.P_BASE,
		"gold_per_chest": GOLD_PER_CHEST,
		"chest_proc_chance": 0.25 + chest_bonus,
		"shrine_proc_chance": 0.10 + shrine_bonus,

		# Calculated Values
		"loop_duration": loop_duration,
		"potential_per_tick": potential_per_tick,
		
		# Juicers
		"total_juicers": JuicerManager.get_juicers() if JuicerManager else 0,

		# Survivability
		"survivability": survivability_breakdown
	}

func full_reset() -> void:
	# Reset all game state to defaults
	potential_per_tick = 1.0  # G1 base contribution
	experience_per_tick = 0.0
	gold = 0
	momentum = 1.0
	pressure = 1.0
	rank = 0
	loop_progress = 0.0

	# Reset ProgressionManager
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.reset_all()

	# Reset EnergyManager
	if has_node("/root/EnergyManager"):
		var energy_mgr = get_node("/root/EnergyManager")
		energy_mgr.reset_all()

	# Reset AbilityManager
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		ability_mgr.reset_all()
		dps_raw = ability_mgr.get_total_dps()

	# Reset AspectManager (which will reapply energy bonuses)
	if has_node("/root/AspectManager"):
		var aspect_mgr = get_node("/root/AspectManager")
		aspect_mgr.reset_all()

	# Reset SurvivabilityManager
	if has_node("/root/SurvivabilityManager"):
		var surv_mgr = get_node("/root/SurvivabilityManager")
		surv_mgr.reset_all()

	# Reset JuicerManager
	if JuicerManager:
		JuicerManager.reset_all()

	# Reset GeneratorManager
	if GeneratorManager:
		GeneratorManager.reset_all()

	recalculate_loop_duration()

	# Reset TaskManager
	if has_node("/root/TaskManager"):
		var task_mgr = get_node("/root/TaskManager")
		task_mgr.reset_all()

	save_game()
	update_ui()

func recalculate_loop_duration() -> void:
	# T_tick = T_traverse + T_engage + T_clear
	# where: T_clear = Base_T_clear + T_Drag
	# Using Generator 1 (Normal Packs) values from GeneratorManager
	var hp_base = 40.0
	var n_enemies = 3
	var omega = 1.0
	
	if GeneratorManager:
		hp_base = GeneratorManager.get_hp_base("normal_packs")
		n_enemies = GeneratorManager.get_pack_size("normal_packs")
		omega = GeneratorManager.get_omega("normal_packs")
	
	loop_duration = LoopSystem.calc_tick_time(
		hp_base,
		n_enemies,
		omega,
		dps_raw  # Player's DPS
	)

	# Notify TaskManager of DPS change
	if has_node("/root/TaskManager"):
		var task_mgr = get_node("/root/TaskManager")
		task_mgr.on_dps_changed(dps_raw)

func _process(delta: float) -> void:
	tick(delta)

	# Update loop progress
	loop_progress += delta
	if loop_progress >= loop_duration:
		loop_progress -= loop_duration
		on_loop_complete()

	update_ui()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		get_tree().quit()

func tick(_dt: float) -> void:
	# Potential and experience are only gained on loop completion
	# This function reserved for future continuous effects
	pass

func on_loop_complete() -> void:
	# Called when a loop completes - grant potential based on earn rate
	if has_node("/root/ProgressionManager"):
		var prog_mgr = get_node("/root/ProgressionManager")
		prog_mgr.add_potential(int(potential_per_tick))
		prog_mgr.add_experience(int(experience_per_tick))

	# Get pack size from GeneratorManager
	var pack_size = 3
	if GeneratorManager:
		pack_size = GeneratorManager.get_pack_size("normal_packs")

	# Notify TaskManager
	if has_node("/root/TaskManager"):
		var task_mgr = get_node("/root/TaskManager")
		task_mgr.on_loop_completed()
		task_mgr.on_enemies_killed(pack_size)
		task_mgr.on_potential_earned(potential_per_tick)
		task_mgr.on_loop_time_changed(loop_duration)

	# Notify Menu3 to refresh level up buttons
	if menu3_empty and menu3_empty.has_method("refresh_all_buttons"):
		menu3_empty.refresh_all_buttons()

	# Roll for chest/shrine procs
	if mid_panel:
		mid_panel.proc_chest_shrine()

func update_ui() -> void:
	if top_panel:
		var available_potential = 0
		if has_node("/root/ProgressionManager"):
			var prog_mgr = get_node("/root/ProgressionManager")
			available_potential = prog_mgr.get_available_potential()

		top_panel.update_potential(available_potential, potential_per_tick)

		var next_task_text = ""
		var experience_display = 0.0
		if has_node("/root/TaskManager"):
			var task_mgr = get_node("/root/TaskManager")
			next_task_text = task_mgr.get_next_task_display()

		if has_node("/root/ProgressionManager"):
			var prog_mgr = get_node("/root/ProgressionManager")
			experience_display = float(prog_mgr.get_experience())

		top_panel.update_experience(experience_display, next_task_text)
		top_panel.update_momentum(momentum)
		top_panel.update_pressure(pressure)
		top_panel.update_timers(0, 0)
		top_panel.update_center_circle(rank)

	if mid_panel:
		var loop_percent = (loop_progress / loop_duration) * 100.0
		mid_panel.update_tick_progress(loop_percent)

		# Calculate formula breakdown for display (use same values as recalculate_loop_duration!)
		var hp_base = 40.0
		var n_enemies = 3
		var omega = 1.0

		if GeneratorManager:
			hp_base = GeneratorManager.get_hp_base("normal_packs")
			n_enemies = GeneratorManager.get_pack_size("normal_packs")
			omega = GeneratorManager.get_omega("normal_packs")

		var breakdown = LoopSystem.get_tick_breakdown(hp_base, n_enemies, omega, dps_raw)
		mid_panel.update_loop_time(loop_duration, breakdown)

func save_game() -> void:
	var save_data = {
		"potential_per_tick": potential_per_tick,
		"experience_per_tick": experience_per_tick,
		"gold": gold,
		"momentum": momentum,
		"pressure": pressure,
		"rank": rank,
		"dps_raw": dps_raw,
		"loop_progress": loop_progress
	}
	save_manager.save_to_file(save_data)

func load_game() -> void:
	var save_data = save_manager.load_from_file()
	if save_data.is_empty():
		# First time - keep defaults
		return

	potential_per_tick = save_data.get("potential_per_tick", 1.0)
	experience_per_tick = save_data.get("experience_per_tick", 0.0)
	gold = save_data.get("gold", 0)
	momentum = save_data.get("momentum", 1.0)
	pressure = save_data.get("pressure", 1.0)
	rank = save_data.get("rank", 0)
	dps_raw = save_data.get("dps_raw", 6.0)
	loop_progress = save_data.get("loop_progress", 0.0)

	# IMPORTANT: Recalculate DPS from AbilityManager after load
	# (save file might have stale DPS if ability stats changed)
	if has_node("/root/AbilityManager"):
		var ability_mgr = get_node("/root/AbilityManager")
		dps_raw = ability_mgr.get_total_dps()
