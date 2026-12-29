#!/usr/bin/env python3
"""Sculpte Nessie par champs de distance et ecrit un maillage dense.

Repere Blender : +Y = avant, +Z = haut, +X = droite. Unite : metre.
Usage : python3 nessie_forme.py sortie.npz
"""
import sys
import numpy as np
from skimage import measure


def pas_variable(a, b, fin_a, fin_b, fin, gros):
    xs = [a]
    while xs[-1] < b:
        x = xs[-1]
        dist = max(fin_a - x, x - fin_b, 0)
        xs.append(x + fin + (gros - fin) * min(1, dist / 0.7))
    return np.array(xs)


xs = pas_variable(-3.7, 3.7, -0.42, 0.42, 0.017, 0.05)
ys = pas_variable(-7.7, 8.0, 5.9, 8.0, 0.017, 0.055)
zs = pas_variable(-1.9, 1.75, 0.0, 0.95, 0.017, 0.05)
X, Y, Z = np.meshgrid(xs, ys, zs, indexing="ij")
X, Y, Z = (a.astype(np.float32) for a in (X, Y, Z))
print("grille", X.shape)

def vers_dehors(v, f):
    """Oriente les triangles vers l'exterieur (volume signe positif)."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    return f if (a * np.cross(b, c)).sum() > 0 else f[:, ::-1]


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def ellipsoide(c, r, M=None):
    p = [X - c[0], Y - c[1], Z - c[2]]
    if M is not None:
        p = [M[0, i] * p[0] + M[1, i] * p[1] + M[2, i] * p[2] for i in range(3)]
    k0 = np.sqrt((p[0] / r[0])**2 + (p[1] / r[1])**2 + (p[2] / r[2])**2)
    k1 = np.sqrt((p[0] / r[0]**2)**2 + (p[1] / r[1]**2)**2 + (p[2] / r[2]**2)**2)
    return k0 * (k0 - 1) / (k1 + 1e-6)


def profil(y_pts, large, haut_, bas, centre):
    """Volume defini par ses sections le long de Y, lisse et asymetrique."""
    yc = np.clip(Y, y_pts[0], y_pts[-1])
    from scipy.interpolate import PchipInterpolator as P
    w, t, b, c = (P(y_pts, v)(yc).astype(np.float32) for v in (large, haut_, bas, centre))
    dz = Z - c
    rz = np.where(dz > 0, t, b)
    q = np.sqrt((X / w)**2 + (dz / rz)**2 + 1e-9)
    d = (q - 1) * np.minimum(w, rz)
    bout = np.maximum(np.abs(Y - yc), 0)
    return np.where(bout > 0, np.sqrt(np.maximum(d, 0)**2 + bout**2) + np.minimum(d, 0), d) * 0.85


# --- Tronc, cou et queue d'un seul tenant : la ligne du dos reste continue ---
y_p = [-7.45, -6.6, -5.2, -3.8, -2.6, -1.5, -0.4, 0.7, 1.6, 2.3, 3.1, 4.2, 5.3, 6.25, 6.6]
larg = [.03, .085, .19, .34, .62, 1.0, 1.16, 1.12, .92, .66, .47, .345, .275, .235, .22]
haut = [.05, .13, .24, .40, .62, .86, .99, .97, .86, .66, .50, .37, .29, .25, .22]
bas = [.05, .13, .23, .36, .58, .84, .93, .90, .80, .60, .44, .33, .26, .22, .20]
cent = [.02, .02, .00, -.02, -.03, -.04, -.05, -.03, .03, .10, .16, .22, .28, .34, .36]
d = profil(y_p, larg, haut, bas, cent)

# Deux bosses douces : la legende se lit de loin sans faire dinosaure de musee.
d = smin(d, ellipsoide((0, 0.55, 0.62), (0.50, 0.95, 0.50)), 0.35)
d = smin(d, ellipsoide((0, -1.35, 0.50), (0.42, 0.80, 0.46)), 0.35)
# Omoplates et hanches, pour accrocher les nageoires.
for s in (-1, 1):
    d = smin(d, ellipsoide((s * .72, 1.25, -.18), (.46, .78, .42)), 0.30)
    d = smin(d, ellipsoide((s * .62, -1.75, -.16), (.38, .62, .34)), 0.28)

# --- Tete : crane, museau, joues, arcades ---
d = smin(d, ellipsoide((0, 6.72, .44), (.255, .40, .225)), 0.14)
d = smin(d, ellipsoide((0, 7.18, .385), (.185, .46, .135)), 0.13)
d = smin(d, ellipsoide((0, 7.46, .385), (.165, .20, .115)), 0.09)
d = smin(d, ellipsoide((0, 7.05, .285), (.165, .50, .085)), 0.07)   # machoire
for s in (-1, 1):
    d = smin(d, ellipsoide((s * .16, 6.66, .33), (.12, .22, .14)), 0.09)
    a = np.deg2rad(16 * s)
    M = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
    d = smin(d, ellipsoide((s * .165, 6.93, .575), (.055, .17, .05), M), 0.06)  # arcade
    d = smin(d, ellipsoide((s * .115, 6.63, .665), (.045, .085, .06)), 0.075)  # petite crete
    d = smax(d, -ellipsoide((s * .235, 6.95, .485), (.085, .10, .078)), 0.03)  # orbite
    d = smin(d, ellipsoide((s * .085, 7.50, .485), (.05, .07, .035)), 0.04)
    d = smax(d, -ellipsoide((s * .088, 7.545, .512), (.026, .046, .030)), 0.018)  # narine
# Ligne de bouche : un sillon qui remonte vers la joue.
ligne = .335 + .05 * np.clip((7.1 - Y) / .5, 0, 1)**2
bouche = np.maximum(np.abs(Z - ligne) - .006, np.maximum(6.90 - Y, np.abs(X) - .30))
interieur = ellipsoide((0, 7.1, .34), (.15, .47, .3))
d = smax(d, -np.maximum(bouche, -interieur - .028), 0.012)


# --- Nageoires : plan effile, bord d'attaque epais, bord de fuite fin ---
def nageoire(racine, s, longueur, corde, fleche, tombe):
    px, py, pz = (X - racine[0]) * s, Y - racine[1], Z - racine[2]
    t = np.clip(px / longueur, 0, 1)
    axe = -fleche * longueur * t**1.55
    c = corde * (1 - .62 * t**1.4) * np.sqrt(np.clip(1 - t**5, 0.02, 1))
    ep = (.20 * (1 - t) + .035)
    qy = (py - axe) / c
    ep_loc = ep * np.where(qy > 0, 1.0, 1.0 - .45 * np.clip(-qy, 0, 1))
    zz = pz + tombe * longueur * t
    q = np.sqrt(qy**2 + (zz / ep_loc)**2 + 1e-9)
    dn = (q - 1) * ep_loc
    dehors = np.maximum(px - longueur, 0) + np.maximum(-px - .25, 0)
    return np.maximum(dn, 0) * 0 + np.where(dehors > 0, np.hypot(np.maximum(dn, 0), dehors), dn), px, py

for s in (-1, 1):
    n, px, py = nageoire((s * .72, 1.35, -.30), s, 2.65, .60, .52, .16)
    if s == -1:
        # L'entaille claire de la nageoire avant gauche.
        t = np.clip(px / 2.65, 0, 1)
        arriere = -.52 * 2.65 * t**1.55 - .60 * (1 - .62 * t**1.4)
        coin = np.hypot((px - 1.62) * 1.15, py - (arriere - .02)) - .24
        n = smax(n, -coin, 0.05)
    d = smin(d, n, 0.20)
    n, _, _ = nageoire((s * .60, -1.78, -.26), s, 2.0, .46, .62, .14)
    d = smin(d, n, 0.17)

v, f, _, _ = measure.marching_cubes(d, 0.0)
def monde(col, arr):
    return np.interp(v[:, col], np.arange(len(arr)), arr)
V = np.stack([monde(0, xs), monde(1, ys), monde(2, zs)], 1)
print("sommets", len(V), "faces", len(f), "boite", V.min(0).round(2), V.max(0).round(2))
np.savez(sys.argv[1], v=V.astype("f4"), f=vers_dehors(V, f).astype("i4"))
