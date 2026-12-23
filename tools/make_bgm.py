"""Procedural desert BGM loop (original, generated) -> wav.
usage: python3 make_bgm.py out.wav seed variant
variant: desert | pyramid | dessert | dance(세크메트)
  12/23 편곡 (같은 화음, 다른 악기 — 한 곡만 30분 돌던 것): desert2 피리·낮은 우드 / desert3 밤, 북 없이 칼림바 / pyramid2 낮은 피리·느린 북
"""
import sys, numpy as np
from scipy.signal import lfilter, butter

SR = 44100
out, seed, variant = sys.argv[1], int(sys.argv[2]), sys.argv[3]
rng = np.random.default_rng(seed)
if variant == "wind":      # 곡과 곡 사이 쉬는 동안의 바람 소리 (24초)
    import wave
    n = 24 * SR; t = np.arange(n) / SR; ch = []
    for k in range(2):
        sp = np.fft.rfft(rng.standard_normal(n)); fr = np.fft.rfftfreq(n, 1 / SR)
        lo = np.fft.irfft(sp * np.exp(-((np.log2(np.maximum(fr, 1) / 260)) ** 2) / 0.9), n)
        hi = np.fft.irfft(sp * np.exp(-((np.log2(np.maximum(fr, 1) / 700)) ** 2) / 0.35), n)
        g = 0.55 + 0.45 * np.sin(2 * np.pi * t / 12 + k * 0.6); h = np.clip(np.sin(2 * np.pi * t / 8 + 1 + k * 0.5), 0, 1) ** 2
        ch.append(lo / lo.std() * g + 0.5 * hi / hi.std() * h)
    x = np.stack(ch, 1); x = x / np.abs(x).max() * 0.5
    w = wave.open(out, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * 32767).astype("<i2").tobytes()); w.close(); sys.exit()
BPM = {"desert": 84, "pyramid": 76, "dessert": 104, "dance": 112, "desert2": 80, "desert3": 66, "pyramid2": 70}[variant]
BEAT = 60.0 / BPM
BARS = {"desert3": 24, "pyramid2": 28}.get(variant, 32)
N = int(BARS * 4 * BEAT * SR)
TAIL = int(4 * SR)
buf = np.zeros((N + TAIL, 2))

def midi(m): return 440.0 * 2 ** ((m - 69) / 12)

def add(sig, t0, pan=0.0, gain=1.0):
    i = int(t0 * SR)
    j = min(i + len(sig), len(buf))
    l = np.cos((pan + 1) * np.pi / 4); r = np.sin((pan + 1) * np.pi / 4)
    buf[i:j, 0] += sig[: j - i] * l * gain
    buf[i:j, 1] += sig[: j - i] * r * gain

def env(n, a, d):
    e = np.ones(n)
    na = max(1, int(a * SR)); e[:na] = np.linspace(0, 1, na)
    e *= np.exp(-np.arange(n) / (d * SR))
    return e

def pluck(f, dur, bright=0.5):
    n = int(dur * SR); p = max(2, int(SR / f))
    noise = rng.uniform(-1, 1, p)
    b, a = butter(1, min(0.99, bright), btype="low")
    noise = lfilter(b, a, noise)
    out = np.zeros(n); out[:p] = noise
    for k in range(p, n):
        out[k] = 0.497 * (out[k - p] + out[k - p + 1]) if k - p + 1 < n else 0
    return out * env(n, 0.002, dur * 0.5)

def pluck_fast(f, dur, bright=0.5):
    # vectorised-ish Karplus-Strong via block recursion
    n = int(dur * SR); p = max(2, int(round(SR / f)))
    b, a = butter(1, min(0.99, bright), btype="low")
    seg = lfilter(b, a, rng.uniform(-1, 1, p))
    blocks = [seg]
    while sum(len(x) for x in blocks) < n:
        prev = blocks[-1]
        nxt = 0.498 * (prev + np.roll(prev, -1))
        blocks.append(nxt)
    s = np.concatenate(blocks)[:n]
    return s * env(n, 0.002, dur * 0.6)

def pad(freqs, dur, warm=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.zeros(n)
    for f in freqs:
        for h, g in ((1, 1.0), (2, 0.35 * warm), (3, 0.12 * warm)):
            det = 1 + rng.uniform(-0.002, 0.002)
            s += g * np.sin(2 * np.pi * f * h * det * t + rng.uniform(0, 6.28))
    a = min(1.2, dur * 0.3)
    e = np.minimum(1, t / a) * np.minimum(1, (dur - t) / a)
    return s * e / len(freqs)

def doum(dur=0.5):
    n = int(dur * SR); t = np.arange(n) / SR
    f = 55 + 70 * np.exp(-t * 25)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)

def tek(dur=0.12, bright=0.6):
    n = int(dur * SR)
    b, a = butter(2, [0.15, bright], btype="band")
    return lfilter(b, a, rng.uniform(-1, 1, n)) * np.exp(-np.arange(n) / (0.025 * SR))

def shaker(dur=0.08):
    n = int(dur * SR)
    b, a = butter(2, 0.5, btype="high")
    return lfilter(b, a, rng.uniform(-1, 1, n)) * np.exp(-np.arange(n) / (0.012 * SR))

def flute(f, dur):
    """갈대 피리: 부드럽게 시작, 뒤로 갈수록 떨림, 숨소리 조금"""
    n = int(dur * SR); t = np.arange(n) / SR
    vib = 1 + 0.006 * np.minimum(1, t / 0.5) * np.sin(2 * np.pi * 5.1 * t + rng.uniform(0, 6))
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    s = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.09 * np.sin(3 * ph)
    b, a = butter(2, [min(0.9, f * 0.8 / (SR / 2)), min(0.95, f * 2.5 / (SR / 2))], btype="band")
    s += 0.10 * lfilter(b, a, rng.uniform(-1, 1, n))
    return s * np.minimum(1, t / 0.07) * np.minimum(1, (dur - t) / 0.14) * (0.85 + 0.15 * np.sin(np.pi * t / dur))

def kalimba(f, dur):
    n = int(dur * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 2.6) + 0.22 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 11)) * np.minimum(1, t / 0.003)

BASE = variant.rstrip("23")
ROOT = 50  # D3
if variant == "dessert":
    SCALE = [0, 2, 4, 7, 9, 12, 14, 16]        # major pentatonic, cute
    PROG = [[0, 4, 7], [-3, 0, 4], [5, 9, 12], [7, 11, 14]]   # I vi IV V
else:
    SCALE = [0, 1, 4, 5, 7, 8, 10, 12, 13, 16]  # phrygian dominant
    PROG = [[0, 3, 7], [-2, 2, 5], [-4, 0, 3], [-5, -1, 2]]  # Andalusian i bVII bVI V

if variant == "desert2":
    PROG = [PROG[0], PROG[2], PROG[1], PROG[3]]
bar = 4 * BEAT
# drone
dr = pad([midi(ROOT - 12), midi(ROOT - 5)], BARS * bar + 2, warm=0.6)
t = np.arange(len(dr)) / SR
dr *= 0.75 + 0.25 * np.sin(2 * np.pi * t / (bar * 2))
add(dr, 0, 0, 0.22 if variant != "dessert" else 0.12)

# pads (2 bars per chord)
for b in range(0, BARS, 2):
    ch = PROG[(b // 2) % 4]
    add(pad([midi(ROOT + x) for x in ch], 2 * bar + 1.0), b * bar, rng.uniform(-0.3, 0.3), 0.16)

# percussion: maqsum-ish  D T . T D . T .
pat = {"desert": [("D", 0), ("T", 1), ("T", 1.5), ("D", 2), ("T", 3)],
       "pyramid": [("D", 0), ("D", 1.5), ("T", 3)],
       "dessert": [("D", 0), ("T", 1), ("D", 2), ("T", 2.5), ("T", 3)],
       "dance": [("D", 0), ("T", 0.75), ("T", 1.5), ("D", 2), ("T", 2.5), ("T", 3), ("T", 3.5)],
       "desert2": [("D", 0), ("T", 1.5), ("D", 2.5), ("T", 3)],
       "desert3": [],
       "pyramid2": [("D", 0), ("D", 2.5)]}[variant]
for b in range(BARS):
    if b < 2:   # quiet intro
        continue
    for kind, beat in pat:
        tt = b * bar + beat * BEAT
        if kind == "D":
            add(doum(), tt, 0.0, 0.5)
        else:
            add(tek(), tt, 0.2, 0.22)
    for k in range(0 if variant in ("desert3", "pyramid2") else 8):
        add(shaker(), b * bar + k * BEAT / 2 + 0.01, -0.3, 0.05 + (0.03 if k % 2 else 0))

# 편곡의 바닥: 낮은 우드 / 칼림바 분산화음
if variant == "desert2":
    for b in range(2, BARS):
        ch = PROG[(b // 2) % 4]
        for beat, k in ((0, 0), (1.5, 2), (2.5, 0), (3.5, 1)):
            add(pluck_fast(midi(ROOT - 12 + ch[k]), 1.4, 0.22), b * bar + beat * BEAT, -0.15, 0.30)
elif variant == "desert3":
    for b in range(BARS):
        ch = PROG[(b // 2) % 4]
        for k, beat in enumerate((0, 1, 2, 3)):
            if (b * 4 + k) % 7 != 3:
                add(kalimba(midi(ROOT + 12 + ch[(k + b) % 3]), 1.8), b * bar + beat * BEAT, 0.35 * (-1) ** k, 0.13)
elif variant == "pyramid2":
    for b in range(0, BARS, 2):
        ch = PROG[(b // 2) % 4]
        add(pad([midi(ROOT + 12 + x) for x in ch], 2 * bar + 1.5, warm=1.4), b * bar, 0.0, 0.07)

# melody: phrases of 2 bars, call/response; rests leave space for sfx
def phrase(bstart, octave=12):
    pos = 0.0; idx = rng.integers(2, 6)
    while pos < 7.0:
        dur = rng.choice([0.5, 0.5, 1.0, 1.0, 1.5])
        if rng.random() < 0.22:
            pos += dur; continue
        idx = int(np.clip(idx + rng.choice([-2, -1, -1, 1, 1, 2]), 0, len(SCALE) - 1))
        f = midi(ROOT + octave + SCALE[idx])
        at = bstart * bar + pos * BEAT
        if variant in ("desert2", "pyramid2"):
            dur = max(1.0, dur) * (1.5 if variant == "pyramid2" else 1.0)      # 피리는 길게
            add(flute(f, dur * BEAT * 1.02), at, 0.15, 0.17)
        elif variant == "desert3":
            dur = max(1.0, dur)
            add(kalimba(f * 2, 2.4), at, rng.uniform(-0.4, 0.4), 0.16)
        else:
            add(pluck_fast(f, max(0.6, dur * BEAT * 2.2), 0.45), at, rng.uniform(-0.4, 0.4), 0.30)
        pos += dur

motifs = {}
for b in range(4, BARS - 2, 2):
    sec = (b // 8) % 2
    if b % 8 in (4, 6) or variant in ("dessert", "dance"):
        # reuse motif for repetition (memorable)
        key = (sec, b % 4)
        st = rng.bit_generator.state
        if key in motifs:
            rng.bit_generator.state = motifs[key]
        else:
            motifs[key] = st
        phrase(b, 12 if sec == 0 else 24 if variant == "dessert" else 12)
        rng.bit_generator.state = st
        rng.random()

# loop wrap: tail into start
mix = buf[:N].copy()
mix[:TAIL] += buf[N:N + TAIL]
# gentle reverb-ish (multi-tap)
rev = np.zeros_like(mix)
for d, g in ((0.031, 0.35), (0.047, 0.3), (0.073, 0.25), (0.11, 0.18), (0.17, 0.12)):
    k = int(d * SR)
    rev[k:] += mix[:-k] * g
    rev[:k] += mix[-k:] * g   # wrap so loop stays seamless
mix = mix + rev * 0.6
mix /= np.max(np.abs(mix)) + 1e-9
mix *= 0.8
import wave
w = wave.open(out, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((mix * 32767).astype("<i2").tobytes()); w.close()
print(out, N / SR, "s")
