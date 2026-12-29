#!/usr/bin/env python3
"""Textures repetables originales (512 px) : galets, roche, lande, limon, rides, ecume."""
import pathlib
import numpy as np
from PIL import Image
from scipy import ndimage as ni
from scipy.spatial import cKDTree

N = 512
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/textures"
fx = np.fft.fftfreq(N) * N
K = np.hypot(*np.meshgrid(fx, fx))


def spectre(g, bas, haut, pente=1.0):
    f = np.fft.fft2(np.random.default_rng(g).standard_normal((N, N)))
    m = (K >= bas) & (K <= haut)
    b = np.fft.ifft2(f * m / np.maximum(K, 1) ** pente).real
    return b / b.std()


def normale(h, force):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * force
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * force
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * .5 + .5


def ecrire(nom, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("uint8")).save(OUT / f"{nom}.png", optimize=True)


def teinte(h, pts):
    xs = [p[0] for p in pts]
    return np.stack([np.interp(h, xs, [p[1][c] for p in pts]) for c in range(3)], -1)


def voronoi(n, g, etire=1.0):
    r = np.random.default_rng(g); p = r.uniform(0, N, (n, 2))
    q = np.concatenate([p + [i * N, j * N] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:N, 0:N]
    w = spectre(g + 50, 2, 9) * 5
    d, i = cKDTree(q).query(np.stack([x + w, y + np.roll(w, 90, 0)], -1), k=2)
    return d[..., 0], d[..., 1], i[..., 0] % n


# Galets : trois tailles superposees, chacun sa teinte.
h = np.zeros((N, N)); c = np.ones((N, N, 3)) * np.array([.12, .115, .10])
for n, g in ((2600, 3), (700, 4), (150, 5)):
    a, b, i = voronoi(n, g)
    e = np.clip((b - a) / np.sqrt(N * N / n) * 2.1, 0, 1)
    dome = np.sqrt(e) * np.sqrt(150 / n) ** .6
    r = np.random.default_rng(g + 9); garde = r.random(n) < (1 if n == 2600 else .55)
    pal = np.array([[.25, .26, .26], [.34, .33, .30], [.17, .19, .20], [.30, .23, .18], [.42, .40, .36]])
    t = pal[r.integers(0, 5, n)] * r.uniform(.75, 1.2, (n, 1))
    m = (dome > h * .9) & garde[i]
    h = np.where(m, dome, h); c = np.where(m[..., None], t[i] * (.45 + .55 * e[..., None]), c)
c *= 1 + .10 * spectre(1, 20, 180, .3)[..., None] * .6
ecrire("galets_c", c); ecrire("galets_n", normale(ni.gaussian_filter(h, .8, mode="wrap") * 9, .55))

# Roche : strates tordues, fissures, lichen.
y = np.mgrid[0:N, 0:N][0] / N
b = spectre(11, 1, 90, 1.5)
st = np.sin(2 * np.pi * (y * 9 + b * .28)); a_, b_, _ = voronoi(70, 13)
fis = np.clip((b_ - a_) / 5, 0, 1) ** .5
hr = b * .8 + st * .25 + fis * 1.1 + spectre(12, 30, 200, .7) * .28
c = teinte((hr - hr.min()) / np.ptp(hr), [(.0, (.05, .055, .055)), (.45, (.15, .165, .165)), (.7, (.24, .25, .24)), (1, (.36, .36, .33))])
li = np.clip(spectre(14, 3, 60, 1.1) - 1.05, 0, 1)[..., None]
c = c * (1 - li * .7) + np.array([.34, .35, .21]) * li * .7
ecrire("roche_c", c); ecrire("roche_n", normale(ni.gaussian_filter(hr, .7, mode="wrap") * 3, .55))

# Lande d'octobre : herbe rase, mousse, bruyere eteinte.
b, f = spectre(21, 1, 40, 1.2), spectre(22, 40, 250, .2)
hh = b * .5 + f * .5
c = teinte(np.clip(b * .2 + .5, 0, 1), [(0, (.13, .15, .065)), (.45, (.235, .245, .11)), (.75, (.34, .27, .12)), (1, (.30, .19, .11))]) * (1 + f[..., None] * .20)
ecrire("lande_c", c)
# Limon : vase the, debris de feuilles.
b, f = spectre(31, 1, 30, 1.3), spectre(32, 50, 220, .3)
c = teinte(np.clip(b * .2 + .5, 0, 1), [(0, (.075, .070, .045)), (.5, (.145, .130, .080)), (1, (.215, .185, .115))]) * (1 + f[..., None] * .13)
ecrire("limon_c", c)

# Rides de l'eau : normales en RG, hauteur en B. Spectre oriente par le vent.
ky, kx = np.meshgrid(fx, fx, indexing="ij")
ori = (np.abs(kx * .85 + ky * .52) / np.maximum(K, 1)) ** 2 * .85 + .15
F = np.fft.fft2(np.random.default_rng(41).standard_normal((N, N)))
hv = np.fft.ifft2(F * ori * ((K >= 3) & (K <= 64)) / np.maximum(K, 1) ** 2.1).real; hv /= hv.std()
hv = np.sign(hv) * np.abs(hv) ** 1.15
nn = normale(hv, 4.0); nn[..., 2] = np.clip(hv * .18 + .5, 0, 1)
ecrire("rides", nn)
# Ecume en R, bruit large en G, caustiques en B.
a_, b_, _ = voronoi(420, 51); a2, b2, _ = voronoi(90, 52)
ec = np.clip(1 - (b_ - a_) / 7, 0, 1) * .75 + np.clip(1 - (b2 - a2) / 10, 0, 1) * .6
ec = np.clip(ec * (.75 + .35 * spectre(53, 2, 30)), 0, 1)
a3, b3, _ = voronoi(60, 54); ca = np.clip(1 - (b3 - a3) / 26, 0, 1) ** 3
ecrire("motifs", np.stack([ec, np.clip(spectre(55, 1, 24, 1.3) * .2 + .5, 0, 1), ca], -1))
