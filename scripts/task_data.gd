class_name TaskData
extends RefCounted

const LOOPS_COMPLETED_TIERS = [
	{ "tier": 1, "requirement": 1, "xp": 5 },
	{ "tier": 2, "requirement": 5, "xp": 20 },
	{ "tier": 3, "requirement": 15, "xp": 50 },
	{ "tier": 4, "requirement": 35, "xp": 100 },
	{ "tier": 5, "requirement": 75, "xp": 200 },
	{ "tier": 6, "requirement": 150, "xp": 400 },
	{ "tier": 7, "requirement": 300, "xp": 750 },
	{ "tier": 8, "requirement": 600, "xp": 1500 },
	{ "tier": 9, "requirement": 1200, "xp": 3000 },
	{ "tier": 10, "requirement": 2500, "xp": 6000 },
	{ "tier": 11, "requirement": 5000, "xp": 12000 },
	{ "tier": 12, "requirement": 10000, "xp": 24000 },
]

const DPS_REACHED_TIERS = [
	{ "tier": 1, "requirement": 50, "xp": 10 },
	{ "tier": 2, "requirement": 75, "xp": 50 },
	{ "tier": 3, "requirement": 100, "xp": 100 },
	{ "tier": 4, "requirement": 150, "xp": 200 },
	{ "tier": 5, "requirement": 225, "xp": 400 },
	{ "tier": 6, "requirement": 350, "xp": 750 },
	{ "tier": 7, "requirement": 500, "xp": 1200 },
	{ "tier": 8, "requirement": 750, "xp": 2000 },
	{ "tier": 9, "requirement": 1000, "xp": 3500 },
	{ "tier": 10, "requirement": 1500, "xp": 5500 },
	{ "tier": 11, "requirement": 2500, "xp": 8000 },
	{ "tier": 12, "requirement": 5000, "xp": 15000 },
]

const GOLD_EARNED_TIERS = [
	{ "tier": 1, "requirement": 50, "xp": 20 },
	{ "tier": 2, "requirement": 200, "xp": 70 },
	{ "tier": 3, "requirement": 500, "xp": 150 },
	{ "tier": 4, "requirement": 1500, "xp": 400 },
	{ "tier": 5, "requirement": 4000, "xp": 900 },
	{ "tier": 6, "requirement": 10000, "xp": 2000 },
	{ "tier": 7, "requirement": 25000, "xp": 4500 },
	{ "tier": 8, "requirement": 60000, "xp": 10000 },
	{ "tier": 9, "requirement": 150000, "xp": 22000 },
	{ "tier": 10, "requirement": 400000, "xp": 50000 },
]

const CHESTS_OPENED_TIERS = [
	{ "tier": 1, "requirement": 1, "xp": 15 },
	{ "tier": 2, "requirement": 5, "xp": 60 },
	{ "tier": 3, "requirement": 15, "xp": 150 },
	{ "tier": 4, "requirement": 40, "xp": 350 },
	{ "tier": 5, "requirement": 100, "xp": 800 },
	{ "tier": 6, "requirement": 250, "xp": 1800 },
	{ "tier": 7, "requirement": 600, "xp": 4000 },
	{ "tier": 8, "requirement": 1500, "xp": 9000 },
	{ "tier": 9, "requirement": 3500, "xp": 20000 },
	{ "tier": 10, "requirement": 8000, "xp": 42000 },
]

const SHRINES_ACTIVATED_TIERS = [
	{ "tier": 1, "requirement": 1, "xp": 30 },
	{ "tier": 2, "requirement": 5, "xp": 120 },
	{ "tier": 3, "requirement": 15, "xp": 300 },
	{ "tier": 4, "requirement": 35, "xp": 650 },
	{ "tier": 5, "requirement": 80, "xp": 1400 },
	{ "tier": 6, "requirement": 175, "xp": 2800 },
	{ "tier": 7, "requirement": 400, "xp": 6000 },
	{ "tier": 8, "requirement": 900, "xp": 13000 },
	{ "tier": 9, "requirement": 2000, "xp": 27000 },
	{ "tier": 10, "requirement": 4500, "xp": 55000 },
]

const LOOP_TIME_REACHED_TIERS = [
	{ "tier": 1, "requirement": 20.0, "xp": 25 },
	{ "tier": 2, "requirement": 18.0, "xp": 75 },
	{ "tier": 3, "requirement": 16.0, "xp": 150 },
	{ "tier": 4, "requirement": 14.0, "xp": 300 },
	{ "tier": 5, "requirement": 12.0, "xp": 500 },
	{ "tier": 6, "requirement": 10.0, "xp": 900 },
	{ "tier": 7, "requirement": 8.0, "xp": 1500 },
	{ "tier": 8, "requirement": 6.0, "xp": 2800 },
	{ "tier": 9, "requirement": 5.0, "xp": 4500 },
	{ "tier": 10, "requirement": 4.0, "xp": 7500 },
	{ "tier": 11, "requirement": 3.0, "xp": 11000 },
	{ "tier": 12, "requirement": 2.5, "xp": 16000 },
]

const POTENTIAL_EARNED_TIERS = [
	{ "tier": 1, "requirement": 100, "xp": 30 },
	{ "tier": 2, "requirement": 500, "xp": 100 },
	{ "tier": 3, "requirement": 2000, "xp": 350 },
	{ "tier": 4, "requirement": 7500, "xp": 1000 },
	{ "tier": 5, "requirement": 25000, "xp": 3000 },
	{ "tier": 6, "requirement": 75000, "xp": 8000 },
	{ "tier": 7, "requirement": 200000, "xp": 18000 },
	{ "tier": 8, "requirement": 500000, "xp": 40000 },
]

const ENEMIES_KILLED_TIERS = [
	{ "tier": 1, "requirement": 50, "xp": 20 },
	{ "tier": 2, "requirement": 200, "xp": 70 },
	{ "tier": 3, "requirement": 750, "xp": 200 },
	{ "tier": 4, "requirement": 2500, "xp": 550 },
	{ "tier": 5, "requirement": 8000, "xp": 1500 },
	{ "tier": 6, "requirement": 25000, "xp": 4000 },
	{ "tier": 7, "requirement": 75000, "xp": 10000 },
	{ "tier": 8, "requirement": 200000, "xp": 25000 },
	{ "tier": 9, "requirement": 500000, "xp": 55000 },
	{ "tier": 10, "requirement": 1000000, "xp": 100000 },
]

const ABILITIES_USED_TIERS = [
	{ "tier": 1, "requirement": 100, "xp": 20 },
	{ "tier": 2, "requirement": 500, "xp": 80 },
	{ "tier": 3, "requirement": 2000, "xp": 250 },
	{ "tier": 4, "requirement": 7500, "xp": 700 },
	{ "tier": 5, "requirement": 25000, "xp": 2000 },
	{ "tier": 6, "requirement": 80000, "xp": 5500 },
	{ "tier": 7, "requirement": 250000, "xp": 15000 },
	{ "tier": 8, "requirement": 750000, "xp": 40000 },
]

static func get_tier_data(task_type: Task.TaskType, tier: int) -> Dictionary:
	var tier_list = get_tier_list(task_type)
	for tier_data in tier_list:
		if tier_data["tier"] == tier:
			return tier_data
	return {}

static func get_tier_list(task_type: Task.TaskType) -> Array:
	match task_type:
		Task.TaskType.LOOPS_COMPLETED:
			return LOOPS_COMPLETED_TIERS
		Task.TaskType.DPS_REACHED:
			return DPS_REACHED_TIERS
		Task.TaskType.GOLD_EARNED:
			return GOLD_EARNED_TIERS
		Task.TaskType.CHESTS_OPENED:
			return CHESTS_OPENED_TIERS
		Task.TaskType.SHRINES_ACTIVATED:
			return SHRINES_ACTIVATED_TIERS
		Task.TaskType.LOOP_TIME_REACHED:
			return LOOP_TIME_REACHED_TIERS
		Task.TaskType.POTENTIAL_EARNED:
			return POTENTIAL_EARNED_TIERS
		Task.TaskType.ENEMIES_KILLED:
			return ENEMIES_KILLED_TIERS
		Task.TaskType.ABILITIES_USED:
			return ABILITIES_USED_TIERS
		_:
			return []
