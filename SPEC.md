# Dreadspire: The Ley-Vaults — SPECIFICATION v0.2 (DIRECT-CONTROL SLICE)

This spec implements [`CLAUDE.md`](CLAUDE.md), which is authoritative. Where the two disagree, `CLAUDE.md`
wins and this file is corrected. Everything below describes the **first playable slice only**; §8 of
`CLAUDE.md` holds the post-slice roadmap.

## 1. What changed from v0.1

| v0.1 (retired) | v0.2 (this spec) |
| --- | --- |
| Auto-battler: the hero plays itself | Direct control: player drives movement, jumps and every active ability |
| 5-tactic bar, AGGRO / KITE / DEF / AVOID / EXTRACT | None. The player decides by playing |
| Chrono-Astrolabe: 0.25× / 1× / 2× time scale and timeline freeze | None. No global time manipulation |
| 4×4 fog-of-war tile window | Partial shroud around unexplored edges of a ~2× screen chamber |
| Skill buttons + flasks on the console | Floating joystick (left) + 1x2x3 staircase hotbar (right) + overlay menu |
| Vanguard / Arcanist, 4 specs | Guardian Warrior, Fire Mage — 2 specs, locked scope |

**Kept:** 720×1280 portrait, Mobile renderer, 128×128 paper-doll rig, platform physics and one-way
platforms, the GitHub Actions APK pipeline.

**Carried over from the lore, but not yet restated by the blueprint:** the Dreadspire setting, the
Ley-Vault chambers, the Shared Stash and the extraction risk. The blueprint says nothing about extraction
or a run satchel, so treat those mechanics as **unconfirmed** rather than assumed — they are decided with
the creator before Chamber 1 is built.

## 2. Screen, engine and conventions

- **Engine:** Godot 4.3+, GDScript only, strictly typed where practical, Mobile/Compatibility renderer.
- **Viewport:** 720×1280 portrait, `canvas_items` stretch, `expand` aspect.
- **Split:** `CombatViewport` (65% height, 832 px) above `ActionConsole` (35%, 448 px). Both are `Control`
  nodes with anchors, not fixed offsets, so the mirror/resize pass later has something to move.
- **Placeholder gate:** every slice mechanic ships as shapes and debug colours first. Art is imported only
  after the creator confirms the feel.

## 3. Controls

### 3.1 Left thumb — floating joystick

- 360° analog joystick with a visible base ring and knob; **floating**: the base appears wherever the thumb
  first lands inside the console's left half, and the knob tracks the thumb even when it leaves the base.
- `velocity.x = axis.x * movement_speed`, `jump` button beside the joystick (jump is a button, not a swipe).
- Releasing outside the base returns the knob to centre without a stuck-input state; a second finger on the
  joystick is ignored.
- D-pad mode is a toggle in settings that swaps the joystick for four directional buttons — scaffolding only
  in this slice.

### 3.2 Right thumb — 1x2x3 staircase hotbar

- Six slots in a right-hugging staircase: bottom row 1, middle row 2, top row 3, each offset inward so the
  thumb reaches the top row without moving the palm.
- **Active only.** Cooldown sweep, resource cost tint, and a greyed state that names the reason (no Rage, no
  Mana, target out of range, can't cast while moving).
- **Overlay menu** opens from a small tab above the hotbar and lists passives, buffs and on-hit triggers as
  read-only icons with tooltips.

### 3.3 Targeting

- **Auto-target default:** nearest enemy inside a forward 180° cone, with a visible target marker ring.
- **Manual facing toggle:** directional attacks fire along `facing` with no target lock.
- Ranged auto-attacks only fire when the hero's horizontal velocity is zero; melee swings while moving.

## 4. Data layer (`.json` under `data/`)

All tuning lives in data; no magic numbers inside scripts.

`data/spells/guardian_shield_slam.json`

```json
{
  "id": "guardian_shield_slam",
  "name": "Shield Slam",
  "class": "guardian",
  "resource_cost": 20,
  "resource": "rage",
  "cast_time": 0.0,
  "cooldown": 6.0,
  "haste_reduces_cd": true,
  "can_cast_while_moving": true,
  "range_tiles": 2.0,
  "school": "physical",
  "damage_min": 14,
  "damage_max": 22,
  "effect": "stun_1s_armor_scaling"
}
```

`data/weapons/guardian_1h_sword.json`

```json
{
  "id": "rust_sword",
  "name": "Rusted Arming Sword",
  "category": "1h_sword",
  "damage_min": 6,
  "damage_max": 9,
  "aps": 2.1,
  "range_tiles": 1.0,
  "damage_school": "physical",
  "allowed_specs": ["guardian"]
}
```

`data/items/<id>.json` adds `slot`, `armor`, `stamina`, `primary_stat`, `primary_value`,
`secondary_stats` (max 2) and `transmog_id`. Slots: `helm`, `chest`, `legs`, `cloak`, `ring_1`, `ring_2`,
`amulet`, `trinket`.

## 5. Haste — one stat, every timer

`haste_pct` (0.25 = 25%) multiplies nothing else. In `autoload/CombatMath.gd`:

```
effective_aps(base)      -> base * (1.0 + haste)
effective_cast(base)     -> base / (1.0 + haste)
effective_gcd(base)      -> max(0.75, base / (1.0 + haste))
effective_cooldown(cd)   -> cd / (1.0 + haste)      # only if haste_reduces_cd
```

Cooldowns tick on `_process` with the scaled value already applied at cast time; there is no global
`Engine.time_scale` anywhere in the project.

## 6. Classes in the slice

### 6.1 Guardian Warrior — Rage

- Rage: +6 per auto-attack landed, +4 per hit taken, decay 2/s after 4 s out of combat, cap 100.
- Weapons: 1H sword / mace / dagger + shield. Melee auto-attacks swing while moving.
- Six actives: Shield Slam (interrupt/stun), Thunder Clap (cleave), Shield Block (defensive), Charge
  (gap closer), Rallying Shout (resource), Sunder Armor (debuff).
- Passives (overlay): Thick Skin (armor), Vengeance (Rage on damage taken), Second Wind (regen below 35% HP).

### 6.2 Fire Mage — Mana + Heating Up

- Mana: 100 cap, 2 %/s regen, 3 %/s spirit tick while standing still on a ley sigil.
- **Heating Up:** crits and Scorch casts add a charge (cap 3). At 3 charges, the next Fireball is cast
  instantly, and a charge is spent.
- Ranged auto-attacks: staff (2H) or wand + spell tome. **Stationary only.**
- Six actives: Scorch (mobile filler, ramps charges), Fireball (stationary, long cast, heavy),
  Flame Strike (instant finisher, spends charges), Frost Nova (root), Blink (short teleport), Barrier.
- Passives (overlay): Ignite (Fire DoT on crit), Critical Mass (crit chance), Kindling (charge on crit).

## 7. Chamber 1 — scripted gatekeeper instance

- One handcrafted two-screen chamber, roughly 22×9 tiles, three elevation tiers, two one-way platforms and
  one hazard pit.
- Partial shroud: tiles more than 8 tiles from the hero fade to black; unexplored edges stay dark until
  visited.
- Enemies: 2–3 starter types (melee bruiser, ranged caster, patroller), placed by hand.
- Drops: one helm, one chest, one weapon and one ring, so the slot and Haste formulas are demonstrable in a
  single run.
- **Power-Check Boss** at the chamber's end: a two-phase elite that punishes standing still and rewards
  interrupting its cast.

## 8. Definition of done for the slice

1. Both specs playable end to end in Chamber 1 with direct control; no auto-pilot anywhere.
2. Haste visibly changes auto-attack speed, cast time and cooldowns when gear changes.
3. The creator has played a fresh APK on their own phone and called it fun.
4. Every deprecated system in `docs/DEPRECATIONS.md` is deleted once unreferenced.
