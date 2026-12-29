#!/usr/bin/env python3
"""Atlas de feuillage 1024 (4 cases) dessine en vectoriel surechantillonne :
aiguilles de pin, feuilles de bouleau, fougere, roseaux."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
T, K = 512, 3
R = np.random.default_rng(12)


def feuille():
    im = Image.new("RGBA", (T * K, T * K), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def coul(c, v=.16):
    f = 1 + R.normal(0, v)
    return tuple(int(np.clip(x * f, 0, 1) * 255) for x in c) + (255,)


def fini(im, fond):
    im = im.resize((T, T), Image.LANCZOS)
    a = np.array(im).astype(float)
    # La couleur deborde sous l'alpha : pas de lisere noir en mipmap.
    al = a[..., 3:] / 255
    a[..., :3] = a[..., :3] * al + np.array(fond) * 255 * (1 - al)
    return Image.fromarray(a.astype("uint8"))


S = T * K
# Pin : rameaux rayonnants couverts d'aiguilles.
im, d = feuille()
for _ in range(46):
    a = R.uniform(0, 2 * np.pi); L = S * R.uniform(.16, .46)
    c = np.array([S / 2, S / 2]) + R.normal(0, S * .045, 2)
    e = c + L * np.array([np.cos(a), np.sin(a) * .82])
    d.line([*c, *e], fill=coul((.17, .12, .08)), width=7)
    for t in np.linspace(.12, 1, 46):
        p = c + (e - c) * t
        for s in (-1, 1):
            b = a + s * R.uniform(.4, 1.0); q = p + S * R.uniform(.025, .052) * np.array([np.cos(b), np.sin(b)])
            d.line([*p, *q], fill=coul((.105, .175, .105) if R.random() < .8 else (.18, .24, .12)), width=5)
pin = fini(im, (.10, .16, .09))
# Bouleau : grappes de petites feuilles cuivrees.
im, d = feuille()
for _ in range(30):
    a = R.uniform(0, 2 * np.pi); L = S * R.uniform(.15, .45)
    c = np.array([S / 2, S / 2]); e = c + L * np.array([np.cos(a), np.sin(a)])
    d.line([*c, *e], fill=coul((.22, .15, .12)), width=5)
for _ in range(1050):
    a = R.uniform(0, 2 * np.pi); r = S * .45 * np.sqrt(R.uniform(0, 1)) * R.uniform(.7, 1)
    x, y = S / 2 + r * np.cos(a), S / 2 + r * np.sin(a); l = R.uniform(15, 25); b = R.uniform(0, 6.3)
    pts = [(x + l * np.cos(b + q) * m, y + l * np.sin(b + q) * m) for q, m in ((0, 1.2), (.9, .7), (2.3, .7), (3.14, .8), (3.98, .7), (5.38, .7))]
    d.polygon(pts, fill=coul([(.46, .24, .07), (.56, .34, .09), (.36, .16, .06), (.33, .31, .10)][R.integers(4)]))
bouleau = fini(im, (.42, .24, .08))
# Fougere rousse d'octobre, pied en bas.
im, d = feuille()
for k in range(9):
    a = -np.pi / 2 + (k - 4) * .23 + R.normal(0, .04); L = S * R.uniform(.62, .9)
    p = np.array([S / 2, S * .985]); ang = a
    for i in range(34):
        t = i / 34; q = p + L / 34 * np.array([np.cos(ang), np.sin(ang)])
        d.line([*p, *q], fill=coul((.30, .19, .08)), width=8); ang += (k - 4) * .013
        lw = S * .115 * np.sin(np.pi * min(1, t * 1.02 + .06))**.8 * (1 - t * .45)
        for s in (-1, 1):
            b = ang + s * 1.12; e = q + lw * np.array([np.cos(b), np.sin(b)])
            n = np.array([-np.sin(b), np.cos(b)]) * 9
            d.polygon([tuple(q - n), tuple(q + n), tuple(e)], fill=coul((.41, .24, .075) if (k + i // 9) % 3 else (.33, .32, .11)))
        p = q
fougere = fini(im, (.38, .24, .08))
# Roseaux et herbes hautes.
im, d = feuille()
for _ in range(34):
    x = S * R.uniform(.12, .88); h = S * R.uniform(.45, .95); pl = S * R.normal(0, .09); w = R.uniform(9, 17)
    g, dr = [], []
    for t in np.linspace(0, 1, 12):
        cx = x + pl * t**2; cy = S - h * t; l = w * (1 - t**2) + 1
        g.append((cx - l, cy)); dr.append((cx + l, cy))
    d.polygon(g + dr[::-1], fill=coul((.36, .33, .16) if R.random() < .7 else (.25, .30, .13)))
    if R.random() < .3:
        d.ellipse([x + pl * .9 - 13, S - h - 6, x + pl * .9 + 13, S - h + 110], fill=coul((.20, .12, .07)))
roseau = fini(im, (.32, .30, .14))
A = Image.new("RGBA", (T * 2, T * 2))
for i, q in enumerate((pin, bouleau, fougere, roseau)):
    A.paste(q, ((i % 2) * T, (i // 2) * T))
A.save(sys.argv[1], optimize=True)
