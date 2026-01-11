# Energy System Implementation
## T_recovery Overhaul

---

## Overview

T_recovery is no longer a static constant. It represents **ability downtime**—moments during combat when your abilities stopped casting because you ran out of energy.

```
T_recovery = 0   →  100% ability uptime (no downtime)
T_recovery > 0   →  Abilities paused mid-fight (ran out of energy)
```

---

## Core Concept

```
┌─────────────────────────────────────────────────────────────────┐
│                        LOOP PHASES                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ T_traverse:  Moving to pack. Energy recharges to FULL.          │
│ T_engage:    Winding up. Energy at capacity. Ready to go.       │
│ T_clear:     Abilities auto-casting. Draining energy.           │
│              Regen working, but may not keep up.                │
│              If energy hits 0 → abilities pause → downtime.     │
│ T_recovery:  SUM of all downtime that occurred during clear.    │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

**Key Insight:** Energy fully recharges during traverse. The question is: can you sustain through the entire clear phase?

---

## Formula

### Energy Available During Clear

```
Energy_Available = Energy_Capacity + (Energy_Regen × T_clear)
```

This is your total energy budget:
- You START the fight at full capacity
- You GAIN regen throughout the fight

### Energy Needed During Clear

```
Total_Drain = Σ (ability.drain for all AUTO-CAST ENABLED abilities)
Energy_Needed = Total_Drain × T_clear
```

### T_recovery Calculation

```
IF Energy_Available >= Energy_Needed:
    T_recovery = 0
ELSE:
    Energy_Deficit = Energy_Needed - Energy_Available
    T_recovery = Energy_Deficit / Energy_Regen
```

### Sustain Threshold (Shortcut)

```
IF Energy_Regen >= Total_Drain:
    T_recovery = 0  (always, regardless of capacity)
```

When regen matches or exceeds drain, you have infinite sustain.

---

## Starting Values

| Variable | Base Value | Player-Facing Name |
|----------|------------|-------------------|
| Energy_Capacity | 30 | Energy |
| Energy_Regen | 2/sec | Energy Regen |
| Unarmed_Strike_Drain | 5/sec | (shown in ability) |

### Starting T_recovery Calculation

```
Given:
  T_clear = 25s (with DPS 6, HP 50, pack size 3)
  Energy_Capacity = 30
  Energy_Regen = 2/sec
  Total_Drain = 5/sec (Unarmed Strike only)

Energy_Available = 30 + (2 × 25) = 80
Energy_Needed = 5 × 25 = 125
Energy_Deficit = 125 - 80 = 45
T_recovery = 45 / 2 = 22.5s
```

**Note:** Players start in a deficit state but can work toward sustain through upgrades.

### Tuning Reference

Current starting values use the "Hard" tier for a balanced first hour:

| Tuning | Capacity | Regen | Drain | T_recovery (25s clear) |
|--------|----------|-------|-------|------------------------|
| Hard | 30 | 2 | 5 | 22.5s |
| Medium | 40 | 3 | 5 | 8.3s |
| Gentle | 50 | 4 | 5 | 0s (sustained) |

Current setting: **Hard** (Capacity 30, Regen 2).

---

## Data Structures

### EnergyManager Singleton

```gdscript
extends Node

signal energy_changed(current: float, maximum: float)
signal sustain_changed(is_sustained: bool)

# Base stats (modified by talents)
var base_capacity: float = 30.0
var base_regen: float = 2.0

# Bonus stats (from talents, gear, shrines)
var bonus_capacity: float = 0.0
var bonus_regen_flat: float = 0.0
var bonus_regen_percent: float = 0.0  # Multiplicative (stored as decimal, e.g., 0.25 = 25%)

# Current state
var current_energy: float = 0.0

func _ready():
    current_energy = get_max_capacity()

# --- Getters ---

func get_max_capacity() -> float:
    return base_capacity + bonus_capacity

func get_regen_rate() -> float:
    return (base_regen + bonus_regen_flat) * (1.0 + bonus_regen_percent)

func get_total_drain() -> float:
    return AbilityManager.get_total_drain()

func is_sustained() -> bool:
    return get_regen_rate() >= get_total_drain()

# --- T_recovery Calculation ---

func calculate_t_recovery(t_clear: float) -> float:
    var capacity = get_max_capacity()
    var regen = get_regen_rate()
    var drain = get_total_drain()
    
    # Shortcut: if regen >= drain, always sustained
    if regen >= drain:
        return 0.0
    
    var energy_available = capacity + (regen * t_clear)
    var energy_needed = drain * t_clear
    
    if energy_available >= energy_needed:
        return 0.0
    
    var deficit = energy_needed - energy_available
    return deficit / regen

# --- Runtime Energy Simulation (for UI) ---

func reset_to_full():
    current_energy = get_max_capacity()
    emit_signal("energy_changed", current_energy, get_max_capacity())

func simulate_tick(delta: float):
    var drain = get_total_drain()
    var regen = get_regen_rate()
    var net = regen - drain
    
    current_energy = clamp(current_energy + (net * delta), 0.0, get_max_capacity())
    emit_signal("energy_changed", current_energy, get_max_capacity())

# --- Stat Modification ---

func add_bonus_capacity(amount: float):
    bonus_capacity += amount
    emit_signal("energy_changed", current_energy, get_max_capacity())

func add_bonus_regen_flat(amount: float):
    bonus_regen_flat += amount
    _check_sustain_change()

func add_bonus_regen_percent(amount: float):
    bonus_regen_percent += amount
    _check_sustain_change()

func _check_sustain_change():
    emit_signal("sustain_changed", is_sustained())
```

---

### Ability Data Structure

```gdscript
class_name Ability
extends Talent

var id: String
var name: String
var icon: String  # Text placeholder like "[A1]"

# Damage
var base_damage: float = 5.0
var attack_speed: float = 1.2  # Attacks per second

# Energy
var energy_drain: float = 5.0  # Energy per second while active

# State
var is_unlocked: bool = false
var is_auto_cast_enabled: bool = false

# Calculated
func get_dps() -> float:
    return base_damage * attack_speed  # 5 × 1.2 = 6 DPS

func get_drain() -> float:
    if is_auto_cast_enabled:
        return energy_drain
    return 0.0
```

---

### AbilityManager Singleton

```gdscript
extends Node

signal ability_unlocked(ability: Ability)
signal ability_toggled(ability: Ability, enabled: bool)
signal total_dps_changed(dps: float)
signal total_drain_changed(drain: float)

var abilities: Dictionary = {}  # id -> Ability

func _ready():
    _initialize_abilities()

func _initialize_abilities():
    # Unarmed Strike - always unlocked, always enabled
    var unarmed = Ability.new()
    unarmed.id = "unarmed_strike"
    unarmed.name = "Unarmed Strike"
    unarmed.base_damage = 5.0
    unarmed.attack_speed = 1.2  # 1.2 attacks/sec = 6 DPS
    unarmed.energy_drain = 5.0
    unarmed.is_unlocked = true
    unarmed.is_auto_cast_enabled = true
    abilities[unarmed.id] = unarmed
    
    # Future abilities (locked)
    # Add more here as needed

func get_total_dps() -> float:
    var total = 0.0
    for ability in abilities.values():
        if ability.is_auto_cast_enabled:
            total += ability.get_dps()
    return total

func get_total_drain() -> float:
    var total = 0.0
    for ability in abilities.values():
        if ability.is_auto_cast_enabled:
            total += ability.get_drain()
    return total

func get_active_ability_count() -> int:
    var count = 0
    for ability in abilities.values():
        if ability.is_auto_cast_enabled:
            count += 1
    return count

func toggle_auto_cast(ability_id: String, enabled: bool):
    if abilities.has(ability_id):
        var ability = abilities[ability_id]
        ability.is_auto_cast_enabled = enabled
        emit_signal("ability_toggled", ability, enabled)
        emit_signal("total_dps_changed", get_total_dps())
        emit_signal("total_drain_changed", get_total_drain())

func unlock_ability(ability_id: String):
    if abilities.has(ability_id):
        var ability = abilities[ability_id]
        ability.is_unlocked = true
        emit_signal("ability_unlocked", ability)
```

---

### LoopManager Integration

```gdscript
extends Node

# ... existing code ...

func calculate_t_recovery() -> float:
    var t_clear = calculate_t_clear()
    return EnergyManager.calculate_t_recovery(t_clear)

func calculate_t_tick() -> float:
    var t_traverse = calculate_t_traverse()
    var t_engage = calculate_t_engage()
    var t_clear = calculate_t_clear()
    var t_recovery = EnergyManager.calculate_t_recovery(t_clear)
    
    return t_traverse + t_engage + t_clear + t_recovery

func calculate_t_clear() -> float:
    var hp = GeneratorManager.get_enemy_health()
    var n = GeneratorManager.get_pack_size()
    var omega = GeneratorManager.get_difficulty()
    var dps = AbilityManager.get_total_dps()
    
    if dps <= 0:
        return INF
    
    return (hp * n * omega) / dps

# Called when loop completes traverse phase
func _on_traverse_complete():
    EnergyManager.reset_to_full()

# Called each frame during clear phase (for UI animation)
func _process_clear_phase(delta: float):
    EnergyManager.simulate_tick(delta)
```

---

## Talents (Energy-Related)

```gdscript
const ENERGY_TALENTS = {
    "energy_flow": {
        "name": "Energy Flow",
        "description": "+{0} Energy Regen/sec",
        "effect_per_level": 0.5,
        "max_level": 20,
        "cost_base": 50,
        "cost_growth": 1.5,
        "apply": func(level): EnergyManager.add_bonus_regen(level * 0.5)
    },
    "inner_reserve": {
        "name": "Inner Reserve",
        "description": "+{0} Energy Capacity",
        "effect_per_level": 5.0,
        "max_level": 20,
        "cost_base": 40,
        "cost_growth": 1.4,
        "apply": func(level): EnergyManager.add_bonus_capacity(level * 5.0)
    },
    "efficiency": {
        "name": "Efficiency",
        "description": "-{0}% Ability Energy Drain",
        "effect_per_level": 3.0,
        "max_level": 15,
        "cost_base": 75,
        "cost_growth": 1.6,
        "apply": func(level): AbilityManager.add_drain_reduction(level * 0.03)
    },
    "meditation": {
        "name": "Meditation",
        "description": "+{0}% Energy Regen",
        "effect_per_level": 5.0,
        "max_level": 20,
        "cost_base": 60,
        "cost_growth": 1.5,
        "apply": func(level): EnergyManager.add_bonus_regen_percent(level * 0.05)
    }
}
```

---

## Progression Examples

### Early Game (No Investment)

```
Capacity: 30, Regen: 2/sec, Drain: 5/sec
T_clear: 60s

Energy_Available = 30 + (2 × 60) = 150
Energy_Needed = 5 × 60 = 300
Deficit = 150
T_recovery = 150 / 2 = 75s
```

### Mid Game (Some Investment)

```
Capacity: 60 (+30), Regen: 5/sec (+3), Drain: 5/sec
T_clear: 40s (improved DPS)

Energy_Available = 60 + (5 × 40) = 260
Energy_Needed = 5 × 40 = 200
Deficit = 0
T_recovery = 0s ← Sustained!
```

### Mid Game (Added Second Ability)

```
Capacity: 60, Regen: 5/sec, Drain: 12/sec (added Fireball at 7 drain)
T_clear: 25s (more DPS)

Energy_Available = 60 + (5 × 25) = 185
Energy_Needed = 12 × 25 = 300
Deficit = 115
T_recovery = 115 / 5 = 23s ← Burden returns!
```

### Late Phase 0 (Optimized)

```
Capacity: 100, Regen: 12/sec, Drain: 12/sec
T_clear: 15s

Regen >= Drain → T_recovery = 0s (always)
```

---

## UI Components

### Energy Bar (Always Visible)

```
┌─────────────────────────────────┐
│ ⚡ ENERGY                       │
│ ████████████░░░░░░ 24 / 30     │
│ Regen: +2.0/sec | Drain: 5/sec │
└─────────────────────────────────┘
```

**States:**

Sustaining (Regen >= Drain):
```
│ ████████████████████ 30 / 30   │
│ ✓ SUSTAINED (+2.0 net/sec)     │
```

Depleting (Regen < Drain):
```
│ ████████░░░░░░░░░░░ 12 / 30    │
│ ⚠️ DEPLETING (-3.0 net/sec)    │
```

Empty (Out of Energy):
```
│ ░░░░░░░░░░░░░░░░░░░ 0 / 30     │
│ ⛔ RECHARGING...               │
```

### Energy Bar Animation

During T_traverse:
- Bar fills to full (fast regen animation)

During T_clear:
- Bar drains based on net rate
- If hits 0, show "RECHARGING" pulse
- Refills partially, drains again (visualizes the downtime)

During T_recovery:
- Show recovery text: "Recovering... 12.4s"

---

### Ability Panel

```
┌─────────────────────────────────────────────────────────────────┐
│ ABILITIES                                                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ ┌─────────────────────────────────────────┐                    │
│ │ 👊 UNARMED STRIKE          [AUTO: ON]  │                    │
│ │ DPS: 50                                 │                    │
│ │ Drain: 5/sec                            │                    │
│ └─────────────────────────────────────────┘                    │
│                                                                 │
│ ┌─────────────────────────────────────────┐                    │
│ │ 🔥 FIREBALL                [AUTO: OFF] │                    │
│ │ DPS: 35                                 │                    │
│ │ Drain: 7/sec                            │                    │
│ │                                         │                    │
│ │ ⚠️ Enabling adds +14.2s T_recovery      │                    │
│ └─────────────────────────────────────────┘                    │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│ SUMMARY                                                         │
│ Total DPS:   50         │  Total Drain:  5/sec                 │
│ Energy:      2/sec regen │  Net:         -3/sec ⚠️              │
│                                                                 │
│ T_recovery:  75s        │  Status: DEFICIT                     │
│ To Sustain:  Need +3 Regen OR +150 Capacity                    │
└─────────────────────────────────────────────────────────────────┘
```

---

### Ability Toggle Confirmation (Optional)

When enabling an ability that causes deficit:

```
┌─────────────────────────────────────────────────────────────────┐
│                    ENABLE FIREBALL?                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ BENEFIT                        BURDEN                          │
│ ───────                        ──────                          │
│ +35 DPS                        +7 Energy Drain                 │
│ -8.2s T_clear                  +14.2s T_recovery               │
│                                                                 │
│ NET EFFECT: +6.0s Loop Time (slower until sustained)           │
│                                                                 │
│ TO OVERCOME BURDEN:                                            │
│   • +7 Energy Regen, OR                                        │
│   • +85 Energy Capacity (with current T_clear)                 │
│                                                                 │
│           [ENABLE ANYWAY]         [CANCEL]                     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

### Loop Formula Display Update

```
┌─────────────────────────────────────────────────────────────────┐
│ LOOP TICK FORMULA                                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ T_tick = T_traverse + T_engage + T_clear + T_recovery          │
│                                                                 │
│ T_traverse = D_inter / V_base = 100 / 10             10.00s    │
│ T_engage   = T_windup = 15.0                         15.00s    │
│ T_clear    = (HP × N × Ω) / DPS = (100×8×1) / 50     16.00s    │
│ T_recovery = Energy_Deficit / Regen = 220 / 2       110.00s    │
│                                                                 │
│ T_tick = 151.00s                                               │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│ ENERGY BREAKDOWN                                                │
│ Capacity:    30        Energy Needed:   80 (5 × 16s)           │
│ Regen:       2/sec     Energy Available: 62 (30 + 2×16)        │
│ Drain:       5/sec     Deficit:         18                     │
│                                                                 │
│ ⚠️ Not sustained. Invest in Regen or Capacity.                  │
└─────────────────────────────────────────────────────────────────┘
```

When sustained:

```
├─────────────────────────────────────────────────────────────────┤
│ ENERGY BREAKDOWN                                                │
│ Capacity:    100       Energy Needed:   80 (5 × 16s)           │
│ Regen:       5/sec     Energy Available: 180 (100 + 5×16)      │
│ Drain:       5/sec     Deficit:         0                      │
│                                                                 │
│ ✓ SUSTAINED. 100% ability uptime.                              │
└─────────────────────────────────────────────────────────────────┘
```

---

## Tasks (Energy-Related)

Add to task_data.gd:

```gdscript
const ENERGY_REGEN_TIERS = [
    { "tier": 1, "requirement": 3, "xp": 50 },
    { "tier": 2, "requirement": 5, "xp": 100 },
    { "tier": 3, "requirement": 8, "xp": 200 },
    { "tier": 4, "requirement": 12, "xp": 400 },
    { "tier": 5, "requirement": 18, "xp": 800 },
    { "tier": 6, "requirement": 25, "xp": 1500 },
]

const ENERGY_CAPACITY_TIERS = [
    { "tier": 1, "requirement": 40, "xp": 50 },
    { "tier": 2, "requirement": 60, "xp": 100 },
    { "tier": 3, "requirement": 100, "xp": 200 },
    { "tier": 4, "requirement": 150, "xp": 400 },
    { "tier": 5, "requirement": 250, "xp": 800 },
    { "tier": 6, "requirement": 400, "xp": 1500 },
]

const T_RECOVERY_REDUCTION_TIERS = [
    { "tier": 1, "requirement": 60.0, "xp": 75 },    # ≤ 60s
    { "tier": 2, "requirement": 45.0, "xp": 150 },
    { "tier": 3, "requirement": 30.0, "xp": 300 },
    { "tier": 4, "requirement": 15.0, "xp": 600 },
    { "tier": 5, "requirement": 5.0, "xp": 1200 },
    { "tier": 6, "requirement": 0.0, "xp": 2500 },   # Perfect sustain!
]

const ABILITIES_SUSTAINED_TIERS = [
    { "tier": 1, "requirement": 1, "xp": 100 },     # Sustain 1 ability
    { "tier": 2, "requirement": 2, "xp": 300 },
    { "tier": 3, "requirement": 3, "xp": 700 },
    { "tier": 4, "requirement": 4, "xp": 1500 },
    { "tier": 5, "requirement": 5, "xp": 3000 },
]
```

---

## Shrine Integration

Energy-related shrines modify EnergyManager:

```gdscript
# Shrine of Renewal: +50% Energy Regen
func apply_shrine_renewal(doubled: bool):
    var bonus = 0.5 if not doubled else 1.0
    EnergyManager.add_bonus_regen_percent(bonus)

# Shrine of Endurance: +50 Energy Capacity
func apply_shrine_endurance(doubled: bool):
    var bonus = 50.0 if not doubled else 100.0
    EnergyManager.add_bonus_capacity(bonus)

# Shrine of Infinity: T_recovery = 0
func apply_shrine_infinity(doubled: bool):
    EnergyManager.set_infinite_sustain(true)

# Shrine of Efficiency: -25% Ability Drain
func apply_shrine_efficiency(doubled: bool):
    var bonus = 0.25 if not doubled else 0.50
    AbilityManager.add_drain_reduction(bonus)
```

---

## Summary Checklist

### Singletons
- [ ] EnergyManager (capacity, regen, current energy, T_recovery calc)
- [ ] AbilityManager (abilities, drain, DPS, auto-cast toggles)

### Data
- [ ] Ability class with drain property
- [ ] Unarmed Strike: 50 DPS, 5 drain
- [ ] Energy talents (Flow, Reserve, Efficiency, Meditation)
- [ ] Energy-related tasks

### Formulas
- [ ] T_recovery = Energy_Deficit / Energy_Regen
- [ ] Energy_Available = Capacity + (Regen × T_clear)
- [ ] Energy_Needed = Total_Drain × T_clear
- [ ] Sustain check: Regen >= Drain → T_recovery = 0

### UI
- [ ] Energy bar (fill/drain animation)
- [ ] Sustain status indicator
- [ ] Ability panel with drain display
- [ ] Auto-cast toggle with burden preview
- [ ] Loop formula breakdown showing energy math
- [ ] "To Sustain" helper text

### Integration
- [ ] LoopManager pulls T_recovery from EnergyManager
- [ ] Energy resets to full at start of each loop (after traverse)
- [ ] Shrine buffs modify energy stats
- [ ] Talents modify energy stats

---

## Recommended Starting Values

For a balanced first-hour experience:

| Variable | Value |
|----------|-------|
| Energy Capacity | 30 |
| Energy Regen | 2/sec |
| Unarmed Strike Drain | 5/sec |

This gives T_recovery ≈ 75s with a 60s T_clear, making energy investment feel urgent but not brutal.
