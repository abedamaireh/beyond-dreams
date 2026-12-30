# Beyond Dreams

**Two brothers press "yes" on a game that should not exist, and wake up inside it, in a world that is slowly going
cold.** A 3D story-driven action RPG made for the university "Prompt to Play" competition (Godot 4.7.2).

## How to run
- **Windows:** run `build/windows/BeyondDreams.exe`.
- **Web:** serve the `build/web/` folder with any web server and open it (opening `index.html` as a file will not work):

```powershell
python -m http.server 8060 --directory build/web
```

  then go to http://localhost:8060. Click once so the browser allows sound.
- **From source:** open `project.godot` in Godot 4.7.2 and press F5.

## Controls
The game works with keyboard and mouse or with a controller. Prompts switch to the buttons of whatever you used last.

| Action | Keyboard and mouse | Controller (Xbox / PlayStation) |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Camera | drag with the right mouse button (middle in a fight) | Right stick |
| Jump | Space | A / Cross (outside fights) |
| Talk, interact, next line | E (Space, Enter or click also advance) | A / Cross |
| Pick a choice | click, arrows + Enter, or 1–9 | D-pad or stick, then A / Cross |
| Skip a whole scene (stops at choices) | hold Tab, Backspace, or the SKIP button | hold Back / Share |
| Light / heavy attack | J or left mouse / K or right mouse | X / Y, Square / Triangle |
| Kick (Amoras) / sweep (Momoras) | L | RB / R1 |
| Clinch and throw (Amoras) / dash (Momoras) | I | A / Cross |
| Block (Amoras) / parry (Momoras) | Shift | LT / L2 |
| Dodge | O | B / Circle |
| Special, once awakened | U | RT / R2 |
| Swap brother (in a fight) | Q or Tab | LB / L1 |
| Dreamflower, or a flask of tea | H | D-pad up |
| Zoom | Mouse wheel, or + and - | D-pad left / right |
| Map | M | D-pad down |
| Pause | Esc | Start / Options |
| Play again, on the end card | R | A / Cross |

The fight buttons can be changed under Controls, for keyboard and controller. Settings has camera speed, inverted camera and rumble.

**Two players on one screen:** choose "Two players" on the title or pause menu with a controller connected. Player 1 is
Amoras and player 2 is Momoras. With one controller, player 1 uses the keyboard.

Telegraphs: red `!` attack (block, parry or dodge), yellow `?` feint (do not block early), blue `!!` grab (dodge or hit).

## Features
- Prologue with an in-world console store: the download is how you enter the game.
- Acts: Emberfall, Snooze Fields, Porcelain, The Bell and The Spire.
- Title menu with Continue (the game saves at the start of each area), a chapter list, volume and rumble settings.
  **Judges short on time:** Chapters lets you start at any act.
- Two playable brothers, alone with an AI partner or with a friend on the same screen. A latched Momoras can only be freed by Amoras.
- Boss fights with their own rules: Greywether (survive), Drowseman, Porcelain Queen, Hollow Keeper, the Collector.
- Every fighter has a health bar and a shield. A shield soaks half of each hit; 4.5 seconds without fighting and both
  come back slowly.
- Beaten enemies give sparks. Spend them at the kettle (in each village, or from the pause menu) on healing, tea to carry,
  more health or a thicker shield.
- "Restart area" in the pause menu starts the current area again and keeps everything decided before it.
- Six outfits for the brothers, on the title and pause menus.
- A road to walk between each village and the next, a map with fast travel to villages you have finished, and a small map
  in the corner. The roads and fast travel open when an act is over.
- Every area has its own music, background sound and small noises; fights and bosses have their own music. Lines without a
  recording are read out by the computer's or browser's own voice (Settings can turn that into a babble).
- No game over. Losing a fight puts you back, and each retry in an area makes incoming hits a little softer.
- Three endings, chosen at the Three Roads: **Wake**, **Keep** and **Pour**.
  Pour is only open if you woke Sir Napsalot gently, told Juniper the truth, let Momoras choose his courage, and spoke
  to (or earned the respect of) Tallow.
- Everything you see is built in code: characters, scenery, effects, speaker portraits, sound effects and music.

## Known limitations
- Two players share one screen and one camera; there is no online play.
- Controller support was tested with simulated controllers (also in the browser), not yet with a physical one.
- After replacing the web build, reload the page with Ctrl+F5: browsers keep the old game file.
- Saves are per area: Continue puts you at the start of the area you were in.
- Voice acting is not recorded: only a pilot clip exists. The other lines are read out by the voices built into the computer
  or browser, so they sound different on each machine, with a babble sound where there are none (or when switched off).
- Sir Napsalot and Juniper "join" in the story only; they do not fight beside you.
- Boss balance and the feel of the controls have had limited playtesting by hand.

See `AI_USAGE_AND_CREDITS.md` for how AI was used and who did what.
