class_name Task
extends RefCounted

enum TaskType {
	LOOPS_COMPLETED,
	DPS_REACHED,
	GOLD_EARNED,
	CHESTS_OPENED,
	SHRINES_ACTIVATED,
	LOOP_TIME_REACHED,
	POTENTIAL_EARNED,
	ENEMIES_KILLED,
	ABILITIES_USED
}

enum CompletionType {
	CUMULATIVE,     # Progress adds up over time
	MILESTONE,      # Reach a threshold (e.g., DPS, Loop Time)
}

var type: TaskType
var completion_type: CompletionType
var tier: int
var requirement: float
var xp_reward: int
var current_progress: float = 0.0
var is_completed: bool = false
var completed_at: int = 0  # timestamp

func get_display_name() -> String:
	match type:
		TaskType.LOOPS_COMPLETED:
			return "Loop Veteran"
		TaskType.DPS_REACHED:
			return "Growing Power"
		TaskType.GOLD_EARNED:
			return "Treasure Hunter"
		TaskType.CHESTS_OPENED:
			return "Chest Cracker"
		TaskType.SHRINES_ACTIVATED:
			return "Shrine Seeker"
		TaskType.LOOP_TIME_REACHED:
			return "Speed Demon"
		TaskType.POTENTIAL_EARNED:
			return "Potential Harvester"
		TaskType.ENEMIES_KILLED:
			return "Slayer"
		TaskType.ABILITIES_USED:
			return "Ability Master"
		_:
			return "Task"

func get_description() -> String:
	match type:
		TaskType.LOOPS_COMPLETED:
			return "Complete %d loops" % requirement
		TaskType.DPS_REACHED:
			return "Reach %d DPS" % requirement
		TaskType.GOLD_EARNED:
			return "Earn %d gold" % requirement
		TaskType.CHESTS_OPENED:
			return "Open %d chests" % requirement
		TaskType.SHRINES_ACTIVATED:
			return "Activate %d shrines" % requirement
		TaskType.LOOP_TIME_REACHED:
			return "Achieve loop time ≤ %.1fs" % requirement
		TaskType.POTENTIAL_EARNED:
			return "Earn %d potential" % requirement
		TaskType.ENEMIES_KILLED:
			return "Kill %d enemies" % requirement
		TaskType.ABILITIES_USED:
			return "Use abilities %d times" % requirement
		_:
			return ""

func get_progress_text() -> String:
	if completion_type == CompletionType.MILESTONE:
		if type == TaskType.LOOP_TIME_REACHED:
			return "Best: %.1fs" % current_progress
		else:
			return "Current: %.0f" % current_progress
	else:
		return "%d / %d" % [current_progress, requirement]

func get_progress_percent() -> float:
	if requirement <= 0:
		return 0.0
	if completion_type == CompletionType.MILESTONE:
		if type == TaskType.LOOP_TIME_REACHED:
			# For loop time, lower is better
			return clamp((1.0 - (current_progress / requirement)) * 100.0, 0.0, 100.0)
		else:
			return clamp((current_progress / requirement) * 100.0, 0.0, 100.0)
	else:
		return clamp((current_progress / requirement) * 100.0, 0.0, 100.0)

func get_icon() -> String:
	# Emotes removed: return empty icon string
	return ""
