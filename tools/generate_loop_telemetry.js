const fs = require('fs');

// Constants from game code
const D_INTER = 150.0;
const V_BASE = 10.0;
const T_WINDUP = 10.0;
const P_BASE = 1.0;

// Generator original stats (normal_packs)
const ORIG_HP = 40.0;
const ORIG_PACK = 3;
const OMEGA = 1.0;

// Sample generator configs (hp_base, pack_size)
const generator_samples = [
  { id: 'normal_base', hp_base: 40.0, pack_size: 3 },
  { id: 'burden_1', hp_base: 50.0, pack_size: 3 },
  { id: 'burden_major', hp_base: 70.0, pack_size: 5 }
];

// Sample DPS states
const dps_samples = [6.0, 30.0, 120.0];

// Energy states (regen, drain, capacity)
const energy_states = [
  { id: 'sustained', regen: 6.0, drain: 5.0, capacity: 30.0 },
  { id: 'marginal', regen: 1.5, drain: 5.0, capacity: 30.0 },
  { id: 'starved', regen: 0.5, drain: 5.0, capacity: 10.0 }
];

const rows = [];

for (const g of generator_samples) {
  const hp = g.hp_base;
  const pack = g.pack_size;
  const burden = (hp / ORIG_HP) * (pack / ORIG_PACK);
  const rho = Math.pow(burden, 1.15);
  const potential_per_loop = P_BASE * rho;

  for (const dps of dps_samples) {
    const base_t_clear = dps > 0 ? (hp * pack * OMEGA) / dps : Infinity;

    for (const e of energy_states) {
      const regen = e.regen;
      const drain = e.drain;
      const capacity = e.capacity;

      let energy_drag = 0.0;
      let sustain_duration = Infinity;
      let starved_time = 0.0;

      if (regen >= drain) {
        energy_drag = 0.0;
        sustain_duration = Infinity;
        starved_time = 0.0;
      } else {
        const net_rate = drain - regen;
        sustain_duration = net_rate > 0 ? capacity / net_rate : Infinity;
        if (sustain_duration >= base_t_clear) {
          energy_drag = 0.0;
          starved_time = 0.0;
        } else {
          starved_time = base_t_clear - sustain_duration;
          energy_drag = regen > 0 ? starved_time * (net_rate / regen) : 0.0;
        }
      }

      const t_traverse = D_INTER / V_BASE;
      const t_engage = T_WINDUP;
      const t_tick = t_traverse + t_engage + base_t_clear + energy_drag;
      const potential_per_sec = t_tick > 0 ? potential_per_loop / t_tick : 0.0;

      const row = {
        generator_id: g.id,
        hp_base: hp,
        pack_size: pack,
        omega: OMEGA,
        burden: Number(burden.toFixed(6)),
        rho: Number(rho.toFixed(6)),
        dps_raw: dps,
        base_t_clear: Number(base_t_clear.toFixed(6)),
        energy_state: e.id,
        regen: regen,
        drain: drain,
        capacity: capacity,
        sustain_duration: sustain_duration === Infinity ? null : Number(sustain_duration.toFixed(6)),
        starved_time: Number(starved_time.toFixed(6)),
        energy_drag: Number(energy_drag.toFixed(6)),
        t_traverse: Number(t_traverse.toFixed(6)),
        t_engage: Number(t_engage.toFixed(6)),
        t_tick: Number(t_tick.toFixed(6)),
        potential_per_loop: Number(potential_per_loop.toFixed(6)),
        potential_per_sec: Number(potential_per_sec.toFixed(9))
      };

      rows.push(row);
    }
  }
}

const out = {
  metadata: {
    generator_samples: generator_samples.map(x => x.id),
    dps_samples: dps_samples,
    energy_states: energy_states.map(x => x.id),
    notes: 'Computed using LoopSystem and EnergyManager formulas (P_BASE=1.0, rho=burden^1.15).'
  },
  rows: rows
};

const dir = 'telemetry';
if (!fs.existsSync(dir)) fs.mkdirSync(dir);
fs.writeFileSync(`${dir}/loop_telemetry.json`, JSON.stringify(out, null, 2), 'utf8');
console.log(`Wrote ${dir}/loop_telemetry.json with ${rows.length} rows`);
