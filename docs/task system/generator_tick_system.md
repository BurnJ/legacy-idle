# Unified Generator & Tick System
## Potential Economy Integration

---

## Core Loop Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                                                                         │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐      ┌──────────┐  │
│    │GENERATORS│ ───▶ │  LOOPS   │ ───▶ │ POTENTIAL│ ───▶ │ TALENTS  │  │
│    │(Difficulty)     │(Tick Speed)     │(Currency)│      │(Power)   │  │
│    └──────────┘      └──────────┘      └──────────┘      └──────────┘  │
│         │                 ▲                                   │         │
│         │                 │                                   │         │
│         │                 └───────────────────────────────────┘         │
│         │                        DPS_raw overcomes burden               │
│         │                                                               │
│         └─────────────────────────────────────────────────────────────▶│
│                    Generators increase HP_effective                     │
│                                                                         │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## 1. The Fundamental Insight

**Generators are not a separate penalty system. They ARE the enemy scaling.**

```
OLD THINKING:
  T_clear = HP_base / DPS_raw × (1 + generator_penalty)  ← awkward bolt-on

NEW THINKING:
  T_clear = HP_effective / DPS_raw
  
  Where HP_effective is DEFINED BY generators
```

This means:
- No temporary modifiers needed
- No separate "burden" calculation
- Generators directly feed the tick formula
- Player DPS naturally overcomes generator difficulty
- Clean, unified system

---

## 2. Generator Architecture

### 2.1 Generator Definition

Each Generator has:
```
Generator {
  id: string
  name: string
  
  // What it adds to loops
  pack_type: PackType
  conversion_chance: float      // % chance to convert lower tier
  
  // How it affects HP_effective (the BURDEN)
  hp_multiplier: float          // Multiplier to HP per enemy
  count_modifier: int           // Additional enemies per pack
  
  // What it rewards (POTENTIAL scaling)
  potential_multiplier: float   // Multiplier to Potential earned
  potential_flat: int           // Flat Potential bonus
  
  // Unlock condition
  unlock_requirement: Condition
}
```

### 2.2 Pack Type Hierarchy

```
NORMAL    →    MAGIC    →    RARE    →    ELITE    →    BOSS
  │              │            │            │             │
  │              │            │            │             │
Base HP      +50% HP      +150% HP     +400% HP      +1000% HP
1x Count     +2 Count     +3 Count     +1 Count      Solo
1x Potential 2x Potential 5x Potential 15x Potential 50x Potential
```

---

## 3. HP_effective Formula (Generator-Driven)

### 3.1 Base Formula

```
HP_effective = Σ (HP_type × N_type × P_type)
```

Where for each pack type present in the loop:
- `HP_type` = Base HP for that enemy type
- `N_type` = Number of that enemy type
- `P_type` = Probability/presence of that type

### 3.2 Expanded Formula

```
HP_effective = HP_base × [
    N_normal × (1 - C_magic) × W_normal
  + N_magic  × C_magic × (1 - C_rare) × W_magic
  + N_rare   × C_magic × C_rare × (1 - C_elite) × W_rare
  + N_elite  × C_magic × C_rare × C_elite × (1 - C_boss) × W_elite
  + N_boss   × C_magic × C_rare × C_elite × C_boss × W_boss
]
```

Where:
- `C_x` = Conversion chance to type X (from generator)
- `N_x` = Enemy count for type X
- `W_x` = HP weight multiplier for type X

### 3.3 Simplified Aggregate Form

For cleaner calculation, we can express this as:

```
HP_effective = HP_base × N_base × Ω_generator

Ω_generator = Σ (G_i.hp_multiplier × G_i.count_modifier × G_i.presence)
```

Where `Ω_generator` is the **Generator Burden Coefficient**.

---

## 4. Generator Definitions

### 4.1 Generator: Normal Packs (Baseline)

```javascript
GENERATOR_NORMAL = {
  id: "normal",
  name: "Normal Packs",
  pack_type: NORMAL,
  conversion_chance: 1.0,        // 100% - this is the base
  
  hp_multiplier: 1.0,
  count_modifier: 1.0,           // Base enemy count
  
  potential_multiplier: 1.0,
  potential_flat: 0,
  
  unlock_requirement: null       // Always active
}
```

**Current Implementation Values:**
- HP_BASE = 50
- N_ENEMIES = 3 (Pack Size)
- OMEGA = 1.0 (Difficulty)
- RHO = 1.0 (Reward)
- P_BASE = 1 (Base potential per loop)

**Contribution to Tick Formula:**
```
HP_contribution = 50 × 3 × 1.0 = 150
Potential_contribution = 1 × 1.0 = 1
```

---

### 4.2 Generator: Magic Packs

```javascript
GENERATOR_MAGIC = {
  id: "magic",
  name: "Magic Packs",
  pack_type: MAGIC,
  conversion_chance: 0.0,        // Starts at 0%, upgradeable
  
  hp_multiplier: 1.5,            // +50% HP per magic enemy
  count_modifier: 1.25,          // +25% enemy count (2 extra per 8)
  
  potential_multiplier: 2.0,     // 2x Potential from magic packs
  potential_flat: 5,
  
  unlock_requirement: { loops_completed: 100 }
}
```

**Upgrades (via Potential investment):**
| Level | Conversion Chance | Cost |
|-------|-------------------|------|
| 1 | 5% | 500 |
| 2 | 10% | 1,500 |
| 3 | 15% | 4,000 |
| 4 | 20% | 10,000 |
| 5 | 25% | 25,000 |
| ... | +5% per level | exponential |

**At 25% Magic Conversion:**
```
HP_effective = HP_base × N × [0.75 × 1.0 + 0.25 × 1.5 × 1.25]
             = HP_base × N × [0.75 + 0.469]
             = HP_base × N × 1.219

Potential_per_loop = P_base × [0.75 × 1.0 + 0.25 × 2.0]
                   = P_base × 1.25
```

**Net Effect:** +21.9% HP burden, +25% Potential reward
**Break-even DPS increase needed:** ~22%

---

### 4.3 Generator: Rare Packs

```javascript
GENERATOR_RARE = {
  id: "rare",
  name: "Rare Packs",
  pack_type: RARE,
  conversion_chance: 0.0,
  
  hp_multiplier: 2.5,            // +150% HP
  count_modifier: 1.4,           // +40% enemy count
  
  potential_multiplier: 5.0,     // 5x Potential
  potential_flat: 25,
  
  unlock_requirement: { 
    generator_magic_level: 5,
    loops_completed: 1000
  }
}
```

**Conversion Chain:** Normal → Magic → Rare

A pack must first "roll" Magic, then roll Rare.
```
P(Rare) = C_magic × C_rare
```

At Magic 25%, Rare 10%:
```
P(Rare) = 0.25 × 0.10 = 2.5%
P(Magic, not Rare) = 0.25 × 0.90 = 22.5%
P(Normal) = 0.75 = 75%
```

---

### 4.4 Generator: Elite Packs

```javascript
GENERATOR_ELITE = {
  id: "elite",
  name: "Elite Packs",
  pack_type: ELITE,
  conversion_chance: 0.0,
  
  hp_multiplier: 5.0,            // +400% HP
  count_modifier: 0.5,           // Fewer but stronger (half count)
  
  potential_multiplier: 15.0,    // 15x Potential
  potential_flat: 100,
  
  unlock_requirement: {
    generator_rare_level: 5,
    loops_completed: 10000
  }
}
```

**Elite Behavior:**
Elites replace the pack with fewer, much stronger enemies.
```
N_elite = floor(N_base × 0.5)    // Half the enemies
HP_elite = HP_base × 5.0          // But 5x HP each
```

---

### 4.5 Generator: Boss Packs

```javascript
GENERATOR_BOSS = {
  id: "boss",
  name: "Boss Encounters",
  pack_type: BOSS,
  conversion_chance: 0.0,
  
  hp_multiplier: 11.0,           // +1000% HP
  count_modifier: 0.1,           // Single boss (replaces pack)
  
  potential_multiplier: 50.0,    // 50x Potential
  potential_flat: 500,
  
  unlock_requirement: {
    generator_elite_level: 5,
    loops_completed: 100000
  }
}
```

---

## 5. Complete HP_effective Calculation

### 5.1 Full Generator Stack

```
HP_effective = HP_base × N_base × Σ(P_tier × M_tier × C_tier)
```

Where for each tier:
- `P_tier` = Probability of this tier occurring
- `M_tier` = HP multiplier for this tier
- `C_tier` = Count modifier for this tier

### 5.2 Probability Cascade

```
P_normal = (1 - C_magic)
P_magic  = C_magic × (1 - C_rare)
P_rare   = C_magic × C_rare × (1 - C_elite)
P_elite  = C_magic × C_rare × C_elite × (1 - C_boss)
P_boss   = C_magic × C_rare × C_elite × C_boss
```

### 5.3 Worked Example

**Generator State:**
- Magic: 30% conversion
- Rare: 15% conversion  
- Elite: 8% conversion
- Boss: 2% conversion

**Probabilities:**
```
P_normal = 0.70                                    = 70.00%
P_magic  = 0.30 × 0.85                             = 25.50%
P_rare   = 0.30 × 0.15 × 0.92                      = 4.14%
P_elite  = 0.30 × 0.15 × 0.08 × 0.98               = 0.35%
P_boss   = 0.30 × 0.15 × 0.08 × 0.02               = 0.01%
                                            Total  = 100.00%
```

**HP Burden Coefficient (Ω):**
```
Ω = (0.70 × 1.0 × 1.0)           // Normal
  + (0.255 × 1.5 × 1.25)          // Magic
  + (0.0414 × 2.5 × 1.4)          // Rare
  + (0.0035 × 5.0 × 0.5)          // Elite
  + (0.0001 × 11.0 × 0.1)         // Boss

Ω = 0.70 + 0.478 + 0.145 + 0.009 + 0.0001
Ω = 1.332
```

**HP_effective:**
```
HP_effective = HP_base × N_base × 1.332
```

The generators add a 33.2% HP burden to the tick formula.

---

## 6. Potential Reward Formula

### 6.1 Potential Per Loop

```
X = P_base × Ρ_generator × (1 + Ρ_talents) × (1 + Ρ_bonuses)
```

Where:
- `P_base` = Base Potential per loop
- `Ρ_generator` = Generator reward multiplier
- `Ρ_talents` = Talent bonuses to Potential
- `Ρ_bonuses` = Temporary/conditional bonuses

### 6.2 Generator Reward Multiplier

```
Ρ_generator = Σ(P_tier × R_tier) + Σ(P_tier × F_tier) / P_base
```

Where:
- `R_tier` = Potential multiplier for tier
- `F_tier` = Flat Potential bonus for tier

### 6.3 Worked Example (Same State as Above)

**Reward Multiplier:**
```
Ρ_mult = (0.70 × 1.0)             // Normal: 1x
       + (0.255 × 2.0)            // Magic: 2x
       + (0.0414 × 5.0)           // Rare: 5x
       + (0.0035 × 15.0)          // Elite: 15x
       + (0.0001 × 50.0)          // Boss: 50x

Ρ_mult = 0.70 + 0.51 + 0.207 + 0.053 + 0.005
Ρ_mult = 1.475
```

**Flat Bonus (assuming P_base = 100):**
```
Ρ_flat = (0.255 × 5)              // Magic: +5
       + (0.0414 × 25)            // Rare: +25
       + (0.0035 × 100)           // Elite: +100
       + (0.0001 × 500)           // Boss: +500

Ρ_flat = 1.275 + 1.035 + 0.35 + 0.05
Ρ_flat = 2.71

Ρ_flat_contribution = 2.71 / 100 = 0.027
```

**Total Potential per Loop:**
```
X = 100 × (1.475 + 0.027)
X = 150.2 Potential per Loop
```

---

## 7. The Efficiency Equation

### 7.1 Potential Per Second (True Efficiency)

```
Potential/sec = X / T_loop
              = (P_base × Ρ_generator) / (HP_effective / DPS_raw)
              = (P_base × Ρ_generator × DPS_raw) / HP_effective
              = (P_base × Ρ_generator × DPS_raw) / (HP_base × N_base × Ω_generator)
```

### 7.2 Generator Efficiency Ratio

The key insight:
```
E_generator = Ρ_generator / Ω_generator
```

If E > 1: Generator is NET POSITIVE (rewards outpace burden)
If E < 1: Generator is NET NEGATIVE (burden outpaces rewards)
If E = 1: Break-even

**From our example:**
```
E = 1.502 / 1.332 = 1.128
```

This generator configuration is 12.8% efficient—the player gains more than they lose.

### 7.3 The Catch: DPS Must Keep Up

Even if E > 1, if DPS_raw doesn't grow, T_loop increases and throughput drops.

```
Potential/sec = (P_base × Ρ × DPS) / (HP_base × N × Ω)
```

For Potential/sec to INCREASE when upgrading generators:
```
(Ρ_new / Ρ_old) > (Ω_new / Ω_old) × (DPS_old / DPS_new)
```

If DPS stays constant:
```
Ρ_new / Ω_new > Ρ_old / Ω_old
```

The new E must be higher than the old E.

---

## 8. Integrated Tick Formula

### 8.1 Complete Formula

```
T_tick = T_traverse + T_engage×(1-Ψ_e) + T_clear×(1-Ψ_c) + T_recovery×(1-Ψ_r)
```

Where T_clear now incorporates generators:

```
T_clear = HP_effective / DPS_applied
        = (HP_base × N_base × Ω_generator) / (DPS_raw × η_aoe × η_hit × η_uptime × (1+Γ))
```

### 8.2 Simplified Early Game Formula

Before phase unlocks, before complex modifiers:

```
T_tick = D/V + T_cast + (HP_base × N × Ω) / DPS + T_recovery

Current starting values:
- D_inter = 100, V_base = 10 → T_traverse = 10s
- T_windup = 0.5s → T_engage = 0.5s
- HP_base = 50, N = 3, Ω = 1.0, DPS = 6 → T_clear = 25s
- T_recovery = dynamic (from EnergyManager, ~22.5s at start)
- Total T_tick ≈ 58s at start
```

Where T_recovery is calculated dynamically based on energy sustain.

### 8.3 Generator Impact on Phases

**Traverse:** Not affected by generators
**Engage:** Not affected by generators
**Clear:** Directly scaled by Ω_generator
**Recovery:** Not directly affected (but harder fights may require more)

This means generators create "spiky" difficulty—the clear phase gets harder, but movement stays the same. Players can partially compensate with speed builds even if DPS lags.

---

## 9. Talent Investment Paths

### 9.1 Talent Categories

```
TALENTS
├── ATTRIBUTES (raw stats)
│   ├── Strength      → +DPS_raw
│   ├── Agility       → +V_effective, +Attack Speed
│   ├── Intelligence  → +Skill Damage, +Resource Regen
│   └── Vitality      → +HP_safe, +Recovery Speed
│
├── SKILLS (active abilities)
│   ├── Movement Skills  → S_i, U_i (Phase 1 unlocks)
│   ├── Attack Skills    → DPS modifiers
│   ├── AoE Skills       → r_aoe, N_cap (Phase 3 unlocks)
│   └── Sustain Skills   → R_regen (Phase 4 unlocks)
│
└── ABILITIES (passive bonuses)
    ├── Damage Multipliers  → M_damage
    ├── Critical Scaling    → C_chance, C_multi
    ├── Chain Effects       → Γ_chain (Phase 3 unlocks)
    └── Collapse Bonuses    → λ values (Phase 5 unlocks)
```

### 9.2 DPS_raw Composition

```
DPS_raw = base_damage × attack_speed

Starting values (Unarmed Strike):
- base_damage = 5
- attack_speed = 1.2
- DPS = 6
```

Future scaling will include:
```
DPS_raw = (D_base + D_flat) × (1 + Σ M_damage) × (1 + C_chance × C_multi) / T_attack
```

### 9.3 Investment Priority Guide

**Early Game (Generators: Normal only)**
```
Priority: DPS_raw >>> Speed > Sustain
Reason: Must establish baseline clear speed
```

**Mid Game (Generators: Magic + Rare)**
```
Priority: DPS_raw >> AoE > Speed > Sustain
Reason: Higher enemy counts need AoE coverage
```

**Late Game (Generators: Elite + Boss)**
```
Priority: DPS_raw = AoE = Sustain > Speed
Reason: Elite HP pools require sustained output
```

**End Game (All generators, Phase Collapse)**
```
Priority: Whatever increases Power Index (P)
All systems matter for collapse thresholds
```

---

## 10. Generator Upgrade Costs

### 10.1 Scaling Formula

```
Cost(level) = C_base × G_scale^(level-1) × T_modifier
```

Where:
- `C_base` = Base cost for generator tier
- `G_scale` = Growth rate (typically 2.5-3.5)
- `T_modifier` = Tier modifier (higher tiers cost more)

### 10.2 Cost Tables

**Magic Generator:**
| Level | Conversion | Cost | Cumulative |
|-------|------------|------|------------|
| 1 | 5% | 500 | 500 |
| 2 | 10% | 1,250 | 1,750 |
| 3 | 15% | 3,125 | 4,875 |
| 4 | 20% | 7,813 | 12,688 |
| 5 | 25% | 19,531 | 32,219 |
| 10 | 50% | 476,837 | 794,728 |

**Rare Generator:**
| Level | Conversion | Cost | Cumulative |
|-------|------------|------|------------|
| 1 | 3% | 5,000 | 5,000 |
| 2 | 6% | 15,000 | 20,000 |
| 3 | 9% | 45,000 | 65,000 |
| 4 | 12% | 135,000 | 200,000 |
| 5 | 15% | 405,000 | 605,000 |

**Elite Generator:**
| Level | Conversion | Cost | Cumulative |
|-------|------------|------|------------|
| 1 | 2% | 100,000 | 100,000 |
| 2 | 4% | 350,000 | 450,000 |
| 3 | 6% | 1,225,000 | 1,675,000 |
| 4 | 8% | 4,287,500 | 5,962,500 |
| 5 | 10% | 15,006,250 | 20,968,750 |

**Boss Generator:**
| Level | Conversion | Cost | Cumulative |
|-------|------------|------|------------|
| 1 | 1% | 5,000,000 | 5,000,000 |
| 2 | 2% | 20,000,000 | 25,000,000 |
| 3 | 3% | 80,000,000 | 105,000,000 |
| 4 | 4% | 320,000,000 | 425,000,000 |
| 5 | 5% | 1,280,000,000 | 1,705,000,000 |

---

## 11. Decision Framework

### 11.1 When to Upgrade Generators

```
UPGRADE GENERATOR IF:
  E_new > E_current
  AND
  DPS_raw / HP_effective > threshold (can still clear efficiently)
  AND
  Time_to_recoup < acceptable_grind_time
```

### 11.2 Recoup Time Calculation

```
T_recoup = Cost / (Potential/sec_new - Potential/sec_old)
```

If upgrading Magic from 20% to 25%:
```
Old Potential/sec = 140 / 10s = 14/sec
New Potential/sec = 145 / 10.5s = 13.8/sec  ← WORSE (DPS didn't keep up)
```

In this case, DON'T upgrade until DPS increases.

### 11.3 Optimal Path Calculator (Pseudocode)

```python
def should_upgrade_generator(current_state, generator, level):
    # Calculate new state
    new_state = simulate_upgrade(current_state, generator, level)
    
    # Check if we can still clear
    if new_state.T_clear > MAX_ACCEPTABLE_CLEAR_TIME:
        return False, "DPS too low"
    
    # Check efficiency
    if new_state.efficiency < current_state.efficiency:
        return False, "Efficiency loss"
    
    # Check recoup time
    recoup = generator.cost[level] / (new_state.potential_per_sec - current_state.potential_per_sec)
    if recoup > MAX_RECOUP_TIME:
        return False, f"Recoup time too long: {recoup}s"
    
    return True, f"Upgrade recommended. Recoup in {recoup}s"
```

---

## 12. UI Integration

### 12.1 Generator Panel

```
┌─────────────────────────────────────────────────────────────────┐
│ GENERATORS                                        [?] Help      │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ ◉ NORMAL PACKS (Always Active)                                 │
│   Base enemies • Base Potential                                 │
│                                                                 │
│ ◉ MAGIC PACKS ────────────────────────────── Lv. 4 (20%)       │
│   ████████░░ 20% conversion                                     │
│   +50% HP • +25% Count • 2x Potential                          │
│   [UPGRADE Lv.5 → 25%]  Cost: 19,531 Potential                 │
│   └─ +4.7% Potential/loop, +3.2% burden                        │
│                                                                 │
│ ◉ RARE PACKS ─────────────────────────────── Lv. 2 (6%)        │
│   ██░░░░░░░░ 6% conversion                                      │
│   +150% HP • +40% Count • 5x Potential                         │
│   [UPGRADE Lv.3 → 9%]  Cost: 45,000 Potential                  │
│   └─ +2.1% Potential/loop, +1.8% burden                        │
│                                                                 │
│ ○ ELITE PACKS ────────────────────────────── LOCKED            │
│   Unlock: Rare Lv.5, 10,000 loops                              │
│                                                                 │
│ ○ BOSS PACKS ─────────────────────────────── LOCKED            │
│   Unlock: Elite Lv.5, 100,000 loops                            │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│ AGGREGATE STATS                                                 │
│ Generator Burden (Ω): 1.21x HP    [▓▓▓▓▓▓░░░░]                │
│ Generator Reward (Ρ): 1.38x Pot   [▓▓▓▓▓▓▓░░░]                │
│ Net Efficiency (E):   1.14        [■ POSITIVE]                 │
└─────────────────────────────────────────────────────────────────┘
```

### 12.2 Tick Breakdown (With Generators)

```
┌─────────────────────────────────────────────────────────────────┐
│ TICK SPEED: 4.2s                                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ TICK COMPONENTS:                                                │
│ ├─ Traverse ─────────────────────────────────── 0.8s (19%)     │
│ ├─ Engage ───────────────────────────────────── 0.4s (10%)     │
│ ├─ Clear ────────────────────────────────────── 2.7s (64%)     │
│ │   └─ HP_eff: 12,100 (Base: 10,000 × Ω: 1.21)                 │
│ │   └─ DPS_applied: 4,481                                       │
│ └─ Recovery ─────────────────────────────────── 0.3s (7%)      │
│                                                                 │
│ POTENTIAL OUTPUT:                                               │
│ ├─ Base: ─────────────────────────────────────── 100           │
│ ├─ Generator Bonus: ─────────────────────────── +38            │
│ └─ Per Tick: ────────────────────────────────── 138            │
│                                                                 │
│ EFFICIENCY:                                                     │
│ └─ Potential/second: ────────────────────────── 32.9           │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## 13. Summary Formulas

### Core Tick Time
```
T_tick = D/V + T_engage + (HP_base × N × Ω) / DPS + T_recovery
```

### Generator Burden
```
Ω = Σ (P_tier × HP_mult_tier × Count_mult_tier)
```

### Generator Reward
```
Ρ = Σ (P_tier × Potential_mult_tier) + Σ (P_tier × Flat_tier) / P_base
```

### Potential Per Tick
```
X = P_base × Ρ
```

### Potential Per Second (Efficiency)
```
Potential/sec = X / T_tick = (P_base × Ρ × DPS) / (HP_base × N × Ω)
```

### Generator Efficiency Ratio
```
E = Ρ / Ω
```

### Decision Rule
```
Upgrade if: E_new > E_old AND T_clear_new < threshold AND T_recoup < acceptable
```
