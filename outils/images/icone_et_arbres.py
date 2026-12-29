#!/usr/bin/env python3
"""Icone de l'appli et atlas des arbres lointains.
Usage : icone_et_arbres.py DOSSIER   (DOSSIER contient les imp_*.png rendus
par outils/blender/decor.py, lot « vegetation »). Sans dossier : icone seule."""
import math, pathlib, sys
from PIL import Image, ImageDraw

RACINE = pathlib.Path(__file__).resolve().parents[2]


def arbres(d):
    o = Image.new("RGBA", (1024, 256))
    for i, n in enumerate(("Pin1", "Pin2", "Bouleau1", "Bouleau2")):
        o.paste(Image.open(d / f"imp_{n}.png").convert("RGBA"), (i * 256, 0))
    o.save(RACINE / "assets/textures/arbres_loin.png")


def icone():
    S = 432 * 4
    im = Image.new("RGB", (S, S), "#395666"); d = ImageDraw.Draw(im)
    for y in range(int(S * .62)):
        t = y / S
        d.line([0, y, S, y], fill=tuple(int(a * (1 - t) + b * t) for a, b in zip((57, 86, 102), (167, 185, 183))))
    nuit, lampe = "#172c2c", "#ffc574"
    d.ellipse([S * .56, S * .30, S * .78, S * .52], fill=lampe)
    d.polygon([(0, S * .62)] + [(S * i / 40, S * (.56 - .07 * math.sin(i * .21 + .6) - .02 * math.sin(i * .9))) for i in range(41)] + [(S, S * .62)], fill="#70764c")
    d.rectangle([0, S * .62, S, S], fill=nuit)
    for i in range(60):
        t = i / 59; x = S * (.30 + .10 * math.sin(t * 2.6)); y = S * (.70 - .40 * t); r = S * (.075 - .035 * t)
        d.ellipse([x - r, y - r, x + r, y + r], fill=nuit)
    d.ellipse([x - S * .05, y - S * .055, x + S * .09, y + S * .045], fill=nuit)
    d.ellipse([x + S * .02, y - S * .03, x + S * .185, y + S * .04], fill=nuit)
    d.ellipse([x + S * .035, y - S * .028, x + S * .060, y - S * .003], fill=lampe)
    for cx, rx, ry in ((.52, .10, .055), (.70, .075, .04)):
        d.ellipse([S * (cx - rx), S * (.625 - ry), S * (cx + rx), S * (.625 + ry)], fill=nuit)
    d.rectangle([0, S * .635, S, S], fill=nuit)
    for i, (y, w, cx) in enumerate(((.70, .20, .66), (.76, .14, .69), (.82, .09, .66), (.68, .16, .27), (.74, .22, .33))):
        d.rounded_rectangle([S * (cx - w / 2), S * y, S * (cx + w / 2), S * (y + .013)], S * .006, fill=lampe if i < 3 else "#395666")
    im.resize((432, 432), Image.LANCZOS).save(RACINE / "assets/icone.png")


icone()
if len(sys.argv) > 1:
    arbres(pathlib.Path(sys.argv[1]))
