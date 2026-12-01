# DREADSPIRE: THE LEY-VAULTS — MASTER SPECIFICATION (PLAYABLE SLICE v0.1)

## 1. LORE & WORLD IDENTITY
- **Setting:** **Dreadspire**, an impossibly tall, gravity-warped gothic citadel built atop the **Sundering Nexus** by the mad Archmage **Malakor**. Inside the Spire, reality fractures into distinct pocket-realms (*The Undercroft*, *The Scorched Menagerie*, *The Grand Ballroom*, *The Inverted Astral Observatory*, and *The Fractured Apex*).
- **Player Role (The Nexus-Binder):** Stationed at the **Sanctum Landing** (home to the account-wide **Shared Stash** and **Transmog Mirror**), you project an **Astral Tether** into mortal champions, commanding their combat instincts like a *World of Warcraft* pet while manipulating a **Chrono-Astrolabe** to slow or freeze time.
- **Stakes & Extraction:** Loot collected during a run sits in the temporary **Run Satchel**. Reaching an **Extraction Beacon** or clearing the wing transfers Run Satchel items to the **Shared Stash**. Dying snaps the champion's soul back to Sanctum Landing—preserving **XP, Level, Talent Points, Currency, Equipped Gear, and Shared Stash**, while forfeiting unextracted items in the **Run Satchel**.

## 2. ENGINE, VIEWPORT & VISUAL RULES
- **Engine:** Godot 4.3+ (GDScript only, strictly typed variables, Mobile/Compatibility renderer for smooth Android performance).
- **Viewport:** Portrait `720x1280` default (`canvas_items` stretch, `expand` aspect), built with responsive `Control` anchors so Landscape (`1280x720`) toggle can be enabled cleanly later.
- **Visual Direction:** Modern *Path of Exile* gothic dark-fantasy UI (crimson/blue globes, dark iron/stone panels) paired with a *World of Warcraft* style ability hotbar, a 5-button tactics bar, and side-view 2D paper-doll character visuals (*MapleStory*/*Terraria* modular armor layers).
- **v0.1 Zero-Art Placeholder Rule:** Build modular 2D paper-doll rigs (`Head`, `Chest`, `Legs`, `MainHand`, `OffHand`, `Cloak`) using distinct color-coded `Polygon2D` layers with clean outlines so live gear swapping and Transmog overrides work immediately before custom art assets are imported.

## 3. COMBAT, PACING & CONTROLS
- **Platformer Auto-Battler:** No virtual joystick. Heroes automatically run, jump onto higher platforms, drop through one-way platforms, and execute their 4-ability priority rotation.
- **Tactics Bar (Player Controlled, 5 Behaviors):**
  1. `AGGRO`: Advances toward enemy clusters, uses gap-closers, holds optimal range (melee for Vanguard, mid-range for Arcanist).
  2. `KITE`: Holds a stand-off band (190px melee / 300px Arcanist), giving ground when enemies close while still casting anything that lands.
  3. `DEF`: Holds current platform elevation, kites backward if enemies close into melee (Arcanist), jumps platforms only to avoid floor hazards or corner traps.
  4. `AVOID`: Disengages completely — deals no damage — and retreats to the safest reachable platform.
  5. `EXTRACT`: Breaks off and sprints directly to the **Extraction Beacon**. The satchel only banks under this tactic.
- **Tactical Pings:** Tapping an enemy assigns a priority target mark; tapping a platform places a temporary "Move To" beacon.
- **Chrono-Astrolabe (Time-Scale & Pause):**
  - Speed toggles/holds: `0.25x` (Tactical Slow-Mo), `1.0x` (Normal), `2.0x` (Fast-Forward) via `Engine.time_scale` without breaking physics or cooldown timers.
  - **Timeline Freeze (Pause & Loadout Swap):** Enabled in Campaign wings (pauses combat to swap Specs, Equipment, Flasks, and Transmog). Locked (`can_midrun_swap = false`) in Endgame Fractured Apex instances.
- **Flask Belt:** 3 Health Flasks + 5 Resource Flasks (Rage/Mana). Manually activated by player tap; charges refill on kills and shrine checkpoints.

## 4. CLASSES, SPECS & CROSS-CLASS ITEMIZATION (v0.1)
- **Vanguard (Resource: Rage — generated on hit/damage taken):**
  - *Juggernaut (Tank/AoE):* Shield Slam (stun/armor scaling), Seismic Wave (ground AoE), Iron Fortress (damage reduction + thorns), Charge (gap-closer).
  - *Berserker (Bleed/Speed):* Rending Strike (stacking Physical Bleed DoT), Whirlwind (multi-hit AoE), Bloodlust (attack/move speed), Leap Slam (platform jump + AoE).
- **Arcanist (Resource: Mana — regenerates over time + Flasks):**
  - *Pyromancer (Burst/Ignite DoT):* Fireball (projectile + splash), Flame Pillar (delayed high-damage ground AoE), Combustion (spreads active Ignites), Blink (teleport away from melee).
  - *Shadowweaver (Chaos/Corruption DoT):* Void Bolt (piercing projectile), Blight Pool (stacking Chaos DoT zone), Soul Siphon (leeches HP from DoT-afflicted enemies), Phase Shift (brief invulnerability + move speed).
- **Cross-Class Gear & Transmog Mirror:**
  - Equipment is NOT class-locked; weapons and armor drop with affixes targeting specific damage schools (`Physical`, `Fire`, `Cold`, `Lightning`, `Chaos`), DoT modifiers, and `Elemental Resistances` (75% default cap).
  - Collecting any gear piece permanently unlocks its visual appearance ID in the account-wide `TransmogMirror`.
