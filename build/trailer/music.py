"""Trilha original do trailer: pagode em lá menor, sombrio no chefe. Tudo sintetizado (sem samples)."""
import sys
import wave
import numpy as np

SR = 44100
DUR = 55.0
BPM = 96.0
BEAT = 60.0 / BPM
SIX = BEAT / 4  # semicolcheia
BAR = BEAT * 4
rng = np.random.default_rng(7)
L = np.zeros(int(DUR * SR))
R = np.zeros(int(DUR * SR))

# Seções (segundos), alinhadas ao roteiro do trailer.
INTRO, GROOVE, BOSS, GROOVE2, ENDING = 0.0, 3.0, 26.2, 28.5, 48.5
# Acordes por compasso: Am, Dm, E7, Am.
CHORDS = [
    (110.00, [440.00, 523.25, 659.25]),
    (146.83, [349.23, 440.00, 587.33]),
    (82.41, [329.63, 415.30, 493.88, 587.33]),
    (110.00, [440.00, 523.25, 659.25]),
]


def add(t0, sig, gain=1.0, pan=0.0):
    i = int(t0 * SR)
    if i >= len(L):
        return
    sig = sig[: len(L) - i] * gain
    L[i:i + len(sig)] += sig * (1 - max(pan, 0))
    R[i:i + len(sig)] += sig * (1 + min(pan, 0))


def env(n, decay):
    return np.exp(-np.arange(n) / SR * decay)


def pluck(f, dur=0.5):  # "cavaco": harmônicos que somem rápido
    t = np.arange(int(dur * SR)) / SR
    s = sum(np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (6 + 3 * k)) for k in range(1, 7))
    return s * np.minimum(1, t * 400)


def surdo(heavy=True):
    t = np.arange(int(0.6 * SR)) / SR
    f = 58 + 40 * np.exp(-t * 25)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (5 if heavy else 12))


def pandeiro(accent):
    n = int(0.05 * SR)
    noise = np.diff(rng.uniform(-1, 1, n + 1))  # ruído "agudo"
    return noise * env(n, 70) * (0.9 if accent else 0.35)


def tic():
    t = np.arange(int(0.05 * SR)) / SR
    return np.sin(2 * np.pi * 2300 * t) * np.exp(-t * 90)


def bass(f, dur):
    t = np.arange(int(dur * SR)) / SR
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(4 * np.pi * f * t)) * np.exp(-t * 3) * np.minimum(1, t * 200)


def pad(freqs, dur):  # acorde longo (final e chefe)
    t = np.arange(int(dur * SR)) / SR
    s = sum(np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 1.003 * t) for f in freqs)
    return s / len(freqs) * np.minimum(1, t * 3) * np.exp(-t * 0.35)


CAVACO = [0, 3, 6, 8, 10, 13]  # partido-alto
TAMBORIM = [2, 5, 7, 10, 13, 15]
t = 0.0
bar = 0
while t < ENDING - 0.01:
    root, chord = CHORDS[bar % 4]
    for six in range(16):
        at = t + six * SIX
        if at >= ENDING:
            break
        boss = BOSS <= at < GROOVE2
        full = (GROOVE <= at < BOSS) or (GROOVE2 <= at < ENDING)
        if boss:
            if six in (0, 8):
                add(at, surdo(True), 0.9)
            if six == 0:
                add(at, pad([55.0, 77.78, 110.0], BAR), 0.35)  # lá + mi bemol: trítono tenso
            continue
        add(at, pandeiro(six % 4 in (0, 3)), 0.25 if full else 0.15, pan=0.2)
        if six in CAVACO:
            for k, f in enumerate(chord):
                add(at + k * 0.012, pluck(f), 0.07, pan=-0.35)  # leve "rasgado" de dedo
        if full:
            if six in (4, 12):
                add(at, surdo(True), 0.75)
            if six in (0, 8):
                add(at, surdo(False), 0.35)
            if six in TAMBORIM:
                add(at, tic(), 0.12, pan=0.5)
            if six in (0, 8, 14):
                add(at, bass(root if six != 8 else root * 1.5, SIX * 2), 0.35)
    t += BAR
    bar += 1

# Final: acorde de lá menor e uma batida no "2027".
add(ENDING, surdo(True), 1.0)
add(ENDING, pad([110.0, 220.0, 261.63, 329.63], DUR - ENDING), 0.45)
for f in [440.0, 523.25, 659.25, 880.0]:
    add(ENDING + 0.02, pluck(f, 1.5), 0.12)
add(ENDING + 3.6, surdo(True), 1.0)
add(ENDING + 3.6, pluck(220.0, 1.5), 0.2)

mix = np.stack([L, R], axis=1)
fade = np.minimum(1, np.minimum(np.arange(len(L)) / (0.3 * SR), (len(L) - np.arange(len(L))) / (1.5 * SR)))
mix *= fade[:, None]
mix = np.tanh(mix * 1.4) / np.tanh(1.4)  # saturação suave
mix *= 0.85 / np.max(np.abs(mix))
out = (mix * 32767).astype(np.int16)
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(out.tobytes())
print("ok", sys.argv[1])
