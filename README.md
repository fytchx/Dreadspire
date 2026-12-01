# Dreadspire: The Ley-Vaults

A **direct-control 2D side-scrolling action RPG** — a "Pocket-MMO" dungeon crawler for Android — built in
**Godot 4.3+**. You drive the character yourself on a portrait phone: a floating thumb joystick on the left,
a 1x2x3 staircase ability console on the right, WoW-style classes and itemization behind it.

> **Direction change.** The earlier auto-battler build (Tactics bar, Chrono-Astrolabe time controls, 4×4
> fog-of-war) is retired. [`CLAUDE.md`](CLAUDE.md) is the master blueprint and wins over every other
> document; [`SPEC.md`](SPEC.md) is the slice spec that implements it; [`docs/DEPRECATIONS.md`](docs/DEPRECATIONS.md)
> tracks which old systems still have to come out.

## The slice being built

- **Guardian Warrior** — Rage, 1H weapon + shield, melee auto-attacks that swing while you move.
- **Fire Mage** — Mana + Heating Up charges, staff or wand + tome, ranged auto-attacks that need you to stand still.
- **Chamber 1** — one handcrafted two-screen instance with shroud at the edges, 2–3 enemy types, gear drops
  that demonstrate the slot and Haste formulas, and a Power-Check Boss.
- **The console** — 65% combat viewport, 35% thumb deck: floating joystick left, 1x2x3 staircase hotbar right,
  passives in a separate overlay, auto-target with a manual-facing toggle.

## Project layout

```
autoload/   GameState, CombatMath, LootManager (registered in project.godot)
scenes/
  main/     Main.tscn + MainController (scene wiring)
  combat/   ArenaBase, EnemyBase, HeroPaperDoll
  ui/       CombatHUD, LoadoutModal and their controllers
scripts/
  ai/       PlatformNavigator (reused), HeroAI (retires with the auto-battler)
  combat/   ArenaController, EnemyController, SkillExecutor, PaperDollVisuals
CLAUDE.md   master blueprint and AI collaboration rules
SPEC.md     slice specification
docs/       deprecation map
```

## Running

Open the folder in Godot 4.3+ and press Play (main scene: `scenes/main/Main.tscn`). Headless import check:

```
godot --headless --path . --quit
```

## Test it yourself on Android

Every push to `main` publishes its own release with the `.apk` attached directly — no zip, no sign-in.

**Newest build, one permanent link:**

```
https://github.com/fytchx/Dreadspire/releases/download/latest/dreadspire-latest.apk
```

**Any earlier build** — open [Releases](https://github.com/fytchx/Dreadspire/releases), pick the build you
want (tagged `build-<short sha>`, titled `dreadspire-v<version>-<short sha>`) and tap the `.apk` under Assets.

Open the link on the phone, allow "install unknown apps" when Android asks, install, launch.

Builds are signed with one fixed debug key (`.github/android/debug.keystore.b64`, decoded in CI, password
`android`), so a new build installs straight over the previous one. If you installed a build from before that
key existed, uninstall it once first.

Artifacts on the run page still exist as a backup (a `.zip`, expires after 90 days); release assets do not
expire.
