"""Writes each area's own sounds into audio/sfx/: a looping bed, a sting (arriving, new objective) and a detail that
turns up now and then. Run from the project folder: python tests/make_sounds.py   Standard library only."""
import array
import math
import os
import random
import wave

RATE = 22050


def noise(seconds, low, rng, loop=False):
    """Soft noise, low-passed twice at `low` Hz. A loop's last second is faded into its first."""
    n = int(seconds * RATE)
    blend = RATE if loop else 0
    k = 1 - math.exp(-math.tau * low / RATE)
    a = b = 0.0
    out = []
    for _ in range(n + blend):
        a += (rng.uniform(-1, 1) - a) * k
        b += (a - b) * k
        out.append(b / math.sqrt(k))
    for i in range(blend):
        t = i / blend
        out[i] = out[i] * math.sqrt(t) + out[n + i] * math.sqrt(1 - t)
    return out[:n]


def ping(buf, at, hz, seconds, vol, partials=((1, 1.0), (2.0, 0.3), (3.01, 0.12)), attack=0.004):
    """A struck note that dies away. Runs past the end wrap round to the start, so loops stay clean."""
    first = int(at * RATE)
    for i in range(int(seconds * RATE)):
        t = i / RATE
        env = min(t / attack, 1.0) * (1 - t / seconds) ** 3
        buf[(first + i) % len(buf)] += vol * env * sum(a * math.sin(math.tau * hz * p * t) for p, a in partials)


def save(name, buf, peak):
    top = max(abs(s) for s in buf)
    out = array.array("h", (int(s / top * peak * 32000) for s in buf))
    with wave.open("audio/sfx/%s.wav" % name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(out.tobytes())
    print(name, round(len(buf) / RATE, 1), "s")


BELL = ((1, 1.0), (2.0, 0.6), (2.4, 0.45), (3.0, 0.3), (4.5, 0.15))
CHINA = ((1, 1.0), (2.76, 0.5), (5.4, 0.25))


def swell(buf, cycles, depth):
    n = len(buf)
    return [s * (1 - depth + depth * (0.5 - 0.5 * math.cos(math.tau * cycles * i / n))) for i, s in enumerate(buf)]


def beds():
    rng = random.Random(4)
    b = swell(noise(10, 420, rng, True), 2, 0.4)                       # Emberfall: a warm breeze and wind chimes
    for _ in range(7):
        ping(b, rng.uniform(0, 10), rng.choice([1047, 1319, 1568, 1760]), 1.8, 0.10)
    save("bed_emberfall", b, 0.5)
    b = swell(noise(10, 300, rng, True), 2, 0.7)                       # Snooze Fields: the field breathes in its sleep
    deep = swell(noise(10, 110, rng, True), 4, 1.0)
    save("bed_snooze", [x + 1.1 * y for x, y in zip(b, deep)], 0.55)
    b = [0.35 * s for s in noise(10, 5200, rng, True)]                 # Porcelain: thin static, china settling
    b = [s * (1.0 if math.sin(i / 1900) > 0.2 else 0.35) for i, s in enumerate(b)]
    for _ in range(9):
        ping(b, rng.uniform(0, 10), rng.uniform(1900, 3400), 0.6, 0.22, CHINA)
    save("bed_porcelain", b, 0.4)
    b = [0.4 * s for s in noise(12, 240, rng, True)]                   # The Bell: a hum that never quite stops
    for f, a in ((65, 0.30), (65.5, 0.30), (130.5, 0.12), (156.5, 0.10)):
        for i in range(len(b)):
            b[i] += a * math.sin(math.tau * f * i / RATE)
    save("bed_bell", b, 0.5)
    wind = swell(noise(12, 700, rng, True), 3, 0.75)                   # The Spire: cold wind, rows of humming jars
    for f, a in ((110, 0.10), (110.5, 0.10), (164.5, 0.08), (220, 0.05)):
        for i in range(len(wind)):
            wind[i] += a * math.sin(math.tau * f * i / RATE)
    save("bed_spire", wind, 0.55)


def stings():
    for name, notes, long, kind in (
            ("emberfall", [(0, 698), (0.12, 880), (0.24, 1047), (0.4, 1397)], 1.4, ((1, 1.0), (2.0, 0.3))),
            ("snooze", [(0, 349), (0.3, 262)], 1.8, ((1, 1.0), (1.5, 0.3), (2, 0.2))),
            ("porcelain", [(0, 2093), (0.08, 2637), (0.2, 1976)], 0.9, CHINA),
            ("bell", [(0, 196), (0.02, 98)], 2.6, BELL),
            ("spire", [(0, 440), (0.0, 466), (0.35, 330)], 2.0, ((1, 1.0), (2, 0.15)))):
        buf = [0.0] * int(RATE * (long + 0.6))
        for at, hz in notes:
            ping(buf, at, hz, long, 0.5, kind, 0.12 if name == "spire" else 0.004)
        save("sting_" + name, buf, 0.6)


def details():
    rng = random.Random(8)
    n = int(1.9 * RATE)
    hiss = noise(1.9, 3000, rng)
    phase = 0.0
    kettle = []
    for i in range(n):                                                 # a kettle coming to the boil next door
        t = i / n
        phase += math.tau * (900 + 500 * min(t * 1.6, 1)) / RATE
        kettle.append((0.35 * math.sin(phase) + 0.12 * math.sin(2 * phase) + 0.25 * hiss[i]) * math.sin(math.pi * t) ** 1.5)
    save("detail_emberfall", kettle, 0.4)
    snore = noise(2.6, 260, rng)                                       # a sunflower snoring
    save("detail_snooze", [s * max(math.sin(math.tau * i / len(snore)), 0.35 * -math.sin(math.tau * i / len(snore)))
        * (0.6 + 0.4 * math.sin(math.tau * 27 * i / RATE)) for i, s in enumerate(snore)], 0.5)
    china = [0.0] * int(1.1 * RATE)
    for at, hz in ((0, 2300), (0.09, 3100), (0.15, 2650), (0.32, 2050)):
        ping(china, at, hz, 0.7, 0.4, CHINA)
    save("detail_porcelain", china, 0.45)
    toll = [0.0] * int(4.2 * RATE)
    for at, vol in ((0, 0.6), (0.45, 0.22), (0.9, 0.1)):               # with its echo off the walls
        ping(toll, at, 131, 3.2, vol, BELL)
    save("detail_bell", toll, 0.5)
    jars = [math.sin(math.pi * i / (3 * RATE)) ** 2 * (math.sin(math.tau * 523 * i / RATE) + 0.8 * math.sin(math.tau * 526 * i / RATE)
        + 0.4 * math.sin(math.tau * 784 * i / RATE)) for i in range(3 * RATE)]
    save("detail_spire", jars, 0.3)


os.makedirs("audio/sfx", exist_ok=True)
beds()
stings()
details()
