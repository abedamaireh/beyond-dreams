# Act 3 — Porcelain (Village 3): brief and dialogue, as given

Transition from the Snooze Fields ending ("Go to Porcelain") into `scenes/porcelain.tscn`, same visual style,
lighting, camera, UI, combat juice and audio hooks as before.

## World
Wide open ravine/valley of giant cracked teacups, saucers, plates, porcelain arches, distant landmarks,
warm-peach-to-grey corruption contrast. Half the Chipped around are already drained grey. Winding path to
Juniper's giant teacup in the centre, far sightlines and fog.

## Juniper
A boy made of blue static sitting inside a giant cracked teacup; bright static fringe, pulses blue when happy,
dims/flickers when sad; the static stops for 1 second when he asks his big question.

- JUNIPER: Oh! Visitors. I'm Juniper. I'm made of static. It's a long story. Actually, it's a short story: I woke up one day and here I was.
- AMORAS: Are you okay?
- JUNIPER: I'm warm. I think that's okay.
- JUNIPER: You're quiet.
- MOMORAS: Yeah.
- JUNIPER: I like quiet. Quiet means I can hear myself hum.
- MOMORAS: You hum?
- JUNIPER: All the time! It's the only thing I do better than talking.

A giant porcelain plate blocks the path to the Ember of Memory pedestal (it is also Juniper's roof):

- JUNIPER: That's my roof. I've been under it for a while. It's very roof-y.

## Plate choice
**A: "Momoras. Pop it."** → `juniper_plate_broken`
- MOMORAS: It's his roof.
- AMORAS: It's blocking the ember.
- MOMORAS: It's his roof.
- AMORAS: I know.
- MOMORAS: …Okay.
- [Momoras storms: lightning cracks, plate shatters; Juniper's static dims]
- JUNIPER: Oh. That was my roof. But okay. I'm flexible. I'm static. Now I can see the sky. The sky is grey and warm. That's the whole sky.
- MOMORAS: I'm sorry.

**B: "Wait. I see something."** → `juniper_bridge`
- [Amoras raises lantern; dream bridge shimmers across gap]
- JUNIPER: You saw a bridge? Nobody ever sees my bridge. I thought I made it up.
- AMORAS: It's a very good bridge.
- JUNIPER: It goes nowhere. That's the point. Bridges are for going nowhere with someone. I've been waiting for someone.
- MOMORAS: How did you see it?
- AMORAS: I don't know. It was like — you know when something's there and you just have to look at it right?
- MOMORAS: No.
- AMORAS: I'll teach you.

## The Chipped and Chip
- Plate broken: 3 Chipped skitter out from the shards → short combat (they latch/jump on backs; Amoras frees
  Momoras; Momoras cannot free Amoras).
- Bridge: sneak across while Chipped sleep below; one squeaky saucer wakes a single Chipped → short fight.
- Side quest: among the Chipped, find one that hasn't gone grey, **Chip**. Freeing him puts Chip in the party
  (scout companion) → `chip_joined`.
  - CHIP: (small squeak) …not grey. Not grey yet.
  - AMORAS: Hey. Little guy. You want to come with us?
  - CHIP: (salutes with a tiny leg) Chip.

## The truth
Juniper's static stops for 1 second.
- JUNIPER: Can I ask you something? What's a dream?

**A: "You're a dream, Juniper."** → `juniper_told_truth`
- AMORAS: You're a dream, Juniper.
- JUNIPER: That's rude. I'm a person.
- JUNIPER: But… thank you for saying it like it's a fact. Facts are less scary than maybe.
- AMORAS: You're still here.
- JUNIPER: I'm still here. I decided it doesn't matter. That's a very person thing to decide, isn't it?
- MOMORAS: It is. It really is.

**B: "You're a person. That's all."** → `juniper_protected`
- AMORAS: You're a person. That's all.
- JUNIPER: Good. I was worried I was a metaphor.
- MOMORAS: You lied.
- AMORAS: I know.
- MOMORAS: I think it was a kind lie. I think kind lies are heavy.

Juniper gives the Ember of Memory → `ember_memory_got`.
- JUNIPER: This is the Ember of Memory. It smells like a kitchen you've never been in. It's yours now.
- AMORAS: Why are you giving it to me?
- JUNIPER: Because you're going to do something big, and I'm just a boy in a cup. Also I think I'm supposed to.
- JUNIPER: Will you come back? Even if I'm a dream?
- AMORAS: I'll try.
- JUNIPER: "Try" is a good word. It has legs.

## The Lantern-Witch
Old dream-witch near the path to the boss: glowing lantern-staff, patchwork cloak, floating dream-lanterns.
She warns about the Porcelain Queen and joins the push. In the final phase the Queen launches a shatter-wave;
the Witch shields the brothers with all her lanterns and dies → `lantern_witch_dead`.
- LANTERN-WITCH: That shield of hers is porcelain and pride. Break the pride, the porcelain follows.
- LANTERN-WITCH: I've held these lanterns for ninety years. Let me hold them for one more minute.
- LANTERN-WITCH: (fading) Light the rest of the way… for me…

## Boss: the Porcelain Queen
Tall corrupted porcelain noble, cracked white-and-blue dress, spider-like porcelain legs, fan of floating
saucers, summons Chipped, raises a glowing porcelain shield. Arena: wide shattered-plate amphitheatre with an
open vista.
- Phase 1: summons Chipped + saucer projectiles; jump-on latches.
- Phase 2: Porcelain Shield → must break with Amoras's Hearth Surge to stagger her.
- Phase 3: shatter-wave → Lantern-Witch sacrifice → Momoras's Thunderclap stuns her → finish with Amoras.

- PORCELAIN QUEEN: Pretty things should stay whole. I will keep them whole.
- AMORAS: You're draining a whole village.
- PORCELAIN QUEEN: I am keeping it from cracking.

## Aftermath
Her armor cracks into warm light; corruption recedes from part of Porcelain; the Witch's death; Juniper joins
(`juniper_joined`); objective "Go to The Bell."; `porcelain_queen_defeated`; road points.
End card: "BEYOND DREAMS — End of Act 3. The road continues to The Bell."
