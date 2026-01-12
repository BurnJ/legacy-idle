extends Node

# Small dev helper: compute loop telemetry using in-game constants and write JSON to res://telemetry/loop_telemetry_godot.json
# Usage: add this node to the scene tree in the editor or runFromEditor() then call dump_telemetry().

func _ready():
	# noop - call dump_telemetry manually to avoid auto-writing on every run
	pass

func dump_telemetry() -> void:
	var out = {"metadata": {}, "rows": []}

	# Constants mirrors
	const D_INTER = 150.0
	const V_BASE = 10.0
	const T_WINDUP = 10.0
	const P_BASE = 1.0
	
	const ORIG_HP = 40.0
	const ORIG_PACK = 3
	const OMEGA = 1.0

	var generator_samples = [
		{"id": "normal_base", "hp_base": 40.0, "pack_size": 3},
		{"id": "burden_1", "hp_base": 50.0, "pack_size": 3},
		{"id": "burden_major", "hp_base": 70.0, "pack_size": 5}
	]

	var dps_samples = [6.0, 30.0, 120.0]

	var energy_states = [
		{"id": "sustained", "regen": 6.0, "drain": 5.0, "capacity": 30.0},
		{"id": "marginal", "regen": 1.5, "drain": 5.0, "capacity": 30.0},
		{"id": "starved", "regen": 0.5, "drain": 5.0, "capacity": 10.0}
	]

	for g in generator_samples:
		var hp = g.hp_base
		var pack = g.pack_size
		var burden = (hp / ORIG_HP) * (pack / ORIG_PACK)
		var rho = pow(burden, 1.15)
		var potential_per_loop = P_BASE * rho

		for dps in dps_samples:
			var base_t_clear = dps > 0 ? (hp * pack * OMEGA) / dps : INF

			for e in energy_states:
				var regen = e.regen
				var drain = e.drain
				var capacity = e.capacity

				var energy_drag = 0.0
				var sustain_duration = INF
				var starved_time = 0.0

				if regen >= drain:
					energy_drag = 0.0
					sustain_duration = INF
					starved_time = 0.0
				else:
					var net_rate = drain - regen
					sustain_duration = net_rate > 0 ? capacity / net_rate : INF
					if sustain_duration >= base_t_clear:
						energy_drag = 0.0
						starved_time = 0.0
					else:
						starved_time = base_t_clear - sustain_duration
						energy_drag = regen > 0 ? starved_time * (net_rate / regen) : 0.0

				var t_traverse = D_INTER / V_BASE
				var t_engage = T_WINDUP
				var t_tick = t_traverse + t_engage + base_t_clear + energy_drag
				var potential_per_sec = t_tick > 0 ? potential_per_loop / t_tick : 0.0

				var row = {
					"generator_id": g.id,
					"hp_base": hp,
					"pack_size": pack,
					"omega": OMEGA,
					"burden": round(burden, 6),
					"rho": round(rho, 6),
					"dps_raw": dps,
					"base_t_clear": round(base_t_clear, 6),
					"energy_state": e.id,
					"regen": regen,
					"drain": drain,
					"capacity": capacity,
					"sustain_duration": (null if sustain_duration == INF else round(sustain_duration, 6)),
					"starved_time": round(starved_time, 6),
					"energy_drag": round(energy_drag, 6),
					"t_traverse": round(t_traverse, 6),
					"t_engage": round(t_engage, 6),
					"t_tick": round(t_tick, 6),
					"potential_per_loop": round(potential_per_loop, 6),
					"potential_per_sec": round(potential_per_sec, 9)
				}

				out.rows.append(row)

	# metadata
	out.metadata = {
		"generator_samples": [x.id for x in generator_samples],
		"dps_samples": dps_samples,
		"energy_states": [x.id for x in energy_states],
		"notes": "Computed using LoopSystem and EnergyManager formulas (P_BASE=1.0, rho=burden^1.15)."
	}

	# Write file
	var json_text = to_json(out)
	var file = File.new()
	var path = "res://telemetry/loop_telemetry_godot.json"
	if file.open(path, File.WRITE) != OK:
		print("Failed to open %s for writing" % path)
		return
	file.store_string(JSON.print(out, "  "))
	file.close()
	print("Wrote %s with %d rows" % [path, out.rows.size()])

	# Emit debug print of first row
	if out.rows.size() > 0:
		print(out.rows[0])
