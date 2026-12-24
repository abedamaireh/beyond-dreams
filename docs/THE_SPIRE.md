# Act 6 — The Spire (the user's script, written with DeepSeek, pasted 2026-12-23; verbatim below)

Lines and cards added by Claude (edit freely): the "THE SPIRE" title card (`ACT6_TITLE`), the retry line "Again."
(`ACT6_RETRY`), the objectives, fight hints and pop-ups. The script's "polite banter" had no lines, so none were added.

---

## Decisions

1. **Old Friend = Wren.** Auntie’s old companion, survivor of the first Spire attempt. The Collector wrote the `AN_OLD_FRIEND` review using her name as penance. Wren dies in the final battle.
2. **Dreamer = Morrow.** The salamander under the world. Named in Act 6, not earlier.
3. **Pour gating stays strict, but fair.** Needs `napsalot_gentle`, `juniper_told_truth`, `grumble_chose`, and either `tallow_talked` or `tallow_respect`. Losing to Tallow (`tallow_pity`) does not count. Locked Pour is **visible but greyed out** with the line: “The ground is not listening yet.”

---

# ACT 6 — THE SPIRE

## 1. The Climb

*[Wide shot: the Spire looms. Black stone. One warm window at the top.]*

**AMORAS:** It’s taller up close.

**MOMORAS:** Everything is.

**AMORAS:** That’s not comforting.

**MOMORAS:** Wasn’t trying.

*[They climb. The Old Kettler stops at the first landing.]*

**OLD KETTLER:** I drained Gone.

**AMORAS:** We know.

**OLD KETTLER:** I told them they agreed.

**MOMORAS:** Did they?

**OLD KETTLER:** *[long pause]* No. Not really.

**MOMORAS:** Okay.

**OLD KETTLER:** That’s all? Okay?

**MOMORAS:** You told us. That’s more than most.

*[They climb. Old Kettler looks at the brothers.]*

**OLD KETTLER:** I’ve been thinking about what to call you.

**AMORAS:** “The brothers” is fine.

**OLD KETTLER:** Not enough.

**MOMORAS:** It’s accurate.

**OLD KETTLER:** Accurate isn’t the same as true.

*[He stops. Firelight.]*

**OLD KETTLER:** You walked into a dying world with nothing but each other. You got powers. You got weapons. You got friends. You got a title now.

**AMORAS:** What title?

**OLD KETTLER:** The Wakewalkers.

*[Beat.]*

**AMORAS:** *[quietly]* Wakewalkers.

**MOMORAS:** It’s a good title.

**OLD KETTLER:** It’s a true title. That’s better.

**MOMORAS:** *[after a beat]* Then we’d better be worth it.

---

## 2. The Fire

*[Survivors around a small fire: Tallow, Chip, Sir Napsalot if gentle, Juniper if told truth, Wren, Old Kettler.]*

**MOMORAS:** I’m not brave.

**AMORAS:** Momo.

**MOMORAS:** I’ve told my brother that. I’ve told myself that. But I’ve been standing here the whole time. That’s not nothing. I think that’s the whole job. Standing here.

*[Silence.]*

**MOMORAS:** So that’s what we’re going to do. We’re going to walk toward the waking. All of us. Together. And some of us won’t come back. But the ones who do, they’re going to remember the ones who didn’t. Every one. By name.

*[He sits.]*

**AMORAS:** *[very quietly]* Momo.

**MOMORAS:** Don’t make it weird.

**AMORAS:** *[wiping his eyes]* I’m making it so weird.

**TALLOW:** *[snorts]* You’re both weird. I’ll allow it.

---

## 3. Army Battle — Cutscene

*[The Spire courtyard. Pallid, Nightmares and Drowners against the survivors. Short, fast cuts.]*

**OLD FRIEND:** I’m Wren. Auntie’s old friend. The review was him. He signed my name.

**AMORAS:** “Find the bell before it finds you.”

**WREN:** I told him that once. He kept it.

*[Pallid latch onto Momoras. Tallow pulls one off. A blade catches her.]*

**TALLOW:** *[fading]* You’re soft. Soft isn’t weak.

*[She goes still. Momoras picks up her broom.]*

**MOMORAS:** *[flat, quiet]* She was soft. I’m soft. Come and see.

*[He charges. The brothers follow.]*

**IF `napsalot_grumpy`:**
*[Sir Napsalot holds the gate. He does not move again.]*
**SIR NAPSALOT:** I’m horizontal. There’s a difference.
**AMORAS:** *[quiet]* He was moist about it.

**IF `napsalot_gentle`:**
**SIR NAPSALOT:** I’ll hold the gate. Politely.
**AMORAS:** Don’t die.
**SIR NAPSALOT:** I’ll try. No promises.

*[Wren holds the inner door.]*

**WREN:** Tell the Bell I came back down.

*[She closes the door. It seals.]*

*[Old Kettler falls last.]*

**OLD KETTLER:** I carried the kettle long enough.

**MOMORAS:** *[quiet]* Thank you.

**OLD KETTLER:** Don’t thank me. Finish it.

*[IF `juniper_protected`: Juniper overloads the jar. Static floods. He fades.]*

**JUNIPER:** Tell the real world I said hi. And that I was here.

*[IF `juniper_told_truth`: Juniper holds the static steady. The jar cracks. He stays.]*

**JUNIPER:** I know what I am. I decided it doesn’t matter. I’m still here.

*[The brothers reach the top stair.]*

---

## 4. The Collector

*[Top of the Spire. The Collector waits, jar in hand. Same tired smile.]*

**THE COLLECTOR:** You pressed yes. Eventually.

**AMORAS:** You put the game in our store.

**THE COLLECTOR:** I put it everywhere. I waited a hundred years for someone to press yes.

**MOMORAS:** And now?

**THE COLLECTOR:** Now you’re going to put the jar down. And I’m going to be free. I didn’t think I’d be free.

**AMORAS:** You drained a world.

**THE COLLECTOR:** I kept a world. One village at a time. I know exactly what I am.

**MOMORAS:** Then put it down.

**THE COLLECTOR:** I don’t know how. *[beat]* So. Wake Morrow. Colour returns. The world ends warm. Or keep the jar. The world stays warm. Or pour it out. The world goes cold. Honest. *[beat]* I’ve been holding it for four hundred years. I’d like to put it down. But I won’t. Not unless you tell me what to do with it.

*[Boss fight begins.]*

---

## 5. Boss — The Collector

*[Three phases. Phase 1: jar-beam, teleport, polite banter. Phase 2: room drains grey; protect the small glowing flower. Phase 3: he stops joking, takes off his coat, just a thin man with a jar.]*

**THE COLLECTOR:** *[Phase 3, quiet]* I’m so tired.

*[Boss defeated. He kneels, holding the jar.]*

---

## 6. The Three Roads

*[Three roads appear in the fog.]*

**WAKE** — Wake Morrow. Colour returns. Go home.

**KEEP** — Take the jar. Keep the world warm. Never go home.

**POUR** — Pour it into the ground together. The world goes cold. He goes free.

**IF Pour locked:** *[POUR is greyed out.]*  
**Text:** “The ground is not listening yet.”

**MOMORAS:** Whatever you pick, I’m picking it with you.

**AMORAS:** That’s not how a choice works.

**MOMORAS:** It’s how ours works.

---

# ENDING A — WAKE

*[Amoras reaches for Morrow. White light. Morrow wakes: a huge salamander of dawn fog. Colour floods the world. Pallid masks fall. The Collector fades, relieved.]*

**MORROW:** Oh. Good morning. Did I miss anything?

**AMORAS:** The whole night.

**MORROW:** Did I miss anything good?

**AMORAS:** Yeah. It was good.

*[Real bedroom. Grey morning. Two brothers sit up at the same time.]*

**AMORAS:** Momo.

**MOMORAS:** Yeah.

**AMORAS:** The real one’s cold.

**MOMORAS:** Yeah.

**AMORAS:** I think I like boring. Boring means more days.

**MOMORAS:** *[quiet]* It was warm because it was ending.

**AMORAS:** *[slow nod]* Yeah.

**Epilogue cards:**
- “The Wakewalkers chose Morning.”
- “Tallow’s broom hangs in the Spire. Someone put a candle on it.”
- **IF `juniper_told_truth`:** “Juniper kept his static. Facts are less scary than maybe.”
- **IF `juniper_protected`:** “Juniper faded with the dream. He never knew what he was. He was still here.”
- **IF `napsalot_gentle`:** “Sir Napsalot woke with the sun. He was polite about it.”
- **IF `napsalot_grumpy`:** “Sir Napsalot did not wake. He was moist about it.”
- “The Old Kettler put the kettle down.”
- **THE WAKEWALKERS — BEYOND DREAMS: THE END**

---

# ENDING B — KEEP

*[Amoras takes the jar. The Collector fades. The Hush deepens gold. The brothers stay.]*

**MOMORAS:** We keep it warm.

**AMORAS:** We keep it warm.

*[Real bedroom. Empty beds. TV still on.]*

**On screen:** “They’re still in it. It’s still warm. It’s still not morning.”

**Epilogue cards:**
- “The Wakewalkers chose Keep.”
- “The Hush lasted one more generation. Then the last lamp went out.”
- “But for a while, there was a town where nobody was ever alone.”
- **IF `juniper_told_truth`:** “Juniper knew what he was. He stayed.”
- **IF `juniper_protected`:** “Juniper never found out. He stayed anyway.”
- “Tallow’s broom hangs in the Spire. The candle is still lit.”
- **THE WAKEWALKERS — BEYOND DREAMS: THE END**

---

# ENDING C — POUR

*[Amoras, Momoras and the Collector hold the jar together. They pour it into the ground. The world goes cold. Pallid become people, shivering. The Collector sits down, free.]*

**THE COLLECTOR:** I didn’t know I was allowed to be tired.

*[Real bedroom. Grey morning.]*

**AMORAS:** Momo.

**MOMORAS:** Yeah.

**AMORAS:** Did we do the right thing?

**MOMORAS:** We did a thing. We did it together. I think that’s the right thing.

**AMORAS:** That’s the most romantic thing you’ve ever said to me.

**MOMORAS:** Don’t make it weird.

**AMORAS:** I’m making it so weird.

**Epilogue cards:**
- “The Wakewalkers chose Pour.”
- “The world went cold honestly.”
- “The Collector was free.”
- “They remembered every one. By name.”
- **IF `juniper_told_truth`:** “Juniper shivered. He laughed. He was a person.”
- **IF `napsalot_gentle`:** “Sir Napsalot woke with the sun. He was polite about the cold.”
- “Tallow’s broom hangs in the Spire. Someone put a coat on it.”
- **THE WAKEWALKERS — BEYOND DREAMS: THE END**
