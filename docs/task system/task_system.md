# Task System
## Phase 0 Implementation

---

## Overview

Tasks provide directed goals and experience rewards. Each task type has multiple tiers, creating a steady drip of completions throughout Phase 0.

**Core Principle:** Players should always have 3-5 tasks close to completion, with larger goals visible on the horizon.

---

## Experience System

### XP Purpose

Experience is **Horizontal Progression**—it unlocks new systems and phases.

| Phase | Name | XP Required |
|-------|------|-------------|
| 0 | Foundation | 0 |
| 1 | Momentum | 5,000 |
| 2 | Engagement | 25,000 |
| 3 | Devastation | 75,000 |
| 4 | Sustain | 175,000 |
| 5 | Collapse | 350,000 |
| 6 | Transcendence | 650,000 |

See `progression_unlocks.md` for full phase unlock details.

### XP Formula Basis

```
Base XP = Estimated_Minutes_To_Complete × XP_Per_Minute

XP_Per_Minute = 10 (tunable)
```

### XP → Level (Future Integration)

Experience feeds into player level, which can gate:
- Phase unlocks
- Talent points
- Content access

---

## Task Types

### 1. Loop Completion Tasks
### 2. DPS Milestone Tasks
### 3. Gold Earned Tasks
### 4. Chest Opening Tasks
### 5. Shrine Activation Tasks
### 6. Loop Time Tasks
### 7. Potential Earned Tasks
### 8. Enemy Kill Tasks
### 9. Ability Usage Tasks
### 10. Session Tasks (Daily/Cumulative)

---

## Task Definitions

---

### 1. LOOP COMPLETION

**Description:** Complete X loops.

**Design Notes:** The bread-and-butter task. Always progressing. Early tiers complete quickly to teach the system.

| Tier | Requirement | Est. Time | Base XP | Cumulative Loops |
|------|-------------|-----------|---------|------------------|
| 1 | 1 loop | 20s | 5 | 1 |
| 2 | 5 loops | 2 min | 20 | 6 |
| 3 | 15 loops | 5 min | 50 | 21 |
| 4 | 35 loops | 10 min | 100 | 56 |
| 5 | 75 loops | 20 min | 200 | 131 |
| 6 | 150 loops | 40 min | 400 | 281 |
| 7 | 300 loops | 1.25 hr | 750 | 581 |
| 8 | 600 loops | 2.5 hr | 1,500 | 1,181 |
| 9 | 1,200 loops | 5 hr | 3,000 | 2,381 |
| 10 | 2,500 loops | 10 hr | 6,000 | 4,881 |
| 11 | 5,000 loops | 20 hr | 12,000 | 9,881 |
| 12 | 10,000 loops | 40 hr | 24,000 | 19,881 |

**Scaling Formula:**
```
loops_required(tier) = round(base × growth^(tier-1))
base = 1, growth = 2.0
```

---

### 2. DPS MILESTONES

**Description:** Reach X DPS.

**Design Notes:** Rewards Talent investment. Players must actively upgrade abilities to progress. Tiers based on expected DPS curve through Phase 0. Starting DPS is 6 (Unarmed Strike: 5 damage × 1.2 attack speed).

| Tier | Requirement | Est. Time | Base XP | Notes |
|------|-------------|-----------|---------|-------|
| 1 | 50 DPS | 30 min | 10 | First upgrade milestone |
| 2 | 75 DPS | 1 hr | 50 | |
| 3 | 100 DPS | 2 hr | 100 | |
| 4 | 150 DPS | 3 hr | 200 | |
| 5 | 225 DPS | 5 hr | 400 | |
| 6 | 350 DPS | 8 hr | 750 | |
| 7 | 500 DPS | 12 hr | 1,200 | |
| 8 | 750 DPS | 20 hr | 2,000 | |
| 9 | 1,000 DPS | 30 hr | 3,500 | |
| 10 | 1,500 DPS | 45 hr | 5,500 | |
| 11 | 2,500 DPS | 65 hr | 8,000 | Late Phase 0 |
| 12 | 5,000 DPS | 100 hr | 15,000 | Phase 0 cap |

**Scaling Formula:**
```
dps_required(tier) = round(base × growth^(tier-1))
base = 50, growth = 1.5
```

---

### 3. GOLD EARNED

**Description:** Earn X total gold.

**Design Notes:** Assumes gold drops from loops. Rate: ~5-20 gold per loop depending on luck/bonuses.

| Tier | Requirement | Est. Time | Base XP | Avg Loops Needed |
|------|-------------|-----------|---------|------------------|
| 1 | 50 gold | 2 min | 20 | ~5 |
| 2 | 200 gold | 7 min | 70 | ~20 |
| 3 | 500 gold | 15 min | 150 | ~50 |
| 4 | 1,500 gold | 45 min | 400 | ~150 |
| 5 | 4,000 gold | 2 hr | 900 | ~400 |
| 6 | 10,000 gold | 5 hr | 2,000 | ~1,000 |
| 7 | 25,000 gold | 12 hr | 4,500 | ~2,500 |
| 8 | 60,000 gold | 28 hr | 10,000 | ~6,000 |
| 9 | 150,000 gold | 65 hr | 22,000 | ~15,000 |
| 10 | 400,000 gold | 150+ hr | 50,000 | ~40,000 |

**Scaling Formula:**
```
gold_required(tier) = round(base × growth^(tier-1))
base = 50, growth = 2.5
```

---

### 4. CHEST OPENING

**Description:** Open X chests.

**Design Notes:** Chests spawn randomly in loops. Rate: ~1 chest per 3-5 loops average. Chests contain gold, gear, or materials.

| Tier | Requirement | Est. Time | Base XP | Loops Needed (~4 avg) |
|------|-------------|-----------|---------|----------------------|
| 1 | 1 chest | 1.5 min | 15 | ~4 |
| 2 | 5 chests | 7 min | 60 | ~20 |
| 3 | 15 chests | 20 min | 150 | ~60 |
| 4 | 40 chests | 50 min | 350 | ~160 |
| 5 | 100 chests | 2 hr | 800 | ~400 |
| 6 | 250 chests | 5 hr | 1,800 | ~1,000 |
| 7 | 600 chests | 12 hr | 4,000 | ~2,400 |
| 8 | 1,500 chests | 30 hr | 9,000 | ~6,000 |
| 9 | 3,500 chests | 65 hr | 20,000 | ~14,000 |
| 10 | 8,000 chests | 140+ hr | 42,000 | ~32,000 |

**Scaling Formula:**
```
chests_required(tier) = round(base × growth^(tier-1))
base = 1, growth = 2.3
```

---

### 5. SHRINE ACTIVATION

**Description:** Activate X shrines.

**Design Notes:** Shrines spawn rarely in loops. Rate: ~1 shrine per 8-12 loops. Shrines grant temporary buffs (speed, damage, etc.) or trigger events.

| Tier | Requirement | Est. Time | Base XP | Loops Needed (~10 avg) |
|------|-------------|-----------|---------|------------------------|
| 1 | 1 shrine | 3 min | 30 | ~10 |
| 2 | 5 shrines | 15 min | 120 | ~50 |
| 3 | 15 shrines | 45 min | 300 | ~150 |
| 4 | 35 shrines | 1.75 hr | 650 | ~350 |
| 5 | 80 shrines | 4 hr | 1,400 | ~800 |
| 6 | 175 shrines | 8.5 hr | 2,800 | ~1,750 |
| 7 | 400 shrines | 20 hr | 6,000 | ~4,000 |
| 8 | 900 shrines | 44 hr | 13,000 | ~9,000 |
| 9 | 2,000 shrines | 95 hr | 27,000 | ~20,000 |
| 10 | 4,500 shrines | 200+ hr | 55,000 | ~45,000 |

**Scaling Formula:**
```
shrines_required(tier) = round(base × growth^(tier-1))
base = 1, growth = 2.2
```

---

### 6. LOOP TIME REDUCTION

**Description:** Achieve a loop time of X seconds or less.

**Design Notes:** Milestone-based, not cumulative. Rewards optimization. Each tier requires genuine build improvement.

| Tier | Requirement | Est. Time to Reach | Base XP | Notes |
|------|-------------|-------------------|---------|-------|
| 1 | ≤ 20.0s | 0 min | 25 | Starting range |
| 2 | ≤ 18.0s | 10 min | 75 | Minor upgrades |
| 3 | ≤ 16.0s | 25 min | 150 | |
| 4 | ≤ 14.0s | 50 min | 300 | |
| 5 | ≤ 12.0s | 1.5 hr | 500 | |
| 6 | ≤ 10.0s | 3 hr | 900 | Breaking 10s! |
| 7 | ≤ 8.0s | 6 hr | 1,500 | |
| 8 | ≤ 6.0s | 12 hr | 2,800 | |
| 9 | ≤ 5.0s | 20 hr | 4,500 | |
| 10 | ≤ 4.0s | 35 hr | 7,500 | |
| 11 | ≤ 3.0s | 55 hr | 11,000 | Near Phase 0 limit |
| 12 | ≤ 2.5s | 80+ hr | 16,000 | Phase 0 floor |

**Note:** Further reduction requires Phase 1+ mechanics.

---

### 7. POTENTIAL EARNED

**Description:** Earn X total potential.

**Design Notes:** Parallel to loops but accounts for generator bonuses (future). Early game, scales 1:1 with loop count.

| Tier | Requirement | Est. Time | Base XP | Loops Needed (10 pot/loop) |
|------|-------------|-----------|---------|---------------------------|
| 1 | 100 | 3 min | 30 | 10 |
| 2 | 500 | 15 min | 100 | 50 |
| 3 | 2,000 | 1 hr | 350 | 200 |
| 4 | 7,500 | 3.5 hr | 1,000 | 750 |
| 5 | 25,000 | 12 hr | 3,000 | 2,500 |
| 6 | 75,000 | 35 hr | 8,000 | 7,500 |
| 7 | 200,000 | 90 hr | 18,000 | 20,000 |
| 8 | 500,000 | 200+ hr | 40,000 | 50,000 |

**Scaling Formula:**
```
potential_required(tier) = round(base × growth^(tier-1))
base = 100, growth = 2.8
```

---

### 8. ENEMY KILLS

**Description:** Kill X enemies.

**Design Notes:** At 3 enemies per pack, scales with loops but feels different. Satisfies "kill counter" fantasy.

| Tier | Requirement | Est. Time | Base XP | Loops Needed |
|------|-------------|-----------|---------|--------------|
| 1 | 50 | 5 min | 20 | ~17 |
| 2 | 200 | 20 min | 70 | ~67 |
| 3 | 750 | 1.25 hr | 200 | ~250 |
| 4 | 2,500 | 4 hr | 550 | ~834 |
| 5 | 8,000 | 13 hr | 1,500 | ~2,667 |
| 6 | 25,000 | 40 hr | 4,000 | ~8,334 |
| 7 | 75,000 | 120 hr | 10,000 | ~25,000 |
| 8 | 200,000 | 300 hr | 25,000 | ~66,667 |
| 9 | 500,000 | 700 hr | 55,000 | ~166,667 |
| 10 | 1,000,000 | 1400+ hr | 100,000 | ~333,334 |

**Scaling Formula:**
```
kills_required(tier) = round(base × growth^(tier-1))
base = 50, growth = 2.7
```

---

### 9. ABILITY USAGE

**Description:** Use abilities X times.

**Design Notes:** Tracks total ability activations. Encourages engagement even in idle-ish gameplay. Auto-cast counts.

| Tier | Requirement | Est. Time | Base XP | Notes |
|------|-------------|-----------|---------|-------|
| 1 | 100 | 2 min | 20 | ~5 per loop |
| 2 | 500 | 10 min | 80 | |
| 3 | 2,000 | 40 min | 250 | |
| 4 | 7,500 | 2.5 hr | 700 | |
| 5 | 25,000 | 8 hr | 2,000 | |
| 6 | 80,000 | 25 hr | 5,500 | |
| 7 | 250,000 | 75 hr | 15,000 | |
| 8 | 750,000 | 200+ hr | 40,000 | |

**Scaling Formula:**
```
uses_required(tier) = round(base × growth^(tier-1))
base = 100, growth = 3.0
```

---

### 10. SESSION / RECURRING TASKS

**Description:** Tasks that reset or have special triggers.

#### 10a. DAILY: Complete X Loops Today

| Tier | Requirement | Base XP | Notes |
|------|-------------|---------|-------|
| 1 | 10 loops | 50 | Quick daily |
| 2 | 25 loops | 100 | |
| 3 | 50 loops | 175 | Moderate session |
| 4 | 100 loops | 300 | Dedicated session |
| 5 | 200 loops | 500 | Long session |

**Resets:** Daily at midnight (local or server time)

#### 10b. DAILY: Earn X Potential Today

| Tier | Requirement | Base XP |
|------|-------------|---------|
| 1 | 100 | 50 |
| 2 | 500 | 100 |
| 3 | 1,500 | 200 |
| 4 | 4,000 | 350 |
| 5 | 10,000 | 600 |

#### 10c. STREAK: Complete Loops X Days in a Row

| Tier | Requirement | Base XP | Notes |
|------|-------------|---------|-------|
| 1 | 2 days | 100 | |
| 2 | 5 days | 300 | |
| 3 | 10 days | 700 | |
| 4 | 20 days | 1,500 | |
| 5 | 50 days | 4,000 | |
| 6 | 100 days | 10,000 | Dedicated player |

#### 10d. FIRST OF THE DAY

| Task | Base XP |
|------|---------|
| First Loop | 25 |
| First Chest | 15 |
| First Shrine | 20 |
| First 100 Potential | 30 |

---

## Implementation Data Structure

```gdscript
class_name Task

enum TaskType {
    LOOPS_COMPLETED,
    DPS_REACHED,
    GOLD_EARNED,
    CHESTS_OPENED,
    SHRINES_ACTIVATED,
    LOOP_TIME_REACHED,
    POTENTIAL_EARNED,
    ENEMIES_KILLED,
    ABILITIES_USED,
    DAILY_LOOPS,
    DAILY_POTENTIAL,
    LOGIN_STREAK
}

enum CompletionType {
    CUMULATIVE,     # Progress adds up over time
    MILESTONE,      # Reach a threshold (e.g., DPS, Loop Time)
    SESSION,        # Resets periodically
    ONE_TIME        # Complete once ever
}

var type: TaskType
var completion_type: CompletionType
var tier: int
var requirement: float
var xp_reward: int
var current_progress: float
var is_completed: bool
var completed_at: int  # timestamp

func get_display_name() -> String:
    match type:
        TaskType.LOOPS_COMPLETED:
            return "Loop Veteran"
        TaskType.DPS_REACHED:
            return "Growing Power"
        TaskType.GOLD_EARNED:
            return "Treasure Hunter"
        TaskType.CHESTS_OPENED:
            return "Chest Cracker"
        TaskType.SHRINES_ACTIVATED:
            return "Shrine Seeker"
        TaskType.LOOP_TIME_REACHED:
            return "Speed Demon"
        TaskType.POTENTIAL_EARNED:
            return "Potential Harvester"
        TaskType.ENEMIES_KILLED:
            return "Slayer"
        TaskType.ABILITIES_USED:
            return "Ability Master"
        _:
            return "Task"

func get_description() -> String:
    match type:
        TaskType.LOOPS_COMPLETED:
            return "Complete %d loops" % requirement
        TaskType.DPS_REACHED:
            return "Reach %d DPS" % requirement
        TaskType.GOLD_EARNED:
            return "Earn %d gold" % requirement
        TaskType.CHESTS_OPENED:
            return "Open %d chests" % requirement
        TaskType.SHRINES_ACTIVATED:
            return "Activate %d shrines" % requirement
        TaskType.LOOP_TIME_REACHED:
            return "Achieve loop time ≤ %.1fs" % requirement
        TaskType.POTENTIAL_EARNED:
            return "Earn %d potential" % requirement
        TaskType.ENEMIES_KILLED:
            return "Kill %d enemies" % requirement
        TaskType.ABILITIES_USED:
            return "Use abilities %d times" % requirement
        _:
            return ""

func get_progress_text() -> String:
    if completion_type == CompletionType.MILESTONE:
        return "Best: %.1f / %.1f" % [current_progress, requirement]
    else:
        return "%d / %d" % [current_progress, requirement]
```

---

## Task Manager Singleton

```gdscript
extends Node
class_name TaskManager

signal task_completed(task: Task)
signal task_progress(task: Task, progress: float)

var active_tasks: Array[Task] = []
var completed_tasks: Array[Task] = []

# Tracked stats
var total_loops: int = 0
var total_gold: int = 0
var total_chests: int = 0
var total_shrines: int = 0
var total_potential: int = 0
var total_kills: int = 0
var total_ability_uses: int = 0
var best_dps: float = 0.0
var best_loop_time: float = INF

var daily_loops: int = 0
var daily_potential: int = 0
var login_streak: int = 0

func _ready():
    _initialize_tasks()
    _load_progress()

func _initialize_tasks():
    # Create all tier 1 tasks as active
    _create_task(Task.TaskType.LOOPS_COMPLETED, 1, 1, 5)
    _create_task(Task.TaskType.DPS_REACHED, 1, 50, 10)
    _create_task(Task.TaskType.GOLD_EARNED, 1, 50, 20)
    _create_task(Task.TaskType.CHESTS_OPENED, 1, 1, 15)
    _create_task(Task.TaskType.SHRINES_ACTIVATED, 1, 1, 30)
    _create_task(Task.TaskType.LOOP_TIME_REACHED, 1, 20.0, 25)
    _create_task(Task.TaskType.POTENTIAL_EARNED, 1, 100, 30)
    _create_task(Task.TaskType.ENEMIES_KILLED, 1, 50, 20)
    _create_task(Task.TaskType.ABILITIES_USED, 1, 100, 20)

func _create_task(type: Task.TaskType, tier: int, requirement: float, xp: int):
    var task = Task.new()
    task.type = type
    task.tier = tier
    task.requirement = requirement
    task.xp_reward = xp
    task.current_progress = _get_current_stat(type)
    task.is_completed = false
    task.completion_type = _get_completion_type(type)
    active_tasks.append(task)

func _get_completion_type(type: Task.TaskType) -> Task.CompletionType:
    match type:
        Task.TaskType.DPS_REACHED, Task.TaskType.LOOP_TIME_REACHED:
            return Task.CompletionType.MILESTONE
        Task.TaskType.DAILY_LOOPS, Task.TaskType.DAILY_POTENTIAL:
            return Task.CompletionType.SESSION
        _:
            return Task.CompletionType.CUMULATIVE

func _get_current_stat(type: Task.TaskType) -> float:
    match type:
        Task.TaskType.LOOPS_COMPLETED: return total_loops
        Task.TaskType.DPS_REACHED: return best_dps
        Task.TaskType.GOLD_EARNED: return total_gold
        Task.TaskType.CHESTS_OPENED: return total_chests
        Task.TaskType.SHRINES_ACTIVATED: return total_shrines
        Task.TaskType.LOOP_TIME_REACHED: return best_loop_time
        Task.TaskType.POTENTIAL_EARNED: return total_potential
        Task.TaskType.ENEMIES_KILLED: return total_kills
        Task.TaskType.ABILITIES_USED: return total_ability_uses
        _: return 0.0

# Call these from game events
func on_loop_completed():
    total_loops += 1
    daily_loops += 1
    _update_tasks(Task.TaskType.LOOPS_COMPLETED, total_loops)
    _update_tasks(Task.TaskType.DAILY_LOOPS, daily_loops)

func on_enemies_killed(count: int):
    total_kills += count
    _update_tasks(Task.TaskType.ENEMIES_KILLED, total_kills)

func on_gold_earned(amount: int):
    total_gold += amount
    _update_tasks(Task.TaskType.GOLD_EARNED, total_gold)

func on_chest_opened():
    total_chests += 1
    _update_tasks(Task.TaskType.CHESTS_OPENED, total_chests)

func on_shrine_activated():
    total_shrines += 1
    _update_tasks(Task.TaskType.SHRINES_ACTIVATED, total_shrines)

func on_potential_earned(amount: int):
    total_potential += amount
    daily_potential += amount
    _update_tasks(Task.TaskType.POTENTIAL_EARNED, total_potential)
    _update_tasks(Task.TaskType.DAILY_POTENTIAL, daily_potential)

func on_ability_used():
    total_ability_uses += 1
    _update_tasks(Task.TaskType.ABILITIES_USED, total_ability_uses)

func on_dps_changed(new_dps: float):
    if new_dps > best_dps:
        best_dps = new_dps
        _update_tasks(Task.TaskType.DPS_REACHED, best_dps)

func on_loop_time_changed(new_time: float):
    if new_time < best_loop_time:
        best_loop_time = new_time
        _update_tasks(Task.TaskType.LOOP_TIME_REACHED, new_time)

func _update_tasks(type: Task.TaskType, value: float):
    for task in active_tasks:
        if task.type != type:
            continue
        
        task.current_progress = value
        emit_signal("task_progress", task, value)
        
        var completed = false
        match task.completion_type:
            Task.CompletionType.MILESTONE:
                if type == Task.TaskType.LOOP_TIME_REACHED:
                    completed = value <= task.requirement
                else:
                    completed = value >= task.requirement
            _:
                completed = value >= task.requirement
        
        if completed and not task.is_completed:
            _complete_task(task)

func _complete_task(task: Task):
    task.is_completed = true
    task.completed_at = Time.get_unix_time_from_system()
    
    # Award XP
    ExperienceManager.add_xp(task.xp_reward)
    
    emit_signal("task_completed", task)
    
    # Move to completed
    active_tasks.erase(task)
    completed_tasks.append(task)
    
    # Create next tier
    var next_tier_data = _get_next_tier(task.type, task.tier)
    if next_tier_data:
        _create_task(task.type, next_tier_data.tier, next_tier_data.requirement, next_tier_data.xp)
```

---

## Tier Data Tables

```gdscript
# task_data.gd

const LOOPS_COMPLETED_TIERS = [
    { "tier": 1, "requirement": 1, "xp": 5 },
    { "tier": 2, "requirement": 5, "xp": 20 },
    { "tier": 3, "requirement": 15, "xp": 50 },
    { "tier": 4, "requirement": 35, "xp": 100 },
    { "tier": 5, "requirement": 75, "xp": 200 },
    { "tier": 6, "requirement": 150, "xp": 400 },
    { "tier": 7, "requirement": 300, "xp": 750 },
    { "tier": 8, "requirement": 600, "xp": 1500 },
    { "tier": 9, "requirement": 1200, "xp": 3000 },
    { "tier": 10, "requirement": 2500, "xp": 6000 },
    { "tier": 11, "requirement": 5000, "xp": 12000 },
    { "tier": 12, "requirement": 10000, "xp": 24000 },
]

const DPS_REACHED_TIERS = [
    { "tier": 1, "requirement": 50, "xp": 10 },
    { "tier": 2, "requirement": 75, "xp": 50 },
    { "tier": 3, "requirement": 100, "xp": 100 },
    { "tier": 4, "requirement": 150, "xp": 200 },
    { "tier": 5, "requirement": 225, "xp": 400 },
    { "tier": 6, "requirement": 350, "xp": 750 },
    { "tier": 7, "requirement": 500, "xp": 1200 },
    { "tier": 8, "requirement": 750, "xp": 2000 },
    { "tier": 9, "requirement": 1000, "xp": 3500 },
    { "tier": 10, "requirement": 1500, "xp": 5500 },
    { "tier": 11, "requirement": 2500, "xp": 8000 },
    { "tier": 12, "requirement": 5000, "xp": 15000 },
]

const GOLD_EARNED_TIERS = [
    { "tier": 1, "requirement": 50, "xp": 20 },
    { "tier": 2, "requirement": 200, "xp": 70 },
    { "tier": 3, "requirement": 500, "xp": 150 },
    { "tier": 4, "requirement": 1500, "xp": 400 },
    { "tier": 5, "requirement": 4000, "xp": 900 },
    { "tier": 6, "requirement": 10000, "xp": 2000 },
    { "tier": 7, "requirement": 25000, "xp": 4500 },
    { "tier": 8, "requirement": 60000, "xp": 10000 },
    { "tier": 9, "requirement": 150000, "xp": 22000 },
    { "tier": 10, "requirement": 400000, "xp": 50000 },
]

const CHESTS_OPENED_TIERS = [
    { "tier": 1, "requirement": 1, "xp": 15 },
    { "tier": 2, "requirement": 5, "xp": 60 },
    { "tier": 3, "requirement": 15, "xp": 150 },
    { "tier": 4, "requirement": 40, "xp": 350 },
    { "tier": 5, "requirement": 100, "xp": 800 },
    { "tier": 6, "requirement": 250, "xp": 1800 },
    { "tier": 7, "requirement": 600, "xp": 4000 },
    { "tier": 8, "requirement": 1500, "xp": 9000 },
    { "tier": 9, "requirement": 3500, "xp": 20000 },
    { "tier": 10, "requirement": 8000, "xp": 42000 },
]

const SHRINES_ACTIVATED_TIERS = [
    { "tier": 1, "requirement": 1, "xp": 30 },
    { "tier": 2, "requirement": 5, "xp": 120 },
    { "tier": 3, "requirement": 15, "xp": 300 },
    { "tier": 4, "requirement": 35, "xp": 650 },
    { "tier": 5, "requirement": 80, "xp": 1400 },
    { "tier": 6, "requirement": 175, "xp": 2800 },
    { "tier": 7, "requirement": 400, "xp": 6000 },
    { "tier": 8, "requirement": 900, "xp": 13000 },
    { "tier": 9, "requirement": 2000, "xp": 27000 },
    { "tier": 10, "requirement": 4500, "xp": 55000 },
]

const LOOP_TIME_REACHED_TIERS = [
    { "tier": 1, "requirement": 20.0, "xp": 25 },
    { "tier": 2, "requirement": 18.0, "xp": 75 },
    { "tier": 3, "requirement": 16.0, "xp": 150 },
    { "tier": 4, "requirement": 14.0, "xp": 300 },
    { "tier": 5, "requirement": 12.0, "xp": 500 },
    { "tier": 6, "requirement": 10.0, "xp": 900 },
    { "tier": 7, "requirement": 8.0, "xp": 1500 },
    { "tier": 8, "requirement": 6.0, "xp": 2800 },
    { "tier": 9, "requirement": 5.0, "xp": 4500 },
    { "tier": 10, "requirement": 4.0, "xp": 7500 },
    { "tier": 11, "requirement": 3.0, "xp": 11000 },
    { "tier": 12, "requirement": 2.5, "xp": 16000 },
]

const POTENTIAL_EARNED_TIERS = [
    { "tier": 1, "requirement": 100, "xp": 30 },
    { "tier": 2, "requirement": 500, "xp": 100 },
    { "tier": 3, "requirement": 2000, "xp": 350 },
    { "tier": 4, "requirement": 7500, "xp": 1000 },
    { "tier": 5, "requirement": 25000, "xp": 3000 },
    { "tier": 6, "requirement": 75000, "xp": 8000 },
    { "tier": 7, "requirement": 200000, "xp": 18000 },
    { "tier": 8, "requirement": 500000, "xp": 40000 },
]

const ENEMIES_KILLED_TIERS = [
    { "tier": 1, "requirement": 50, "xp": 20 },
    { "tier": 2, "requirement": 200, "xp": 70 },
    { "tier": 3, "requirement": 750, "xp": 200 },
    { "tier": 4, "requirement": 2500, "xp": 550 },
    { "tier": 5, "requirement": 8000, "xp": 1500 },
    { "tier": 6, "requirement": 25000, "xp": 4000 },
    { "tier": 7, "requirement": 75000, "xp": 10000 },
    { "tier": 8, "requirement": 200000, "xp": 25000 },
    { "tier": 9, "requirement": 500000, "xp": 55000 },
    { "tier": 10, "requirement": 1000000, "xp": 100000 },
]

const ABILITIES_USED_TIERS = [
    { "tier": 1, "requirement": 100, "xp": 20 },
    { "tier": 2, "requirement": 500, "xp": 80 },
    { "tier": 3, "requirement": 2000, "xp": 250 },
    { "tier": 4, "requirement": 7500, "xp": 700 },
    { "tier": 5, "requirement": 25000, "xp": 2000 },
    { "tier": 6, "requirement": 80000, "xp": 5500 },
    { "tier": 7, "requirement": 250000, "xp": 15000 },
    { "tier": 8, "requirement": 750000, "xp": 40000 },
]
```

---

## UI Display

### Task Panel Entry

```
┌─────────────────────────────────────────────────┐
│ ⚔️ SLAYER III                          150 XP  │
│ Kill 750 enemies                                │
│ ████████████████░░░░░░░░░░░░░░ 523 / 750       │
└─────────────────────────────────────────────────┘
```

### Task Complete Popup

```
┌─────────────────────────────────────────────────┐
│            ✨ TASK COMPLETE ✨                  │
│                                                 │
│              SPEED DEMON VI                     │
│         Achieve loop time ≤ 10.0s              │
│                                                 │
│               + 900 XP                          │
│                                                 │
│         [NEXT: ≤ 8.0s → 1,500 XP]              │
└─────────────────────────────────────────────────┘
```

---

## Summary Stats

**Total Phase 0 Tasks:** 88 tiers across 9 cumulative types + daily/session tasks

**Total XP Available (cumulative tasks only):** ~650,000 XP

**Estimated Time to Complete All Phase 0 Tasks:** 500+ hours

**Tasks Completable in First Hour:** ~15-20 (early tiers across all types)
