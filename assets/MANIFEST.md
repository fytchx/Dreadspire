# Dreadspire Asset Manifest — Vertical Slice

Every art asset the slice needs, at the exact size the renderer expects. Drop files into the
paths below with the given names; nothing in code needs changing to pick them up.

## 1. Grid, scale and import rules

| Rule | Value |
| --- | --- |
| Tile size | 16x16 px source |
| Tile display scale | 3x nearest-neighbour (48 px on screen) |
| Viewport | 720x1280 portrait |
| Tiles across the viewport | 15 (720 / 48) |
| Arena width | 24-36 tiles (1152-1728 px), scrolls inside the viewport |
| Palette | Dark iron, stone, crimson and arcane blue; one accent per school |
| Import | Filter **Nearest**, Mipmaps **Off**, uncompressed for pixel art |
| Transparency | PNG-32, true alpha, no matte |

Pixel art is authored at source resolution and scaled by integer factors only. Never hand-draw
at display size — a 16 px tile and a 48 px tile can't share a grid.

## 2. Folder layout and naming

```
assets/
  rig/        rig_<layer>_<material>_v01.png
  tiles/      tile_<set>_atlas.png
  enemies/    enemy_<name>_<anim>_<frames>.png
  vfx/        vfx_<effect>_<frames>.png
  hud/        hud_<element>_<variant>.png, icon_tactic_<name>.png
  fonts/      <family>-<weight>.ttf
  CREDITS.md
```

Lowercase, hyphenated, versioned with `_v01`. One asset per file; no sprite sheets mixing
categories.

## 3. Player rig — 128x128 layers

All six wearable layers share one **128x128 transparent canvas**, mannequin origin at
**(64, 64)**, drawn at 1x (no scaling on screen). Character body occupies roughly 56 px tall
centred on the origin; the remaining canvas is headroom for cloak, weapon and helm overhang.

| Layer | File | Notes |
| --- | --- | --- |
| Head | `rig_head_<material>_v01.png` | Origin at neck socket, (64, 64) |
| Chest | `rig_chest_<material>_v01.png` | Overlaps head bottom by 2 px |
| Legs | `rig_legs_<material>_v01.png` | Feet land on y=120 |
| Cloak | `rig_cloak_<material>_v01.png` | Draws behind chest; may use full canvas |
| MainHand | `rig_mainhand_<weapon>_v01.png` | Grip point documented in filename suffix |
| OffHand | `rig_offhand_<item>_v01.png` | Shield or tome, mirrors MainHand rules |

Each layer is a single static frame. The engine swings, bobs and tints; the artist supplies one
clean pose per layer.

## 4. Tilesets — 16x16

| Set | File | Contents |
| --- | --- | --- |
| Sanctum / Wing terrain | `tile_stone_atlas.png` | Solid, corner, edge, one-way platform, drop-through lip |
| Dressing | `tile_decor_atlas.png` | Ley-Statue, brazier, rubble, chains, banner |
| Hazards | `tile_hazard_atlas.png` | Flame vent, spike, arcane rift (4-frame loop) |

Atlas layout is a plain grid of 16x16 cells at 1 px padding; the engine slices by index.

## 5. Enemies — 128x128 canvas

| Enemy | Animation strip | Frames |
| --- | --- | --- |
| Scorched Hellhound | `enemy_hellhound_walk.png` | 4 |
| Cinder Imp | `enemy_imp_walk.png` | 4 |
| Bone Warden | `enemy_warden_walk.png` | 4 |
| Kar'gath (boss) | `enemy_kgargath_walk.png` | 6 |

Shared strips for all enemies: `_attack` (4), `_hit` (2), `_death` (6). Strips run left to
right on one row; the engine flips for facing.

## 6. VFX — 32x32, 3x scale

| Effect | File | Frames |
| --- | --- | --- |
| Physical hit spark | `vfx_hit_physical.png` | 4 |
| Fire burst | `vfx_hit_fire.png` | 6 |
| Cold shatter | `vfx_hit_cold.png` | 6 |
| Lightning arc | `vfx_hit_lightning.png` | 4 |
| Chaos bloom | `vfx_hit_chaos.png` | 6 |
| Heal / flask | `vfx_heal.png` | 8 |

## 7. HUD

| Element | File | Size | Notes |
| --- | --- | --- | --- |
| Panel frame | `hud_panel_9slice.png` | 48x48 | 16 px borders, 9-slice, dark iron |
| Bar frame | `hud_bar_frame.png` | 480x48 | Stretches to 720 |
| Health globe | `hud_globe_health.png` | 96x96 | Crimson fill, glass highlight, empty frame separate |
| Resource globe | `hud_globe_resource.png` | 96x96 | Arcane blue; same silhouette as health for symmetry |
| Chrono dial | `hud_chrono_dial.png` | 128x128 | 4 notches at 0.25x / 1x / 2x / freeze |
| Tactic icon — AGGRO | `icon_tactic_aggro.png` | 32x32 | Crossed blades, 2x = 64 px on screen |
| Tactic icon — KITE | `icon_tactic_kite.png` | 32x32 | Boot with motion streaks |
| Tactic icon — DEF | `icon_tactic_def.png` | 32x32 | Raised shield |
| Tactic icon — AVOID | `icon_tactic_avoid.png` | 32x32 | Eye with slash |
| Tactic icon — EXTRACT | `icon_tactic_extract.png` | 32x32 | Rift tear |

Tactic icons are one file each; the engine dims the inactive ones with a modulate tint, so do
not author separate lit/unlit versions. Touch targets stay at least 44 px regardless of icon size.

## 8. Fonts

Two families, both `.ttf`, both OFL.

| Slot | File | Use |
| --- | --- | --- |
| Display | `fonts/dreadspire-display.ttf` | Wing headers, boss names, outcome banners |
| Text | `fonts/dreadspire-text.ttf` | Numbers, logs, buttons, tooltips |

Hard constraint: the text face must stay legible at **14 px** on a 720-wide portrait screen.
Many decorative display fonts fail this — test before committing. Use tabular numerals for
health, damage and cooldown figures.

## 9. Licensing

- Allowed: **CC0**, **OFL**, **CC BY 3.0/4.0** (with attribution).
- Not allowed: NC, ND, "personal use only", anything requiring payment or an account to use.
- Every third-party file gets an entry in `assets/CREDITS.md`: title, author, source URL,
  licence. This repository is public, so licences ship with the assets.
- AI-generated or hand-made originals are marked "Original — no licence required".

## 10. Where to source

| Need | Look for |
| --- | --- |
| Tilesets, HUD frames | Kenney packs (CC0) — consistent, complete, safe |
| Character rigs | OpenGameArt CC0 modular character sets on a 128x128 grid |
| Enemy sprites | OpenGameArt CC0 creature packs; trim to canvas, don't rescale |
| VFX | OpenGameArt CC0 effect sheets; re-cut into the strips above |
| Tactic/HUD icons | game-icons.net (CC BY 3.0 — credit required), or Kenney UI packs |
| Fonts | Google Fonts (OFL) — pick families with a true small-size text weight |

Whatever you gather, check it against the table sizes first: rescaling a 24 px sprite up to a
128 px canvas will blur it. Regenerate or pick a larger source instead.

## 11. Not needed yet

Sound effects and music are out of scope for this manifest; the slice has no audio bus wired
up yet. Capture candidates as you find them, but nothing here references them.
