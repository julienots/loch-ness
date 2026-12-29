#!/usr/bin/env python3
"""Sculpte Calum, Isla et les rochers par champs de distance.
Chaque primitive porte une couleur et un os. Repere Blender, metres."""
import sys
import numpy as np
from skimage import measure
from scipy import ndimage as ni

sortie = sys.argv[1]
OS = ["bassin", "torse", "tete", "bras_G", "avantbras_G", "bras_D", "avantbras_D"]

def vers_dehors(v, f):
    """Oriente les triangles vers l'exterieur (volume signe positif)."""
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    return f if (a * np.cross(b, c)).sum() > 0 else f[:, ::-1]


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


class Sculpture:
    def __init__(self, lo, hi, pas):
        self.lo, self.pas = np.array(lo), pas
        ax = [np.arange(a, b, pas) for a, b in zip(lo, hi)]
        self.g = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype("f4")
        self.prims = []
        self.d = None

    def ell(self, c, r):
        p = (self.g - np.array(c, "f4")) / np.array(r, "f4")
        k0 = np.linalg.norm(p, axis=-1)
        k1 = np.linalg.norm(p / np.array(r, "f4"), axis=-1)
        return k0 * (k0 - 1) / (k1 + 1e-6)

    def cap(self, a, b, ra, rb=None):
        rb = ra if rb is None else rb
        a, b = np.array(a, "f4"), np.array(b, "f4")
        ab = b - a
        t = np.clip(((self.g - a) @ ab) / (ab @ ab), 0, 1)
        return np.linalg.norm(self.g - (a + t[..., None] * ab), axis=-1) - (ra + (rb - ra) * t)

    def plus(self, d, k, couleur, os_="bassin"):
        self.prims.append((d, couleur, OS.index(os_)))
        self.d = d if self.d is None else smin(self.d, d, k)

    def maille(self):
        v, f, _, _ = measure.marching_cubes(self.d, 0)
        co = v.T
        ds = np.stack([ni.map_coordinates(p[0], co, order=1) for p in self.prims], 1)
        c = np.array([p[1] for p in self.prims])[ds.argmin(1)]
        w = np.zeros((len(v), len(OS)))
        e = np.exp(-(ds - ds.min(1, keepdims=True)) / .022)
        for i, p in enumerate(self.prims):
            w[:, p[2]] = np.maximum(w[:, p[2]], e[:, i])
        w /= w.sum(1, keepdims=True)
        return v * self.pas + self.lo, vers_dehors(v, f), c, w


PEAU, BARBE = (.62, .40, .30), (.42, .37, .31)


def personne(e, veste, bas_, botte, coiffe, cheveux, enfant):
    s = Sculpture((-.46, -.34, -.03), (.46, .74, 1.62), .0125)
    E, C, P = s.ell, s.cap, s.plus
    P(E((0, 0, .54), (.185, .165, .14)), .05, bas_)
    P(E((0, .0, .66), (.205, .17, .17)), .07, veste, "torse")
    P(E((0, .02, .90), (.195, .135, .23)), .08, veste, "torse")
    P(C((-.15, 0, 1.08), (.15, 0, 1.08), .085), .07, veste, "torse")
    P(E((0, .01, 1.155), (.095, .09, .06)), .03, tuple(c * .75 for c in veste), "torse")  # col
    P(C((0, .01, 1.14), (0, .03, 1.26), .052), .02, PEAU, "tete")
    t = 1.13 if enfant else 1.0
    P(E((0, .045, 1.355), (.082 * t, .098 * t, .118 * t)), .03, PEAU, "tete")
    P(E((0, .145 * (1.03 if enfant else 1), 1.345), (.014, .026, .022)), .015, PEAU, "tete")
    for x in (-1, 1):
        P(E((x * .085 * t, .035, 1.35), (.014, .024, .032)), .01, PEAU, "tete")
        P(E((x * .034, .135 if not enfant else .150, 1.375), (.012, .010, .013)), .003, (.03, .025, .02), "tete")
    if not enfant:
        P(E((0, .095, 1.275), (.066, .066, .062)), .02, BARBE, "tete")
        P(C((-.03, .142, 1.312), (.03, .142, 1.312), .014), .01, BARBE, "tete")
        P(E((0, .02, 1.43), (.096, .112, .052)), .012, coiffe, "tete")       # casquette
        P(E((0, .125, 1.413), (.072, .058, .012)), .012, coiffe, "tete")
        P(E((0, -.055, 1.35), (.078, .05, .075)), .015, cheveux, "tete")
    else:
        P(E((0, .012, 1.405), (.104, .112, .092)), .012, coiffe, "tete")     # bonnet
        P(C((-.0, .02, 1.36), (.0, .021, 1.37), .097), .012, coiffe, "tete")
        P(E((0, .0, 1.515), (.036, .036, .034)), .008, (.80, .74, .62), "tete")
        P(E((0, -.075, 1.29), (.07, .045, .10)), .015, cheveux, "tete")
        P(E((0, -.07, 1.12), (.12, .06, .07)), .03, veste, "torse")          # capuche
    for x, c in ((-1, "G"), (1, "D")):
        ep, co, ma = (x * .205, 0, 1.075), (x * .285, .065, .82), ((x * .10, .30, .83) if enfant else (x * .15, .33, .74))
        P(C(ep, co, .068, .055), .045, veste, "bras_" + c)
        P(C(co, ma, .056, .044), .03, veste, "avantbras_" + c)
        P(E((ma[0], ma[1] + .035, ma[2] + .005), (.036, .05, .038)), .012, PEAU, "avantbras_" + c)
        P(C((x * .095, .02, .53), (x * .125, .43, .53), .088, .068), .05, bas_)
        P(C((x * .125, .43, .53), (x * .13, .44, .16), .064, .052), .03, bas_)
        P(C((x * .13, .44, .36), (x * .13, .44, .06), .070, .062), .01, botte)
        P(E((x * .135, .51, .045), (.058, .13, .052)), .03, botte)
    v, f, c, w = s.maille()
    return v * e, f, c, w


for nom, a in dict(
    calum=personne(1.06, (.115, .135, .075), (.10, .10, .12), (.035, .055, .040), (.20, .16, .115), (.25, .22, .19), False),
    isla=personne(.80, (.80, .52, .055), (.10, .16, .27), (.45, .09, .06), (.50, .10, .075), (.23, .10, .045), True),
).items():
    v, f, c, w = a
    print(nom, len(v))
    np.savez(f"{sortie}/{nom}.npz", v=v, f=f, c=c, w=w)

# --- Rochers : gneiss fracture, plans de clivage adoucis, jamais des cubes ---
for k in range(4):
    r = np.random.default_rng(40 + k)
    s = Sculpture((-1.5,) * 3, (1.5,) * 3, .055)
    ray = np.array([1.05, .82, .72]) * r.uniform(.88, 1.12, 3)
    d = s.ell((0, 0, 0), ray)
    for _ in range(15):
        n = r.normal(size=3); n /= np.linalg.norm(n)
        h = (np.abs(n) * ray).sum() * r.uniform(.40, .62)
        d = -smin(-d, -((s.g @ n.astype("f4")) - h), .018)
    b = sum(ni.gaussian_filter(r.standard_normal(d.shape), q) * a * q**1.5
            for q, a in ((2.2, .10), (5, .17), (9, .20)))
    couche = np.sin((s.g @ np.array([.25, .2, 1.], "f4")) * 13 + b * 9) * .016
    s.d = d + b * .30 + couche
    v, f, _, _ = measure.marching_cubes(s.d, 0)
    v = v * s.pas + s.lo
    g = .5 + .5 * np.clip(v[:, 2:3] / .7, -1, 1)
    c = np.array([.105, .115, .110]) * (1 - g) + np.array([.23, .235, .215]) * g
    c = c * (1 + r.normal(0, .07, (len(v), 1)))
    np.savez(f"{sortie}/rocher{k+1}.npz", v=v, f=vers_dehors(v, f), c=np.clip(c, 0, 1), w=np.zeros((len(v), 0)))
    print("rocher", k + 1, len(v))
