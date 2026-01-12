This project telemetry helper includes two ways to generate loop economy telemetry:

1) Python script (tools/generate_loop_telemetry.py)
   - Writes `telemetry/loop_telemetry.json`.
   - Requires Python available on PATH. Run from repository root.

2) Godot dev dumper (scripts/dev/telemetry_dumper.gd)
   - Add the dumper node to the running scene tree in the editor (or call via the Remote scene tree) and call `dump_telemetry()`.
   - Writes `res://telemetry/loop_telemetry_godot.json` inside the project.

Both compute samples of (generator burden × DPS × energy states) using formulas in `scripts/loop_system.gd` and `scripts/autoload/energy_manager.gd` and output a JSON with rows containing base_t_clear, energy_drag, t_tick, potential_per_loop, and potential_per_sec.
