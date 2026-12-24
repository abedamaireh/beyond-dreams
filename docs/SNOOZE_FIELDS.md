# Act 2 — Snooze Fields (Village 2): the user's brief, verbatim

Build:
1. Transition from Emberfall / Tallow gate into `scenes/snooze_fields.tscn`:
   - Rolling field of giant sunflowers, many vibrant yellow, some drained grey. Warm peach fog, glowing dust motes.
2. Sir Napsalot encounter:
   - Giant scarecrow knight in dented armor, pillow on a stick, asleep in the center.
   - Flower puzzle: light Sun -> Teacup -> Bell flowers in order (wrong order resets). Momoras's static can pop the Bell flower early.
   - Choice to wake him: Gentle rhyme (`napsalot_gentle`) or Dump water (`napsalot_grumpy`).
   - Gives Ember of Warmth.
   - Since powers awakened at end of Act 1, add a short mastery beat with Napsalot teaching Amoras Hearth Surge and Momoras Thunderclap properly.
3. Marrow (farmer):
   - Friendly farmer NPC. Two side quests:
     a) The Silent Sunflower: find it, investigate -> upgrades Momoras's spear to Thundervein (carries static charge).
     b) Marrow's Garden: help plant dream-seed -> gives Healing Dreamflower item.
4. Boss — The Drowseman:
   - Giant nightmare farmer with a scythe, sleep-gas clouds, roots that hold the brothers.
   - Real boss fight. Momoras's Thunderclap stuns him to open damage window. Amoras Hearth Surge breaks his guard.
   - During the fight, Marrow dies saving Amoras (cutscene).
5. Aftermath:
   - Drowseman defeated. Field starts regaining color.
   - Sir Napsalot joins the party roster.
   - Set flags: `napsalot_gentle` or `napsalot_grumpy`, `silent_sunflower_done`, `marrow_garden_done`, `marrow_dead`, `drowseman_defeated`.
   - Objective updates: "Go to Porcelain."
6. Add all dialogue to data/dialogue.json, test full flow from slice through Snooze Fields, check FPS/errors, update CLAUDE.md.

## Exact dialogue beats

--- Napsalot Intro ---
SIR NAPSALOT: Zzz… Halt. Who goes there. Quietly.
AMORAS: Amoras. Lamplighter. Also this is Momoras. He's my brother. He's rude.
SIR NAPSALOT: I am horizontal. There is a difference.
AMORAS: The Hush is fading.
SIR NAPSALOT: Everything fades. The trick is what you plant first.
[Rhyme on pillow: First the thing that warms the seed. / Then the thing that remembers the tea. / Last the thing that rings too loud. / Wake me up and I'll be proud.]
AMORAS: Riddle. I hate riddles. I'm going to solve it by panicking.
MOMORAS: Sun. Teacup. Bell.
AMORAS: You solved it already?
MOMORAS: It's not hard.
AMORAS: It was a little hard!
MOMORAS: Yeah. A little.

[Flowers:]
SUN FLOWER: I'm not asleep. I'm photosynthesizing with my eyes closed.
TEACUP FLOWER: I remember being held.
BELL FLOWER: I'm going to be so loud.

--- Napsalot Wakes ---
[If gentle -> napsalot_gentle]
SIR NAPSALOT: I had the strangest dream. I was a scarecrow. Oh. Right. I am a scarecrow.
AMORAS: You were asleep for a hundred years.
SIR NAPSALOT: I guarded the sleeping sun. Then I took a nap. Best decision of my life.
SIR NAPSALOT: This one's warm. Don't put it in your pocket unless you want a toasty pocket.
MOMORAS: Why does it feel like a kitchen?
SIR NAPSALOT: Because warmth remembers being somewhere.

[If dump water -> napsalot_grumpy]
SIR NAPSALOT: …You wet a scarecrow. I am moist. I am a moist knight. I will be moist for the rest of this adventure.
AMORAS: Worth it.
MOMORAS: You made a hundred-year-old knight wet.
AMORAS: Worth it.

--- Marrow Intro & Quests ---
MARROW: Oh! You're the ones from the field! Nobody's crossed Emberfall in years. I'm Marrow. I grow things. Well — I used to. Now I mostly apologize to dirt.
AMORAS: We're heading to Porcelain.
MARROW: Through here? You'll need to get past the Drowseman. He's the one who drained half our field. And he took my best sunflowers.
MARROW: If you find that silent sunflower out there — the one that's neither yellow nor grey — tell me what it is. It's been bothering me.
MARROW: And if you have a minute, help me plant this dream-seed. It's the last one I've got.

--- Silent Sunflower ---
[Sets silent_sunflower_done, upgrades Momoras spear to Thundervein]
MOMORAS: It's humming.
AMORAS: Flowers don't hum.
MOMORAS: This one does. It's holding a charge. Like it's waiting to be used.
AMORAS: You should take it.
MOMORAS: Yeah. I think I should.

--- Marrow's Garden ---
[Sets marrow_garden_done, gives Healing Dreamflower item]
MARROW: There. If it blooms, we'll know the soil's not dead yet.
MARROW: Take this. A healing dreamflower. One use. Use it when it counts.

--- Drowseman Boss ---
DROWSEMAN: (groaning, deep sleep voice) Sleep… all sleep… nothing hurts… nothing leaves…
AMORAS: I don't want to sleep. I want my brother to stop worrying for five minutes.
MOMORAS: That's never happening.

[During fight, Marrow dies saving Amoras]
MARROW: Amo — LOOK OUT —
[Marrow pushes Amoras aside, takes the scythe blow]
MARROW: (fading) Grow something… where I was… okay?
AMORAS: Marrow —
[Marrow goes still]

[After Drowseman defeated]
MOMORAS: (quiet) He didn't even know us.
AMORAS: He knew enough.
SIR NAPSALOT: (if gentle) A good farmer. A better knight than me. He stood his ground.
SIR NAPSALOT: (if grumpy) A good farmer. I'll be moist in his honor.
MOMORAS: We go to Porcelain.
AMORAS: Yeah. We go.
