extends Panel

# Generator 1: Normal Packs
# Pack Size: 3 | Health: 40
# Difficulty: 1.0x | Reward: auto-scales with burden
# Enemies release Potential per Loop

const GENERATOR_ID: String = "normal_packs"

# UI References
@onready var title_label: Label = $Content/Header/TitleLabel
@onready var stats_label: Label = $Content/StatsLine
@onready var difficulty_label: Label = $Content/DifficultyLine
@onready var reward_label: Label = $Content/RewardLine

func _ready() -> void:
	if GeneratorManager:
		GeneratorManager.generator_stats_changed.connect(_on_generator_stats_changed)
	update_display()

func _on_generator_stats_changed(generator_id: String) -> void:
	if generator_id == GENERATOR_ID:
		update_display()

func update_display() -> void:
	var hp_base = GeneratorManager.get_hp_base(GENERATOR_ID)
	var pack_size = GeneratorManager.get_pack_size(GENERATOR_ID)
	var omega = GeneratorManager.get_omega(GENERATOR_ID)
	var reward_mult = GeneratorManager.get_reward_multiplier(GENERATOR_ID)
	
	if title_label:
		title_label.text = "NORMAL PACKS"

	if stats_label:
		stats_label.text = "Pack Size: %d | Health: %d" % [pack_size, int(hp_base)]

	if difficulty_label:
		difficulty_label.text = "Difficulty: %.1fx | Reward: %.2fx" % [omega, reward_mult]

	if reward_label:
		var potential_reward = get_potential_reward()
		reward_label.text = "Enemies release %d Potential per Loop" % [int(potential_reward)]

func get_potential_reward() -> float:
	var reward_mult = GeneratorManager.get_reward_multiplier(GENERATOR_ID)
	return LoopSystem.calc_potential_reward(reward_mult)

func get_tick_duration(dps_raw: float) -> float:
	var hp_base = GeneratorManager.get_hp_base(GENERATOR_ID)
	var pack_size = GeneratorManager.get_pack_size(GENERATOR_ID)
	var omega = GeneratorManager.get_omega(GENERATOR_ID)
	return LoopSystem.calc_tick_time(hp_base, pack_size, omega, dps_raw)
