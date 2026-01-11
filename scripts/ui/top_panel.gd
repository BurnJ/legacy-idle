extends Panel

# Left side (Potential)
@onready var potential_value: Label = $LeftSection/TopGroup/PotentialValue
@onready var earn_rate_label: Label = $LeftSection/TopGroup/LabelRow/EarnRate
@onready var momentum_label: Label = $LeftSection/BottomGroup/Momentum
@onready var momentum_timer: ProgressBar = $LeftSection/BottomGroup/MomentumTimer

# Center circle
@onready var center_circle: Button = $CenterCircle

# Right side (Experience)
@onready var experience_value: Label = $RightSection/TopGroup/ExperienceValue
@onready var exp_earn_rate_label: Label = $RightSection/TopGroup/LabelRow/ExpEarnRate
@onready var pressure_label: Label = $RightSection/BottomGroup/Pressure
@onready var pressure_timer: ProgressBar = $RightSection/BottomGroup/PressureTimer

func _ready() -> void:
	momentum_timer.min_value = 0
	momentum_timer.max_value = 100
	pressure_timer.min_value = 0
	pressure_timer.max_value = 100

func update_potential(available: int, rate: float) -> void:
	potential_value.text = format_number(available)
	if rate > 0:
		earn_rate_label.text = "(+%s/tick)" % format_number(rate)
	else:
		earn_rate_label.text = "(+0/tick)"

func update_experience(value: float, next_task_text: String) -> void:
	experience_value.text = format_number(value)
	if next_task_text != "":
		exp_earn_rate_label.text = next_task_text
	else:
		exp_earn_rate_label.text = "No tasks"

func update_momentum(value: float) -> void:
	momentum_label.text = "Momentum %.1fx" % value

func update_pressure(value: float) -> void:
	pressure_label.text = "Pressure %.1fx" % value

func update_timers(left_percent: float, right_percent: float) -> void:
	momentum_timer.value = left_percent
	pressure_timer.value = right_percent

func update_center_circle(value: int) -> void:
	center_circle.text = str(value)

func format_number(n: float) -> String:
	if n < 1000:
		return str(int(n))
	elif n < 1e6:
		return "%.2fk" % (n / 1000)
	else:
		return "%.2e" % n
