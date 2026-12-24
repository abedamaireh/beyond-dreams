# JAM.md — Beyond Dreams

Updated: 2026-12-23  
Roles: Planner (chat) · Builder (Claude Code) · Runner (you)

## Scope
Ship one complete playable route: Prologue → Arrival/Collector → Emberfall → Snooze Fields → Porcelain → The Bell → Gone → Spire → 3 endings. Solo Swap + local co-op (if time allows; otherwise cut). Skip dialogue. Gemini visual spec/assets where present, procedural fallbacks. Key ElevenLabs voice/SFX only if time.

Not in scope: online co-op, extra villages, full voice cast, all portraits, deep optional side content.

## Verified status
- Acts 1–4 built and pass automated headless test (normal + skipped dialogue).
- Missing: Act 5, Act 6 + endings, local co-op, Web/Windows export preset + templates, AI-use note, audio files.
- Gemini `visual_spec.json`, `gemini_manifest.json`, downloaded PNGs not yet confirmed saved/wired.
- No human playtest reported after Act 1; browser/export untested.

## Tasks (priority order — no dates assumed)

### Phase 1 — Finish story
1. Audit current state and verify Gemini JSON/PNGs on disk; wire through VisualSpecManager/AssetRegistry with fallbacks.
2. Build Act 6 + endings (fold Old Kettler speech into Spire; skip playable Act 5):
   - Spire climb, Wakewalkers speech, condensed army battle/deaths cutscene, Collector monologue + boss, 3 Roads final choice with Pour gating, 3 endings + epilogue cards.
3. Confirm full route start to each ending; skip does not softlock choices.

### Phase 2 — Export + rule compliance
4. Install export templates; add Web export preset; export and test in browser.
5. Write mandatory AI-use note.
6. Fix only blocking bugs from human playtest; check Hollow Keeper “!” vs inverted reflection readability if quick.

### Phase 3 — Polish (only if time)
7. Key ElevenLabs voices + SFX (missing clips fail silent).
8. Gemini key art / store banner / skies / UI colors / weapon VFX.
9. Final playthrough + submit.

## How to test each task
Press F5, run full route. Verify: no red errors, stable FPS, skip doesn’t softlock, choices still appear, flags/objectives update, transitions work, play-again works. For endings: test all 3 choices and Pour gating. Export: open Web build in browser, play start to one ending.

## Cut first, in order
1. Local co-op
2. Optional side quests/barks not needed for flags
3. Extra ending variants (keep 3 base endings)
4. Full ElevenLabs cast/music (keep key lines + SFX)
5. Act 5 playable (already folded into Spire)
6. Portraits/ending art (keep store banner, skies, UI tokens)

Never cut: Prologue, Collector opening, Pip grey-out/awakening, skip dialogue, 3 Roads choice, 3 endings, Web export.

## Reporting
Builder reports: done, broken, flags, test evidence. Planner answers: decision, JAM.md changes, next task, how to test.
