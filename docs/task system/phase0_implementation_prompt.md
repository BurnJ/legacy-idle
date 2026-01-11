# Phase 0 Implementation Prompt for Claude Code

Imporant: Use context to ignore anything that is already implemented. If you find any contradictions to what we have already made, please ask before making the change. Addtional features to menu 2 is fine without permission. ALSO PLEASE IGNORE ANY UI/ANIMATION REQUEST THAT DOES NOT MATCH THE STYLE OF A BLACK/WHITE browser game

## Reference Documents (read in order)
1. `progression_unlocks.md` - Overall architecture
2. `tick_system_reference.md` - Phase 0 formula
3. `generator_tick_system.md` - Generator 1 values
4. `task_system.md` - Task system

---

## CORE SYSTEMS TO IMPLEMENT

### 1. ProgressionManager Singleton
- Tracks: Experience (int), Potential (int), Gold (int), current_phase (int)
- Signals: experience_gained, potential_gained, phase_unlocked
- Phase unlock thresholds from progression_unlocks.md

### 2. LoopManager / GameManager
- Tick timer that counts up to T_tick, then resets
- Calculates T_tick from formula (using LoopSystem class)
- Emits signal on loop completion
- Awards Potential via ProgressionManager
- Currently implemented in GameManager node

### 3. Generator Data
- Stores Generator 1 (Normal Packs) data in generator_g1.gd
- Provides: pack_size (3), enemy_health (50), difficulty (1.0), reward (1.0)
- Calculates potential_per_loop = base_potential × reward = 1

### 4. TaskManager Singleton
- Stores all task definitions from task_system.md
- Tracks progress for each task type
- Auto-advances to next tier on completion
- Awards XP via ProgressionManager on completion

### 5. AbilityManager Singleton
- Stores active abilities (start with Unarmed Strike only)
- Each ability has: base_damage (5), attack_speed (1.2), calculated dps (6)
- Total DPS = Σ(ability.get_dps() for all auto-cast enabled abilities)
- Manages energy drain per ability (5/sec for Unarmed Strike)

---

## TICK FORMULA (Phase 0)

```
T_tick = T_traverse + T_engage + T_clear + T_recovery

T_traverse = pack_distance / move_speed = 100 / 10 = 10.0s
T_engage = windup_time = 0.5s
T_clear = (enemy_health × pack_size × difficulty) / dps
T_recovery = dynamic (from EnergyManager based on energy sustain)
```

### Generator 1 Values
- pack_size = 3
- enemy_health = 50
- difficulty (Ω) = 1.0
- reward (Ρ) = 1.0
- base_potential = 1

### Unarmed Strike (Starting Ability) [Store this in menu 3 for now]
- base_damage = 5
- attack_speed = 1.2 (attacks per second)
- dps = 6
- energy_drain = 5/sec

### Starting T_tick Calculation
```
T_traverse = 10.0s
T_engage = 0.5s
T_clear = (50 × 3 × 1.0) / 6 = 25.0s
T_recovery = ~22.5s (dynamic, based on energy deficit)
T_tick ≈ 58s at start
```

---

## UI DESIGN DIRECTION
## MENU 2: TASKS PANEL

When player opens Menu 2, show vertically stacked task list.

### Task List Layout
```
┌─────────────────────────────────────────────────────────────────┐
│ TASKS                                              [Filter ▼]   │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ ⚔️ SLAYER I                                         20 XP   │ │
│ │ Kill 50 enemies                                             │ │
│ │ ████████████████████████░░░░░░░░░░░░░░ 38 / 50             │ │
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 🔄 LOOP VETERAN I                                    5 XP   │ │
│ │ Complete 1 loop                                    ✓ DONE   │ │
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 🔄 LOOP VETERAN II                                  20 XP   │ │
│ │ Complete 5 loops                                            │ │
│ │ ████████░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ 2 / 5               │ │
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ ⚡ SPEED DEMON I                                    25 XP   │ │
│ │ Achieve loop time ≤ 20.0s                                   │ │
│ │ Best: 58.0s                              ░░░░░░░░░░░░░░░░░░ │ │
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 💰 TREASURE HUNTER I                                20 XP   │ │
│ │ Earn 50 gold                                                │ │
│ │ ░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ 0 / 50              │ │
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│                        [Scroll for more]                        │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### Task Entry States

**In Progress:**
```
┌─────────────────────────────────────────────────────────────────┐
│ ⚔️ SLAYER I                                            20 XP   │
│ Kill 50 enemies                                                │
│ ████████████████████████░░░░░░░░░░░░░░ 38 / 50                │
└─────────────────────────────────────────────────────────────────┘
```

**Just Completed (brief celebration state):**
```
┌─────────────────────────────────────────────────────────────────┐
│ ✨ SLAYER I                                    ✓ +20 XP        │
│ Kill 50 enemies                                     COMPLETE!  │
│ ████████████████████████████████████████ 50 / 50              │
└─────────────────────────────────────────────────────────────────┘
```

**Completed (then replaced by next tier):**
- After ~2 seconds, completed task fades out
- Next tier slides in to replace it

**Milestone Type (like Loop Time):**
```
┌─────────────────────────────────────────────────────────────────┐
│ ⚡ SPEED DEMON I                                       25 XP   │
│ Achieve loop time ≤ 20.0s                                      │
│ Current Best: 26.8s                        ░░░░░░░░░░░░░░░░░░░ │
└─────────────────────────────────────────────────────────────────┘
```

### Live Progress Updates

**Every tick completion, update ALL visible task progress bars:**
- Loop count tasks: +1
- Enemy kill tasks: +pack_size (3)
- Potential earned tasks: +potential_gain (1)
- Ability usage tasks: +uses_this_loop


## TASK COMPLETION FLOW

1. Task requirement met
2. Task entry changes to "celebration" state (glow, checkmark, "+XP")
3. XP awarded to ProgressionManager
4. Experience bar updates (with animation)
5. After 2s delay, completed task fades out
6. Next tier task fades in to replace it
7. If XP crosses phase threshold, trigger phase unlock popup

### Task Completion Popup (Optional)
If you want a toast notification:
```
┌────────────────────────────────┐
│ ✓ SLAYER I Complete! +20 XP   │
└────────────────────────────────┘
```
Replace the top right Experience UI element on the main page. Instead of (+0/tick) Experience, just display the task that will complete next. The counter bellow it will still be a counter for total earned experience   

---

---

## CHEST & SHRINE BUTTONS

During loops, Chest and Shrine buttons may appear (based on proc chance).

### Chest Button
```
- Player clicks to collect when its ready
- Awards gold (and triggers task progress)
- Clicking does nothing after colllection, untill next proc

### Shrine Button
```
- Clickable when shrine procs
- Player clicks to activate
- Grants temporary buff (future implementation)
- Triggers task progress
- Unclickable after activation untill next proc

### Proc Rates (Tunable)
- Chest: ~25% chance during a loop
- Shrine: ~10% chance during a loop

---


## FILE STRUCTURE SUGGESTION

```
/autoload/
    progression_manager.gd
    loop_manager.gd
    generator_manager.gd
    task_manager.gd
    ability_manager.gd

/data/
    task_data.gd          (tier tables from task_system.md)
    generator_data.gd     (generator definitions)
    ability_data.gd       (ability definitions)
    phase_data.gd         (phase thresholds and unlock info)

/ui/
    tick_bar.gd
    tick_bar.tscn
    potential_display.gd
    generator_panel.gd
    task_list.gd
    task_entry.gd
    task_entry.tscn
    phase_progress.gd
    phase_unlock_popup.gd
    chest_button.gd
    shrine_button.gd

/resources/
    task.gd               (Task class/resource)
    ability.gd            (Ability class/resource)
    generator.gd          (Generator class/resource)
```

---

## SUMMARY CHECKLIST

### Singletons
- [ ] ProgressionManager (experience, potential, gold, phase)
- [ ] LoopManager (tick timer, T_tick calculation)
- [ ] GeneratorManager (Generator 1 data)
- [ ] TaskManager (all tasks, progress, completion)
- [ ] AbilityManager (Unarmed Strikes, DPS calculation)

### UI Elements
- [ ] Tick Bar (fills over T_tick, shows time)
- [ ] Potential Display (always visible, animates on gain)
- [ ] G1 Panel (generator info display)
- [ ] Phase/XP Progress Bar
- [ ] Menu 2: Task List (scrollable, vertical stack)
- [ ] Task Entry (progress bar, completion states)
- [ ] Chest Button (proc-based, glowing)
- [ ] Shrine Button (proc-based, glowing)
- [ ] Phase Unlock Popup
- [ ] Task Complete Toast (optional)

### Data
- [ ] Task tier tables (all 9 types from task_system.md)
- [ ] Generator 1 definition (HP 50, Pack Size 3, P_base 1)
- [ ] Unarmed Strike ability (damage 5, speed 1.2, drain 5)
- [ ] Phase thresholds
- [ ] Energy system (capacity 30, regen 2)

### Behavior
- [ ] Tick timer counts up, resets on completion
- [ ] Potential awarded each loop
- [ ] Task progress updates each loop
- [ ] Task completion awards XP
- [ ] Phase unlock at XP thresholds
- [ ] Chest/Shrine proc each loop
- [ ] All progress bars animate smoothly

---

All values should be easily tunable for balance passes later.
