class_name Talent
extends RefCounted

var id: String
var name: String
var icon: String

# Level (0-100)
var level: int = 0
var max_level: int = 100

# Progress toward next level (total cumulative progress)
var current_progress: float = 0.0

# State
var is_unlocked: bool = false

# --- Level Curve (0->1 is 20, then RuneScape curve) ---

func get_total_progress_for_level(lvl: int) -> int:
	"""Get total cumulative progress required to reach a level."""
	if lvl <= 0:
		return 0

	if lvl == 1:
		return 20

	# For level 2+, add RuneScape curve on top of level 1's 20 progress
	var total = 20.0
	for n in range(1, lvl):
		total += floor((n + 300.0 * pow(2.0, n / 7.0)) / 4.0)
	return int(total)

func get_progress_for_current_level() -> int:
	"""Get progress required for just this level (not cumulative)."""
	return get_total_progress_for_level(level + 1) - get_total_progress_for_level(level)

func get_progress_in_current_level() -> float:
	"""Get how much progress has been made within the current level."""
	return current_progress - get_total_progress_for_level(level)

func get_progress_percent() -> float:
	"""Get progress to next level as a 0.0-1.0 percentage."""
	if level >= max_level:
		return 1.0

	var level_start = get_total_progress_for_level(level)
	var level_end = get_total_progress_for_level(level + 1)
	var range_val = level_end - level_start

	if range_val <= 0:
		return 1.0

	return (current_progress - level_start) / float(range_val)

func is_max_level() -> bool:
	return level >= max_level
