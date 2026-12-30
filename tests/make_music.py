"""Writes the four looping music tracks into audio/music/. Run from the project folder: python tests/make_music.py [names]
Soft pads and plucked notes, standard library only. Each loop's tail is wrapped onto its start, so it repeats cleanly."""
import array
import math
import os
import random
import sys
import wave

RATE = 22050


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def tone(buf, start, length, note, vol, attack, release, partials):
    f = hz(note)
    n = int(length * RATE)
    first = int(start * RATE)
    for i in range(n):
        t = i / RATE
        env = min(t / attack, 1.0, (length - t) / release)
        s = sum(a * math.sin(2 * math.pi * f * k * t) for k, a in partials)
        buf[(first + i) % len(buf)] += s * env * vol


def track(name, chords, bar, melody, pad, pluck, pulse=0.0, seed=1):
    if len(sys.argv) > 1 and name not in sys.argv:
        return
    rng = random.Random(seed)
    buf = [0.0] * int(RATE * bar * len(chords))
    for c, chord in enumerate(chords):
        at = c * bar
        for note in chord:  # the pad: two slightly detuned voices
            for detune in (-0.07, 0.07):
                tone(buf, at, bar * 1.3, note + detune, pad, bar * 0.35, bar * 0.45, [(1, 1.0), (2, 0.25)])
        tone(buf, at, bar, chord[0] - 12, pad * 1.6, 0.05, bar * 0.5, [(1, 1.0)])
        for step in range(melody):
            if rng.random() < 0.75:
                note = rng.choice(chord) + 12
                tone(buf, at + step * bar / melody, 1.2, note, pluck, 0.005, 1.15, [(1, 1.0), (2, 0.4), (3, 0.15)])
        if pulse:  # a low heartbeat drum
            for beat in range(8):
                tone(buf, at + beat * bar / 8, 0.22, 33 if beat % 2 == 0 else 28, pulse, 0.004, 0.2, [(1, 1.0), (1.5, 0.4)])
    peak = max(abs(s) for s in buf)
    out = array.array("h", (int(s / peak * 26000) for s in buf))
    with wave.open("audio/music/%s.wav" % name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(out.tobytes())
    print(name, round(len(buf) / RATE, 1), "s")


os.makedirs("audio/music", exist_ok=True)
# cold, sparse real world: A minor, few notes
track("prologue_real_world_theme", [[57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 55, 59]], 5.0, 3, 0.10, 0.09, seed=2)
# the dream opening up: C major add9
track("beyond_dreams_theme", [[60, 64, 67, 74], [57, 60, 64, 71], [53, 57, 60, 67], [55, 59, 62, 69]], 4.5, 6, 0.08, 0.13, seed=5)
# warm and sleepy village and fields: F major
track("emberfall_snooze_theme", [[53, 57, 60], [50, 53, 57], [58, 62, 65], [48, 52, 55]], 4.0, 4, 0.10, 0.12, seed=9)
# the three roads and the epilogue: slow, high, C major turning from its minor sixth
track("finale_theme", [[57, 60, 64, 71], [53, 57, 60, 64], [48, 55, 64, 67], [55, 59, 62, 71]], 5.5, 5, 0.09, 0.11, seed=11)
# bosses: D minor over a drum
track("boss_theme", [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]], 2.4, 8, 0.08, 0.10, pulse=0.30, seed=4)
# ordinary fights: A minor, quick, a lighter drum than the bosses
track("fight_theme", [[57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 56, 59]], 1.8, 8, 0.07, 0.13, pulse=0.22, seed=14)
# Snooze Fields: slower and lower than the village
track("snooze_theme", [[53, 57, 60, 64], [48, 53, 57], [46, 50, 53, 57], [48, 52, 55]], 5.2, 3, 0.11, 0.10, seed=21)
# Porcelain: high and brittle, E minor
track("porcelain_theme", [[64, 67, 71], [60, 64, 67], [62, 66, 69], [59, 62, 66]], 3.6, 6, 0.05, 0.14, seed=17)
# The Bell: open fifths, very few notes
track("bell_theme", [[43, 50, 58], [46, 53, 58], [41, 48, 56], [43, 50, 55]], 5.0, 2, 0.12, 0.11, seed=25)
# The Spire: C minor climbing
track("spire_theme", [[48, 51, 55], [50, 53, 56], [51, 55, 58], [53, 56, 60]], 4.2, 5, 0.09, 0.10, pulse=0.05, seed=28)
