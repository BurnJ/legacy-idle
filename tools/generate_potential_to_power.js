const fs = require('fs');
const path = require('path');

function nowISO(){ return (new Date()).toISOString(); }

// Helper to read a file and return lines for locating ranges
function readFileLines(p){ return fs.readFileSync(p,'utf8').split(/\r?\n/); }

const repoRoot = process.cwd();
const docsEnergy = path.join(repoRoot,'docs','energy_system_implementation.md');
const docsPatch = path.join(repoRoot,'docs','patch_potential_allocation_system.md');
const docsMenu3 = path.join(repoRoot,'docs','menu3_vertical_progression.md');

const out = {
  version: "1.0",
  generated_at: nowISO(),
  sources: [],
  potential: {
    currency_name: "Potential",
    balances: { initial: 0, caps: null },
    other_sinks: []
  },
  talents: [],
  derived_systems: {}
};

// 1) Extract energy talents block from docsEnergy
const linesEnergy = readFileLines(docsEnergy);
let energyStart = -1, energyEnd = -1;
for(let i=0;i<linesEnergy.length;i++){
  if(linesEnergy[i].includes('## Talents (Energy-Related)')){ energyStart = i+1; break; }
}
for(let i=energyStart;i<linesEnergy.length;i++){
  if(linesEnergy[i].includes('```') && energyStart!=-1){ energyEnd = i; break; }
}
if(energyStart==-1) throw new Error('energy talents section not found');
// linesEnergy[energyStart..energyEnd] includes the gdscript block
out.sources.push({file: docsEnergy, symbol: 'ENERGY_TALENTS block', lines: `${energyStart+1}-${energyEnd+1}`, notes: 'Defines energy-related talents and their parameters.'});

// Parse the block manually for defined talents
const block = linesEnergy.slice(energyStart, energyEnd+1).join('\n');
// Simple regex extraction for the four talents
function extractTalentFromBlock(id){
  const re = new RegExp(`\"${id}\": \{([\s\S]*?)\}`, 'm');
  const m = block.match(re);
  if(!m) return null;
  const body = m[1];
  const name = body.match(/\"name\": \"([^\"]+)\"/);
  const effect_per_level = body.match(/\"effect_per_level\": ([0-9\.]+)/);
  const max_level = body.match(/\"max_level\": ([0-9]+)/);
  const cost_base = body.match(/\"cost_base\": ([0-9\.]+)/);
  const cost_growth = body.match(/\"cost_growth\": ([0-9\.]+)/);
  const apply = body.match(/\"apply\": func\([^\)]*\): ([^\n]+)/);
  return {
    id: id,
    display_name: name?name[1]:null,
    effect_per_level: effect_per_level?parseFloat(effect_per_level[1]):null,
    max_level: max_level?parseInt(max_level[1],10):null,
    cost_base: cost_base?parseFloat(cost_base[1]):null,
    cost_growth: cost_growth?parseFloat(cost_growth[1]):null,
    apply: apply?apply[1].trim():null
  };
}

const energyIds = ['energy_flow','inner_reserve','efficiency','meditation'];
for(const id of energyIds){
  const t = extractTalentFromBlock(id);
  if(t) {
    // build cost & effect tables up to max_level
    const table = [];
    for(let lvl=1; lvl<=t.max_level; lvl++){
      const cost = Math.round(t.cost_base * Math.pow(t.cost_growth, lvl-1));
      let effectValue = null;
      if(id==='efficiency'){
        // Efficiency effect_per_level is percent reduction per level (3.0 -> 3%) but apply uses 0.03 per level
        effectValue = Number((t.effect_per_level * lvl).toFixed(6));
      } else if(id==='meditation'){
        effectValue = Number((t.effect_per_level * lvl).toFixed(6));
      } else {
        effectValue = Number((t.effect_per_level * lvl).toFixed(6));
      }
      table.push({level: lvl, cost: cost, effect: effectValue});
    }
    out.talents.push({
      id: id,
      display_name: t.display_name,
      category: (id==='efficiency'?'energy':'energy'),
      max_level: t.max_level,
      prereqs: [],
      cost: {
        type: 'potential',
        rule: 'formula_rounded',
        table: table.map(x=>({level:x.level,cost:x.cost})),
        expression: `cost(level) = round(${t.cost_base} * ${t.cost_growth}^(level-1))`,
        source_ref: `${docsEnergy}:ENERGY_TALENTS block:${energyStart+1}-${energyEnd+1}`
      },
      effect: {
        affects: ['energy_regen','energy_capacity','energy_drain'],
        stacking: (id==='efficiency'?'mul':'add'),
        rule: 'linear_per_level',
        table: table.map(x=>({level:x.level,delta:(id==='energy_flow'?{energy_regen_flat: Number((t.effect_per_level * x.level).toFixed(6))}:(id==='inner_reserve'?{energy_capacity: Number((t.effect_per_level * x.level).toFixed(6))}:(id==='efficiency'?{ability_drain_percent_reduction: Number((0.01 * 3.0 * x.level).toFixed(6))}:{energy_regen_percent: Number((0.01 * t.effect_per_level * x.level).toFixed(6))} ))) })),
        expression: id==='efficiency' ? `drain_reduction(level) = ${0.03} * level` : (id==='meditation'?`regen_percent_bonus(level) = ${0.05} * level` : `effect(level) = ${t.effect_per_level} * level`),
        source_ref: `${docsEnergy}:ENERGY_TALENTS block:${energyStart+1}-${energyEnd+1}`
      },
      notes: ''
    });
  }
}

// 2) Abilities: extract unarmed_strike defaults from menu3 docs (if present)
const linesMenu3 = readFileLines(docsMenu3);
let uaStart=-1, uaEnd=-1;
for(let i=0;i<linesMenu3.length;i++){
  if(linesMenu3[i].includes('var unarmed_strike = Ability.new()')){ uaStart = i; break; }
}
if(uaStart!=-1){
  // find block area
  for(let i=uaStart;i<linesMenu3.length;i++){
    if(linesMenu3[i].trim()==='') { uaEnd = i; break; }
  }
  out.sources.push({file: docsMenu3, symbol: 'unarmed_strike initialization', lines: `${uaStart+1}-${uaEnd+1}`, notes: 'Defines base ability stats and sample cost growth for abilities.'});
  // quick parse
  const snippet = linesMenu3.slice(uaStart, uaEnd).join('\n');
  const idm = snippet.match(/unarmed_strike\.id = \"([^\"]+)\"/);
  if(idm){
    const base_damage = snippet.match(/unarmed_strike\.base_damage = ([0-9\.]+)/);
    const attack_speed = snippet.match(/unarmed_strike\.attack_speed = ([0-9\.]+)/);
    const energy_drain = snippet.match(/unarmed_strike\.energy_drain = ([0-9\.]+)/);
    const cost_base = snippet.match(/unarmed_strike\.cost_base = ([0-9\.]+)/);
    const cost_growth = snippet.match(/unarmed_strike\.cost_growth = ([0-9\.]+)/);
    const talentId = idm[1];
    const abilityTalent = {
      id: talentId,
      display_name: 'Unarmed Strike',
      category: 'dps',
      max_level: 100,
      prereqs: [],
      cost: { type: 'potential', rule: 'formula_rounded', table: [], expression: `cost(level) = round(${cost_base ? cost_base[1] : 10} * ${cost_growth?cost_growth[1]:1.15}^(level-1))`, source_ref: `${docsMenu3}:${uaStart+1}-${uaEnd+1}` },
      effect: { affects: ['dps'], stacking: 'add', rule: 'linear_per_level', table: [], expression: `base_damage(level) = ${base_damage?base_damage[1]:5.0} + damage_per_level*(level-1)`, source_ref: `${docsPatch}:Talent/Ability scaling` },
      notes: ''
    };
    // Fill tables
    for(let lvl=1; lvl<=abilityTalent.max_level; lvl++){
      const cost = Math.round((cost_base?parseFloat(cost_base[1]):10) * Math.pow((cost_growth?parseFloat(cost_growth[1]):1.15), lvl-1));
      const base_damage_lvl = (base_damage?parseFloat(base_damage[1]):5.0) + (2.0 * (lvl-1));
      const dps = Number((base_damage_lvl * (attack_speed?parseFloat(attack_speed[1]):1.2)).toFixed(6));
      abilityTalent.cost.table.push({level:lvl,cost:cost});
      abilityTalent.effect.table.push({level:lvl,delta:{base_damage: base_damage_lvl, dps: dps}});
    }
    out.talents.push(abilityTalent);
  }
}

// 3) Derived systems: DPS and Loop Timer formulas from code
out.derived_systems.dps_formula = {
  expression: 'DPS = sum_over_abilities( (base_damage_level_1 + damage_per_level*(level-1)) * attack_speed )',
  inputs: ['base_damage_level_1','damage_per_level','attack_speed','talent_mods','auto_cast_enabled'],
  source_ref: `${docsPatch}:Ability get_dps and AbilityManager.get_total_dps: see docs and scripts` 
};

out.derived_systems.loop_timer_formula = {
  expression: 'Timer = t_traverse + t_engage + base_t_clear + energy_drag; base_t_clear=(hp*n*omega)/DPS; energy_drag = EnergyManager.calculate_energy_drag(base_t_clear)',
  inputs: ['t_traverse','t_engage','base_t_clear','energy_drag','talent_mods'],
  source_ref: `${path.join(repoRoot,'scripts','loop_system.gd')}:LoopSystem.calc_tick_time and EnergyManager.calculate_energy_drag: see files` 
};

// Baseline state (all talent levels 0)
const baseline = { talents: {}, baseline_dps_components: [], baseline_timer_components: {} };
for(const t of out.talents){ baseline.talents[t.id] = 0; }
baseline.baseline_dps_components.push({source: 'AbilityManager basic_strike', dps: 5.0 * 1.2});
baseline.baseline_timer_components = { t_traverse: 150.0/10.0, t_engage: 10.0, base_t_clear_formula: '(hp*n*omega)/DPS' };
out.baseline_state = baseline;

// Write file
const dir = 'telemetry'; if(!fs.existsSync(dir)) fs.mkdirSync(dir);
fs.writeFileSync(path.join(dir,'potential_to_power.json'), JSON.stringify(out,null,2));
console.log('Wrote telemetry/potential_to_power.json');

// Validation: pick 3 talent states and compute DPS and Timer modifiers
function evalState(state){
  // compute energy talent effects
  let regen_flat = 0.0, regen_percent = 0.0, capacity = 0.0, drain_reduction = 0.0;
  let dps_mult = 1.0, timer_mult = 1.0;
  for(const t of out.talents){
    const lvl = state[t.id] || 0;
    if(t.id === 'energy_flow') regen_flat += 0.5 * lvl;
    if(t.id === 'inner_reserve') capacity += 5.0 * lvl;
    if(t.id === 'efficiency') drain_reduction += 0.03 * lvl;
    if(t.id === 'meditation') regen_percent += 0.05 * lvl;
    if(t.category === 'dps'){
      // unarmed strike presence
      if(t.id === 'unarmed_strike'){
        // compute baseline dps multiplier from level vs level 0
        const base_damage_lvl = 5.0 + 2.0 * (lvl-1);
        const dps = base_damage_lvl * 1.2;
        dps_mult = dps / (5.0*1.2);
      }
    }
  }
  return { regen_flat, regen_percent, capacity, drain_reduction, dps_mult, timer_mult };
}

const testStates = [
  {name:'early', state: {'unarmed_strike':1, 'energy_flow':1}},
  {name:'mid', state: {'unarmed_strike':10, 'energy_flow':5, 'inner_reserve':4, 'efficiency':3}},
  {name:'late', state: {'unarmed_strike':50, 'energy_flow':10, 'inner_reserve':20, 'efficiency':10, 'meditation':10}}
];
for(const ts of testStates){
  const res = evalState(ts.state);
  console.log('VALIDATION', ts.name, JSON.stringify(res));
}
