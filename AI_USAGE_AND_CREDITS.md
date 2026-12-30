# AI usage and credits — Beyond Dreams

## Who did what
**The team:** the concept, the original story and world, the characters, the direction, and every decision about what the
game should be and what to change.

**The AI:** implementation, under that direction.

| Tool | What it did here |
|---|---|
| **Claude Code** (Anthropic) | Wrote all the GDScript, scenes, procedural characters and sets, VFX, UI, shaders, the automated tests and the music generator script. |
| **DeepSeek** | Co-designed the story and scripts with the team. |
| **Gemini** (AI Studio) | The store banner image (`assets/ui/store_banner.jpg`) shown in the prologue's console store. |
| **ElevenLabs** (elevenlabs.io) | Voice clips in `audio/voices/`. Only a pilot clip so far; the other lines are read out by the computer's or browser's own voice. |
| **Godot 4.7.2** | Engine (MIT licence). |

### Text written by Claude rather than the team
Disclosed so it is not mistaken for the team's writing: **most of Act 4 (The Bell)**, built from the team's story outline;
a few retry lines, choice prompts, item cards and objectives in Acts 2, 3 and 6; the store screen text; and all interface
text (including the kettle shop, the restart page and the outfit page). `CLAUDE.md` lists them by act.

## The prompt-to-play workflow
1. The team designs a story beat (with DeepSeek) and writes the brief.
2. Claude Code builds it in Godot and runs a headless test that plays the game.
3. Screenshots and test output are checked; the team directs changes.
4. The next brief goes in. `CLAUDE.md` is the running record of every session, including what was not tested.

## Sound, art and fonts
- Sound effects are synthesised in code (`autoload/audio_manager.gd`, and `tests/make_sounds.py` for each area's ambience). Music is synthesised by `tests/make_music.py`.
- Characters, scenery and effects are built from primitives in code: no imported 3D models.
- The brothers' six outfits follow a reference picture the team supplied; the models themselves are built in code.
- Fonts: Inter and Droid Serif (licences in `fonts/LICENSES.txt`).

## Originality
Beyond Dreams, its world and its characters are original. No characters, names, art, places or music from any existing
show or game are used. Adventure Time was a reference only for the overall vibe and the layout of the ability cards.
