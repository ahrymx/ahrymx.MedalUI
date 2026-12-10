#!/usr/bin/env python3
"""MedalUI's sounds, made here rather than borrowed: the Roll window's
(2026-11-28), a profession's skill up (2026-11-30).

The user's calls: an item dropping as the window pops up for a roll; a
clock ticking every second once a roll not chosen has 20 seconds left.

Synthesised, so they play the same on Forever and retail by PlaySoundFile
on the addon's own path (no SOUNDKIT key to be missing). Mono, 44.1 kHz,
Ogg Vorbis, written to media/sounds/:

  rolls-drop.ogg  a small thud and a metal clink, one bounce   (~0.6 s)
  rolls-tick.ogg  a clock's tick: a click and a short wooden ring (~0.08 s)
  skill-up.ogg    a profession's skill rising: two small bells, a fifth
                  apart, the second brighter                   (~0.9 s)

The others a player may choose instead (2026-11-30, Settings > Shared >
Sound Effects), each sound's first its default:

  skill-up-harp     a harp's run up, four plucked notes        (~1.0 s)
  skill-up-anvil    a hammer's ping on an anvil, ringing       (~0.9 s)
  rolls-coins       a few coins dropped on a table             (~0.6 s)
  rolls-horn        a small horn's two notes, a call           (~0.7 s)
  rolls-woodblock   a hollow wood block's knock                (~0.08 s)
  rolls-pulse       a soft low blip                            (~0.08 s)

A quest's objectives (2026-12-02, the user's: "related, and step up in
tone and length depending on significance"; the harp the user's pick of
three sets, the bells and chimes the others to choose):

  quest-progress    an objective counts up: one plucked note    (~0.5 s)
  quest-objective   one done, others left: two notes rising     (~0.85 s)
  quest-complete    all done: a run up, a chord at the top      (~1.6 s)
  quest-*-bells     the same three on the skill up's small bell (0.45, 1.1, 2.1 s)
  quest-*-chimes    and on glass chimes, sparkles at the end    (0.4, 1.05, 2.2 s)

The class resource (2026-12-07, the user's: "a sound effect for resource
segment gained and another for maxed"): a point gained is heard often in a
fight, so it is short and quiet; full is the step up. Glass the default,
then a soft click and a small bell; their own random source, so the
sounds above keep their bytes:

  resource-gain         a point gained: one small glass ping       (~0.15 s)
  resource-gain-click   a soft metal click                         (~0.06 s)
  resource-gain-bell    a tiny high bell                           (~0.25 s)
  resource-max          full: two glass notes together, a shimmer  (~0.7 s)
  resource-max-surge    a quick rise into a bright ping            (~0.5 s)
  resource-max-bell     two small bells struck together            (~0.8 s)

And empty (2026-12-07, the user's: "add a sound effect for resource
deplete as well"): the full one's notes the other way, falling, softer;
their own random source too:

  resource-empty        the glass's two notes falling, B6 to E6    (~0.55 s)
  resource-empty-fall   a quick fall into a low, muted ping        (~0.45 s)
  resource-empty-bell   one low small bell, damped                 (~0.6 s)

And the sweep's (2026-12-10, the user's pick B of the empty row's mockups,
"with a new sound effect that matches a sweep animation"), the default
since: air through a band rising as the light comes in from the left,
loudest as it crosses the middle (~0.75 s), gone as it leaves (~1.3 s),
a faint glass shimmer riding it; its own random source:

  resource-empty-sweep  a soft whoosh along the row, glass in it   (~1.4 s)

Only it written: python3 art/sounds/gen_sounds.py resource-empty-sweep

Run: python3 art/sounds/gen_sounds.py   (needs numpy, soundfile, oggenc)
"""
import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf

RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "sounds")
rng = np.random.default_rng(1128)        # fixed: the same bytes every run


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def ring(freq, decay, seconds, phase=0.0):
    x = t(seconds)
    return np.sin(2 * np.pi * freq * x + phase) * np.exp(-x / decay)


def lowpass(x, cutoff):
    # one pole, enough for softening noise
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def place(buf, sound, at):
    i = int(RATE * at)
    buf[i:i + len(sound)] += sound[:len(buf) - i]


def fade_edges(x, ms=2):
    n = int(RATE * ms / 1000)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def normalise(x, peak_db):
    return x / np.max(np.abs(x)) * 10 ** (peak_db / 20)


def clink(seconds, scale):
    # a small metal piece: inharmonic partials, the high ones dying first
    parts = [(1870, 0.16, 1.0), (2930, 0.11, 0.7), (4610, 0.07, 0.45), (6340, 0.045, 0.3)]
    s = sum(a * ring(f, d, seconds, rng.uniform(0, 6.28)) for f, d, a in parts)
    hit = rng.normal(0, 1, int(RATE * 0.004)) * np.exp(-np.arange(int(RATE * 0.004)) / (RATE * 0.001))
    s[:len(hit)] += hit * 0.8
    return s * scale


def drop():
    buf = np.zeros(int(RATE * 0.62))
    # the thud: a low body and soft noise, gone in ~80 ms
    thud = ring(95, 0.035, 0.2) * 0.9 + ring(160, 0.02, 0.2) * 0.4
    thud += lowpass(rng.normal(0, 1, len(thud)), 900) * np.exp(-t(0.2) / 0.015) * 1.6
    place(buf, thud, 0.0)
    # the clink as it lands, then a smaller one as it settles
    place(buf, clink(0.5, 0.55), 0.004)
    place(buf, clink(0.4, 0.22), 0.095)
    return fade_edges(normalise(buf, -4.0))


def tick():
    buf = np.zeros(int(RATE * 0.085))
    click = rng.normal(0, 1, int(RATE * 0.003)) * np.exp(-np.arange(int(RATE * 0.003)) / (RATE * 0.0006))
    place(buf, click, 0.0)
    # the escapement's ring, bright and short, and a hollow wooden body
    place(buf, ring(3150, 0.006, 0.05) * 0.6 + ring(2200, 0.009, 0.05) * 0.5, 0.0005)
    place(buf, ring(820, 0.012, 0.07) * 0.45, 0.001)
    return fade_edges(normalise(buf, -6.0), ms=1)


def bell(freq, seconds, scale):
    # a small bell: its hum, the strike tone and the bright partials over
    # them (a church bell's ratios, the high ones dying first), a soft tap
    parts = [(0.5, 0.55, 0.25), (1.0, 0.42, 1.0), (1.19, 0.30, 0.35), (1.5, 0.22, 0.3),
             (2.0, 0.16, 0.45), (2.51, 0.09, 0.2), (3.0, 0.06, 0.12)]
    s = sum(a * ring(freq * r, d, seconds, rng.uniform(0, 6.28)) for r, d, a in parts)
    n = int(RATE * 0.002)
    s[:n] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / (RATE * 0.0005)) * 0.3
    return s * scale


def skill_up():
    # E6, then the B6 over it a beat later, a touch louder: a step up
    buf = np.zeros(int(RATE * 0.9))
    place(buf, bell(1318.5, 0.8, 0.8), 0.0)
    place(buf, bell(1975.5, 0.78, 1.0), 0.11)
    return fade_edges(normalise(buf, -5.0), ms=3)


def pluck(freq, seconds, decay):
    # a plucked string (Karplus-Strong): noise round a loop its period
    # long, softened each time round
    n = int(RATE * seconds)
    period = int(RATE / freq)
    buf = rng.uniform(-1, 1, period)
    out = np.empty(n)
    keep = np.exp(-1 / (decay * freq))
    for i in range(n):
        j = i % period
        v = buf[j]
        out[i] = v
        buf[j] = keep * 0.5 * (v + buf[(j + 1) % period])
    return out


def harp():
    buf = np.zeros(int(RATE * 1.0))
    for i, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0)):     # C6 E6 G6 C7
        place(buf, pluck(f, 0.9 - i * 0.07, 0.35) * (0.8 + 0.07 * i), i * 0.07)
    return fade_edges(normalise(lowpass(buf, 7000), -5.0), ms=3)


def anvil():
    buf = np.zeros(int(RATE * 0.9))
    parts = [(1120, 0.42, 1.0), (2740, 0.28, 0.6), (4180, 0.17, 0.4), (5960, 0.09, 0.25), (830, 0.2, 0.3)]
    s = sum(a * ring(f, d, 0.85, rng.uniform(0, 6.28)) for f, d, a in parts)
    n = int(RATE * 0.003)
    s[:n] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / (RATE * 0.0007)) * 1.2
    place(buf, s, 0.0)
    return fade_edges(normalise(buf, -6.0), ms=3)


def coins():
    buf = np.zeros(int(RATE * 0.6))
    for at, scale in ((0.0, 0.6), (0.05, 0.45), (0.11, 0.5), (0.16, 0.3), (0.24, 0.25), (0.33, 0.15)):
        parts = [(rng.uniform(3800, 4600), 0.07, 1.0), (rng.uniform(5800, 6800), 0.05, 0.6),
                 (rng.uniform(8200, 9200), 0.03, 0.35)]
        s = sum(a * ring(f, d, 0.25, rng.uniform(0, 6.28)) for f, d, a in parts)
        n = int(RATE * 0.002)
        s[:n] += rng.normal(0, 1, n) * 0.5
        place(buf, s * scale, at)
    return fade_edges(normalise(buf, -6.0), ms=2)


def horn():
    # brass: the odd and even harmonics of a tone swelling in, low-passed
    def note(freq, seconds):
        x = t(seconds)
        tone = sum(np.sin(2 * np.pi * freq * k * x) / k ** 1.2 for k in range(1, 9))
        env = np.minimum(1, x / 0.04) * np.exp(-np.maximum(0, x - seconds * 0.55) / 0.08)
        return lowpass(tone * env, 2600)
    buf = np.zeros(int(RATE * 0.72))
    place(buf, note(392.0, 0.24) * 0.85, 0.0)              # G4
    place(buf, note(523.3, 0.44), 0.22)                    # C5
    # (a sustained tone: its peak lower, so it is as loud as the others)
    return fade_edges(normalise(buf, -14.0), ms=3)


def woodblock():
    buf = np.zeros(int(RATE * 0.08))
    n = int(RATE * 0.002)
    place(buf, rng.normal(0, 1, n) * np.exp(-np.arange(n) / (RATE * 0.0004)) * 0.6, 0.0)
    place(buf, ring(1050, 0.012, 0.07) + ring(1890, 0.006, 0.07) * 0.4, 0.0003)
    return fade_edges(normalise(buf, -6.0), ms=1)


def pulse():
    buf = np.zeros(int(RATE * 0.08))
    x = t(0.075)
    place(buf, np.sin(2 * np.pi * 620 * x) * np.minimum(1, x / 0.004) * np.exp(-x / 0.02), 0.0)
    return fade_edges(normalise(buf, -7.0), ms=1)


# ------------------------------------------------------------ quest sounds
C5, E5, G5, A5 = 523.25, 659.25, 783.99, 880.0
C6, D6, E6, G6, A6 = 1046.5, 1174.66, 1318.5, 1568.0, 1760.0
C7, E7, G7 = 2093.0, 2637.0, 3136.0


def quest_done(x, peak, tail=0.15):
    # its peak, and a fade over the last `tail` seconds: nothing ends mid-ring
    x = fade_edges(normalise(x, peak), ms=3)
    n = int(RATE * tail)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    return x


def harp_progress():
    buf = np.zeros(int(RATE * 0.5))
    place(buf, pluck(G5, 0.48, 0.25), 0.0)
    return quest_done(lowpass(buf, 6500), -11.0)


def harp_objective():
    buf = np.zeros(int(RATE * 0.85))
    place(buf, pluck(G5, 0.8, 0.35) * 0.85, 0.0)
    place(buf, pluck(D6, 0.75, 0.35), 0.09)
    return quest_done(lowpass(buf, 6500), -5.5)


def harp_complete():
    buf = np.zeros(int(RATE * 1.6))
    run = (C5, E5, G5, C6, E6)
    for i, f in enumerate(run):
        place(buf, pluck(f, 1.4 - i * 0.08, 0.4) * (0.75 + 0.06 * i), i * 0.065)
    at = len(run) * 0.065 + 0.03            # the chord rung together at the top
    for f in (C6, E6, G6):
        place(buf, pluck(f, 1.1, 0.5) * 0.55, at)
    return quest_done(lowpass(buf, 7000), -4.5)


def bells_progress():
    buf = np.zeros(int(RATE * 0.45))
    place(buf, bell(E6, 0.42, 1.0), 0.0)
    return quest_done(buf, -11.0)


def bells_objective():
    buf = np.zeros(int(RATE * 1.1))
    place(buf, bell(E6, 0.75, 0.8), 0.0)
    place(buf, bell(A6, 0.75, 1.0), 0.10)
    return quest_done(buf, -7.0)


def bells_complete():
    buf = np.zeros(int(RATE * 2.1))
    for i, f in enumerate((C6, E6, G6, C7)):
        place(buf, bell(f, 1.5 - i * 0.1, 0.7 + 0.1 * i), i * 0.09)
    x = t(1.1)                              # a soft high shimmer over the last bell
    shimmer = (np.sin(2 * np.pi * E7 * x) + 0.6 * np.sin(2 * np.pi * G7 * x + 1.3)) \
        * np.minimum(1, x / 0.15) * np.exp(-x / 0.45) * (0.75 + 0.25 * np.sin(2 * np.pi * 7 * x))
    place(buf, shimmer * 0.18, 0.30)
    return quest_done(buf, -4.5, 0.4)


def chime(freq, seconds, scale, decay=0.5):
    # glass: a near-pure tone, a faint detuned twin (a slow beat) and a
    # quiet bright partial, a soft attack
    x = t(seconds)
    s = np.sin(2 * np.pi * freq * x) + 0.35 * np.sin(2 * np.pi * freq * 1.003 * x + 0.7) \
        + 0.12 * np.sin(2 * np.pi * freq * 2.76 * x) * np.exp(-x / (decay * 0.3))
    return s * np.minimum(1, x / 0.004) * np.exp(-x / decay) * scale


def chimes_progress():
    buf = np.zeros(int(RATE * 0.4))
    place(buf, chime(A6, 0.38, 1.0, 0.12), 0.0)
    return quest_done(buf, -12.0)


def chimes_objective():
    buf = np.zeros(int(RATE * 1.05))
    place(buf, chime(E6, 0.7, 0.85, 0.22), 0.0)
    place(buf, chime(A6, 0.7, 1.0, 0.26), 0.11)
    return quest_done(buf, -8.0)


def chimes_complete():
    buf = np.zeros(int(RATE * 2.2))
    for i, f in enumerate((A5, C6, E6, A6, C7)):
        place(buf, chime(f, 1.9, 0.7 + 0.07 * i, 0.38 + 0.04 * i), i * 0.075)
    sparkle = np.random.default_rng(1202)   # a few faint sparkles after
    for k in range(6):
        f = sparkle.choice([E7, G7, 3520.0])
        place(buf, chime(f, 0.3, 0.12, 0.07), 0.42 + k * 0.08 + sparkle.uniform(0, 0.03))
    return quest_done(buf, -5.0, 0.4)


# ------------------------------------------------------ class resource
B6 = 1975.5
res_rng = np.random.default_rng(1207)


def resource_gain():
    buf = np.zeros(int(RATE * 0.15))
    place(buf, chime(E7 / 2 * 1.0, 0.14, 1.0, 0.035), 0.0)     # E6, glass, gone quickly
    return quest_done(buf, -15.0, 0.04)


def resource_gain_click():
    buf = np.zeros(int(RATE * 0.06))
    n = int(RATE * 0.002)
    place(buf, res_rng.normal(0, 1, n) * np.exp(-np.arange(n) / (RATE * 0.0004)) * 0.5, 0.0)
    place(buf, ring(2400, 0.007, 0.05) * 0.7 + ring(3700, 0.004, 0.05) * 0.35, 0.0003)
    return fade_edges(normalise(buf, -14.0), ms=1)


def resource_gain_bell():
    buf = np.zeros(int(RATE * 0.25))
    place(buf, bell(G6, 0.24, 1.0), 0.0)
    return quest_done(buf, -16.0, 0.06)


def resource_max():
    buf = np.zeros(int(RATE * 0.7))
    place(buf, chime(E6, 0.68, 0.9, 0.2), 0.0)
    place(buf, chime(B6, 0.68, 1.0, 0.22), 0.0)
    x = t(0.5)
    shimmer = np.sin(2 * np.pi * E7 * x) * np.minimum(1, x / 0.05) * np.exp(-x / 0.15)
    place(buf, shimmer * 0.15, 0.04)
    return quest_done(buf, -9.0, 0.15)


def resource_max_surge():
    buf = np.zeros(int(RATE * 0.5))
    x = t(0.16)
    f = 380 + (1100 - 380) * (x / 0.16) ** 1.5             # a quick rise
    sweep = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.minimum(1, x / 0.03) * 0.35
    place(buf, lowpass(sweep, 5000), 0.0)
    place(buf, chime(A6, 0.34, 1.0, 0.1), 0.15)
    return quest_done(buf, -9.0, 0.1)


def resource_max_bell():
    buf = np.zeros(int(RATE * 0.8))
    place(buf, bell(E6, 0.78, 0.85), 0.0)
    place(buf, bell(B6, 0.78, 1.0), 0.0)
    return quest_done(buf, -9.0, 0.2)


# ------------------------------------------------------ resource empty
empty_rng = np.random.default_rng(1208)


def resource_empty():
    buf = np.zeros(int(RATE * 0.55))
    place(buf, chime(B6, 0.3, 0.8, 0.08), 0.0)
    place(buf, chime(E6, 0.45, 1.0, 0.14), 0.11)
    return quest_done(buf, -12.0, 0.12)


def resource_empty_fall():
    buf = np.zeros(int(RATE * 0.45))
    x = t(0.16)
    f = 1100 - (1100 - 360) * (x / 0.16) ** 0.7              # a quick fall
    sweep = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.minimum(1, x / 0.01) * np.exp(-x / 0.12) * 0.35
    place(buf, lowpass(sweep, 4000), 0.0)
    ping = chime(E6 / 2, 0.28, 1.0, 0.07)                    # E5: low, quickly gone
    place(buf, lowpass(ping, 3000), 0.14)
    return quest_done(buf, -12.0, 0.1)


def resource_empty_bell():
    buf = np.zeros(int(RATE * 0.6))
    s = bell(E6 / 2, 0.58, 1.0)
    n = int(RATE * 0.002)
    s[:n] += empty_rng.normal(0, 1, n) * 0.1                # a duller strike
    place(buf, lowpass(s, 3500), 0.0)
    return quest_done(buf, -13.0, 0.15)


sweep_rng = np.random.default_rng(1210)


def resource_empty_sweep():
    n = int(RATE * 1.4)
    x = np.arange(n) / RATE
    noise = sweep_rng.normal(0, 1, n)
    # the light's pass (bars/power.lua: SWEEP_TIME 1.5, the row from ~0.2 s
    # to ~1.3 s): the band up from 450 Hz to 2.6 kHz at the middle, down a
    # little as it leaves
    mid = 0.75
    centre = np.where(x < mid, 450 + (2600 - 450) * (x / mid) ** 1.4,
                      2600 - 900 * np.minimum(1, (x - mid) / 0.6))
    # a state-variable band-pass, its centre moving
    y = np.empty(n)
    low = band = 0.0
    q = 1 / 2.2
    for i in range(n):
        f = 2 * np.sin(np.pi * centre[i] / RATE)
        low += f * band
        high = noise[i] - low - q * band
        band += f * high
        y[i] = band
    env = np.exp(-((x - mid) / 0.32) ** 2)                 # loudest as it crosses the middle
    env *= np.minimum(1, x / 0.08)
    air = lowpass(y * env, 4500)
    buf = air / np.max(np.abs(air))
    # the glass in it: two faint notes rising with the band
    place(buf, chime(E6, 0.6, 0.10, 0.25) * np.linspace(1, 0.4, int(RATE * 0.6)), 0.48)
    place(buf, chime(B6, 0.5, 0.08, 0.2) * np.linspace(1, 0.3, int(RATE * 0.5)), 0.70)
    return quest_done(buf, -14.0, 0.2)


def write(name, data):
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        sf.write(wav, data.astype(np.float32), RATE, subtype="PCM_16")
        out = os.path.join(OUT, name + ".ogg")
        subprocess.run(["oggenc", "-Q", "-q", "5", "--serial", "1128", "-o", out, wav], check=True)
    print(os.path.relpath(out), f"{len(data) / RATE:.2f}s")


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["resource-empty-sweep"]:
        write("resource-empty-sweep", resource_empty_sweep())
        sys.exit()
    write("rolls-drop", drop())
    write("rolls-tick", tick())
    write("skill-up", skill_up())
    write("skill-up-harp", harp())
    write("skill-up-anvil", anvil())
    write("rolls-coins", coins())
    write("rolls-horn", horn())
    write("rolls-woodblock", woodblock())
    write("rolls-pulse", pulse())
    # (after the others: the shared generator's draws before them unchanged)
    write("quest-progress", harp_progress())
    write("quest-objective", harp_objective())
    write("quest-complete", harp_complete())
    write("quest-progress-bells", bells_progress())
    write("quest-objective-bells", bells_objective())
    write("quest-complete-bells", bells_complete())
    write("quest-progress-chimes", chimes_progress())
    write("quest-objective-chimes", chimes_objective())
    write("quest-complete-chimes", chimes_complete())
    write("resource-gain", resource_gain())
    write("resource-gain-click", resource_gain_click())
    write("resource-gain-bell", resource_gain_bell())
    write("resource-max", resource_max())
    write("resource-max-surge", resource_max_surge())
    write("resource-max-bell", resource_max_bell())
    write("resource-empty", resource_empty())
    write("resource-empty-fall", resource_empty_fall())
    write("resource-empty-bell", resource_empty_bell())
    write("resource-empty-sweep", resource_empty_sweep())
