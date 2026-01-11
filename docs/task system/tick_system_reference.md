# Tick System Implementation Reference
## Phase-by-Phase Implementation Guide

---

## Overview

The tick formula expands as players progress. Each phase unlocks new variables and mechanics.

**Core Principle:** Early phases are sequential. Later phases collapse into simultaneous actions.

```
Phase 0: T_tick = T_traverse + T_engage + T_clear + T_recovery
Phase 5+: Phases collapse via Ψ factors, approaching instant loops
```

---

## Variable Naming Convention

| Math Variable | Code Name | Player-Facing | Description |
|---------------|-----------|---------------|-------------|
| T_tick | tick_time | Loop Time | Total time for one loop |
| T_traverse | traverse_time | *(hidden)* | Time to reach pack |
| T_engage | engage_time | *(hidden)* | Time to start combat |
| T_clear | clear_time | *(hidden)* | Time to kill pack |
| T_recovery | recovery_time | *(hidden)* | Downtime between packs |
| DPS_raw | dps | Damage | Σ of all ability DPS |
| HP_base | enemy_health | Enemy Health | Per-enemy HP |
| N_enemies | pack_size | Pack Size | Enemies per pack |
| V_base | move_speed | Move Speed | Base movement speed |
| D_inter | pack_distance | *(hidden)* | Distance between packs |
| Ω | difficulty | Difficulty | Generator burden multiplier |
| Ρ | reward | Reward | Generator reward multiplier |
| X | potential_gain | +Potential | Potential earned per tick |
| P_base | base_potential | Base Potential | Base potential per tick |
| Ψ | collapse | *(hidden)* | Phase collapse factor (0-1) |
| P | power_index | Power | Unified power metric |

---

## Phase 0: Foundation
### Unlock: Game Start (0 XP)

**Formula:**
```
T_tick = T_traverse + T_engage + T_clear + T_recovery

T_traverse = D_inter / V_base
T_engage = T_windup
T_clear = (HP_base × N_enemies × Ω) / DPS_raw
T_recovery = Energy_Deficit / Energy_Regen (dynamic, from EnergyManager)
```

**Starting Constants:**
| Variable | Value | Notes |
|----------|-------|-------|
| D_inter | 100 | Distance between packs |
| V_base | 10 | Base move speed |
| T_windup | 0.5 | Cast/windup time |
| HP_base | 50 | From Generator 1 |
| N_enemies | 3 | From Generator 1 (Pack Size) |
| Ω | 1.0 | From Generator |
| Ρ | 1.0 | From Generator |
| P_base | 1 | Base potential per loop |

**DPS_raw:** Calculated from abilities. Phase 0 starts with Unarmed Strike (5 base damage × 1.2 attack speed = 6 DPS).

**T_recovery:** Dynamically calculated from EnergyManager based on energy capacity, regen, and drain.

**Target Metrics:**
- T_tick: ~35-40 seconds at start (improves with upgrades)
- Packs/minute: 1-2 initially

**Systems Required:**
- LoopManager (tick timer, potential tracking)
- Generator data structure
- Ability → DPS calculation
- Tick bar UI
- Generator UI
- Potential display

---

## Phase 1: Momentum
### Unlock: 5,000 XP

**Formula Changes:**
```
T_traverse = D_inter / V_effective

V_effective = V_base × M_move × (1 + S_skill × U_skill) × (1 + φ_momentum)
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| M_move | move_multiplier | Move Speed Bonus | Gear/passive multiplier |
| S_skill | skill_speed | *(per skill)* | Movement skill speed bonus |
| U_skill | skill_uptime | *(hidden)* | Skill uptime ratio (0-1) |
| φ_momentum | momentum | Momentum | Bonus from uninterrupted movement |

**New Formulas:**
```
U_skill = min(1, T_skill_duration / CD_skill)
φ_momentum = 0.1 × T_uninterrupted (cap: 0.3)
```

**Target Metrics:**
- T_tick: 8-15 seconds
- Packs/minute: 4-7
- ~40% faster than Phase 0

**Systems Required:**
- Movement skill system
- Skill cooldown tracking
- Momentum tracker
- Move speed stat aggregation

---

## Phase 2: Engagement
### Unlock: 25,000 XP

**Formula Changes:**
```
T_engage = T_windup × (1 - ε_precast) + T_position × (1 - θ_targeting)
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| ε_precast | precast | Precast | Ability to cast while moving (0-1) |
| θ_targeting | auto_target | Auto-Target | Auto-targeting efficiency (0-1) |
| σ_engage | engage_radius | Range | Engagement radius |
| T_position | position_time | *(hidden)* | Time to position for attack |

**New Formulas:**
```
ε_precast = min(1, (σ_engage × V_effective) / (T_windup × D_effective))
D_effective = D_inter - σ_engage
```

**Target Metrics:**
- T_tick: 5-10 seconds
- Packs/minute: 6-12
- Engagement reduced 50-70%

**Systems Required:**
- Skill range system
- Auto-targeting stat
- Precast calculation
- Engage radius per ability

---

## Phase 3: Devastation
### Unlock: 75,000 XP

**Formula Changes:**
```
T_clear = HP_effective / DPS_applied

DPS_applied = DPS_raw × η_aoe × η_hit × (1 + Γ_chain)
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| η_aoe | aoe_efficiency | AoE Coverage | AoE coverage ratio (0-1) |
| η_hit | hit_rate | Accuracy | Hit consistency |
| Γ_chain | chain_bonus | Chain Bonus | Explosion/chain multiplier |
| r_aoe | aoe_radius | AoE Radius | Area of effect radius |
| N_cap | target_cap | Max Targets | Target cap (if any) |

**New Formulas:**
```
η_aoe = min(N_enemies, N_cap) / N_enemies × min(1, π×r_aoe² / A_spread)
Γ_chain = γ_explosion × N_chainable + γ_corpse × (N_enemies - 1)
```

**Target Metrics:**
- T_tick: 3-6 seconds
- Packs/minute: 10-20
- AoE efficiency: 80-100%

**Systems Required:**
- AoE radius per ability
- Target cap system
- Chain/explosion mechanics
- Corpse explosion system (optional)
- Pack spread calculation

---

## Phase 4: Sustain
### Unlock: 175,000 XP

**Formula Changes:**
```
DPS_applied = DPS_raw × η_aoe × η_hit × η_uptime × (1 + Γ_chain)

T_recovery = max(T_cooldown_gate, T_resource_gate, T_sustain_gate)
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| η_uptime | uptime | Uptime | Skill uptime efficiency |
| R_cdr | cooldown_reduction | CDR | Cooldown reduction (0-0.8) |
| R_regen | resource_regen | Regen | Resource per second |
| R_consumption | resource_cost | Cost | Resource cost per cycle |
| HP_safe | safe_threshold | *(hidden)* | HP threshold for safe engage |

**New Formulas:**
```
η_uptime = min(1, R_generation / R_consumption) × (1 - T_locked / T_cycle)
T_cooldown_gate = max(CD_i × (1 - R_cdr) - T_combat) × (1 - U_i)
T_resource_gate = max(0, (C_loop - R_regen × T_combat) / R_regen)
T_sustain_gate = T_heal × max(0, 1 - HP_current / HP_safe)
```

**Target Metrics:**
- T_tick: 1.5-4 seconds
- Packs/minute: 15-40
- Recovery approaching 0

**Systems Required:**
- Resource system
- CDR stat aggregation
- Uptime tracking
- Health sustain calculation

---

## Phase 5: Collapse
### Unlock: 350,000 XP

**Formula Changes:**
```
T_tick = T_traverse + T_engage × (1 - Ψ_e) + T_clear × (1 - Ψ_c) + T_recovery × (1 - Ψ_r)
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| Ψ_e | collapse_engage | *(hidden)* | Engagement collapse (0-1) |
| Ψ_c | collapse_clear | *(hidden)* | Clear collapse (0-1) |
| Ψ_r | collapse_recovery | *(hidden)* | Recovery collapse (0-1) |
| P | power_index | Power | Unified power metric |
| λ_e | collapse_rate_engage | *(hidden)* | Engage collapse rate |
| λ_c | collapse_rate_clear | *(hidden)* | Clear collapse rate |
| λ_r | collapse_rate_recovery | *(hidden)* | Recovery collapse rate |

**New Formulas:**
```
Ψ_e = 1 - e^(-P × λ_e)
Ψ_c = 1 - e^(-P × λ_c)
Ψ_r = 1 - e^(-P × λ_r)

P = (DPS_applied / HP_effective)^0.4 × (V_effective / D_inter)^0.3 × (r_aoe / √A_spread)^0.3

λ_e = 0.15 × (1 + precast_mastery)
λ_c = 0.20 × (1 + chain_mastery)
λ_r = 0.25 × (1 + sustain_mastery)
```

**Target Metrics:**
- T_tick: 0.3-1.5 seconds
- Packs/minute: 40-200
- Power Index: 10-50

**Systems Required:**
- Power Index calculation
- Collapse factor calculation
- Collapse milestone rewards
- Phase collapse UI display

---

## Phase 6: Transcendence
### Unlock: 650,000 XP

**Formula Changes:**
```
R_effective = R_tick × Ω_multi × E_density × E_routing

R_tick = 1 / T_tick
```

**New Variables:**
| Variable | Code Name | Player-Facing | Description |
|----------|-----------|---------------|-------------|
| Ω_multi | loop_multiplier | Loop Multiplier | Packs per loop |
| β_pull | pull_factor | Pull | Pack attraction factor |
| N_simultaneous | packs_at_once | Multi-Pack | Packs engaged at once |
| E_density | density_efficiency | *(hidden)* | Map density efficiency |
| E_routing | routing_efficiency | *(hidden)* | Player routing efficiency |

**New Formulas:**
```
Ω_multi = 1 + (β_pull × N_simultaneous) + (Γ_chain × A_chain / A_pack)
D_inter_effective = D_inter × (1 - β_pull) / N_simultaneous
```

**Target Metrics:**
- Effective T_tick: 0.05-0.3 seconds
- Packs/minute: 200-1000+
- Loops/second: 3-20

**Systems Required:**
- Multi-pack engagement
- Pull/herding mechanics
- Map-wide chain reactions
- Transcendence tier rewards

---

## Generator Reference

Generators define enemy scaling. They are NOT upgraded with Potential.

**Generator 1: Normal Packs**
```
pack_type: NORMAL
pack_size: 8
enemy_health: 100
difficulty (Ω): 1.0
reward (Ρ): 1.0
```

**Generator 2: Magic Packs** (future)
```
pack_type: MAGIC
conversion_chance: 0% (upgradeable)
pack_size: +25% (10)
enemy_health: +50% (150)
difficulty (Ω): 1.5
reward (Ρ): 2.0
flat_bonus: +5
```

**Generator 3: Rare Packs** (future)
```
pack_type: RARE
conversion_chance: 0% (upgradeable)
pack_size: +40% (11)
enemy_health: +150% (250)
difficulty (Ω): 2.5
reward (Ρ): 5.0
flat_bonus: +25
```

**Generator 4: Elite Packs** (future)
```
pack_type: ELITE
conversion_chance: 0% (upgradeable)
pack_size: -50% (4)
enemy_health: +400% (500)
difficulty (Ω): 5.0
reward (Ρ): 15.0
flat_bonus: +100
```

**Generator 5: Boss Packs** (future)
```
pack_type: BOSS
conversion_chance: 0% (upgradeable)
pack_size: 1
enemy_health: +1000% (1100)
difficulty (Ω): 11.0
reward (Ρ): 50.0
flat_bonus: +500
```

---

## Formula Summary by Phase

**Phase 0:**
```
T_tick = D/V + T_windup + (HP × N × Ω) / DPS + T_cooldown
```

**Phase 1:**
```
T_tick = D/V_eff + T_windup + (HP × N × Ω) / DPS + T_cooldown
```

**Phase 2:**
```
T_tick = D_eff/V_eff + T_engage_eff + (HP × N × Ω) / DPS + T_cooldown
```

**Phase 3:**
```
T_tick = D_eff/V_eff + T_engage_eff + (HP × N × Ω) / DPS_applied + T_cooldown
```

**Phase 4:**
```
T_tick = D_eff/V_eff + T_engage_eff + (HP × N × Ω) / DPS_applied + T_recovery_eff
```

**Phase 5:**
```
T_tick = T_trav + T_eng×(1-Ψ_e) + T_clr×(1-Ψ_c) + T_rec×(1-Ψ_r)
```

**Phase 6:**
```
R_effective = (1/T_tick) × Ω_multi
```
