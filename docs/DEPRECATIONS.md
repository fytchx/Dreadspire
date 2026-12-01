# Deprecation map

[`CLAUDE.md`](../CLAUDE.md) retires the auto-battler design. This file is the removal list: what goes, what
replaces it, and the step in `CLAUDE.md` §10 at which it can be deleted. **Nothing here is deleted before the
replacement module passes the creator's device test** — the game must keep launching and building an APK at
every step.

Line numbers are from the commit this file was written at and drift as the retrofit proceeds; the symbol
names are the durable reference.

## Keep — do not touch

| Path | Why |
| --- | --- |
| `project.godot` | 720×1280 portrait, Mobile renderer, autoload registration. The blueprint depends on it. |
| `.github/workflows/build-android-apk.yml`, `.github/android/debug.keystore.b64` | Working direct-download APK pipeline, verified live. |
| `scenes/combat/HeroPaperDoll.tscn`, `scripts/combat/PaperDollVisuals.gd` | 128×128 rig; verify the origin truly sits at (64, 64) before new art lands. |
| `scenes/combat/ArenaBase.tscn`, `scripts/ai/PlatformNavigator.gd` | Tiles, one-way platforms and platform querying are reusable; only the auto-pilot caller goes. |
| `autoload/LootManager.gd` (transmog half) | The Transmog Mirror is compatible with the new armour slots. |
| `scripts/combat/SkillExecutor.gd`, `scripts/combat/EnemyController.gd` | Reused by both new specs and the Chamber 1 enemies. |

## Retire — with the step that replaces it

### 1. Auto-pilot AI — retires at step 1 (control layer) and fully at step 4/5

| Symbol | Location | Replaced by |
| --- | --- | --- |
| `HeroAI` (whole file, ~270 lines) | `scripts/ai/HeroAI.gd` | `PlayerController` driven by the joystick; the AI only returns later as the Phase 2 Exploration enemy brain. |
| `recalculate_stats()` HP-ratio trick, stand-off bands, threat scoring | same file | Haste-scaled cast/AutoAttack timers in `CombatMath`. |

### 2. Tactics bar — retires at step 2 (staircase hotbar)

| Symbol | Location | Replaced by |
| --- | --- | --- |
| `enum Tactic` + `TACTIC_NAMES` | `autoload/GameState.gd:10-24` | Deleted. No behaviour control exists in the new design. |
| `current_tactic`, `set_tactic()`, `signal tactic_changed` | `autoload/GameState.gd:26,156-158` | Deleted. |
| `tactic_*_btn` nodes, `tactic_changed` wiring, `_refresh_tactic_highlight()` | `scenes/ui/combat/HUDController.gd:23-27,44-48,69,136` and the `TacticRow` in `scenes/ui/combat/CombatHUD.tscn` | `StaircaseHotbar.gd` (1x2x3) and `PassiveOverlay.gd`. |

### 3. Chrono-Astrolabe — retires at step 2

| Symbol | Location | Replaced by |
| --- | --- | --- |
| `current_speed`, `set_speed()`, `Engine.time_scale` writes | `autoload/GameState.gd:27,160-164` | Deleted. **No `Engine.time_scale` anywhere.** |
| `is_timeline_frozen`, `toggle_freeze()`, `get_tree().paused` | `autoload/GameState.gd:28,166-173` | Loadout opens from a HUD button, not by freezing time. |
| `is_timeline_frozen` guards | `scenes/main/MainController.gd:32,39` | Plain pause / modal handling. |
| `speed_*_btn`, `freeze_btn`, `ChronoRow` | `scenes/ui/combat/HUDController.gd:29-32` and `CombatHUD.tscn` | Deleted. |

### 4. Old class and spec names — retires at step 4 (Guardian Warrior)

| Symbol | Location | Replaced by |
| --- | --- | --- |
| Vanguard / Juggernaut / Berserker | `autoload/GameState.gd`, `scripts/ai/HeroAI.gd`, `LoadoutModal` | Guardian Warrior (single spec in the slice). |
| Arcanist / Pyromancer / Shadowweaver | same | Fire Mage (single spec in the slice). |
| `class_id` strings used by `LootManager` `allowed_specs` | `autoload/LootManager.gd` | `"guardian"` / `"fire_mage"`. |

### 5. Damage schools — retires at step 3 (data layer)

| Symbol | Location | Replaced by |
| --- | --- | --- |
| `DamageSchool` = PHYSICAL, FIRE, COLD, LIGHTNING, CHAOS | `autoload/CombatMath.gd:3-19` | PHYSICAL, FIRE, FROST, ARCANE, SHADOW, HOLY, NATURE. |
| `DOT_TICK_INTERVALS` keyed by the old schools | `autoload/CombatMath.gd` | Keys remapped; Ignite (Fire) and Shadow DoTs keep their tick tables. |
| Inline item and skill dictionaries | `autoload/LootManager.gd`, `scripts/ai/HeroAI.gd` skill table | `data/items/*.json`, `data/weapons/*.json`, `data/spells/*.json`. |

### 6. Equipment slots — retires at step 3

| Old | New |
| --- | --- |
| `Head` | `helm` |
| `Chest` | `chest` |
| `MainHand` / `OffHand` | weapon system: `weapon` (1H or 2H) + `offhand` (shield, tome, quiver, dual-wield 1H) |
| `Legs` (declared but unused), `Cloak` | `legs`, `cloak` |
| — | new: `ring_1`, `ring_2`, `amulet`, `trinket` |

Located at `autoload/LootManager.gd:12-62` and `GameState.unlock_transmog()`.

### 7. Extraction and run satchel — status unconfirmed

`signal run_state_changed`, the satchel/stash flow and `Tactic.EXTRACT` implement a risk mechanic the
blueprint does not restate. Do not delete and do not extend: bring it to the creator when Chamber 1 (step 6)

is designed.

## Phase 2 leftovers

`docs/` also records what must **not** be built early: Paladin, Rogue, Hunter, pets, procedural cell
stitching, and HUD drag/resize. They wait until the slice is fun (`CLAUDE.md` §8).
