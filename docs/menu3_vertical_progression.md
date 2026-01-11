# Menu 3: Vertical Progression (Talents)
## Implementation Guide

---

## Overview

Menu 3 is where players spend **Potential** to level up **Talents**. Talents are organized into categories, starting with:

1. **Abilities** - Active skills that cost energy and deal DPS
2. **Aspects** - (Future category, placeholder for now)

More categories may be added later.

---

## Screen Structure

```
┌─────────────────────────────────────────────────────────────────┐
│                      TOP PANEL (persists)                       │
├─────────────────────────────────────────────────────────────────┤
│                      [TICK BAR] (persists)                      │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│                        ABILITIES                                │  ← Category Title
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 👊 Unarmed Strike   Lv.5   DPS:6         [Allocate Potential] │ │  ← Summary Row
│ └─────────────────────────────────────────────────────────────┘ │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 🔒 ???                                                      │ │  ← Locked Row
│ └─────────────────────────────────────────────────────────────┘ │
│ ┌─────────────────────────────────────────────────────────────┐ │
│ │ 🔒 ???                                                      │ │  ← Locked Row
│ └─────────────────────────────────────────────────────────────┘ │
│                                                                 │
│                     (grows downward)                            │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│ UNARMED STRIKE                                                  │  ← Detail Panel
│ Level: 5                                                        │
│ Base Damage: 5  |  Attack Speed: 1.2/sec                        │
│ DPS: 6  |  Drain: 5/sec                                         │
│                                                                 │
│              [TECHNIQUES]      [MASTERY]                        │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│              [ABILITIES]       [ASPECTS]                        │  ← Category Sub-Menu
├─────────────────────────────────────────────────────────────────┤
│ [MENU 1]  [MENU 2]  [MENU 3]  [MENU 4]  [MENU 5]               │  ← Main Nav (persists)
└─────────────────────────────────────────────────────────────────┘
```

---

## Component Breakdown

### 1. Category Title

Simple centered text showing current category.

```
┌─────────────────────────────────────────────────────────────────┐
│                        ABILITIES                                │
└─────────────────────────────────────────────────────────────────┘
```

- Font: Bold, larger than body text
- Centered horizontally
- Changes when category sub-menu selection changes

---

### 2. Summary List (Vertical Stack)

Container that holds summary rows. Grows downward as talents unlock.

```
┌─────────────────────────────────────────────────────────────────┐
│ [Summary Row 1]                                                 │
│ [Summary Row 2]                                                 │
│ [Summary Row 3]                                                 │
│ ...                                                             │
└─────────────────────────────────────────────────────────────────┘
```

**Properties:**
- Vertical BoxContainer or VBoxContainer
- Scrollable if content exceeds visible area (implement later)
- Clicking a row selects it and updates Detail Panel

---

### 3. Summary Row (Unlocked Talent)

Single row showing at-a-glance info for one talent.

```
┌─────────────────────────────────────────────────────────────────┐
│ 👊 Unarmed Strike      Lv.5      DPS: 50       [+] 100 Potential│
│ [Icon] [Name]          [Level]   [Key Stat]   [Level Up Button]│
└─────────────────────────────────────────────────────────────────┘
```

**Layout:** HBoxContainer

| Element | Alignment | Description |
|---------|-----------|-------------|
| Icon | Left | Ability icon (texture or emoji placeholder) |
| Name | Left | Ability name |
| Level | Center-ish | "Lv.X" format |
| Key Stat | Center-ish | Primary stat (DPS for abilities) |
| Level Up Button | Right | Shows cost, clickable |

**Level Up Button States:**

Can Afford:
```
[+] 100 Potential
```
- Button enabled
- Normal styling

Cannot Afford:
```
[+] 100 Potential
```
- Button disabled / grayed out
- Cost shown in red or dimmed

Max Level:
```
[MAX]
```
- Button disabled
- Shows "MAX" instead of cost

**Interactions:**
- Click anywhere on row (except button) → Select this talent → Update Detail Panel
- Click [+] button → Spend Potential → Level up talent
- Selected row has highlight/border to show selection state

---

### 4. Summary Row (Locked Talent)

```
┌─────────────────────────────────────────────────────────────────┐
│ 🔒 ???                                                          │
└─────────────────────────────────────────────────────────────────┘
```

**Properties:**
- Grayed out / dimmed
- Shows lock icon and "???" for name
- Not clickable (or click shows "Unlock requirements" in detail panel)
- No level up button

**Optional:** Show unlock hint on hover or click:
```
"Unlock: Reach 1,000 XP" or "Unlock: Level Unarmed Strike to 10"
```

---

### 5. Detail Panel

Shows full details of the currently selected talent.

```
┌─────────────────────────────────────────────────────────────────┐
│ UNARMED STRIKE                                                  │
│                                                                 │
│ Level: 5                                                        │
│                                                                 │
│ Base Damage: 15                                                 │
│ Attack Speed: 5/sec                                             │
│ DPS: 75                                                         │
│ Energy Drain: 5/sec                                             │
│                                                                 │
│ Auto-Cast: [ON] / [OFF]                                         │
│                                                                 │
│              [TECHNIQUES]      [MASTERY]                        │
└─────────────────────────────────────────────────────────────────┘
```

**Sections:**

**Header:**
- Talent name (large, bold)

**Stats Block:**
- Level
- All relevant stats for this talent type
- For Abilities: Base Damage, Attack Speed, DPS, Energy Drain

**Progression Block:**
- Progress bar showing progress to next level
- Allocated Potential display
- Progress generation rate (+X/sec based on allocation)

**Auto-Cast Toggle (Abilities only):**
- Toggle button to enable/disable auto-cast
- Shows current state

**Action Buttons (Bottom):**
- [TECHNIQUES] - Placeholder button, no functionality yet
- [MASTERY] - Placeholder button, no functionality yet
- Centered, side by side

**Empty State (Nothing Selected):**
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│                  Select a talent to view details                │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

### 6. Category Sub-Menu

Switches between talent categories.

```
┌─────────────────────────────────────────────────────────────────┐
│              [ABILITIES]       [ASPECTS]                        │
└─────────────────────────────────────────────────────────────────┘
```

**Properties:**
- Horizontal row of buttons
- Currently selected category is highlighted
- Clicking switches the view above (title, summary list, detail panel)

**Selected State:**
```
[▼ ABILITIES]    [ASPECTS]
```
Or use underline, background color, or other visual indicator.

---

## Category: ABILITIES

### Data Per Ability

```gdscript
class_name Ability
extends Talent

var id: String
var name: String
var icon: String  # Text placeholder like "[A1]"

# Leveling
var level: int = 0
var max_level: int = 100

# Base stats
var base_damage: float = 5.0

# Fixed stats
var attack_speed: float = 1.2
var energy_drain: float = 5.0

# State
var is_unlocked: bool = false
var is_auto_cast_enabled: bool = false

# Calculated
func get_base_damage() -> float:
    # TODO: Level scaling to be determined
    return base_damage

func get_dps() -> float:
    return get_base_damage() * attack_speed  # 5 × 1.2 = 6 DPS
```

### Unarmed Strike Definition

```gdscript
var unarmed_strike = Ability.new()
unarmed_strike.id = "unarmed_strike"
unarmed_strike.name = "Unarmed Strike"
unarmed_strike.icon = "[A1]"

# Leveling
unarmed_strike.level = 0
unarmed_strike.max_level = 100

# Damage
unarmed_strike.base_damage = 5.0

# Fixed
unarmed_strike.attack_speed = 1.2
unarmed_strike.energy_drain = 5.0

# Cost scaling
unarmed_strike.cost_base = 10
unarmed_strike.cost_growth = 1.15

# State
unarmed_strike.is_unlocked = true  # Unlocked from start
unarmed_strike.is_auto_cast_enabled = true  # Enabled by default
```

### Level Cost Table (Example)

| Level | Cost | Cumulative |
|-------|------|------------|
| 1→2 | 10 | 10 |
| 2→3 | 12 | 22 |
| 3→4 | 13 | 35 |
| 4→5 | 15 | 50 |
| 5→6 | 17 | 67 |
| 10→11 | 40 | 236 |
| 20→21 | 152 | 1,135 |
| 50 | MAX | ~15,000 total |

Formula: `cost = floor(10 × 1.15^(level-1))`

---

### Level Up Logic

```gdscript
# In AbilityManager or TalentManager

func level_up_ability(ability_id: String) -> bool:
    var ability = abilities[ability_id]
    
    if not ability.is_unlocked:
        return false
    
    if ability.level >= ability.max_level:
        return false
    
    var cost = ability.get_level_cost()
    
    if not ProgressionManager.spend_potential(cost):
        return false  # Can't afford
    
    ability.level += 1
    
    emit_signal("ability_leveled", ability)
    emit_signal("total_dps_changed", get_total_dps())
    
    return true
```

---

### Summary Row Display

```gdscript
func update_display(ability: Ability):
    icon_label.text = ability.icon
    name_label.text = ability.name
    level_label.text = "Lv.%d" % ability.level
    stat_label.text = "DPS: %d" % ability.get_dps()
    
    if ability.level >= ability.max_level:
        cost_button.text = "MAX"
        cost_button.disabled = true
    else:
        var cost = ability.get_level_cost()
        cost_button.text = "[+] %d Potential" % cost
        cost_button.disabled = ProgressionManager.get_potential() < cost
```

---

### Detail Panel Display

```gdscript
func show_ability_details(ability: Ability):
    title_label.text = ability.name
    
    level_label.text = "Level: %d" % ability.level
    damage_label.text = "Base Damage: %d" % ability.get_base_damage()
    speed_label.text = "Attack Speed: %s/sec" % ability.attack_speed
    dps_label.text = "DPS: %d" % ability.get_dps()
    drain_label.text = "Energy Drain: %d/sec" % ability.energy_drain
    
    autocast_toggle.button_pressed = ability.is_auto_cast_enabled
    
    # Show the panel
    detail_panel.visible = true
    empty_state.visible = false
```

---

## Category: ASPECTS

Placeholder category. Same structure, no content yet.

### Aspects Screen

```
┌─────────────────────────────────────────────────────────────────┐
│                        ASPECTS                                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│                   No aspects unlocked yet.                      │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│                 Select an aspect to view details                │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│              [ABILITIES]       [ASPECTS]                        │
└─────────────────────────────────────────────────────────────────┘
```

**Empty Summary List:**
```gdscript
func show_aspects_category():
    category_title.text = "ASPECTS"
    summary_list.clear()
    
    # Show empty state
    var empty_label = Label.new()
    empty_label.text = "No aspects unlocked yet."
    empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summary_list.add_child(empty_label)
    
    # Clear detail panel
    detail_panel.visible = false
    empty_detail_state.visible = true
```

---

## Signals & Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                         DATA FLOW                               │
└─────────────────────────────────────────────────────────────────┘

User clicks [+] Level Up Button
         │
         ▼
AbilityManager.level_up_ability(id)
         │
         ├──▶ ProgressionManager.spend_potential(cost)
         │              │
         │              ▼
         │         Potential reduced
         │              │
         │              ▼
         │         UI: Potential display updates
         │
         ├──▶ Ability.level += 1
         │
         ├──▶ emit_signal("ability_leveled", ability)
         │              │
         │              ▼
         │         UI: Summary row updates (level, DPS, cost)
         │         UI: Detail panel updates (all stats)
         │
         └──▶ emit_signal("total_dps_changed")
                        │
                        ▼
                  LoopManager recalculates T_clear
                        │
                        ▼
                  EnergyManager recalculates T_recovery
                        │
                        ▼
                  UI: Loop formula display updates
```

---

## File Structure

```
/ui/menu3/
    menu3_vertical_progression.gd
    menu3_vertical_progression.tscn
    
    category_title.gd
    
    summary_list.gd
    summary_list.tscn
    
    summary_row_ability.gd
    summary_row_ability.tscn
    
    summary_row_locked.gd
    summary_row_locked.tscn
    
    detail_panel_ability.gd
    detail_panel_ability.tscn
    
    detail_panel_empty.gd
    detail_panel_empty.tscn
    
    category_submenu.gd
    category_submenu.tscn
```

---

## Scene Tree (Suggested)

```
Menu3_VerticalProgression (Control)
├── VBoxContainer (main layout)
│   ├── CategoryTitle (Label)
│   │
│   ├── SummaryListContainer (ScrollContainer) [if scrolling needed]
│   │   └── SummaryList (VBoxContainer)
│   │       ├── SummaryRowAbility (instance)
│   │       ├── SummaryRowLocked (instance)
│   │       └── ... more rows
│   │
│   ├── DetailPanel (PanelContainer)
│   │   └── VBoxContainer
│   │       ├── TitleLabel
│   │       ├── StatsContainer
│   │       │   ├── LevelLabel
│   │       │   ├── DamageLabel
│   │       │   ├── SpeedLabel
│   │       │   ├── DPSLabel
│   │       │   └── DrainLabel
│   │       ├── AutoCastToggle
│   │       └── ButtonsContainer (HBoxContainer)
│   │           ├── TechniquesButton
│   │           └── MasteryButton
│   │
│   ├── DetailPanelEmpty (PanelContainer)
│   │   └── Label ("Select a talent to view details")
│   │
│   └── CategorySubMenu (HBoxContainer)
│       ├── AbilitiesButton
│       └── AspectsButton
```

---

## Interactions Summary

| Action | Result |
|--------|--------|
| Click ABILITIES button | Show abilities category |
| Click ASPECTS button | Show aspects category |
| Click ability summary row | Select ability, show in detail panel |
| Click [+] level up button | Spend Potential, level up, refresh UI |
| Click [TECHNIQUES] button | Nothing (placeholder) |
| Click [MASTERY] button | Nothing (placeholder) |
| Toggle auto-cast | Enable/disable ability, recalc T_recovery |

---

## Reactive Updates

When Potential changes (from any source):

```gdscript
func _ready():
    ProgressionManager.potential_gained.connect(_on_potential_changed)
    ProgressionManager.potential_spent.connect(_on_potential_changed)

func _on_potential_changed(_amount, _total):
    _refresh_all_level_buttons()

func _refresh_all_level_buttons():
    for row in summary_rows:
        row.update_button_state()
```

This ensures level up buttons enable/disable as Potential changes.

---

## Summary Checklist

### Scenes
- [ ] Menu3_VerticalProgression (main container)
- [ ] SummaryRowAbility (reusable row for unlocked talents)
- [ ] SummaryRowLocked (reusable row for locked talents)
- [ ] DetailPanelAbility (shows selected ability stats)
- [ ] DetailPanelEmpty (shows when nothing selected)
- [ ] CategorySubMenu (ABILITIES / ASPECTS buttons)

### Functionality
- [ ] Category title updates when switching categories
- [ ] Summary list populates from AbilityManager
- [ ] Clicking row selects it and updates detail panel
- [ ] Level up button spends Potential and levels ability
- [ ] Level up button shows correct cost
- [ ] Level up button disables when can't afford or at max
- [ ] Auto-cast toggle in detail panel works
- [ ] [TECHNIQUES] button exists (no function)
- [ ] [MASTERY] button exists (no function)
- [ ] Aspects category shows empty state
- [ ] All stats recalculate on level up

### Signals to Connect
- [ ] AbilityManager.ability_leveled → Refresh summary row + detail panel
- [ ] AbilityManager.ability_toggled → Refresh detail panel toggle state
- [ ] ProgressionManager.potential_changed → Refresh all level up buttons

---

## Visual Polish (Optional)

- Selected row has highlight border or background color
- Level up button has satisfying press animation
- "+1 Level!" text floats briefly on level up
- Stats that changed flash or highlight briefly
- Smooth transition when switching categories
