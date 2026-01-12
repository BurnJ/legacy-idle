import json
from math import pow

# Constants from game code
D_INTER = 150.0
V_BASE = 10.0
T_WINDUP = 10.0
P_BASE = 1.0

# Generator original stats (normal_packs)
ORIG_HP = 40.0
ORIG_PACK = 3
OMEGA = 1.0

# Sample generator configs (hp_base, pack_size)
generator_samples = [
    {"id": "normal_base", "hp_base": 40.0, "pack_size": 3},
    {"id": "burden_1", "hp_base": 50.0, "pack_size": 3},
    {"id": "burden_major", "hp_base": 70.0, "pack_size": 5}
]

# Sample DPS states
dps_samples = [6.0, 30.0, 120.0]

# Energy states (regen, drain, capacity)
energy_states = [
    {"id": "sustained", "regen": 6.0, "drain": 5.0, "capacity": 30.0},
    {"id": "marginal", "regen": 1.5, "drain": 5.0, "capacity": 30.0},
    {"id": "starved", "regen": 0.5, "drain": 5.0, "capacity": 10.0}
]

rows = []

for g in generator_samples:
    hp = g["hp_base"]
    pack = g["pack_size"]
    burden = (hp / ORIG_HP) * (pack / ORIG_PACK)
    rho = pow(burden, 1.15)
    potential_per_loop = P_BASE * rho

    for dps in dps_samples:
        # Base clear time
        base_t_clear = (hp * pack * OMEGA) / dps if dps > 0 else float('inf')

        for e in energy_states:
            regen = e["regen"]
            drain = e["drain"]
            capacity = e["capacity"]

            # Energy drag calculation
            if regen >= drain:
                energy_drag = 0.0
                sustain_duration = float('inf')
                starved_time = 0.0
            else:
                net_rate = drain - regen
                sustain_duration = capacity / net_rate if net_rate > 0 else float('inf')
                if sustain_duration >= base_t_clear:
                    energy_drag = 0.0
                    starved_time = 0.0
                else:
                    starved_time = base_t_clear - sustain_duration
                    energy_drag = starved_time * (net_rate / regen) if regen > 0 else 0.0

            t_traverse = D_INTER / V_BASE
            t_engage = T_WINDUP
            t_tick = t_traverse + t_engage + base_t_clear + energy_drag
            potential_per_sec = potential_per_loop / t_tick if t_tick > 0 else 0.0

            row = {
                "generator_id": g["id"],
                "hp_base": hp,
                "pack_size": pack,
                "omega": OMEGA,
                "burden": round(burden, 6),
                "rho": round(rho, 6),
                "dps_raw": dps,
                "base_t_clear": round(base_t_clear, 6),
                "energy_state": e["id"],
                "regen": regen,
                "drain": drain,
                "capacity": capacity,
                "sustain_duration": (None if sustain_duration == float('inf') else round(sustain_duration, 6)),
                "starved_time": round(starved_time, 6),
                "energy_drag": round(energy_drag, 6),
                "t_traverse": round(t_traverse, 6),
                "t_engage": round(t_engage, 6),
                "t_tick": round(t_tick, 6),
                "potential_per_loop": round(potential_per_loop, 6),
                "potential_per_sec": round(potential_per_sec, 9)
            }

            rows.append(row)

out = {
    "metadata": {
        "generator_samples": [x["id"] for x in generator_samples],
        "dps_samples": dps_samples,
        "energy_states": [x["id"] for x in energy_states],
        "notes": "Computed using LoopSystem and EnergyManager formulas (P_BASE=1.0, rho=burden^1.15)."
    },
    "rows": rows
}

with open('telemetry/loop_telemetry.json', 'w', encoding='utf-8') as f:
    json.dump(out, f, indent=2)

print('Wrote telemetry/loop_telemetry.json with %d rows' % len(rows))
