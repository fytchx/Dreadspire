# Dreadspire: The Ley-Vaults (Playable Slice v0.1)

A 2D side-scrolling platformer ARPG auto-battler built in **Godot 4.3+**, blending *Path of Exile* itemization and elemental resistance checks, *World of Warcraft*-style tactical behavior control (Tactics) and transmog collection, and *Karazhan*-inspired haunted arcane spire wings.

## Features in Playable Slice v0.1
- **Portrait-First Adaptive UI (`720x1280`):** Dark-fantasy gothic HUD with Health/Resource globes, 4-button priority ability bar, 3 Health + 5 Resource flasks, a 5-button Tactics bar (`AGGRO`, `KITE`, `DEF`, `AVOID`, `EXTRACT`), and Chrono-Astrolabe speed controls (`0.25x`, `1.0x`, `2.0x`, plus `Timeline Freeze` loadout pause).
- **2 Playable Classes & 4 Specializations:**
  - **Vanguard** (*Juggernaut* & *Berserker*) — Rage resource, melee gap-closers, ground slams, and stacking Bleeds.
  - **Arcanist** (*Pyromancer* & *Shadowweaver*) — Mana resource, projectile/AoE spells, Ignite & Chaos DoTs, and defensive blinks.
- **2D Modular Paper-Doll & Transmog Mirror:** Real-time visual armor/weapon layer swapping (`Head`, `Chest`, `Legs`, `MainHand`, `OffHand`, `Cloak`) with an account-wide Transmog Mirror override system.
- **Wing 2 Arena (`The Scorched Menagerie & Demon-Forge`):** 3-tier platformer arena with one-way drop-through floors, jump arcs, enemy waves, a Fire-damage Forge-Warden boss, and Extraction Beacon loot banking.
- **Automated Android APK Builds:** Pushing to `main` triggers `.github/workflows/build-android-apk.yml` to compile `dreadspire-v<version>-<short sha>.apk` and publish it as a GitHub Release asset, so every build is a direct download traceable to its commit.

## Project Layout
```
autoload/   GameState, CombatMath, LootManager (registered in project.godot)
scenes/
  main/     Main.tscn + MainController (arena/HUD/modal wiring)
  combat/   ArenaBase, EnemyBase, HeroPaperDoll
  ui/       CombatHUD, LoadoutModal and their controllers
scripts/
  ai/       HeroAI, PlatformNavigator
  combat/   ArenaController, EnemyController, SkillExecutor, PaperDollVisuals
```

## Running
Open the folder in Godot 4.3+ and press Play (main scene: `scenes/main/Main.tscn`).

## Test it yourself on Android

Every push to `main` publishes its own release with the `.apk` attached directly — no zip, no sign-in. Two ways in:

**Newest build, one permanent link:**

```
https://github.com/fytchx/Dreadspire/releases/download/latest/dreadspire-latest.apk
```

**Any earlier build** — go to [Releases](https://github.com/fytchx/Dreadspire/releases), open the build you want (tagged `build-<short sha>`, titled `dreadspire-v<version>-<short sha>`) and tap the `.apk` under Assets.

Open the link on the phone, allow "install unknown apps" when Android asks, install, launch.

Builds are signed with one fixed debug key (`.github/android/debug.keystore.b64`, decoded in CI, password `android`), so a new build installs straight over the previous one. If you ever installed a build from before that key existed, uninstall it once first.

Playable slice checks: the 5-button Tactics bar (`AGGRO`, `KITE`, `DEF`, `AVOID`, `EXTRACT`), `Timeline Freeze` opening the loadout panel, the `0.25x / 1.0x / 2.0x` speed buttons, and extraction banking the satchel only after the beacon.

Artifacts on the run page still exist as a backup (a `.zip`, expires after 90 days); the release assets do not expire.
