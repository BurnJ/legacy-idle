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

// Expanded generator configs (add some incremental steps)
const generator_samples = [
  { id: 'normal_base', hp_base: 40.0, pack_size: 3 },
  { id: 'hp_up_10', hp_base: 50.0, pack_size: 3 },
  { id: 'pack_up_1', hp_base: 40.0, pack_size: 4 },
  { id: 'burden_1', hp_base: 50.0, pack_size: 4 },
  { id: 'burden_major', hp_base: 70.0, pack_size: 5 }
];

// DPS sweep (focused around realistic ranges)
const dps_samples = [1, 2, 4, 8, 16, 32, 64, 128, 256, 512];

// Energy states
const energy_states = [
  { id: 'sustained', regen: 6.0, drain: 5.0, capacity: 30.0 },
  { id: 'marginal', regen: 1.5, drain: 5.0, capacity: 30.0 },
  { id: 'starved', regen: 0.5, drain: 5.0, capacity: 10.0 }
];

function computeRow(g, dps, e) {
  const hp = g.hp_base;
  const pack = g.pack_size;
  const burden = (hp / ORIG_HP) * (pack / ORIG_PACK);
  const rho = Math.pow(burden, 1.15);
  const potential_per_loop = P_BASE * rho;
  const base_t_clear = dps > 0 ? (hp * pack * OMEGA) / dps : Infinity;

  let energy_drag = 0.0;
  let sustain_duration = Infinity;
  let starved_time = 0.0;

  const regen = e.regen;
  const drain = e.drain;
  const capacity = e.capacity;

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

  return {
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
    potential_per_sec: Number(potential_per_sec.toFixed(12))
  };
}

// Build samples
const samples = [];
for (const g of generator_samples) {
  for (const e of energy_states) {
    const series = [];
    for (let i = 0; i < dps_samples.length; i++) {
      const dps = dps_samples[i];
      const row = computeRow(g, dps, e);
      series.push(row);
    }
    // Compute marginal derivatives d(pot/sec)/d(dps) via finite differences
    const marginals = [];
    for (let i = 0; i < series.length; i++) {
      const y = series[i].potential_per_sec;
      let deriv = 0.0;
      if (i === 0) {
        const y1 = series[i + 1].potential_per_sec;
        deriv = (y1 - y) / (dps_samples[i + 1] - dps_samples[i]);
      } else if (i === series.length - 1) {
        const y0 = series[i - 1].potential_per_sec;
        deriv = (y - y0) / (dps_samples[i] - dps_samples[i - 1]);
      } else {
        const y1 = series[i + 1].potential_per_sec;
        const y0 = series[i - 1].potential_per_sec;
        deriv = (y1 - y0) / (dps_samples[i + 1] - dps_samples[i - 1]);
      }
      marginals.push(Number(deriv.toFixed(12)));
    }

    // Compute efficiency ratio potential_per_sec per DPS
    const efficiency = series.map((s, idx) => ({ dps: dps_samples[idx], eff: s.potential_per_sec / dps_samples[idx] }));

    samples.push({ generator: g.id, energy_state: e.id, series: series, marginals: marginals, efficiency: efficiency });
  }
}

// Summarize: for each generator+energy, find DPS point with highest marginal (i.e., where increasing DPS is most valuable)
const summaries = [];
for (const s of samples) {
  let best = { idx: 0, dps: dps_samples[0], marginal: s.marginals[0] };
  for (let i = 0; i < s.marginals.length; i++) {
    if (s.marginals[i] > best.marginal) {
      best = { idx: i, dps: dps_samples[i], marginal: s.marginals[i] };
    }
  }
  // Get potential/sec at that point
  const pot_sec = s.series[best.idx].potential_per_sec;
  summaries.push({ generator: s.generator, energy_state: s.energy_state, best_dps_for_marginal: best.dps, best_marginal: best.marginal, pot_sec_at_best: pot_sec });
}

const out = {
  metadata: {
    generator_samples: generator_samples.map(x => x.id),
    dps_samples: dps_samples,
    energy_states: energy_states.map(x => x.id),
    notes: 'Expanded sweep and marginal estimates using central finite differences.'
  },
  samples: samples,
  summaries: summaries
};

const dir = 'telemetry';
if (!fs.existsSync(dir)) fs.mkdirSync(dir);
fs.writeFileSync(`${dir}/loop_telemetry_analysis.json`, JSON.stringify(out, null, 2), 'utf8');
console.log(`Wrote ${dir}/loop_telemetry_analysis.json with ${samples.length} sample series`);
