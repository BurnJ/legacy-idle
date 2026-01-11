extends Node

signal task_completed(task: Task)
signal task_progress_updated(task: Task, progress: float)
signal task_created(task: Task)
signal tasks_reset

var active_tasks: Array[Task] = []
var completed_tasks: Array[Task] = []

# Tracked stats
var total_loops: int = 0
var total_gold: int = 0
var total_chests: int = 0
var total_shrines: int = 0
var total_potential: float = 0.0
var total_kills: int = 0
var total_ability_uses: int = 0
var best_dps: float = 5.0  # Starting DPS
var best_loop_time: float = 999.0

func _ready() -> void:
	_initialize_tasks()

func _initialize_tasks() -> void:
	# Create all tier 1 tasks as active
	_create_task(Task.TaskType.LOOPS_COMPLETED, 1)
	_create_task(Task.TaskType.DPS_REACHED, 1)
	_create_task(Task.TaskType.GOLD_EARNED, 1)
	_create_task(Task.TaskType.CHESTS_OPENED, 1)
	_create_task(Task.TaskType.SHRINES_ACTIVATED, 1)
	_create_task(Task.TaskType.LOOP_TIME_REACHED, 1)
	_create_task(Task.TaskType.POTENTIAL_EARNED, 1)
	_create_task(Task.TaskType.ENEMIES_KILLED, 1)
	_create_task(Task.TaskType.ABILITIES_USED, 1)

func _create_task(type: Task.TaskType, tier: int) -> void:
	var tier_data = TaskData.get_tier_data(type, tier)
	if tier_data.is_empty():
		return

	var task = Task.new()
	task.type = type
	task.tier = tier
	task.requirement = tier_data["requirement"]
	task.xp_reward = tier_data["xp"]
	task.current_progress = _get_current_stat(type)
	task.is_completed = false
	task.completion_type = _get_completion_type(type)
	active_tasks.append(task)

	# Check if the task is already complete (for MILESTONE tasks that may already be past the requirement)
	_check_task_completion(task)

	# Only emit signal if task is still active (wasn't immediately completed)
	if task in active_tasks:
		task_created.emit(task)

func _get_completion_type(type: Task.TaskType) -> Task.CompletionType:
	match type:
		Task.TaskType.DPS_REACHED, Task.TaskType.LOOP_TIME_REACHED:
			return Task.CompletionType.MILESTONE
		_:
			return Task.CompletionType.CUMULATIVE

func _get_current_stat(type: Task.TaskType) -> float:
	match type:
		Task.TaskType.LOOPS_COMPLETED: return total_loops
		Task.TaskType.DPS_REACHED: return best_dps
		Task.TaskType.GOLD_EARNED: return total_gold
		Task.TaskType.CHESTS_OPENED: return total_chests
		Task.TaskType.SHRINES_ACTIVATED: return total_shrines
		Task.TaskType.LOOP_TIME_REACHED: return best_loop_time
		Task.TaskType.POTENTIAL_EARNED: return total_potential
		Task.TaskType.ENEMIES_KILLED: return total_kills
		Task.TaskType.ABILITIES_USED: return total_ability_uses
		_: return 0.0

# Event handlers - call these from game events
func on_loop_completed() -> void:
	total_loops += 1
	_update_tasks(Task.TaskType.LOOPS_COMPLETED, total_loops)

func on_enemies_killed(count: int) -> void:
	total_kills += count
	_update_tasks(Task.TaskType.ENEMIES_KILLED, total_kills)

func on_gold_earned(amount: int) -> void:
	total_gold += amount
	_update_tasks(Task.TaskType.GOLD_EARNED, total_gold)

func on_chest_opened() -> void:
	total_chests += 1
	_update_tasks(Task.TaskType.CHESTS_OPENED, total_chests)

func on_shrine_activated() -> void:
	total_shrines += 1
	_update_tasks(Task.TaskType.SHRINES_ACTIVATED, total_shrines)

func on_potential_earned(amount: float) -> void:
	total_potential += amount
	_update_tasks(Task.TaskType.POTENTIAL_EARNED, total_potential)

func on_ability_used() -> void:
	total_ability_uses += 1
	_update_tasks(Task.TaskType.ABILITIES_USED, total_ability_uses)

func on_dps_changed(new_dps: float) -> void:
	if new_dps > best_dps:
		best_dps = new_dps
		_update_tasks(Task.TaskType.DPS_REACHED, best_dps)

func on_loop_time_changed(new_time: float) -> void:
	if new_time < best_loop_time:
		best_loop_time = new_time
		_update_tasks(Task.TaskType.LOOP_TIME_REACHED, new_time)

func _check_task_completion(task: Task) -> void:
	if task.is_completed:
		return

	var completed = false
	match task.completion_type:
		Task.CompletionType.MILESTONE:
			if task.type == Task.TaskType.LOOP_TIME_REACHED:
				completed = task.current_progress <= task.requirement
			else:
				completed = task.current_progress >= task.requirement
		_:
			completed = task.current_progress >= task.requirement

	if completed:
		_complete_task(task)

func _update_tasks(type: Task.TaskType, value: float) -> void:
	# Collect tasks to complete (avoid modifying array during iteration)
	var tasks_to_complete: Array[Task] = []

	for task in active_tasks:
		if task.type != type:
			continue

		task.current_progress = value
		task_progress_updated.emit(task, value)

		var completed = false
		match task.completion_type:
			Task.CompletionType.MILESTONE:
				if type == Task.TaskType.LOOP_TIME_REACHED:
					completed = value <= task.requirement
				else:
					completed = value >= task.requirement
			_:
				completed = value >= task.requirement

		if completed and not task.is_completed:
			tasks_to_complete.append(task)

	# Complete tasks after iteration
	for task in tasks_to_complete:
		_complete_task(task)

func _complete_task(task: Task) -> void:
	task.is_completed = true
	task.completed_at = Time.get_unix_time_from_system()

	# Award XP (will implement ExperienceManager later)
	if has_node("/root/ExperienceManager"):
		get_node("/root/ExperienceManager").add_xp(task.xp_reward)

	task_completed.emit(task)

	# Move to completed
	active_tasks.erase(task)
	completed_tasks.append(task)

	# Create next tier
	var next_tier = task.tier + 1
	var next_tier_data = TaskData.get_tier_data(task.type, next_tier)
	if not next_tier_data.is_empty():
		_create_task(task.type, next_tier)

func get_active_tasks() -> Array[Task]:
	return active_tasks

func get_next_completing_task() -> Task:
	var closest_task: Task = null
	var highest_progress: float = -1.0

	for task in active_tasks:
		var progress = task.get_progress_percent()
		if progress > highest_progress:
			highest_progress = progress
			closest_task = task

	return closest_task

func get_next_task_display() -> String:
	var next_task = get_next_completing_task()
	if next_task:
		return "%s %s" % [next_task.get_icon(), next_task.get_display_name()]
	return ""

func reset_all() -> void:
	active_tasks.clear()
	completed_tasks.clear()
	total_loops = 0
	total_gold = 0
	total_chests = 0
	total_shrines = 0
	total_potential = 0.0
	total_kills = 0
	total_ability_uses = 0
	best_dps = 5.0
	best_loop_time = 999.0

	# Reinitialize tasks, then notify UI to refresh
	_initialize_tasks()

	# Notify UI that tasks have been reset (UI will repopulate from active_tasks)
	tasks_reset.emit()
