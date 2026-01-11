extends VBoxContainer

@onready var task_list: VBoxContainer = $ScrollContainer/TaskList

var task_entry_scene = preload("res://scenes/ui/task_entry.tscn")
var task_entries: Dictionary = {}  # Task -> TaskEntry node mapping

func _ready() -> void:
	# Wait for next frame to ensure autoloads are ready
	await get_tree().process_frame

	if not has_node("/root/TaskManager"):
		push_error("TaskManager autoload not found! Please restart Godot editor.")
		return

	# Connect to TaskManager signals
	var task_mgr = get_node("/root/TaskManager")
	task_mgr.task_completed.connect(_on_task_completed)
	task_mgr.task_progress_updated.connect(_on_task_progress_updated)
	task_mgr.task_created.connect(_on_task_created)
	task_mgr.tasks_reset.connect(_on_tasks_reset)

	# Populate initial tasks
	_populate_tasks()

func _populate_tasks() -> void:
	if not has_node("/root/TaskManager"):
		return

	# Clear existing entries
	for child in task_list.get_children():
		child.queue_free()
	task_entries.clear()

	# Create entry for each active task
	var task_mgr = get_node("/root/TaskManager")
	for task in task_mgr.get_active_tasks():
		_create_task_entry(task)

func _create_task_entry(task: Task) -> void:
	var entry = task_entry_scene.instantiate()
	task_list.add_child(entry)
	entry.set_task(task)
	task_entries[task] = entry

func _on_task_progress_updated(task: Task, _progress: float) -> void:
	if task in task_entries:
		task_entries[task].update_progress()

func _on_task_created(task: Task) -> void:
	# Only add if not already in the list
	if not task in task_entries:
		_create_task_entry(task)

func _on_task_completed(task: Task) -> void:
	if not has_node("/root/TaskManager"):
		return

	# Remove completed task entry after delay
	if task in task_entries:
		var entry = task_entries[task]
		task_entries.erase(task)

		# Brief celebration effect (could add visual feedback here)
		await get_tree().create_timer(0.5).timeout

		# Check if entry is still valid (not already freed by reset or other signal)
		if is_instance_valid(entry):
			entry.queue_free()

func _on_tasks_reset() -> void:
	# Clear all task entries and repopulate with new tasks
	_populate_tasks()
