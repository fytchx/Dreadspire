# CLAUDE.md — DREADSPIRE: MASTER ARCHITECTURAL BLUEPRINT & AI COLLABORATION GUIDE

> **CRITICAL OVERRIDE NOTICE.** This document supersedes every earlier `SPEC.md`, `CLAUDE.md` and `README.md`
> in this repository. Dreadspire is **no longer an idle auto-battler** and no longer a claustrophobic 4×4
> fog-of-war game. Auto-battle AI, Tactics bars (AGGRO/KITE/DEF/AVOID/EXTRACT), the Chrono-Astrolabe
> time-dilation, and the restricted 4×4 zoom are **permanently deprecated**.
>
> **Do not wipe the repo.** Build on the existing Godot 4.3+ foundation — the 720×1280 portrait layout, the
> 128×128 paper-doll rig and the GitHub Actions APK pipeline — and refactor toward this vision one isolated
> module at a time. `docs/DEPRECATIONS.md` maps exactly which files retire, and in what order.

---

## 1. Creator context & mandatory AI workflow

**Who you are working with.** The creator is not a professional programmer. They are a visionary designer
who expands mechanical ideas in AI brainstorming sessions and relies on the AI collaborator to translate
those ideas into clean, working Godot 4.3+ code.

**How to work with them — non-negotiable.**

1. **Build upon current progress.** Inspect what is in the repository first. Keep and adapt what works
   (portrait 720×1280 split, 128×128 character skeleton, platform physics) instead of rebuilding it.
2. **Strict step-by-step pacing.** One isolated section at a time. Never dump multi-system rewrites or
   fifteen new scripts at once. Implement one module, confirm it compiles cleanly, let the creator test it
   on their device, then continue.
3. **Q&A first, code second.** Before building or refactoring any system, explain the plan in plain,
   jargon-free English, ask about edge cases if any exist, and wait for explicit confirmation.
4. **Expect pivots; stay modular.** Design is discovered through playtesting. Keep systems decoupled and
   data-driven (`.tres` / `.json` definitions for spells, items, specs) so numbers, controls and layouts
   change without breaking the game.
5. **Placeholder-first gate.** Verify every new mechanic with simple geometric shapes and debug colours
   before any final art or polish.

## 2. Core game vision: Pocket-MMO action RPG

- **Genre:** direct-control 2D side-scrolling Action RPG — a "Pocket-MMO" dungeon crawler — drawing on
  classic World of Warcraft classes, resources and itemization with original dark-fantasy lore.
- **Platform and screen split (720×1280 portrait):**
  - **Top 65% — Combat Viewport.** Direct-control side-scrolling platformer combat inside multi-tiered
    instances roughly twice single-screen size (**~20×8 to 24×10 tiles**), with partial visibility / shroud
    around unexplored edges so the player actively explores the chamber.
  - **Bottom 35% — Action Console.** Ergonomic mobile control deck for two-thumb play.

## 3. Controls, movement & targeting

### A. Left thumb — movement and spec feel

- **Floating 360° virtual joystick (default).** Smooth analog movement and jumping. It must stay active and
  hover smoothly over other UI if the thumb stays pressed and drags outside the joystick's starting frame.
- **Alternative input:** toggleable arrow-key / D-pad mode.
- **Modular HUD layout:** structure UI nodes with anchors and containers so day-one layout customization
  (drag, resize, mirror) layers on cleanly later.
- **Spec movement profiles:** movement scales smoothly with the `movement_speed` stat; specs define
  lightweight movement modifiers (an agile build has snappier jump takeoff and air control, a tank spec
  feels heavier and more grounded).

### B. Right thumb — 1x2x3 staircase hotbar and overlays

- **Staircase active hotbar (1x2x3):** up to **6 active abilities** arranged for the right thumb — 1 button on
  the bottom row, 2 on the middle row, 3 on the top row.
- **Strict active vs. passive separation.** Every staircase slot must be an *activated* skill (attacks,
  heals, defensive cooldowns, mobility). All passives, buffs and on-hit triggers live in a separate
  **Overlay menu** so the combat HUD stays clean.

### C. Targeting and combat rhythm

- **Smart auto-target by default, manual facing as a toggle.** Combat resolves around automatic target
  selection (nearest / prioritised enemy in front of the player) so classes play smoothly without screen
  tapping. Disabling auto-target makes directional attacks fire straight along the facing direction.
  Positioning and dodging telegraphs carry the primary tactical weight.
- **Melee vs. ranged auto-attack rules:**
  - Melee auto-attacks swing freely while moving.
  - Ranged auto-attacks (wand, staff, bow, gun) require the player to stand still (`velocity == 0`) to fire —
    this is what creates kiting and stutter-step depth.
- **Spell movement rules:** every spell resource carries `can_cast_while_moving: bool`. Fire Mage's Scorch is
  weaker, casts while moving and ramps procs; Fireball hits hard with a long cast bar and cannot be cast
  while moving.

## 4. Classes, resources & spec architecture

- **Universal class design:** each class shares a pool of core spells and effects available across all specs,
  plus **3 specializations**, each granting unique spec spells and altering playstyle.
- **Loadout cap:** up to **6 active** and **6 passive** skills (fewer at low level).
- **Spellbook swapping:** free outside combat with near-zero penalty early on; a small respec cost appears at
  higher levels.
- **Class resources and combo systems (WoW-inspired):**
  - **Warrior — Rage:** generated by dealing and taking damage, decays out of combat.
  - **Mage — Mana + spec combo charges:** for Fire Mage, crits and Scorch casts generate **Heating Up**
    charges that empower or instant-cast heavy finishers.
  - *Post-slice:* Paladin (Mana + Holy Power), Rogue (Energy + Combo Points), Hunter (Focus + Companion/Pet).

## 5. Itemization, slots & universal haste

### A. Visual rig and equipment slots

- **Standardized 128×128 skeleton.** Every visible armour / weapon sprite is a 128×128 transparent PNG
  centred on an invariant humanoid origin at **(64, 64)**, so any helm, chest, leg, cloak and weapon combine
  without offsets.
- **Visible armour slots (4):** Helm, Chest, Legs, Cloak. Each carries Armor, Stamina (HP), one
  spec-adaptive primary stat (Strength for Warrior, Intellect for Mage, Agility for Rogue/Hunter later) and
  up to 2 secondary stats (Haste, Crit, Mastery, Move Speed).
- **Non-visual jewellery and utility slots (4):**
  - **2 Rings:** secondary/utility stats only (Haste, Crit, Mastery, Resistances, Move Speed; no primary).
  - **1 Amulet:** high secondary stats plus +1 rank modifiers to specific class/spec skills or passives.
  - **1 Trinket:** rule-breaker slot reserved for on-use effects or internal-cooldown procs, leaving room for
    future item bonus and set effects.

### B. Weapon and off-hand system (separate auto-attack engine)

Every weapon has its own built-in auto-attack, separate from class spells, defined in data by `damage_min`,
`damage_max`, `aps` (attacks per second), `range_tiles` and `damage_school`
(**Physical, Fire, Frost, Arcane, Shadow, Holy, Nature**).

- **1H:** dagger, mace, sword, gun, wand.
- **2H:** mace, sword, bow, gun, staff.
- **Off-hands:** shield, spell tome, quiver, dual wield (a second 1H weapon).
- **Spec restrictions:** specs enforce valid weapon categories — Guardian Warrior uses 1H sword/mace/dagger +
  shield; Fire Mage uses 2H staff, or 1H wand/dagger/sword + spell tome.

### C. Universal haste scaling (zero manual tuning)

Every time-based mechanic scales from a single multiplicative Haste stat (`haste_pct`, e.g. `0.25` for 25%):

```
Effective APS        = Base APS × (1.0 + Haste)
Effective Cast Time  = Base Cast Time / (1.0 + Haste)
Effective GCD        = max(0.75, Base GCD / (1.0 + Haste))
Effective Spell CD   = Base CD / (1.0 + Haste)   # only when haste_reduces_cd = true
```

## 6. Tower chamber progression (two-phase loop)

1. **Phase 1 — the scripted gatekeeper run.** Each Tower Chamber starts as a handcrafted, scripted
   two-screen instance that introduces the chamber's enemy types and hazards and culminates in a
   **Power-Check Boss**. If the boss is too strong, the player retries to improve execution or farms earlier
   cleared chambers.
2. **Phase 2 — procedural exploration mode.** Defeating the Power-Check Boss unlocks both the next chamber
   and **Exploration Mode** for the cleared one: randomly generated modular **Cells** stitched together from
   that chamber's visual theme, enemies and loot tables — including build-defining unique effects.

## 7. First playable slice — exact, locked-in deliverables

Keep strict scope discipline. **Do not** implement Paladin, Rogue, Hunter, pets or procedural cell stitching
until this slice is fun and verified.

1. **Two playable specs only.**
   - **Guardian Warrior:** Rage, 1H weapon + shield, mobile melee auto-attacks, core defensive / cleave /
     interrupt actives and passives.
   - **Fire Mage:** Mana + Heating Up combo charges, 2H staff (or wand + tome), stationary-only ranged
     auto-attacks, mobile Scorch filler ramping into stationary Fireball / instant finisher bursts.
2. **Controls and HUD.**
   - 65% combat viewport / 35% bottom console.
   - Floating left movement joystick (hovers outside its bounds while held) + 1x2x3 right staircase hotbar
     (up to 6 actives) + passives/effects overlay menu + auto-target / manual-facing toggle.
3. **Chamber 1 — scripted gatekeeper instance.**
   - One handcrafted two-screen multi-tiered platformer instance with partial sight / shroud, 2–3 starter
     enemy types, basic gear drops that demonstrate the slot and Haste formulas, and Chamber 1's Power-Check
     Boss.

## 8. Long-term roadmap (post-slice)

1. **Procedural exploration mode:** modular cell stitcher for cleared chambers, plus unique item bonus effects.
2. **Full HUD customization mode:** drag, resize and mirror controls, saved to user config.
3. **Full class and spec roster:** the remaining 2 specs for Warrior and Mage, then Paladin, Rogue and Hunter
   with the companion/pet system.

---

## 9. Repository state today

Read this before proposing work; it is what the blueprint lands on.

| Blueprint requirement | State in the repo |
| --- | --- |
| 720×1280 portrait, mobile renderer, APK pipeline | **Keep.** `project.godot`, `.github/workflows/build-android-apk.yml` — verified working, direct download links live. |
| 128×128 paper-doll rig on invariant origin (64, 64) | **Keep, verify scale.** `scenes/combat/HeroPaperDoll.tscn`, `scripts/combat/PaperDollVisuals.gd`. |
| Platform physics, one-way platforms, multi-tier arenas | **Keep.** `scenes/combat/ArenaBase.tscn`, `scripts/ai/PlatformNavigator.gd` (the navigation half is reusable; its auto-pilot half is not). |
| Direct-control joystick + 1x2x3 staircase hotbar | **Missing.** Replace the tactics/chrono rows in `scenes/ui/combat/CombatHUD.tscn`. |
| Guardian Warrior / Fire Mage, Rage / Mana + Heating Up | **Deprecated names in place.** `autoload/GameState.gd` still carries Vanguard/Arcanist and the old spec set. |
| 4 + 4 equipment slots, weapon auto-attack engine, Haste formula | **Missing.** `autoload/LootManager.gd` uses Head/Chest/MainHand/OffHand/Cloak; `autoload/CombatMath.gd` uses the old damage schools. |
| Two-phase chamber progression, scripted Chamber 1 | **Missing.** Current wings are three-wave auto-battle arenas. |
| Data-driven `.tres` / `.json` definitions | **Missing.** Item and skill data are inline GDScript dictionaries. |

`docs/DEPRECATIONS.md` turns the "Missing / Deprecated" rows into an ordered retirement list with file and
line references. Nothing there is deleted until the replacement module it belongs to lands and passes the
creator's device test.

## 10. Slice build order (one module per approval)

Each step ends with a clean compile, an APK, and the creator's playtest report before the next begins.

1. **Control layer** — floating joystick, jump button, 65/35 split, placeholder hero with manual movement.
   Nothing else changes.
2. **Staircase hotbar + overlay** — 1x2x3 component, active vs. passive separation, auto-target / manual
   facing toggle wired to a dummy target.
3. **Data layer** — `.tres`/`.json` definitions for spells, weapons and items; Haste formulas in
   `CombatMath` against unit-style checks.
4. **Guardian Warrior** — Rage, melee auto-attack while moving, the six actives, passives in the overlay.
5. **Fire Mage** — Mana + Heating Up, stationary ranged auto-attack, Scorch / Fireball / finisher.
6. **Chamber 1** — scripted two-screen instance, shroud, starter enemies, Power-Check Boss, gear drops.
7. **Cleanup** — retire the deprecated systems listed in `docs/DEPRECATIONS.md` once nothing references them.
