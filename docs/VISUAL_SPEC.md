# Visual spec: what Gemini's files must look like

The game reads two optional files. With neither, it looks exactly as built. **No format came from Gemini Studio, so
this is the game's format: Gemini's export has to follow it.** Give Gemini this page and
`docs/visual_spec.example.json` (today's main colours, ready to edit).

- `data/visual_spec.json`: colours and light numbers
- `assets/gemini_manifest.json`: only needed if a picture is not at its default path

Colours are `"#rrggbb"` or `"#rrggbbaa"`. Any key may be left out. A bad value is warned about and ignored.
Names ignore case, spaces, hyphens and a leading "The" (`porcelain_queen` = `Porcelain Queen`).

## areas
Names: `college`, `bedroom`, `midnight`, `arrival_field`, `emberfall`, `snooze_fields`, `porcelain`, `bell`. `default` applies
to all of them; a named area wins. A new scene is picked up under its file name.

| Key | What |
|---|---|
| `sky_horizon`, `sky_top`, `sky_cloud` | painted sky (outdoor areas) |
| `horizon_haze` | colour the far hills fade into (defaults to `sky_horizon`) |
| `background_color` | indoor areas |
| `ambient_color`, `ambient_energy` (0–2) | ambient light |
| `fog_color`, `fog_density` (0–0.05) | fog; 0.011–0.026 is normal |
| `sun_color`, `sun_energy` (0–3), `sun_angle` `[x,y,z]` | key light, outdoor areas |
| `rim_light_color` | back light |
| `dust_color` | floating motes and dust puffs |
| `glow` (true/false), `glow_intensity` (0–2), `bloom` (0–0.5) | halos |
| `primary`, `accent` | porcelain only: the china and its blue (kept below 75% brightness) |

## characters
Names: `amoras`, `momoras`, `pip`, `auntie_antenna`, `tallow`, `collector`, `pallid`, `greywether`, `sir_napsalot`,
`marrow`, `drowseman`, `dummy`, `juniper`, `chipped`, `lantern_witch`, `porcelain_queen`, `hollow_keeper`.

`primary`, `secondary`, `accent` recolour the main clothes and hair (the example shows which each character has).
`rim` is the edge light. `emission` is the colour of the glowing parts.

## weapons
`hearthblade` and `quiet_spear`: `blade` (steel), `glow` (after the Awakening only), `particles` (trail and embers).

## combat
`telegraph_red`, `telegraph_yellow`, `telegraph_blue` (icons and the on-screen legend), `hit_spark`,
`thunderclap`, `hearth_surge`, `corruption_drain` (drained land and Pip), `health_amoras`, `health_momoras`,
`health_enemy` (all enemies).

## shaders
`ignition`, `ignition_trail`, `static` (spear), `afterimage`, `hair_static`, `static_collar`, `dream_bridge`,
`porcelain_shield`, `drain_grey`. `ignition` and `static` win over the weapons' `glow`.

## ui
`panel_bg`, `panel_border`, `panel_glow`, `text`, `accent`, `button_bg`, `button_focus`, `objective`, `optional`,
`success`, `danger` (red telegraph, if `combat.telegraph_red` is not set), and `speakers` (name → colour).

## Pictures
PNG (or WebP/JPG) at `assets/<slot>.png`. A missing one leaves the built-in art.

| Slot | Shown | Suggested size |
|---|---|---|
| `ui/store_banner` | store page art (the game writes the title and blurb over it) | 1000×708 |
| `ui/review_avatar` | the reviewer's face | 64×64 |
| `backgrounds/midnight_bg` | TV at midnight | 1920×1080 |
| `portraits/<speaker>` | beside the name badge, e.g. `portraits/amoras` | 256×256 |
| `ui/title_logo` | "BEYOND DREAMS" title card (transparent) | 1600×400 |
| `ui/end_card` | behind the end card | 1920×1080 |
| `skies/<area>` | whole sky, equirectangular (outdoor areas) | 2048×1024 |
| `textures/ground_<area>`, `textures/path_<area>` | tiled every 6 m, seamless | 512×512 |
| `vfx/particle` | every particle (white on transparent) | 64×64 |
| `vfx/trail` | sword and spear trails | 256×64 |

There is one ending so far, so there is one end card. Pictures are not put on character or prop meshes: those are
code-built without texture coordinates.

Manifest, only for other file names:

```json
{ "assets": { "ui/title_logo": "res://assets/art/logo_v2.png" } }
```

## Testing a spec
In a debug build, `VISUAL_SPEC_DIR=<folder>` loads `<folder>/data/` and `<folder>/assets/` instead.
`--headless --path . -s tests/spec_dump.gd` prints the colours and lights; compare two runs to see what a spec changes.

**Exported builds:** add `*.json` to the export preset's non-resource filter (dialogue.json needs it too), and open the
project once in the editor after adding pictures so they are imported.
