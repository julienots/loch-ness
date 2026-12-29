#!/usr/bin/env python3
"""Relief de la baie de Dores (interpretation condensee, pas un releve).

Sortie : assets/terrain/dores.bin, grille float32 N x N, pas de 2 m,
ligne = z croissant (sud), colonne = x croissant (est). 0 = niveau du loch.
"""
import pathlib
import numpy as np
from scipy import ndimage as ni

N, PAS = 257, 2.0
rng = np.random.default_rng(1987)
ax = (np.arange(N) - N // 2) * PAS
X, Z = np.meshgrid(ax, ax)


def bruit(echelle, graine):
    """Bruit lisse, ecart-type 1, echelle en metres."""
    r = np.random.default_rng(graine).standard_normal((N, N))
    b = ni.gaussian_filter(r, echelle / PAS, mode="reflect")
    return b / b.std()


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# u : vers le nord-est (la plage). v : le long de la plage, vers le sud-est.
u = (X - Z) / np.sqrt(2)
v = (X + Z) / np.sqrt(2)

rive = 92 + 26 * np.cos(v / 78.0) - 0.0035 * v**2 + 5 * bruit(26, 1)
terre = u > rive

# Pointe rocheuse au sud-est : un doigt qui s'avance dans la baie.
def capsule(ax_, az_, bx_, bz_, ra, rb):
    d = np.array([bx_ - ax_, bz_ - az_], float)
    t = np.clip(((X - ax_) * d[0] + (Z - az_) * d[1]) / (d @ d), 0, 1)
    r = ra + (rb - ra) * t
    return np.hypot(X - (ax_ + t * d[0]), Z - (az_ + t * d[1])) - r

pointe = capsule(175, 95, 62, 78, 34, 9) + 3.5 * bruit(9, 2)
cap_ouest = capsule(-95, -190, -128, -78, 46, 15) + 4.5 * bruit(12, 3)
ilot = np.hypot(X - 34, Z - 92) - 5.5 + 1.8 * bruit(6, 4)

terre |= (pointe < 0) | (cap_ouest < 0) | (ilot < 0)
d_eau = ni.distance_transform_edt(~terre) * PAS
d_terre = ni.distance_transform_edt(terre) * PAS
d = np.where(terre, d_terre, -d_eau)

# Raideur : douce sur la plage, abrupte autour des rochers.
rocher = np.clip(
    lisse(34, 0, pointe) + lisse(38, 0, cap_ouest) + lisse(18, 0, ilot), 0, 1)
rocher = ni.gaussian_filter(rocher, 2.5)

# Fond : galets en pente douce, cassure vers 45 m du bord, puis la fosse.
e = d_eau
fond_plage = -(0.115 * e + 4.2 * lisse(26, 62, e) + 16 * lisse(75, 210, e)
               + 12 * lisse(180, 330, e))
fond_roc = -(8.5 * (1 - np.exp(-e / 5.0)) + 0.16 * e + 14 * lisse(60, 200, e))
fond = fond_plage * (1 - rocher) + fond_roc * rocher

# Faille noyee : un couloir de 22 m de large entre la pointe et le large.
axe = capsule(20, 40, -150, 190, 9, 15)
fond -= 7.5 * lisse(14, -6, axe) * lisse(18, 45, e)

# Rive : galets, banquette de route, puis versant boise.
t = d_terre
rive_plage = 0.085 * t + 1.6 * lisse(14, 26, t) + 0.16 * np.maximum(t - 46, 0) \
    + 22 * lisse(70, 190, t)
rive_roc = 5.2 * (1 - np.exp(-t / 3.2)) + 0.13 * t + 4 * lisse(12, 40, t)
haut = rive_plage * (1 - rocher) + rive_roc * rocher

h = np.where(terre, haut, fond)
micro = 0.55 * bruit(11, 5) + 0.28 * bruit(4.5, 6)
ampl = np.where(terre, lisse(2, 30, t) * 0.9, lisse(6, 40, e) * 1.5)
ampl = ampl + rocher * 1.1 * lisse(0, 6, np.abs(d))
h = h + micro * ampl

# Banquette de la route parallele a la plage.
route = (t > 30) & (t < 42) & (rocher < 0.2)
masque = ni.gaussian_filter(route.astype(float), 1.6)
h = h * (1 - masque) + (0.085 * 36 + 1.75) * masque

h = ni.gaussian_filter(h, 0.55)

# Hors de la carte, le fond continue : on evite un mur au bord ouvert.
sortie = pathlib.Path(__file__).resolve().parents[2] / "assets/terrain"
sortie.mkdir(parents=True, exist_ok=True)
h.astype("<f4").tofile(sortie / "dores.bin")
np.clip(rocher, 0, 1).astype("<f4").tofile(sortie / "dores_roche.bin")

if __name__ == "__main__":
    import sys
    print("h min/max", h.min().round(1), h.max().round(1))
    def lire(x, z):
        return h[int(round(z / PAS)) + N // 2, int(round(x / PAS)) + N // 2]
    for nom, p in dict(barque=(8, -8), derriere_pointe=(70, 104), plage=(75, -55),
                       faille=(-60, 110), large=(-180, 180)).items():
        print(f"{nom:16s} {lire(*p):6.1f}")
    if len(sys.argv) > 1:
        from PIL import Image
        img = np.zeros((N, N, 3))
        img[..., 2] = np.where(h < 0, 1 + h / 50, 0)
        img[..., 1] = np.where(h >= 0, 0.35 + h / 80, 0.3 * (1 + h / 50))
        img[..., 0] = np.where(h >= 0, 0.3 + rocher * 0.4, rocher * 0.3)
        iso = (np.abs((h / 3) % 1 - 0.5) > 0.44)
        img[iso] *= 0.7
        Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).resize(
            (768, 768)).save(sys.argv[1])
