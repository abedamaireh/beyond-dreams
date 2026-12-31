# CLAUDE.md — Beyond Dreams

Engine: Godot 4.7.2 Standard · GDScript · Compatibility renderer · Web export enabled
Deadline: 20 Dec 2026 · Team: [you] + [friend]
Game: Beyond Dreams — 3D story-driven action RPG. Local co-op + solo with AI brother. No online.
Competition: university "Prompt to Play" (game must be built with AI). The user directs, Claude writes the code.
Story designed by the user with DeepSeek. Original world, Adventure Time *vibe* only: no characters, names, art or places from the show.

## Reference docs (read when needed, not every session)
- docs/BEYOND_DREAMS_V2.1.md — locked game design (**only the M1 summary so far**; ask for the next village's design before going past Act 2)
- docs/EMBERFALL_SLICE.md — full vertical slice script (**complete: CS-S01–S13 + end card**)
- docs/SNOOZE_FIELDS.md — Act 2 brief and dialogue, verbatim
- docs/PORCELAIN.md — Act 3 brief and dialogue, verbatim
- docs/THE_BELL.md — Act 4: the bible outline + which lines Claude wrote
- docs/THE_SPIRE.md — Act 6 and the three endings, verbatim (+ what Claude added)
- docs/VISUAL_SPEC.md — format for Gemini's colours and pictures (+ visual_spec.example.json)

## Tools
- Editor: `C:\Users\ASUS\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
- Headless smoke test (run from this folder):
  `"C:\Users\ASUS\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s tests/smoke_test.gd`
  Takes ~8 min (cutscenes before Emberfall run at 4x, survival is shortened to 8 s). `SMOKE_VERBOSE=1` prints every
  check, `SMOKE_ONLY=porcelain` runs just Act 3 (both branches); `SMOKE_ONLY=pad` title + controller, `SMOKE_ONLY=bell` and `SMOKE_ONLY=spire` do the same for
Acts 4 and 6. A watchdog fails it after 1000 s. After adding a `class_name`, run once with `--headless --path . --import` first.
- Play: open `project.godot` in Godot, press F5.

## Current state
**Languages:** English / Arabic (`ui/lang.gd`, `data/ar.po`; button on the title and in Settings). The English string is the
translation key: any new or edited line needs its entry in ar.po, and text joined or formatted in code goes through `Lang.t()`.
**Input, title, saves (session 22):** `ui/pad.gd` (`Pad`, all static) owns devices: move actions, which device was used last,
`Pad.text("[E]  Talk")` (every prompt goes through it), rumble, `p2` (player 2's pad, -1 = solo). Fight buttons are
`Pad.DEFAULTS`. In co-op Momoras keeps `controlled = false`: ask `is_human()` for "a person plays him". Never connect
a lambda from a static function to an engine singleton: it crashes the game on quit. Walking is relative to the camera
(right stick / mouse drag); it looks north again after every dialogue. Presses during a move are buffered (0.28 s).
main.gd shows `scenes/title_scene.gd` + `ui/menu.gd` first (`skip_title` for tests). `GameState.save()` writes user://save.json
at the start of each set; tests use their own `save_path`. A new set or flag that later acts need goes in `STORY_SO_FAR` and
`CHAPTERS`. `Vista.path()` marks its material `path` (cobbles, frayed edges), so never share it with the ground.
**Upgrade pass (session 23):**
- Sound: `AudioManager.AREAS` gives each area its ambience bed, start/objective sting, detail noises and music (`enter_area`,
  `area_music`). `Combat` plays `fight_theme` and hands back to the area music. `babble_line()` speaks lines with no clip
  (`SPEECH` per speaker); `hush()` stops it. Files come from `tests/make_sounds.py` and `tests/make_music.py`.
- Fighters: `shield` / `max_shield` on Brother and `armor` / `max_armor` on Enemy soak half of each hit (`drain()` ignores
  them). `ui/fighter_bars.gd` draws the bars over heads; bosses also get the big bar in combat.gd (it replaced the list of
  enemies on the right). The Hollow Keeper and `no_bar` have no overhead bar: that would give the mirrors away.
  `_mend()` heals after `CALM_SECONDS`.
- Sparks: `Enemy.KINDS[..].pay` -> `GameState.coins`; `SHOP`, `buy()`, `upgrades`, `tea` are saved. `stall(at)` places a kettle.
- Arrivals and respawns end with `_walk_in(entry)`, for walkable areas only; the Spire is staged and has none.
- Fight bindings live in `Pad` (`DEFAULTS`, `rebind`), no longer in brother.gd. `Pad.zoom` is the camera distance.
- `main.restart_area()` restores `GameState.entry` (snapshot at the area's start) and reloads the main scene.
- Brothers: `CharacterLooks.OUTFITS` + `outfit` (saved in settings.cfg), `_hoodie()` builds both. `SIZES[..].big` scales the
  head joint. Hats, capes and crowns are `dream_parts`; `PrologueScene.redress()` swaps the rigs live.
**Roads, map, voices (session 24):**
- `main.gd` `_journey()`: after Acts 1, 2, 3 and 4 the player walks `scenes/road.gd` (one script, `ROADS[stretch]` per road)
  to the next village. `stop` = `{"road": i}` or `{"place": i}`; a set ends with its `leave(stop)` signal. The next act's
  index is saved when the road starts, `GameState.entry` is empty (no restart there), flags are put back afterwards.
- A finished village can be visited: `visiting` >= 0, `settle()` puts the set as its act left it, `visit_at()` lists who
  talks (`VIS_*`), `sign_at("on" / "back")` are the signposts. A visit never calls `play()` and writes no flags.
- Map: `ui/world_map.gd` on `menu.map_page()` (M, D-pad down, pause menu). Fast travel only between acts. `ui/mini_map.gd`
  is the round one in the corner; it draws `roads` (filled by `Vista.path()`) and whatever has a prompt.
- Film: `boss_card()` before each boss, `finisher()` after a won fight (`Fx.slow`), `place_title()`, and `_on_line_started`
  cuts between speakers. `CharacterRig.asleep` keeps the eyes shut.
- Voices: `AudioManager.read_line()` lets the system or browser voice read every line that has no recording (`TALK` per
  speaker); without one, or when switched off in the settings, the babble plays. A recording always wins.
- `Pad.real = false` in tests: a controller plugged into the PC must not press buttons in them.
Game flow (main.tscn → main.gd): College → Bedroom → Midnight → white flash → Arrival Field (CS-S04 + CS-S05)
→ fade → Emberfall (CS-S06 on arrival, then free roam) → Tallow: Talk, or Fight (real spar; win or lose, no game over)
→ gate opens → sunflower meadow → CS-S11 Pallid ambush (scripted latch on Momoras) → far edge of the meadow: CS-S12
Greywether, survive 90 s → Pip goes grey → CS-S13 Awakening, [U] special, The Pull → aftermath → black, slice end card
— Emberfall now fades into **Act 2, Snooze Fields**: Sir Napsalot → flower puzzle → gentle/grumpy wake + Ember of Warmth
→ straw-dummy mastery → (Marrow + 2 side quests) → Drowseman boss (Marrow dies at half health) → colour returns → end card
**The whole game is playable start to end (Act 5 was skipped: the Kettler's story is told on the Spire stairs).** Snooze Fields fades into **Act 3, Porcelain**: Juniper → the plate
(pop it: 3 Chipped; or see the dream bridge: a squeaky saucer wakes 1) → Ember of Memory + Juniper's question →
Lantern-Witch → Porcelain Queen (3 phases, the Witch dies) → Juniper joins. Side quest: Chip. Porcelain fades into
**Act 4, The Bell**: Auntie (first keeper) → sit with Momoras (courage choice) → Ember of Courage → Hollow Keeper →
Auntie shuts it in behind the garrison door. The Bell fades into **Act 6, The Spire**: climb (3 landings) → the
fire → battle at the door → the Collector (3 phases) → Three Roads (WAKE / KEEP / POUR) → that ending in the
Spire → the real bedroom + epilogue cards → end card ([R] plays again). Side quest (Act 4): ring the warning bell.
Act 6 objectives: "Climb the Spire." → "Stop the Collector."
Act 4 objectives: "Talk to Auntie Antenna at the garrison." → "Sit with Momoras by the tower." → "Face whatever answers
the bell." → "Stop the Hollow Keeper." → "Go on to Gone."
Act 3 objectives: "Find Juniper in Porcelain." → "Find a way to the Ember of Memory." → "Reach the Ember of Memory." →
"Talk to the Lantern-Witch." → "Face the Porcelain Queen." → "Defeat the Porcelain Queen." → "Go to The Bell." Act 2 objectives: "Find Sir Napsalot in Snooze Fields." →
"Wake Sir Napsalot." → "Practise on the straw dummies." → "Talk to Marrow." / "Face the Drowseman, north of the field." →
"Defeat the Drowseman." → "Go to Porcelain." Act 1 objectives: "Find out where you are." → "Find the village." → "Find Auntie at the bell tower."
→ "Find Tallow at the gate." → "Find Sir Napsalot in Snooze Fields." → "Snooze Fields." → "Survive." → "Snooze Fields." Side quests show under the
objective as OPTIONAL hints.
- `main.gd` — the director: letterbox bars, objective HUD (top-left), fades. Builds each entry of `SCENES`
  (.gd script or .tscn), plays its `dialogue_ids` in order, fades (white if `joined_beyond_dreams`, else black),
  next scene. After the **last** scene: fade to black + end card (text = `SLICE_END` in dialogue.json). A scene may define `play()` (awaited after its
  dialogue_ids) and `free_roam = true` (no letterbox outside dialogue). New scenes: append to `SCENES`.
- `scenes/prologue_scene.gd` — `PrologueScene` base for every story set (name kept from M1): `set_environment()`,
  `dream_light()` (peach sky + fog + key/back light), `ground()`, `sunflowers()`, `grass()`, `scatter()`, `solid()`
  (invisible collider), `character(who, pos, facing, parent)`, `rig_of(root)`, `turn_toward()`, `move_camera()`,
  `dialogue_ids`, `exit_fade`, `free_roam`, `dream`, `_on_cue(beat)` hook. Anyone in `brothers` (incl. NPCs) gestures
  and moves their mouth on their line; everyone else looks at them.
- `characters/` — `CharacterRig` (node "Body"): joints are plain nested Node3Ds, no Skeleton3D and no imported rigs. It
  animates itself: breathes, walks when it's moved, sways coat/hair. `pose(name)`, `play([[name, seconds, snap]])`,
  `relax()`, `stance`, `speak()`, `look_toward()`, `mood()`, `flash()`, `give_weapon()`, `set_weapon_glow()`, `grip`
  (left hand: props go here), `skin` (material; `grey_below` = the Pip drain). `character_poses.gd` = all poses as data
  (degrees; `_w` = windup). `character_looks.gd` = how each of the 8 characters and 4 weapons is built.
- `vfx/mesh_kit.gd` (`MeshKit`): merges coloured primitives into one mesh = one draw call. Colours are plain sRGB vertex
  colours; alpha < 1 = glowing part. Build every new prop with it. `vfx/fx.gd` (`Fx`, all static): burst, dust, ring,
  pierce, pop, ghosts, motes, hitstop, `sfx(name)`. Effects blend normally, NOT additively (additive turns white against
  the bright sky). `vfx/weapon_trail.gd`: sword/spear ribbon.
- `vfx/vista.gd` (`Vista`, all static, no collision) — the open-world layer: `horizon()` (hill ring, the Spire to
  the north, teapot mountains, dream trees, giant sunflowers, floating islands, sleeping sun; unshaded and fog-free with
  the haze baked in), `path()`, `hedge()` (roots and rocks as a natural boundary), `shafts()` (faked light beams),
  `birds()`, `critters()` (glowing moths, `shaders/critter.gdshader`, one draw call), `lanterns()`, `villagers()` (one mesh each, not rigs, they don't talk).
- `PrologueScene` scenery: `ground()` reaches 520 m (3 m grid in the middle, coarser outward, `far_hills()`);
  `sunflowers()` is tiled with a cheap far mesh beyond `FLOWER_LOD`; `far_field()` scatters flowers to the horizon;
  `dream_light()` scales each scene's fog density by 0.34. `FreeRoamScene.vista_pan()` is the arrival pan (E skips).
- `shaders/` — `toon` (characters, props), `ground` + `foliage` (both include `drain.gdshaderinc`, the Greywether's grey
  trail; `blight_z` drains everything north of it, set for Emberfall), `dream_sky`, `shockwave`, `critter`.
- `scenes/village.gd` (`Village`): builds Emberfall's roads, tall bell tower, houses, lamps, props, villagers, hedge boundary and gate doors.
- `scenes/porcelain.tscn` + `.gd` (Act 3) — a ravine of giant cups, plates and arches (three merged meshes: coloured /
  grey until the Queen falls / grey for good), drain map east and north (`drain_amount` → 0.4 afterwards). A crack across
  the ravine: the plate stands in one way over, the bridge is the other (walls and deck on collision layer 4; `height_at()`
  lifts followers). Juniper's glow and static are driven by `mood`; he "teleports" as static (`_move_juniper`).
  Chip and the Witch are followers (`_followers`), not fighters. Losing any fight = `respawn()` + PRC_RETRY.
- `scenes/queen_fight.gd` (`QueenFight`) — Enemy kind "Porcelain Queen": `shield` (only Hearth Surge), `hp_floor` (phases
  can't be skipped), `finish_by` (Amoras's hit while Thunderclap-stunned ends her). Chipped summons are made up front and
  parked (meta `reserve`); a knocked-out brother gets up after 5 s; `Saucer` is a parryable projectile.
- `scenes/bell.tscn` + `.gd` (Act 4) — walled garrison yard, bell tower, two-leaf door north (`_swing_doors`), a fire,
  the warning bell. Allies stand in the yard (Chip only if `chip_joined`). Walking past `BOSS_Z` with the Ember starts
  the fight; `_seal()` is the door scene (allies and brothers get out, Auntie stays). `_ring_tower()` rings the great
  bell after the courage choice. Losing = respawn + BEL_RETRY.
- `scenes/keeper_fight.gd` (`KeeperFight`) — Enemy kinds "Hollow Keeper" (no guard, Thunderclap stuns, `hp_floor` per
  third) and "Mirror" (never attacks, no health bar: meta `no_bar`). Mirrors copy its windups and it trades places with
  one after a swing. The tell works on mute: real mark upright + lit clapper, a reflection's mark is upside down.
- `scenes/spire.tscn` + `.gd` (Act 6) — no free roam: everything but the boss is staged with puppet rigs (`cast`).
  The courtyard and the top room are both at y = 0 (Enemy forces y = 0); `below` is hidden at the top. `pour_open()`
  is the only Pour gate (`napsalot_gentle`, `juniper_told_truth`, `grumble_chose`, `tallow_talked` or
  `tallow_respect`). A choice with `"locked": "..."` in dialogue.json shows greyed out and can't be picked.
- `scenes/collector_fight.gd` (`CollectorFight`) — Enemy kind "The Collector": jar-beam + teleport, then a drained
  room and a flower to shield (3 hits; losing it = respawn + ACT6_RETRY), then coat off (the "Coat" mesh). No game over.
- `scenes/ending.gd` (extends prologue_bedroom) — the bedroom for the three endings; `cards(ending)` picks the
  epilogue cards by flags.
- `FreeRoamScene` now holds what Porcelain had and The Bell needed: `cutscene`, `shot`, `_place`, `respawn` (set
  `retry_id`), `_say`, `latch_hint`, `arm_awakened()`.
- `autoload/visual_spec_manager.gd` (`VisualSpec`, all static; autoload name `VisualSpecManager`): optional
  `data/visual_spec.json` + `assets/gemini_manifest.json` + pictures override colours, light and art. Neither exists
  yet. New colour or art: `VisualSpec.color("section.key", today's value)` / `.pick()` / `.texture(slot)`, and add the
  key to docs/VISUAL_SPEC.md. Scenes built on `PrologueScene` get area light by file name. `tests/spec_dump.gd` must
  print the same with no spec before and after a change that shouldn't alter the look.
- `ui/menu.gd`: Esc pause menu, Abilities & Themes cards (also shown before the Arrival Field), credits.
  `ui/ability_icon.gd` draws the icons. The tree pauses while it is up, so scene timers must be
  `create_timer(t, false)`.
- `assets/portraits/`: speaker pictures rendered from the models by `tests/make_portraits.gd` (needs a window).
  `shaders/outline.gdshader`: the ink line on characters. `GameState.retries`: each loss in an area takes 15% off
  incoming damage (max 45%) and adds a flower hit in the Collector fight.
- `ui/ui_style.gd` (`UiStyle`): every panel, badge, button and card style. Change the UI look here.
- `autoload/audio_manager.gd` — `AudioManager`: `play_sfx(name)`, `play_voice(path)`, `play_music(track, fade)`,
  `stop_music(fade)`, `ambience(name)`. Buses Master → Music, SFX, Voice, Ambience. Every file is optional; a missing
  one is silence (voice, music) or the code-made sound (`SOUNDS`). Music ducks while a voice plays.
  - SFX: `audio/sfx/<name>.ogg|wav|mp3`, names per sound in `FILES` (the user's list: ui_click, footstep_dirt_1..4,
    sword_hit_1..3, boss_scythe, ...; `wind`/ambient loops are looped in code).
  - Music: `audio/music/` prologue_real_world_theme, beyond_dreams_theme, emberfall_snooze_theme, boss_theme. main.gd
    picks by scene; Greywether and Drowseman switch to boss_theme and back.
  - Voices: `audio/voices/<scene>__<node>__<Speaker_Name>.mp3`, one `voice_clip` on every spoken line in dialogue.json.
    The typewriter follows the clip; `wait` nodes never cut a line off.
- `scenes/emberfall.tscn` + `.gd` (CS-S06–S11, M3+M4) — warm peach village: tall bell tower in the middle, teapot and
  bedframe houses along winding roads (some grey: the village is dying), lamps, a root hedge (`Village.BOUNDARY`) with
  the gate to the north.
  Both brothers are `Brother` bodies (you control one, Q/Tab swaps, `player` = the controlled one). Walk up + [E] to talk.
  `prompt_for(id)` / `interact(id)` hold the quest gating (ids: auntie, pip, kettle, tallow). Pip runs up in CS-S06.
  Auntie: CS-S07 briefing + dull sword / plain spear (not glowing) → CS-S08 asks for the kettle → kettle appears
  behind the tower → pick up → CS-S08_RETURN. Pip: CS-S09, drawing glows in Amoras's hand, Pip brings petals.
  Tallow (locked until the briefing): CS-S10. Talk → `tallow_talked`. Fight → cue `tallow_fight` → spar (Tallow is an
  `Enemy`) → CS-S10_WIN (`tallow_respect`) or CS-S10_LOSE (`tallow_pity`). Either way the gate opens, Tallow steps aside.
  Past the gate: sunflower meadow (flowers kept away from the camera side), walking past z −30 starts the ambush: Pallid
  rise from flower clumps (CS-S11, cue `pallid_emerge`), an invisible ring (`_ring_clearing`) keeps the fight in the
  meadow. First time only: Pallid hold attacks until one leaps on Momoras (CS-S11_LATCH, hint), Amoras's clinch throws it
  off (CS-S11_FREED, `latch_taught`). Win → CS-S11_AFTER (`ambush_done`, play() returns). Both down → fade, respawn by
  the bell tower, CS-S11_RETRY, Pallid reset (walk out again to retry; intro skipped via `pallid_seen`).
- `scenes/greywether_sequence.gd` (`GreywetherSequence`, child of Emberfall; CS-S12 + CS-S13) — Emberfall's `play()` awaits
  its `run()` after the ambush. `stage`: appears → survive → pip → awakening → pull → after → done. The story beats are code
  (tweens + `_wait`), not timed dialogue nodes, so mashing E can't break them. Helpers: `_cutscene(on)` (bars, freeze,
  fight suspended, scene camera), `_shot(from, target, creep, seconds)`, `_place`, `_walk`.
  Survival: `survive_seconds` = 90; `Combat.no_loss`; a fallen brother gets up after 4 s, both down = fade and continue
  (clock keeps its time). Standing within `AURA` (3.2 m) drains HP, so you have to keep moving.
  Awakening is playable: land [U], then Amoras's clinch [I] triggers The Pull (he can't attack or be lost to here).
  Draining: `make_drainable(mat)` hooks a ground/foliage material to the 64×64 map (1 px = 1 m) that `_drain_at()` paints;
  his trail stays grey for good. Pip greys from the feet up through his own material (`grey_below`), the drawing last.
  `_big_moment()` = ring + burst + light pop + shake.
  Grey Pip stays standing in the meadow; the script doesn't say what happens to him after.
- `combat/brother.gd` (`Brother`, extends player.gd) — fighting brother. Amoras 120 HP (jab/cross, elbow = guard break,
  round kick = knockdown sweep, clinch & throw, hold block, lean dodge). Momoras 80 HP (spear jab long reach, charged
  thrust, spear sweep, dash, parry = tap on the hit, opens the enemy; phase dodge). Moves are data in `MOVES`.
  Keys: J/LMB light, K/RMB heavy, L kick/sweep, I clinch (Amoras) / dash (Momoras), Shift block/parry, O dodge,
  U special once `awakened` (Hearth Surge: fire all around; Thunderclap: long dash-thrust; 3 s cooldown; AI never uses it),
  Q/Tab swap (InputMap actions `fight_*`, added at runtime). Fight keys do nothing outside a fight.
  The other brother is AI: follows outside fights; in fights attacks, blocks/dodges/parries telegraphs, and AI Amoras
  pulls a latched enemy off Momoras. Latch rules: latched Momoras loses control (it passes to Amoras); latched Amoras keeps
  control and must mash out; Momoras has no grab, so he can't free Amoras. KO'd brother lies down; control swaps.
  State = enum + timer (`go(state)`), chosen over node states: ~8 states, each just a timer + pose.
- `combat/enemy.gd` (`Enemy`) — `KINDS` table: Tallow (90 HP, red swing + yellow feint, blocks 30%, heavies break it),
  Pallid (32 HP, red bite + blue leap that latches). Telegraph Label3D over the head: red `!`, yellow `?`, blue `!!`.
  Red/yellow windups have armour; blue is interrupted by any hit. Yellow: if the target is blocking at the fake, the
  real hit breaks guard. Parry → OPEN (stunned, 1.5× damage). Pallid sink into the ground when beaten ("let them rest").
  Greywether (1000 HP, red + yellow, `unbeatable`: ordinary hits do 2% and show "Too weak"; only `awakened` moves count).
- `combat/combat.gd` (`Combat`) — one fight: wires both sides, HUD (bars bottom-left / top-right, controls + telegraph
  legend, centre hint), one enemy attacks at a time, `hold_attacks`, `suspended` (cutscene), `no_loss`, pauses during dialogue, `ended(won)`, `finish()`, sparks.
- Collision layers (player.gd): 1 world (the camera's spring arm only hits this), 2 characters, 3 fight-only walls.
- `scenes/arrival_field.tscn` + `.gd` (CS-S04/S05) — peach fog, sleeping sun with closed eyes, ~360 giant sunflowers
  (MultiMesh, 3 draw calls; 30% grey with drooping heads, live ones face the clearing). Brothers wake lying down.
  Cues: `sit_up`, `collector_appears` (steps out of the flowers), `collector_leaves` (walks into the fog, lantern dims).
  The Collector: tall robe, pale face, wide-brim hat, glowing lantern (the warmth he keeps).
- `scenes/free_roam_scene.gd` (`FreeRoamScene extends PrologueScene`) — shared by Emberfall and Snooze Fields: both
  brothers, [E] prompts (`prompt_for`/`interact`/`update_prompt`), dialogue camera, fader, OPTIONAL card, fight ring.
- `scenes/snooze_fields.tscn` + `.gd` (Act 2) — wide valley with rows of sunflowers, vivid south-west / drained north-east through the drain
  shader (`drain_amount` tweens to 0 after the boss). Napsalot riddle, flowers Sun → Teacup → Bell (wrong order resets;
  Momoras can pop the Bell early), mastery beat on 2 `Dummy` enemies, Marrow, silent sunflower (`charged`: Momoras +25%
  damage), dream-seed (Healing Dreamflower, [H] in a fight, one use, both brothers full).
- `scenes/drowseman_fight.gd` (`DrowsemanFight`) — boss: guarded (25% damage) until Hearth Surge (6 s broken);
  Thunderclap stuns 3 s (8 s rest). Sleep-gas clouds (drain + half speed), `Roots` that use the latch rules, Marrow's
  death at half HP (once). Both down = fade, retry line, boss resets; `marrow_dead` stays.
- `ui/console_os.gd` — the console on the bedroom TV (replaces the old grey screen card): top bar, nav, store page with
  procedural key art + review card, download bar, midnight question, "boring" screens; `shaders/crt.gdshader` on top.
  It is `DialogueManager.screen_panel`; choices go inside it. A `screen` node **without** a `view` (riddle, item cards) uses the small `DialogueManager.card` instead. A node's `view` picks the page (`store`, `store_ready`,
  `download` + `progress`, `review`, `ask`, `boring`); interface strings are `CONSOLE_UI` in dialogue.json.
  The store card's review text is a copy of CS-S02 node 11: change both together.
- Fonts (`fonts/`, licences in LICENSES.txt): Inter for all UI (`gui/theme/custom_font`), Droid Serif for titles and
  big prompts. Window stretch is `canvas_items` + `expand`, so the UI scales with the window.
- `scenes/prologue_college.gd` (CS-S01) — grey hallway, walk-and-talk, camera backs away in front of them.
- `scenes/prologue_bedroom.gd` (CS-S02) — evening bedroom, TV + console, slow camera push-in.
- `scenes/prologue_midnight.gd` (CS-S03) — same room with `midnight = true`: dark, glowing TV.
- `autoload/game_state.gd` — `GameState`: `flags`, `road_points`, `objective` + `set_objective()` /
  `objective_changed`, `reset()`.
- `autoload/dialogue_manager.gd` — `DialogueManager`: typewriter, speaker name in their colour, choices, screen cards,
  title cards, "E / click >" hint. `start(id)`, signals `started(id)`, `finished(id)`, `line_started(speaker)`, `cue(beat)`.
  Advance: E / Space / Enter / click. Choices: click, arrows+Enter, or 1–9.
- **Skip** (in `DialogueManager`): `[ SKIP >> ]` top right, hold Tab / gamepad Back 0.5 s, or Backspace. `skip()` walks the
  remaining nodes and still applies every `set`, objective, screen and cue, jumps running tweens to their end, then emits
  `finished` as usual. It stops at any choice and can't be used while one is up, so a future ending choice is already
  unskippable. Rules for new scenes: inside a cue handler pause with `await DialogueManager.beat(s)`, never a raw timer;
  a scripted sequence with no dialogue box must call `DialogueManager.cutscene(true/false)` (see Greywether, vista_pan).
  `SMOKE_SKIP=1` runs the whole smoke test by skipping; `SMOKE_TRACE=1` prints flags after every dialogue to compare runs.
- `player.gd` — CharacterBody3D controller (WASD/arrows, Space jump). Optional `body` visual, `frozen` during dialogue,
  `controlled` / `ai_move` (AI steering), `push` (knockback/lunges), `can_move()` / `speed_scale()` hooks,
  camera on a SpringArm3D (only world geometry pulls it in). Base of `Brother`.
- Emberfall dialogue camera: `_frame()` picks a two-shot side with a clear view, `_close_up()` for key lines, `_camera_home()`
  glides back behind the player.
- Flags: prologue `joined_beyond_dreams` (always true), `times_said_no` (0–4). Emberfall `auntie_briefed`,
  `kettle_asked`, `kettle_carried`, `kettle_found`, `sun_drawing`, `tallow_talked` | `tallow_respect` | `tallow_pity`,
  `pallid_seen`, `latch_taught`, `ambush_done`, `greywether_seen`, `pip_gone`, `awakened`. Act 2 `napsalot_met`,
  `napsalot_gentle` | `napsalot_grumpy`, `ember_of_warmth`, `surge_mastered`, `marrow_met`, `silent_sunflower_done`,
  `marrow_garden_done`, `dreamflower`, `dreamflower_used`, `drowseman_seen`, `marrow_dead`, `drowseman_defeated`,
  `napsalot_joined` (a flag only: he doesn't follow or fight yet). Act 3 `juniper_met`, `juniper_plate_broken` |
  `juniper_bridge`, `plate_cleared`, `squeaked`, `chip_joined`, `juniper_told_truth` | `juniper_protected`,
  `ember_memory_got`, `witch_met`, `queen_seen`, `lantern_witch_dead`, `porcelain_queen_defeated`, `juniper_joined`
  (flag only). Act 4 `auntie_confessed`, `grumble_chose` | `grumble_comforted` | `grumble_pushed` (the bible's names for
  Momoras's courage choice), `ember_of_courage`, `bell_rung`, `keeper_seen`, `hollow_keeper_sealed`, `auntie_dead`. `GameState.road_points` goes to 1 when the Queen falls (nothing reads it yet).
Act 6 `ending_wake` | `ending_keep` | `ending_pour`.
Goal: reuse the working player controller where possible; do not delete working code without logging why.

### dialogue.json format
```json
{ "SCENE_ID": { "start": "node_id", "nodes": {
    "node_id": { "speaker": "Amoras", "text": "Line", "next": "other_node" },
    "card":    { "screen": "Big text on an in-world screen", "next": "ask" },
    "ask":     { "speaker": "Name", "text": "Line", "choices": [
                 { "text": "Yes", "next": "a", "set": { "flag_name": true } },
                 { "text": "No",  "next": "b" } ] },
    "last":    { "text": "Line with no next ends the scene." } } } }
```
- `set` writes into `GameState.flags` (on a choice, or on a node when it shows). A node with neither `next` nor `choices` ends the scene; so does a choice with no `next`.
- `screen` shows a big card (store page, console) and **stays up** until a later node changes it; `"screen": ""` clears it.
  A node can have screen only (player presses E to continue), screen + text, or screen + choices.
- `title` shows a big centred title (fades out on the next node). `objective` sets `GameState.objective` (HUD).
- `cue` emits `DialogueManager.cue(beat)`; the scene's `_on_cue` plays it (walk, turn, camera move).
- `wait` (seconds) makes the node move on by itself after its text is typed: use it for stage directions.
  E still skips. Script brackets like `[Title card: X]` become `{ "title": "X", "wait": 3.5 }`.
- Loops like the "boring" escalation are just choices whose `next` points at the next escalation node (see CS-S03 ask1–4 / no1–4).
- Speaker colours are in `SPEAKER_COLORS` in dialogue_manager.gd.
- Screen text written by Claude, not in the script (edit freely): the store card ("Price: 0.00 / [ DOWNLOAD ]"),
  the download percentages in CS-S02, the CS-S11_RETRY respawn line, and the objective added to the end of the CS-S10
  Talk branch (same as the fight outcomes), and the "Survive." objective. "Pip." in CS-S13 had no speaker in the script;
  it's given to Amoras. UI text in code ("[E] Talk to …", OPTIONAL hints, fight HUD, controls,
  "Clinch: throw it off Momoras!") is interface, not dialogue.
- Act 2 text written by Claude (edit freely): the `SNZ_MASTERY`, `SNZ_MASTERY_DONE` and `SNZ_RETRY` lines, the wake
  choice ("How do you wake him?" + 2 options), the Thundervein and Dreamflower cards, Act 2 objectives, the end card.
  Stage directions in brackets were dropped from line text. The Ember is given in the grumpy branch with no line.

## Current milestone
M1 — Prologue scenes + Yes/No UI + boring escalation. **Done (session 3), needs a hand playtest.**
- [x] Prologue_College
- [x] Prologue_Bedroom (store, download, AN_OLD_FRIEND review)
- [x] Prologue_Midnight (Yes/No + escalating "Why are you so boring?")
- [x] data/dialogue.json populated with CS-S01–CS-S03
- [x] GameState + DialogueManager autoloads
- [x] Yes/No (choice) UI + typewriter text

### M2 — Arrival field + the Collector opening cutscene. **Done (session 4), needs a hand playtest.**
- [x] scenes/arrival_field.tscn: peach sky/fog, ground, giant sunflowers (some grey), sleeping sun
- [x] Brothers wake on their backs, title card BEYOND DREAMS, objective "Find out where you are."
- [x] CS-S04 (sit up + talk), CS-S05 (Collector steps out of the flowers) in dialogue.json
- [x] Collector walks into the fog → objective "Find the village." → scene holds cleanly

### M3 — Emberfall greybox + Pip + Auntie + 2 side quests + Tallow intro. **Done (session 5), needs a hand playtest.**
- [x] Arrival field → fade → scenes/emberfall.tscn (peach light, teapot/bedframe houses, bell tower, gate)
- [x] Amoras walks (player.gd reused), Momoras follows
- [x] CS-S06 Pip runs up · CS-S07 Auntie briefing + plain sword/spear (not glowing)
- [x] CS-S08 kettle behind the tower → `kettle_found` · CS-S09 sun drawing glows → `sun_drawing`
- [x] CS-S10 Tallow at the gate: intro + Talk (`tallow_talked`); Fight is a stub until M4/M5
- [x] Objectives: Find Auntie → Find Tallow at the gate. All lines in dialogue.json.

### M4 (+M5) — Combat core + Tallow spar + Pallid ambush (CS-S11). **Done (session 6), needs a hand playtest.**
- [x] Brother fighters (reuse player.gd): health 120 / 80, bars in combat, Swap (Q/Tab), AI partner
- [x] Movesets: Amoras Muay Thai + dull sword, Momoras spear (plain, no glow)
- [x] Telegraphs: red attack / yellow feint / blue grab; Tallow red+yellow, Pallid red+blue
- [x] Latch: Pallid leap; Amoras frees Momoras, Momoras can't free Amoras, Amoras mashes out
- [x] Tallow Fight branch = real spar → `tallow_respect` / `tallow_pity` (no game over)
- [x] CS-S11 ambush past the gate, scripted latch, respawn at Emberfall if both fall
- [x] Local co-op (session 22): P2 = Momoras on a controller, see `ui/pad.gd`

### M6–M8 (the user calls this "M5") — Greywether + Pip + the Awakening + end card. **Done (session 7), needs a hand playtest.**
- [x] CS-S12: Greywether appears, draining trail, Auntie's line, 90 s un-winnable survival, no game over
- [x] Pip runs in and goes grey (shader), the drawing falls
- [x] CS-S13: weapons ignite, Hearth Surge / Thunderclap unlocked, The Pull, aftermath, drawing in the pocket
- [x] Slice end card

### Act 2 — Snooze Fields (Village 2). **Done (session 9), needs a hand playtest (balance of the boss especially).**
- [x] Scene + transition, Napsalot, flower puzzle, wake choice, Ember, mastery beat
- [x] Marrow, silent sunflower (Thundervein), garden (Healing Dreamflower)
- [x] Drowseman boss, Marrow's death, aftermath, "Go to Porcelain."

- Act 3 text written by Claude (edit freely): the "PORCELAIN" title card, the choice prompts ("The plate is in the way.",
  "Juniper is waiting."), "Again." (PRC_RETRY), the Chip and Juniper "joined the party" cards, Act 3 objectives, prompts,
  fight hints and pop-ups ("Shielded", "Shield broken!"). The end card now says Act 3; Act 2 fades straight into Porcelain.

### Act 3 — Porcelain (Village 3). **Done (session 14), needs a hand playtest (boss balance, bridge feel).**
- [x] Transition, ravine set, Juniper, plate choice (both branches), Chipped, Chip, question, Ember of Memory
- [x] Lantern-Witch, Porcelain Queen (3 phases + sacrifice), aftermath, "Go to The Bell.", end card

### Act 4 — The Bell (Village 4). **Done (session 17), needs a hand playtest (boss balance, mirror tell).**
- [x] Garrison yard, Auntie's confession, courage choice, Ember of Courage, warning bell, allies
- [x] Hollow Keeper (3 phases, mirrors), Auntie's sacrifice, "Go on to Gone.", end card
- [ ] Gone (village 5): skipped, the user's Act 6 script goes straight to the Spire

### Act 6 — The Spire and the endings. **Done (session 19), needs a hand playtest (boss balance, flower phase).**
- [x] Climb, fire, army battle, Collector boss, Three Roads with locked Pour, WAKE / KEEP / POUR, epilogue cards

## Next
- [x] Full Visual & Juice Pass (session 8): characters, sets, VFX, animation, cameras, UI, sound. **Needs a hand playtest with sound on.**

### Before submitting
- [ ] Web export preset (needs Godot export templates installed) + Windows .exe, tested on the other teammate's PC
- [ ] Note on how AI was used (competition rule); include the ElevenLabs credit line (free plan: check its terms)
- [x] Git, so both teammates share the project (github.com/abedamaireh/beyond-dreams, public)

### Upgrade pass (12 items + the outfit picture). **Done (session 23), needs a hand playtest with sound on.**
- [x] Speech, SFX, area and fight music; shields, bars, mending, sparks; swap, zoom, walk-ins; rebinding; restart; outfits

## Audio status (2026-12-30)
Until lines are recorded, the system / browser voice reads them. The flash model costs about 1 credit per character and all
lines are ~18,700 characters, so the free plan covers a bit over half. On 30 Dec the service was busy; nothing was charged.
Generated: **1 of 225 voice clips** (SNZ_FLOWER_TEACUP, pilot), **0 of 32 recorded SFX files** (code-made
sounds play; `audio/sfx/` holds the 15 generated area sounds),
**all music loops** (`python tests/make_music.py` writes them into audio/music/).
ElevenLabs is on the free plan (10,000 credits, 9,978 left): all voices (~10,200) + SFX (~100 each, ~3,200) don't fit.
Waiting on the user: what to voice, or upgrade. The connected ElevenLabs connector can't make music.
Premade voice picks (not yet heard or approved): Amoras Liam, Momoras Will, Collector Bill, Auntie Matilda, Pip Jessica,
Tallow Laura, Napsalot George, Marrow Chris, Drowseman Brian, flowers Sarah.

## Hard rules
- No game over. Falling = respawn at last village.
- No custom rigs (CharacterRig is code-built node joints, allowed by the visual pass). Camera tweens, letterbox, telegraphs, particles, typewriter UI only.
- All dialogue in data/dialogue.json, keyed by scene id. Never hardcode lines in scenes.
- Flags + road points live in GameState autoload.
- Amoras can free Momoras from a latch. Momoras cannot free Amoras.
- Solo: Swap button. Co-op: P2 controls Momoras.
- No online co-op.
- Stay inside the current milestone. Do not add unrequested systems.
- Update this file at the end of every session: tick tasks, add a session log line.

## Session log
- **2026-12-14 (session 1):** Empty folder → test meadow: player controller, one NPC, one choice, two endings, smoke test.
- **2026-12-15 (session 2):** Replaced brief with Beyond Dreams. Switched to Compatibility renderer.
  Added GameState + DialogueManager autoloads, data/dialogue.json, typewriter + choice UI.
  Moved the test meadow's lines into dialogue.json (rule: no hardcoded lines). Design docs still missing.
- **2026-12-15 (session 3):** User supplied the prologue script + M1 design summary → saved to docs/.
  Built M1: three greybox prologue scenes, screen cards, speaker colours + hop, letterbox, fades, white flash.
  main.gd became the scene director; the old meadow moved to scenes/test_meadow.gd (kept for M2, not deleted).
  Smoke test plays the whole prologue answering NO 4 times and checks it ends in white light. Screenshots checked
  for all three scenes. Not yet played by hand. Next: full docs for M2 (Arrival field + the Collector cutscene).
- **2026-12-15 (session 4):** M2 built. Added CS-S04/S05 to docs + dialogue.json (stage directions became
  title/objective/cue/wait nodes). New: title cards, objective HUD, cues, timed waits, Arrival Field scene with
  the Collector. main.gd: scenes may be .tscn, play several dialogue ids, last scene holds instead of fading.
  Smoke test covers the whole run (white flash, both objectives, 3 cues). Screenshots checked. Not hand-played.
  Next: M3 Emberfall greybox — needs its script (Auntie Antenna, Pip, Tallow, kettle + sun drawing quests).
- **2026-12-15 (session 5):** M3 built. CS-S06–S10 saved to docs + dialogue.json. New: Emberfall free-roam scene,
  Momoras follow, [E] interact prompts, OPTIONAL quest hints, node-level `set`, `started` signal, director `play()` /
  `free_roam`. player.gd got a `body`/`frozen` option and a spring-arm camera (it hid behind the tower before).
  Deleted scenes/test_meadow.gd: replaced by Emberfall's talk prompt; its dialogue was already gone from the JSON.
  Smoke test plays everything through Tallow (incl. Fight stub, walking, follow). Screenshots checked. Not hand-played.
  Next: M4 combat core — needs the combat design (Pallid, latch, Swap, Hearth Surge) and the CS-S11+ script.
- **2026-12-15 (session 6):** M4 (+ the M5 spar) built. CS-S10 outcomes + CS-S11 saved to docs + dialogue.json.
  New combat/ folder: Brother (extends player.gd), Enemy (Tallow, Pallid), Combat (HUD, turn-taking). Fight branch
  is a real spar; gate opens after Tallow; sunflower meadow + Pallid ambush with scripted latch; respawn on loss.
  player.gd: AI steering, knockback, collision layers (camera ignores characters). Sunflower builder moved to the base.
  Smoke test: whole game incl. spar win + ambush, every mechanic in an arena (block, feint guard-break, dodge, parry,
  blue interrupt, both latch rules, swap), and both lose paths. Screenshots checked. Not hand-played: tune damage,
  timings and AI by feel. Co-op skipped (see M4). Next: M6 Greywether — needs its script + design.
- **2026-12-15 (session 7):** Slice finished: CS-S12, CS-S13 and the end card. New scenes/greywether_sequence.gd and
  shaders/drain.gdshader (first shader). Brother got the [U] specials, Enemy the Greywether kind, Combat `suspended` /
  `no_loss`. main.gd: "To be continued" replaced by the end card (the last scene now fades out instead of staying walkable).
  Smoke test plays Prologue → end card (113 checks) and now takes ~1.5 min. Screenshots checked. Not hand-played: tune
  the survival (length, aura, his damage) by feel. Next: Visual & Juice Pass.
- **2026-12-16 (session 8):** Visual Identity, Character & Juice pass. All capsules and grey boxes replaced by code-built
  characters, village, sets and weapons; poses, trails, rings, hitstop, dialogue cameras, UI style, generated sounds.
  dialogue.json, flags, damage and timings unchanged. Player camera moved closer (6.8 m, −21°). Deleted
  shaders/drain.gdshader: split into drain.gdshaderinc (ground, flowers) and toon's `grey_below` (Pip). Old scene helpers
  (`box`, `part`, `figure`, `brother`…) removed: MeshKit and `character()` replace them. Smoke test OK. Rendered
  playthrough start to end card without script errors, ~1.5 ms CPU+GPU render time per frame (RTX 3050 laptop), up to
  ~270 draw calls and ~770k triangles. Not tested: browser speed, the sounds by ear, hand play.
- **2026-12-19 (session 9):** Act 2 Snooze Fields built. New: free_roam_scene.gd (moved out of emberfall.gd, not
  copied), snooze_fields, drowseman_fight, 4 characters + scythe, Drowseman/Dummy enemy kinds, [H] heal, drain_amount.
  SLICE_END text changed. Smoke test plays Prologue → Act 2 end card, the grumpy wake, the Bell pop and two boss losses:
  OK. Rendered Snooze Fields at ~3.2 ms/frame (RTX 3050 laptop), ~250 draw calls, ~1.0M triangles. Not tested: hand play,
  sounds by ear, web export.
- **2026-12-19 (session 10):** Open-world scale and richness pass. "300-500 m" is what you SEE: walking and fighting spots,
  quest positions and dialogue are unchanged. New vfx/vista.gd; ground to 520 m; tiled LOD flowers; Emberfall's village
  is now walkable ~70 x 58 m with 18 more houses, roads, well, stalls, benches, villagers and a much taller bell tower;
  Snooze walls widened, long approach with a root arch; cold, detailed college and bedroom; camera fov 72, 8.4 m.
  Removed on purpose: Emberfall's post fence and round plaza disc (replaced by hedge and roads). The meadow and drain
  maps got soft edges / a bigger Snooze map so grey doesn't smear to the horizon. Smoke test OK; rendered full run:
  median 2.5 ms, p99 4.6 ms, peak ~430 draw calls (was ~250) / 1.1M triangles (RTX 3050 laptop). Not tested: hand play, browser.
  Draw calls roughly doubled: the first thing to check in the web build. Pre-pass copy: ../_backup_before_vista.
- **2026-12-19 (session 11):** Audio wired (see Audio status). 225 `voice_clip` fields added to dialogue.json (text unchanged).
  Smoke test OK incl. new audio checks. Not tested by ear, not rendered for FPS. An edit script emptied vfx/fx.gd;
  restored from ../_backup_before_vista (unchanged since that copy) and verified.
- **2026-12-19 (session 12):** Console store + TV screens in the Prologue, new fonts, window stretch. Cue `lights_out`
  dims the bedroom at bedtime. Screens checked at 960x540, 1152x648, 1920x1080, 1024x768. Smoke test OK. Not tested:
  mouse/keyboard by hand, web export. Pre-change copy of edited folders is only in the session scratchpad.
- **2026-12-20 (session 13):** Open-world brief sent again; audited against session 10, added only the gaps: glowing
  moths (Arrival, Emberfall, Snooze), three signposts, drained land beyond the Emberfall meadow (from z -52). Rendered
  full run: SMOKE OK, median 1.5-2.7 ms, p99 under 10 ms, peak 436 draw calls (RTX 3050 laptop). Not tested: hand play,
  browser. Still no export preset or export templates.
- **2026-12-22 (session 14):** Act 3 Porcelain built on the Act 2 patterns (FreeRoamScene + a boss script). New: porcelain,
  queen_fight, 4 characters, pose "sit", 18 dialogue scenes. Smoke test plays Prologue → Act 3 end card, the bridge
  branch, a lost boss fight and retry. Porcelain frame time: 9.1 ms median, 12.6 ms p99, 330 draw calls in a set-shot run through the boss opening
  (RTX 3050 laptop); not measured like-for-like against earlier acts. Fixed a smoke-test bug: a script error used to
  skip a branch and still print SMOKE OK (both Act 3 passes are now counted). No voice clips generated for the new lines. Not tested: hand play, browser.
  Pre-change copy: ../_backup_before_porcelain.
- **2026-12-22 (session 15):** Skip whole dialogue/cutscene. Whole-game smoke test passes both normally and with every
  dialogue skipped. The Three Roads choice and epilogue cards don't exist yet, so nothing was built for them. Not tested:
  by hand, with a real gamepad, in a browser, with voice clips.

- **2026-12-22 (session 16):** Visual spec pipeline: VisualSpec loader and picture slots wired into areas, characters,
  weapons, combat, shaders and UI. No Gemini files exist yet, so the format is ours (docs/VISUAL_SPEC.md). Checked: with no
  files the dumped colours equal the old ones; a garish spec changes every dumped line (screenshots too); broken and
  wrong-typed specs fall back with warnings. The whole-game smoke test passes with no spec and with the garish one.
  Gotcha hit once: classes the test references must not reach a script that uses an autoload (the rig calling into
  PrologueScene broke its compile). Not tested: real Gemini files, an exported build, browser, hand play.
- **2026-12-22 (session 17):** Act 4 The Bell, built from the story bible outline at the user's request. From the bible:
  the beats, choice labels, "The rope was cut for your own quiet." and Auntie's last line. **All other Act 4 lines,
  cards, objectives and prompts were written by Claude (edit freely).** No new ability from the Ember of Courage, and the
  choice sets only its `grumble_*` flag (no ending weights yet). No voice clips generated. `SMOKE_ONLY=bell` covers all
  three choices, a lost fight and the mirror tell. Screenshots checked; The Bell renders at 2.2 ms median, 277 draw calls
  (RTX 3050 laptop, mirrors up). Not tested: hand play, sound by ear, browser.
  Pre-change copy: ../_backup_before_bell.
  Whole-game smoke test passes normally and with every dialogue skipped, same final flags.
- **2026-12-23 (session 18):** JAM.md saved (user's plan; deadline unconfirmed). Phase 1 task 1: no Gemini
  visual_spec.json or manifest on disk (they exist only inside the user's AI Studio app). Wired its store banner
  (assets/ui/store_banner.jpg, cropped to fit in console_os.gd). Store screen checked by render; full smoke test not rerun.
- **2026-12-23 (session 19):** Act 6 and the three endings built from the user's script (docs/THE_SPIRE.md). Claude
  added only the "THE SPIRE" card, "Again.", objectives and hints. Stand-ins: scaled Greywether and Chipped rigs for
  Nightmares and Drowners. The script has no "polite banter" lines (none written) and says both "a hundred years" and
  "four hundred years" (kept). No voice clips generated. `SMOKE_ONLY=spire` covers the three endings, the Pour gate,
  both lost-fight cases and both Napsalot / Juniper variants. Screenshots checked. Not tested: hand play, sound by ear,
  gamepad, browser, export, frame time. Pre-change copy: ../_backup_before_spire.
  Final files: `SMOKE_ONLY=spire` and the whole game both pass, normally and with every dialogue skipped.
- **2026-12-24 (session 20):** Git set up (`.gitignore` for `.godot/`) and pushed to the public repository
  github.com/abedamaireh/beyond-dreams (the user chose public).
- **2026-12-29 (session 21):** Finish pass: ability cards and pause menu, new looks for the brothers, outlines, speaker
  portraits, distinct Hollow Keeper marks (amber diamond vs cyan triangle), retry mercy, synthesised music, export
  presets, submission docs. Keeper reflections and boss numbers are untested by hand. Voices not generated.
- **2026-12-30 (session 22):** Controller support, two players, title menu (Continue, Chapters, settings), saves, camera
  control, input buffer. Ground, roads, grass and wild flowers redrawn, cloud shadows, vignette. Fixed: every road since
  session 10 was facing down and invisible. Blender is not installed, so all
  art is still built in code. The Collector's room is lined with
  jars. All five smoke parts pass; web build checked in the browser with a faked gamepad (Emberfall ~9 ms a frame).
  Godot binds no pad button to ui_accept: `Pad.setup()` adds A. Not tested: a physical controller, hand play, sound by ear.
- **2026-12-30 (session 23):** Upgrade pass from the user's 12-item brief, plus the brothers rebuilt after a picture they sent
  (big heads, hoodies, sneakers) with five more outfits in the menu. The old coat looks are gone, replaced by `_hoodie()`;
  some other villagers got slightly bigger heads. Shop, restart and outfit page text is Claude's. An outfit picked mid-fight or mid-dialogue is put on
  when the brothers are idle. The Spire keeps its staged opening (no walk-in). From the picture, the hand flames, glowing
  cyan sword and the Dreamers' cloud are not built. Web build: 9.5 ms a frame in Emberfall. Not tested: hand play, balance
  with shields, sound by ear, a physical controller. docs/screenshots still shows the old looks.
- **2026-12-30 (session 24):** Bug pass, then the user's list: smaller bars, map, roads, fast travel, voices, more film
  shots, shading. Auntie and Napsalot have human heads now (it replaces the radio head from session 8); the Collector keeps
  his kettle mask because the ending takes it off, and the monsters keep theirs. Road names, `ROAD_*` and `VIS_*` lines and
  map text are Claude's (edit freely). Fixed: endless invulnerability by mashing swap, a crash risk in the intro timer,
  walking during the arrival fade, an empty sparks badge in the Spire, a stuck rebinding page. Not tested: hand play,
  the voices by ear, a physical controller.
- **2026-12-30 (session 24b, merged after 24):** Arabic added with a language switch (Noto Naskh Arabic UI, OFL). Translation by Claude, not
  reviewed by a person. Arabic mirrors the interface. No Arabic voices. Not tested: hand play, web export.
- **2026-12-31 (session 25):** Placed 4th of 22 (97.5/100), qualified for the inter-university round. README.md added as the GitHub front page:
  picture (`docs/screenshots/trailer.jpg`) linking to the YouTube trailer. No game code changed.
