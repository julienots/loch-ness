#!/usr/bin/env python3
"""Controle des GLB : part des faces tournees vers l'exterieur de chaque piece.
Compare la normale geometrique du triangle a la normale de sommet exportee."""
import json, struct, sys, pathlib
import numpy as np
T = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; C = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
pb = 0
for g in sorted((pathlib.Path(__file__).resolve().parents[2] / "assets/modeles").glob("*.glb")):
    b = g.read_bytes(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); bi = b[28 + n:]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; k = C[a["type"]]
        return np.frombuffer(bi, T[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    for m in j["meshes"]:
        for p in m["primitives"]:
            v, q, f = acc(p["attributes"]["POSITION"]), acc(p["attributes"]["NORMAL"]), acc(p["indices"]).reshape(-1, 3)
            ge = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ac = ((ge * q[f].mean(1)).sum(1) > 0).mean()
            vol = (v[f[:, 0]] * np.cross(v[f[:, 1]], v[f[:, 2]])).sum() / 6
            mat = j["materials"][p["material"]]["name"] if "material" in p else "?"
            mauvais = mat not in ("Feuillage", "Oeil") and (ac < .97 or vol < -1e-4)
            pb += mauvais
            print(f"{'!!' if mauvais else 'ok'} {g.stem:15s} {m['name']:14s} {mat:10s} normales {ac:.2f} volume {vol:8.4f}")
sys.exit(1 if pb else 0)
