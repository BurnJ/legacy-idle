# Progression & Unlocks System
## Implementation Reference

---

## Core Progression Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           PLAYER PROGRESSION                                │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   LOOPS ──────┬──────▶ POTENTIAL ──────▶ TALENTS ──────▶ POWER (DPS, etc)  │
│               │        (Vertical)         (Stats)                           │
│               │                                                             │
│               ├──────▶ GOLD ───────────▶ GEAR CRAFTING (future)            │
│               │        (Lateral)                                            │
│               │                                                             │
│               └──────▶ TASKS ──────────▶ EXPERIENCE ──────▶ PHASE UNLOCKS  │
│                        (Objectives)      (Horizontal)       (New Systems)   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Currency Summary

| Currency | Type | Source | Sink | Persists |
|----------|------|--------|------|----------|
| **Potential** | Vertical | Loop completion (1 per loop) | Allocation to talents | Yes |
| **Experience** | Horizontal | Task completion | Phase unlocks | Yes |
| **Gold** | Lateral | Chest drops (proc-based) | Gear crafting (future) | Yes |

**Note:** Potential is allocated (not spent) to talents. Allocated Potential generates Progress over time (1 Progress/sec per Potential allocated). Allocations are 100% refundable.

---

## Phase Unlock Requirements

Phases unlock via cumulative Experience earned from completing Tasks.

| Phase | Name | XP Required | XP from Previous | Est. Hours |
|-------|------|-------------|------------------|------------|
| 0 | Foundation | 0 | — | 0 |
| 1 | Momentum | 5,000 | 5,000 | 3-4 |
| 2 | Engagement | 25,000 | 20,000 | 12-15 |
| 3 | Devastation | 75,000 | 50,000 | 35-40 |
| 4 | Sustain | 175,000 | 100,000 | 80-90 |
| 5 | Collapse | 350,000 | 175,000 | 150+ |
| 6 | Transcendence | 650,000 | 300,000 | 300+ |

---

## Implementation

### ProgressionManager Singleton

```gdscript
extends Node

signal experience_gained(amount: int, total: int)
signal phase_unlocked(phase: int, phase_name: String)
signal potential_gained(amount: int, total: int)

# Currencies
var total_experience: int = 0
var total_potential: int = 0
var total_gold: int = 0

# Current phase (0-6)
var current_phase: int = 0

# Phase thresholds
const PHASE_XP_REQUIREMENTS = {
    0: 0,
    1: 5000,
    2: 25000,
    3: 75000,
    4: 175000,
    5: 350000,
    6: 650000
}

const PHASE_NAMES = {
    0: "Foundation",
    1: "Momentum",
    2: "Engagement",
    3: "Devastation",
    4: "Sustain",
    5: "Collapse",
    6: "Transcendence"
}

func _ready():
    _load_progress()

# --- Experience (Horizontal) ---

func add_experience(amount: int):
    total_experience += amount
    emit_signal("experience_gained", amount, total_experience)
    _check_phase_unlocks()
    _save_progress()

func get_experience() -> int:
    return total_experience

func get_xp_to_next_phase() -> int:
    if current_phase >= 6:
        return 0
    return PHASE_XP_REQUIREMENTS[current_phase + 1] - total_experience

func get_xp_progress_to_next_phase() -> float:
    if current_phase >= 6:
        return 1.0
    var current_threshold = PHASE_XP_REQUIREMENTS[current_phase]
    var next_threshold = PHASE_XP_REQUIREMENTS[current_phase + 1]
    var xp_in_phase = total_experience - current_threshold
    var xp_needed = next_threshold - current_threshold
    return float(xp_in_phase) / float(xp_needed)

func _check_phase_unlocks():
    while current_phase < 6:
        var next_phase = current_phase + 1
        if total_experience >= PHASE_XP_REQUIREMENTS[next_phase]:
            current_phase = next_phase
            emit_signal("phase_unlocked", current_phase, PHASE_NAMES[current_phase])
            _on_phase_unlocked(current_phase)
        else:
            break

func _on_phase_unlocked(phase: int):
    # Hook for phase-specific unlock logic
    match phase:
        1:
            # Unlock movement skills, momentum system
            pass
        2:
            # Unlock precast, auto-targeting
            pass
        3:
            # Unlock AoE scaling, chain reactions
            pass
        4:
            # Unlock sustain mechanics, CDR
            pass
        5:
            # Unlock phase collapse system
            pass
        6:
            # Unlock transcendence, multi-pack
            pass

# --- Potential (Vertical) ---

func add_potential(amount: int):
    total_potential += amount
    emit_signal("potential_gained", amount, total_potential)
    _save_progress()

func get_potential() -> int:
    return total_potential

func spend_potential(amount: int) -> bool:
    if total_potential >= amount:
        total_potential -= amount
        _save_progress()
        return true
    return false

# --- Gold (Lateral) ---

func add_gold(amount: int):
    total_gold += amount
    _save_progress()

func get_gold() -> int:
    return total_gold

func spend_gold(amount: int) -> bool:
    if total_gold >= amount:
        total_gold -= amount
        _save_progress()
        return true
    return false

# --- Phase Queries ---

func get_current_phase() -> int:
    return current_phase

func get_phase_name(phase: int = -1) -> String:
    if phase == -1:
        phase = current_phase
    return PHASE_NAMES.get(phase, "Unknown")

func is_phase_unlocked(phase: int) -> bool:
    return current_phase >= phase

# --- Persistence ---

func _save_progress():
    var save_data = {
        "total_experience": total_experience,
        "total_potential": total_potential,
        "total_gold": total_gold,
        "current_phase": current_phase
    }
    # Save to file or cloud
    # SaveManager.save("progression", save_data)

func _load_progress():
    # Load from file or cloud
    # var save_data = SaveManager.load("progression")
    pass
```

---

## Phase Unlock UI

### Unlock Notification

```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│                    ✨ PHASE UNLOCKED ✨                         │
│                                                                 │
│                 ═══ PHASE 1: MOMENTUM ═══                       │
│                    "The Rush Begins"                            │
│                                                                 │
│   NEW SYSTEMS:                                                  │
│   • Movement Skills                                             │
│   • Speed Stacking                                              │
│   • Momentum Bonus                                              │
│                                                                 │
│   Your loop formula has evolved!                                │
│                                                                 │
│                      [CONTINUE]                                 │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### Phase Progress Bar (HUD)

```
┌──────────────────────────────────────────────┐
│ PHASE 0: Foundation                          │
│ ████████████░░░░░░░░░░░░░░░░░░ 2,847 / 5,000 │
│ Next: Phase 1 - Momentum                     │
└──────────────────────────────────────────────┘
```

---

## What Each Phase Unlocks

### Phase 0: Foundation (Start)
**Systems Active:**
- Basic tick loop: `T_tick = T_traverse + T_engage + T_clear + T_recovery`
- Generator 1: Normal Packs (HP 50, Pack Size 3)
- Unarmed Strike ability (5 damage × 1.2 speed = 6 DPS)
- Potential currency (1 per loop, allocation-based progression)
- Energy system (capacity 30, regen 2/sec)
- Task system (9 task types)
- Experience currency

**Player Can:**
- Complete loops
- Earn Potential (1 per loop)
- Allocate Potential to talents (generates Progress over time)
- Level Talents via Progress accumulation
- Complete Tasks
- Earn Experience

---

### Phase 1: Momentum (5,000 XP)
**New Systems:**
- Movement Skills (Dash, etc.)
- Move Speed multiplier stacking
- Momentum bonus (uninterrupted movement)
- Skill Uptime tracking

**Formula Change:**
```
T_traverse = D_inter / V_effective
V_effective = V_base × M_move × (1 + S_skill × U_skill) × (1 + momentum)
```

**New Talents Unlocked:**
- Movement skill tree
- Move speed passives

**New Tasks Unlocked (examples):**
- Use movement skills X times
- Maintain momentum for X seconds
- Reach X move speed

---

### Phase 2: Engagement (25,000 XP)
**New Systems:**
- Precast window (cast while approaching)
- Auto-targeting
- Engagement radius scaling

**Formula Change:**
```
T_engage = T_windup × (1 - ε_precast) + T_position × (1 - θ_targeting)
```

**New Talents Unlocked:**
- Skill range passives
- Cast speed improvements
- Auto-target efficiency

**New Tasks Unlocked (examples):**
- Achieve X% precast efficiency
- Kill enemies from X range
- Reach X auto-target rating

---

### Phase 3: Devastation (75,000 XP)
**New Systems:**
- AoE radius scaling
- Target caps
- Chain reactions / explosions
- Corpse effects

**Formula Change:**
```
DPS_applied = DPS_raw × η_aoe × η_hit × (1 + Γ_chain)
```

**New Talents Unlocked:**
- AoE skills
- Chain/explosion passives
- AoE radius increases

**New Tasks Unlocked (examples):**
- Kill X enemies with chain reactions
- Achieve X% AoE coverage
- Hit X enemies with single ability

---

### Phase 4: Sustain (175,000 XP)
**New Systems:**
- Resource generation/consumption
- Cooldown reduction
- Uptime optimization
- Health sustain mechanics

**Formula Change:**
```
DPS_applied = DPS_raw × η_aoe × η_hit × η_uptime × (1 + Γ_chain)
T_recovery = max(T_cooldown_gate, T_resource_gate, T_sustain_gate)
```

**New Talents Unlocked:**
- Resource regeneration
- CDR passives
- Leech/sustain

**New Tasks Unlocked (examples):**
- Achieve X% uptime
- Reach X CDR
- Sustain for X loops without stopping

---

### Phase 5: Collapse (350,000 XP)
**New Systems:**
- Phase Collapse (Ψ factors)
- Power Index tracking
- Collapse milestone rewards

**Formula Change:**
```
T_tick = T_traverse + T_engage×(1-Ψ_e) + T_clear×(1-Ψ_c) + T_recovery×(1-Ψ_r)
Ψ = 1 - e^(-P × λ)
```

**New Talents Unlocked:**
- Collapse rate improvements
- Power Index multipliers

**New Tasks Unlocked (examples):**
- Reach Power Index X
- Achieve X% engage collapse
- Achieve X% clear collapse

---

### Phase 6: Transcendence (650,000 XP)
**New Systems:**
- Multi-pack engagement
- Pack pulling/herding
- Loop multiplication
- Map-wide chain reactions

**Formula Change:**
```
R_effective = (1/T_tick) × Ω_multi
Ω_multi = 1 + (β_pull × N_simultaneous) + (Γ_chain × A_chain / A_pack)
```

**New Talents Unlocked:**
- Pull radius
- Multi-pack handling
- Chain area expansion

**New Tasks Unlocked (examples):**
- Clear X packs simultaneously
- Achieve X loop multiplier
- Clear map in X seconds

---

## Integration Points

### LoopManager → ProgressionManager
```gdscript
# On loop complete
func _on_loop_completed():
    var potential_gain = GeneratorManager.calculate_potential()
    ProgressionManager.add_potential(potential_gain)
    TaskManager.on_loop_completed()
    TaskManager.on_potential_earned(potential_gain)
```

### TaskManager → ProgressionManager
```gdscript
# On task complete
func _complete_task(task: Task):
    ProgressionManager.add_experience(task.xp_reward)
    # ... rest of completion logic
```

### ProgressionManager → Systems
```gdscript
# On phase unlock
func _on_phase_unlocked(phase: int):
    TickFormulaManager.set_phase(phase)
    TalentManager.unlock_phase_talents(phase)
    TaskManager.unlock_phase_tasks(phase)
    UIManager.show_phase_unlock(phase)
```

---

## Data Flow Summary

```
LOOP COMPLETE
     │
     ├──▶ +Potential ──▶ ProgressionManager.add_potential()
     │                          │
     │                          └──▶ Available for Talents
     │
     ├──▶ +Gold (future) ──▶ ProgressionManager.add_gold()
     │
     ├──▶ Task Progress ──▶ TaskManager.on_loop_completed()
     │                             │
     │                             └──▶ Task Complete?
     │                                      │
     │                                      └──▶ +Experience ──▶ ProgressionManager.add_experience()
     │                                                                   │
     │                                                                   └──▶ Phase Unlock?
     │                                                                              │
     │                                                                              └──▶ New Systems!
     │
     └──▶ +Enemies Killed ──▶ TaskManager.on_enemies_killed(pack_size)
```

---

## Save Data Structure

```gdscript
var save_data = {
    # Currencies
    "total_experience": int,
    "total_potential": int,
    "total_gold": int,
    
    # Progression
    "current_phase": int,
    
    # Task tracking (from TaskManager)
    "task_progress": {
        "total_loops": int,
        "total_kills": int,
        "total_chests": int,
        "total_shrines": int,
        "total_ability_uses": int,
        "best_dps": float,
        "best_loop_time": float,
        # ... etc
    },
    
    "completed_tasks": Array[TaskID],
    "active_task_tiers": Dictionary,  # TaskType -> current tier
    
    # Daily tracking
    "last_login_date": String,
    "daily_loops": int,
    "daily_potential": int,
    "login_streak": int,
}
```
