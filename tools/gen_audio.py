"""Génère tous les sons du jeu (aucun échantillon externe). Requiert numpy + ffmpeg."""
import os, subprocess, wave
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(1608)

def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=.005, k=6.0):
    x = np.arange(n) / SR
    return np.minimum(1, x / a) * np.exp(-k * x)
def lp(x, c):  # passe-bas via FFT (c scalaire)
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (f / c) ** 4), len(x))
def bp(x, lo, hi): return lp(x, hi) - lp(x, lo)
def noise(d): return rng.standard_normal(int(SR * d))
def sweep(f0, f1, d):
    x = t(d); f = f0 * (f1 / f0) ** (x / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def norm(x, p=.85): return x / np.max(np.abs(x)) * p
def save(name, x, p=.85):
    x = norm(x, p)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
def tone(f, d, k=5, h=(1, .35, .15)):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * (i + 1) * x) for i, a in enumerate(h)) * env(len(x), k=k)
def mix(*parts):
    n = max(int(o * SR) + len(x) for o, x in parts); y = np.zeros(n)
    for o, x in parts: i = int(o * SR); y[i:i + len(x)] += x
    return y

save("beep", tone(523, .35)); save("go", mix((0, tone(1046, .7, 4)), (0, tone(784, .7, 4))))
b = noise(.8); save("boost", bp(b, 300, 3500) * np.sin(np.pi * np.minimum(1, t(.8) / .8)) ** .6 * np.exp(-2 * t(.8)) + .5 * sweep(180, 620, .8) * env(len(b), .02, 4))
save("bump", mix((0, sweep(170, 55, .3) * env(int(SR * .3), .002, 12) * 1.4), (0, lp(noise(.25), 1800) * env(int(SR * .25), .002, 22))))
save("hit", mix((0, lp(noise(.5), 1400) * env(int(SR * .5), .002, 9)), (.02, sweep(520, 140, .45) * env(int(SR * .45), .01, 6) * .6)))
save("jump", sweep(260, 620, .22) * env(int(SR * .22), .01, 9) + .3 * bp(noise(.22), 800, 4000) * env(int(SR * .22), .01, 14))
save("land", lp(noise(.4), 700) * env(int(SR * .4), .004, 11))
save("pickup", mix((0, tone(784, .15, 12)), (.07, tone(988, .15, 12)), (.14, tone(1318, .35, 8))))
save("shield", mix((0, tone(659, .5, 5, (1, .1, .4))), (.06, tone(988, .5, 5, (1, .1, .4)))))
save("throw", bp(noise(.3), 500, 2500) * np.sin(np.pi * t(.3) / .3) ** 2)
save("drop", mix((0, tone(330, .12, 25)), (.1, tone(247, .16, 22))))
save("ice", mix(*[(i * .035, tone(f, .25, 14, (1, 0, .3))) for i, f in enumerate([1568, 2093, 2637])]), .5)
save("ui", tone(660, .09, 30))
save("win", mix(*[(o, tone(f, d, 3)) for o, f, d in [(0, 523, .3), (.13, 659, .3), (.26, 784, .3), (.39, 1046, 1.0), (.39, 784, 1.0), (.39, 659, 1.0)]]))
save("avalanche", lp(noise(1.8), 220) * np.sin(np.pi * t(1.8) / 1.8) ** .7 * (1 + .5 * np.sin(2 * np.pi * 9 * t(1.8))) + .15 * bp(noise(1.8), 400, 1800) * np.sin(np.pi * t(1.8) / 1.8) ** 2, .95)
# glisse : bruit bouclable (périodique car filtré par FFT)
save("slide", bp(noise(2.0), 250, 2600) + .5 * lp(noise(2.0), 200), .8)

# --- Musique : reel original en ré, violon + accordéon + podorythmie
BPM = 126; E = 60 / BPM / 2  # croche... jouée en doubles : 8 notes par 2 temps
S = E / 2 * 1.0
def m(n): return 440 * 2 ** ((n - 69) / 12)
N = dict(zip("D E F G A B c d e f g a b".split(), [62, 64, 66, 67, 69, 71, 73, 74, 76, 78, 79, 81, 83]))
A = ["A d d f e d B A", "d f a f g f e d", "B e e g f e d B", "A B c d e f g e",
     "f a d f e d B A", "d f a f g f e d", "B e g b a g f e", "A c e g f d d d"]
B = ["a f d f a f d f", "b g e g b g e g", "a f d f a b a f", "g f e d c B A A",
     "a f d f a f d f", "b g e g b g e g", "a b a f g f e d", "A c e g f d d d"]
CH = [[38, 45], [38, 45], [40, 47], [45, 40], [38, 45], [38, 45], [40, 47], [45, 38]]
CHB = [[38, 45], [43, 47], [38, 45], [45, 40], [38, 45], [43, 47], [38, 43], [45, 38]]
def fiddle(f, d):
    x = t(d); vib = 1 + .004 * np.sin(2 * np.pi * 5.5 * x); ph = 2 * np.pi * f * np.cumsum(vib) / SR
    y = sum(np.sin(k * ph) / k ** 1.15 for k in range(1, 9) if f * k < 9000)
    n = len(x); a = np.minimum(1, x / .015) * np.minimum(1, (d - x) / .03).clip(0, 1); return y * a
def acc(f, d):
    x = t(d); y = sum(np.sin(2 * np.pi * f * dt * k * x) / k for dt in (1, 1.006) for k in (1, 2, 3, 5)); return y * env(len(x), .012, 7)
def foot(hard):
    d = .12; return (sweep(150, 60, d) * env(int(SR * d), .001, 35) + .5 * lp(noise(d), 2500) * env(int(SR * d), .001, 70)) * hard
seq = [(A, CH)] * 2 + [(B, CHB)] * 2
bar = 8 * S; total = int(SR * bar * 8 * len(seq)); y = np.zeros(total + SR)
def put(o, x):
    i = int(o * SR); y[i:i + len(x)] += x
pos = 0.
for r, (tune, ch) in enumerate(seq):
    for b_, line in enumerate(tune):
        for i, nn in enumerate(line.split()):
            put(pos + i * S, fiddle(m(N[nn]), S * .96) * (.24 if i % 4 == 0 else .18))
            if r % 2: put(pos + i * S, acc(m(N[nn]), S * .9) * .07)
        for h, root in enumerate(ch[b_]):
            o = pos + h * 4 * S
            put(o, tone(m(root), 3 * S, 7, (1, .5, .25)) * .5)
            for q in (0, 7, 12, 16): put(o + 2 * S, acc(m(root + 12 + q), S * 1.6) * .05)
            put(o, foot(.9)); put(o + 2 * S, foot(.5)); put(o + 3 * S, foot(.6))
        pos += bar
y[:SR] += y[total:total + SR]; y = y[:total]
d = int(.11 * SR); w = y + .18 * np.roll(y, d) + .1 * np.roll(y, int(d * 1.7))
save("_reel", np.tanh(norm(lp(w, 7000), 1.3)), .8)
p = os.path.join(OUT, "_reel.wav")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, "reel.ogg")], check=True); os.remove(p)
