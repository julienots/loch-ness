#!/usr/bin/env python3
"""Bande sonore originale de Dores, entierement synthetisee (aucun echantillon)."""
import pathlib
import subprocess
import sys
import tempfile
import numpy as np
from scipy import signal as sg
from scipy.io import wavfile

SR = 32000
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/audio"
R = np.random.default_rng(1987)


def n_(s): return int(s * SR)
def t_(s): return np.arange(n_(s)) / SR
def blanc(s): return R.standard_normal(n_(s))


def filtre(x, bas=None, haut=None, o=2):
    if bas and haut: q = sg.butter(o, [bas, haut], "band", fs=SR, output="sos")
    elif bas: q = sg.butter(o, bas, "high", fs=SR, output="sos")
    else: q = sg.butter(o, haut, "low", fs=SR, output="sos")
    return sg.sosfilt(q, x, axis=0)


def lent(s, f, a=0.0, b=1.0):
    """Modulation aleatoire douce et periodique sur la duree (boucle propre)."""
    n = n_(s); k = max(2, int(s * f)); p = R.random(k)
    x = np.arange(n) / n * k; i = x.astype(int); u = x - i; u = u * u * (3 - 2 * u)
    return a + (b - a) * (p[i % k] * (1 - u) + p[(i + 1) % k] * u)


def env(s, att, chute, p=1.0):
    t = t_(s); return np.clip(t / att, 0, 1) ** .7 * np.exp(-np.maximum(t - att, 0) / chute) ** p


def boucle(f, s, fondu=2.0):
    """Genere plus long puis fond la fin dans le debut."""
    x = f(s + fondu); n, k = n_(s), n_(fondu)
    w = np.linspace(0, 1, k)
    if x.ndim > 1: w = w[:, None]
    y = x[:n].copy(); y[:k] = x[:k] * np.sqrt(w) + x[n:n + k] * np.sqrt(1 - w); return y


_ri = {}
def reverb(x, s=2.2, mix=.3, sombre=3500, boucler=False):
    c = (s, sombre)
    if c not in _ri:
        r = np.random.default_rng(3).standard_normal((n_(s), 2)) * np.exp(-t_(s) * 6.0 / s)[:, None]
        r = filtre(r, 120, sombre); r[: n_(.012)] *= .2; _ri[c] = r / np.sqrt((r ** 2).sum(0))
    st = x if x.ndim > 1 else np.stack([x, x], 1); r = _ri[c]
    L = len(st) if boucler else len(st) + len(r)
    o = np.zeros((L, 2))
    for k in (0, 1):
        q = sg.fftconvolve(st[:, k], r[:, k])
        if boucler: q = np.pad(q, (0, -len(q) % L)).reshape(-1, L).sum(0)
        o[: min(L, len(q)), k] = q[:L]
    o *= mix; o[: len(st)] += st * (1 - mix * .5); return o


def pose(d, x, t0, g=1.0, pan=0.0, boucler=True):
    st = x if x.ndim > 1 else np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)], 1) * 1.2
    i = (n_(t0) + np.arange(len(st))); ok = np.ones(len(i), bool) if boucler else i < len(d)
    np.add.at(d, i[ok] % len(d), st[ok] * g)


def goutte(f=900, s=.09):
    t = t_(s); return np.sin(2 * np.pi * np.cumsum(f * (1 + 2.2 * t / s)) / SR) * np.exp(-t * 55) * np.clip(t * 900, 0, 1)


def bulles(s, dens, f0=250, f1=900):
    x = np.zeros(n_(s))
    for _ in range(int(s * dens)):
        g = goutte(np.exp(R.uniform(np.log(f0), np.log(f1))), R.uniform(.03, .12)); i = R.integers(0, max(1, len(x) - len(g))); x[i:i + len(g)] += g * R.uniform(.1, 1) ** 2
    return x


def clapot(s, dens, f0=350, f1=1600):
    """Vaguelettes : bouffees de bruit filtre suivies de petites bulles."""
    x = np.zeros((n_(s), 2))
    for _ in range(int(s * dens)):
        d = R.uniform(.25, .9); f = np.exp(R.uniform(np.log(f0), np.log(f1)))
        b = filtre(blanc(d), f * .6, min(f * 1.9, 12000)) * env(d, d * R.uniform(.15, .4), d * .22)
        b[: n_(d * .9)] += bulles(d * .9, 14, f * .7, f * 2)[: n_(d * .9)] * .35
        pose(x, b, R.uniform(0, s), R.uniform(.15, 1) ** 1.7, R.uniform(-.8, .8))
    return x


# ---------- Ambiances ----------
def amb_surface():
    S = 28
    v = np.stack([boucle(lambda s: filtre(blanc(s), 180, 900), S) for _ in "gd"], 1)
    x = v * lent(S, .35, .05, .30)[:, None]
    x += np.stack([boucle(lambda s: filtre(blanc(s), 1500, 5200), S) for _ in "gd"], 1) * lent(S, .5, .0, .05)[:, None]
    return x * .55 + clapot(S, 5.5) * .55 + clapot(S, 1.2, 160, 420) * .55


def amb_fond():
    S = 30
    x = np.stack([boucle(lambda s: filtre(blanc(s), None, 130, 3), S) for _ in "gd"], 1) * 3.2 * lent(S, .2, .5, 1)[:, None]
    x += np.stack([boucle(lambda s: filtre(blanc(s), 200, 520), S) for _ in "gd"], 1) * .10 * lent(S, .3)[:, None]
    for f, a in ((55, .16), (82.4, .09), (110.3, .05)):
        k = round(f * S) / S; t = t_(S); x += (np.sin(2 * np.pi * k * t) * lent(S, .15, .1, 1) * a)[:, None]
    for _ in range(9): pose(x, reverb(bulles(1.4, 9, 160, 520) * .12, 2.8, .5, 900), R.uniform(0, S), 1, R.uniform(-.8, .8))
    for _ in range(4):  # la roche travaille, loin
        d = 2.5; t = t_(d); f = R.uniform(70, 120)
        pose(x, reverb(np.sin(2 * np.pi * np.cumsum(f * (1 - .25 * t / d)) / SR) * np.sin(np.pi * t / d) ** 3 * .22, 2.8, .6, 900), R.uniform(0, S), 1, R.uniform(-.7, .7))
    return x


def coque_clapot():
    S = 9; x = clapot(S, 3.4, 220, 700).mean(1)
    for _ in range(7):
        d = .5; t = t_(d); f = R.uniform(150, 260)
        c = (np.sin(2 * np.pi * f * t) * np.exp(-t * 26) + np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 45) * .5) * np.clip(t * 400, 0, 1)
        i = n_(R.uniform(0, S - .6)); x[i:i + len(c)] += c * R.uniform(.2, .55)
    for _ in range(2): x = x + np.roll(np.pad(grince(.9), (0, n_(S) - n_(.9))), n_(R.uniform(0, S))) * .10
    return x


def grince(d):
    f = np.interp(t_(d), [0, d * .4, d], [210, 320, 250]) * (1 + .02 * np.sin(2 * np.pi * 23 * t_(d)))
    p = np.cumsum(f) / SR; return filtre(sg.sawtooth(2 * np.pi * p) * (R.random(n_(d)) < .5), 300, 2300) * np.sin(np.pi * t_(d) / d) ** 2


# ---------- Nessie ----------
def souffle(sec):
    d = 1.9; t = t_(d); e = np.clip(t / .045, 0, 1) * np.exp(-t * 2.5)
    x = filtre(blanc(d), 260, 2600) * e * 1.2 + filtre(blanc(d), 70, 260) * e * 2.4
    fl = np.interp(t, [0, .5, d], [30, 22, 13]); x *= .72 + .28 * np.sin(2 * np.pi * np.cumsum(fl) / SR)
    x += filtre(blanc(d), 3200, 9000) * np.exp(-t * 5) * .25 * np.clip(t / .03, 0, 1); x[: n_(1.5)] += bulles(1.5, 30, 500, 2200) * .16
    return reverb(x * (1 if sec else .8), 1.6, .22)


def inspire():
    d = 1.7; t = t_(d); e = np.sin(np.pi * np.clip(t / d, 0, 1) ** .7) ** 1.6
    f = filtre(blanc(d), 220, 900) * 1.2 + filtre(blanc(d), 900, 2700) * .45
    return reverb(f * e * (.85 + .15 * np.sin(2 * np.pi * 17 * t)), 1.6, .2)


def grondement():
    d = 3.0; t = t_(d); f = np.interp(t, [0, .35, 1.6, d], [36, 52, 45, 30]); p = np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * 5.1 * t))) / SR
    g = sg.sawtooth(2 * np.pi * p) + .7 * sg.sawtooth(2 * np.pi * p * 1.006) + .8 * np.sin(np.pi * p * 2 * .5)
    bat = .55 + .45 * np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 1, d], [11, 19, 9])) / SR)
    x = (filtre(g, 60, 240) + .45 * filtre(g, 330, 560) + .16 * filtre(g, 800, 1300)) * bat + filtre(blanc(d), 60, 240) * .6
    return reverb(np.tanh(x * 1.5) * np.sin(np.pi * np.clip(t / d, 0, 1) ** .6) ** 1.3, 3.0, .45, 1500)


def impact(grave, d=2.4):
    t = t_(d); x = np.sin(2 * np.pi * np.cumsum(grave * (1 + 1.6 * np.exp(-t * 16))) / SR) * np.exp(-t * 6) * 1.5
    x += filtre(blanc(d), 200, 1500) * np.exp(-t * 8) * np.clip(t * 500, 0, 1) * 1.4 + filtre(blanc(d), 1500, 9000) * env(d, .07, .28) * .6
    b = bulles(d - .15, 75, 300, 1800); x[n_(.15): n_(.15) + len(b)] += b * np.exp(-t_(d - .15) * 1.7) * .4
    x += filtre(blanc(d), 2500, 8000) * env(d, .45, .45) * .16; return reverb(x, 1.8, .25)


def plongee():
    d = 2.2; t = t_(d); x = filtre(blanc(d), 160, 900) * env(d, .10, .35) * 1.6 + filtre(blanc(d), None, 170) * env(d, .16, .55) * 3
    x[: n_(2)] += bulles(2, 100, 180, 1000) * np.exp(-t_(2) * 1.5) * .55; return reverb(x, 1.6, .3, 1800)


def ruisselle():
    d = 2.6; t = t_(d); x = filtre(blanc(d), 1100, 6500) * env(d, .08, .5) * .55; x[: n_(2.5)] += bulles(2.5, 110, 700, 2900) * np.exp(-t_(2.5) * 1.3) * .5; return x


def pointe():
    d = 1.9; t = t_(d); x = filtre(blanc(d), 60, 330) * env(d, .22, .5) * 2.6 + filtre(blanc(d), 330, 1000) * env(d, .16, .3) * .55; x[: n_(1.8)] += bulles(1.8, 45, 160, 640) * .35; return reverb(x, 1.4, .25, 1400)


def frotte():
    d = 1.3; t = t_(d); x = filtre(blanc(d) * (R.random(n_(d)) < .13), 160, 900) * np.sin(np.pi * t / d) ** 1.2 * 3 + grince(d) * .7; return reverb(x, 1.2, .3, 1600)


# ---------- Rives et objets ----------
def goeland(k):
    x = np.zeros(n_(3.2)); u = .05
    for i in range([3, 5, 2][k]):
        d = R.uniform(.28, .48) * (1.5 if k == 2 else 1); t = t_(d); q = t / d
        f = (1050 + 520 * np.sin(np.pi * q ** .6)) * R.uniform(.94, 1.06); p = np.cumsum(f * (1 + .02 * np.sin(2 * np.pi * 38 * t))) / SR
        c = (np.sin(2 * np.pi * p + 1.6 * np.sin(2 * np.pi * p)) + .4 * np.sin(4 * np.pi * p)) * np.sin(np.pi * q) ** .8
        i0 = n_(u); x[i0:i0 + len(c)] += (c * .5)[: len(x) - i0]; u += d + R.uniform(.04, .16)
    return reverb(filtre(x, 700, 5000), 2.6, .7, 3200)


def volet():
    x = np.zeros(n_(1.6))
    for t0, g in ((.0, 1), (.33, .4), (.52, .18)):
        d = .3; t = t_(d); c = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 34) + filtre(blanc(d), 300, 2600) * np.exp(-t * 60) * .9; i = n_(t0); x[i:i + len(c)] += c * g
    return reverb(x, 1.8, .6, 2500)


def moteur(f, S=4.0, sale=.35):
    """Cycle irregulier, nombre entier de tours pour boucler."""
    n = round(f * S); x = np.zeros(n_(S) + SR); d = .16; t = t_(d)
    for i in range(n):
        g = R.uniform(1 - sale, 1); c = (np.sin(2 * np.pi * 78 * t) * np.exp(-t * 38) + filtre(blanc(d), 110, 800) * np.exp(-t * 44) * .55) * g
        k = n_((i + R.normal(0, .03)) / f) if i else 0; k = max(k, 0); x[k:k + len(c)] += c
    y = x[: n_(S)]; y[: SR] += x[n_(S):]; return y


def declencheur():
    x = np.zeros(n_(1.25)); rng = ((0, 2600, 90, 1), (.018, 1500, 70, .8), (.055, 3200, 120, .7))
    for t0, f, a, g in rng:
        d = .08; t = t_(d); c = (filtre(blanc(d), f * .5, min(f * 1.8, 14000)) + .5 * np.sin(2 * np.pi * f * .4 * t)) * np.exp(-t * a); i = n_(t0); x[i:i + len(c)] += c * g
    for k in range(17):  # avance du film a la molette
        d = .02; t = t_(d); c = filtre(blanc(d), 1800, 7000) * np.exp(-t * 320); i = n_(.35 + k * .036); x[i:i + len(c)] += c * .28
    return x


def vhf():
    d = .42; t = t_(d); x = filtre(blanc(d), 500, 2800) * np.interp(t, [0, .01, .05, .36, .40, d], [0, 1, .35, .30, .8, 0]); x[: n_(.02)] += np.sin(2 * np.pi * 900 * t_(.02)) * .6; return np.tanh(x * 1.6)


# ---------- Musique : re dorien, nappe analogique et harpe lointaine ----------
def nappe(f, d):
    t = t_(d); x = np.zeros((len(t), 2))
    for k, dt in enumerate((-.0032, .0, .0035)):
        o = sg.sawtooth(2 * np.pi * (f * (1 + dt) * t + R.random())) * .5 + sg.square(2 * np.pi * (f * .5 * (1 + dt) * t + R.random())) * .28
        x += np.stack([o * (.5 + .4 * (k - 1)), o * (.5 - .4 * (k - 1))], 1)
    e = np.sin(np.pi * np.clip(t / d, 0, 1)) ** .9
    return (filtre(x, None, 420) * (1 - e[:, None]) + filtre(x, None, 1050) * e[:, None]) * e[:, None]


def corde(f, d=3.6):
    t = t_(d); x = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0002 * k * k) * t) * np.exp(-t * (1.1 + .75 * k)) / k ** 1.25 for k in range(1, 9))
    return x * np.clip(t * 260, 0, 1)


def siffle(f, d):
    t = t_(d); v = .007 * np.clip(t - .3, 0, .5) * 2; p = np.cumsum(f * (1 + v * np.sin(2 * np.pi * 4.7 * t))) / SR
    return (np.sin(2 * np.pi * p) + .16 * np.sin(4 * np.pi * p) + filtre(blanc(d), f * .8, f * 1.7) * .06) * np.clip(t / .14, 0, 1) * np.clip((d - t) / .35, 0, 1)


def hz(m): return 440 * 2 ** ((m - 69) / 12)


def musique_aube():
    mes = 6.0; acc = [(38, 57, 62, 65), (36, 55, 60, 64), (43, 55, 59, 62), (38, 57, 60, 65), (41, 57, 60, 65), (36, 55, 60, 67), (43, 58 - 1, 62, 67), (38, 57, 62, 69)]
    S = mes * len(acc); x = np.zeros((n_(S), 2))
    for i, a in enumerate(acc):
        for m in a: pose(x, nappe(hz(m), mes * 1.55), i * mes - mes * .25, .13 if m > 45 else .20)
        for j, k in enumerate((1, 2, 3, 2)):
            if R.random() < .82: pose(x, corde(hz(a[k] + 12)), i * mes + j * 1.5 + R.normal(0, .02), .11 * R.uniform(.6, 1), R.uniform(-.4, .4))
    for t0, m, d in ((12, 74, 2.6), (14.8, 76, .8), (15.7, 77, 1.4), (17.2, 74, 3.2), (30, 81, 2.2), (32.3, 79, .8), (33.2, 77, .8), (34.1, 76, 1.2), (35.5, 74, 3.8), (42.4, 72, 1.1), (43.6, 74, 3.6)):
        pose(x, siffle(hz(m), d), t0, .085, .25)
    return reverb(x, 3.4, .5, 4200, True)


def musique_fuite():
    bpm = 92; T = 60 / bpm; S = T * 16; x = np.zeros((n_(S), 2))
    for i in range(32):
        f = hz([26, 26, 38, 26, 29, 26, 36, 33][i % 8] + (0 if i < 16 else [0, 0, 0, 0, -2, -2, 0, 0][i % 8])); d = T * .47; t = t_(d)
        b = sg.sawtooth(2 * np.pi * f * t) + .6 * sg.square(2 * np.pi * f * 1.004 * t); e = np.exp(-t * 7)
        b = filtre(b, None, 260) * (1 - e) + filtre(b, None, 1100) * e; pose(x, b * np.clip(t * 200, 0, 1) * np.clip((d - t) / .03, 0, 1), i * T / 2, .34)
    for i in range(16):
        for t0, g in ((0, 1.0), (.75, .35)) if i % 4 != 2 else ((0, .8), (.5, .6)):
            d = .5; t = t_(d); k = np.sin(2 * np.pi * np.cumsum(48 + 70 * np.exp(-t * 30)) / SR) * np.exp(-t * 9); pose(x, k, (i + t0) * T, .62 * g)
    for i in range(32):
        d = .12; pose(x, filtre(blanc(d), 180, 700) * np.exp(-t_(d) * 42), (i + .5) * T / 2, .16 * (1.6 if i % 4 == 3 else 1), .4 if i % 2 else -.4)
    for m in (62, 65): pose(x, nappe(hz(m), S * .98), 0, .05)
    return reverb(x, 1.3, .2, 2600, True)


PISTES = dict(amb_surface=(amb_surface, .30), amb_fond=(amb_fond, .42), coque_clapot=(coque_clapot, .5), souffle_1=(lambda: souffle(True), .85), souffle_2=(lambda: souffle(False), .8),
              inspiration=(inspire, .6), grondement=(grondement, .95), queue_impact=(lambda: impact(46), .97), emergence=(ruisselle, .5), plongee=(plongee, .8), pointe=(pointe, .75), coque_frotte=(frotte, .7),
              goeland_1=(lambda: goeland(0), .45), goeland_2=(lambda: goeland(1), .45), goeland_3=(lambda: goeland(2), .45), volet=(volet, .5), diesel_loin=(lambda: filtre(moteur(6.5), None, 420), .5),
              moteur_hors_bord=(lambda: moteur(15, 3.0, .25), .6), declencheur=(declencheur, .7), vhf_ouverture=(vhf, .5), musique_aube=(musique_aube, .62), musique_fuite=(musique_fuite, .75))

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for nom in sys.argv[1:] or PISTES:
        f, c = PISTES[nom]; x = f(); x = x - x.mean(0); x = x / np.abs(x).max() * c
        with tempfile.NamedTemporaryFile(suffix=".wav") as w:
            wavfile.write(w.name, SR, (x * 32767).astype("int16"))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w.name, "-c:a", "libvorbis", "-q:a", "3.5", str(OUT / f"{nom}.ogg")], check=True)
        print(f"{nom:18s} {len(x)/SR:5.1f} s  rms {np.sqrt((x**2).mean()):.3f}")
