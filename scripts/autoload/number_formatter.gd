extends Node

# Formats large numbers compactly:
# - 0-999: display as-is
# - 1,000-999,999: display as 1K-999K
# - 1,000,000-999,999,999: display as 1M-999M
# - 1,000,000,000+: display as 1.XXeX format

func format_number(value: float, decimal_places: int = 2) -> String:
	var abs_value = absf(value)
	var sign_prefix = "-" if value < 0 else ""

	# Under 1000 - display as integer or with decimals if needed
	if abs_value < 1000:
		if abs_value == int(abs_value):
			return sign_prefix + str(int(abs_value))
		else:
			return sign_prefix + ("%.1f" % abs_value)

	# 1K to 999K
	if abs_value < 1_000_000:
		var k_value = abs_value / 1000.0
		if k_value >= 100:
			return sign_prefix + str(int(k_value)) + "K"
		elif k_value >= 10:
			return sign_prefix + ("%.1f" % k_value) + "K"
		else:
			return sign_prefix + ("%.2f" % k_value) + "K"

	# 1M to 999M
	if abs_value < 1_000_000_000:
		var m_value = abs_value / 1_000_000.0
		if m_value >= 100:
			return sign_prefix + str(int(m_value)) + "M"
		elif m_value >= 10:
			return sign_prefix + ("%.1f" % m_value) + "M"
		else:
			return sign_prefix + ("%.2f" % m_value) + "M"

	# 1B to 999B
	if abs_value < 1_000_000_000_000:
		var b_value = abs_value / 1_000_000_000.0
		if b_value >= 100:
			return sign_prefix + str(int(b_value)) + "B"
		elif b_value >= 10:
			return sign_prefix + ("%.1f" % b_value) + "B"
		else:
			return sign_prefix + ("%.2f" % b_value) + "B"

	# Scientific notation for very large numbers
	return sign_prefix + _to_scientific(abs_value)

func _to_scientific(value: float) -> String:
	if value == 0:
		return "0"

	var exponent = int(floor(log(value) / log(10)))
	var mantissa = value / pow(10, exponent)

	# Format as X.XXeYYYY to handle very large exponents
	return "%.2fe%d" % [mantissa, exponent]

# Format with a specific suffix (for display contexts)
func format_with_suffix(value: float, suffix: String = "") -> String:
	return format_number(value) + suffix

# Format progress as current/required with compact numbers
func format_progress(current: float, required: float) -> String:
	return format_number(current) + "/" + format_number(required)
