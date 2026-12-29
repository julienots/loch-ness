"""Decor et personnages de Dores.
Usage : blender -b -P decor.py -- dossier_npz dossier_modeles feuillage.png dossier_textures [lot ...]
Couleurs portees par les sommets, occlusion ambiante cuite dedans."""
import math, os, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

A = sys.argv[sys.argv.index("--") + 1:]
NPZ, SORTIE, FEUILLES, TEX = A[:4]
LOTS = A[4:]
R = random.Random(87)


def neuf():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.samples = 24; s.cycles.use_denoising = False
    s.world = bpy.data.worlds.new("w")
    for n in ("Peint", "Lampe", "Feuillage"):
        m = bpy.data.materials.new(n); m.use_nodes = True
    f = bpy.data.materials["Feuillage"]; nt = f.node_tree
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(FEUILLES)
    b = nt.nodes["Principled BSDF"]
    nt.links.new(t.outputs[0], b.inputs["Base Color"]); nt.links.new(t.outputs[1], b.inputs["Alpha"])
    f.blend_method = "CLIP"
    p = bpy.data.materials["Peint"].node_tree
    a = p.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"
    p.links.new(a.outputs[0], p.nodes["Principled BSDF"].inputs["Base Color"])
    e = bpy.data.materials["Lampe"].node_tree.nodes["Principled BSDF"]
    e.inputs["Base Color"].default_value = (1, .56, .18, 1)


def lier(o):
    bpy.context.scene.collection.objects.link(o); return o


def mesh(nom, v, f, c=(1, 1, 1), mat="Peint", lisse=True, uv=None):
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(x) for x in v], [], [tuple(x) for x in f]); me.update()
    o = lier(bpy.data.objects.new(nom, me)); me.materials.append(bpy.data.materials[mat])
    # Volume ferme : les faces regardent dehors, sinon le jeu montre l'interieur.
    if mat != "Feuillage":
        bm = bmesh.new(); bm.from_mesh(me)
        if all(e.is_manifold for e in bm.edges):
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
            bm.to_mesh(me)
        bm.free()
    peindre(o, c)
    if lisse: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if uv is not None:
        l = me.uv_layers.new(name="UV"); l.data.foreach_set("uv", np.array(uv, "f4").ravel())
    return o


def peindre(o, c):
    me = o.data
    a = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    n = len(me.vertices); c = np.array(c, "f4")
    q = np.ones((n, 4), "f4"); q[:, :3] = c
    a.data.foreach_set("color", q.ravel())


def actif(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o


def modif(o, typ, **k):
    m = o.modifiers.new("m", typ)
    for a, b in k.items(): setattr(m, a, b)
    actif(o); bpy.ops.object.modifier_apply(modifier="m"); return o


def boite(c, t, col, biseau=.02, seg=2, rot=None, mat="Peint", usure=.05):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector(v.co[i] * t[i] for i in range(3))
    me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    o = lier(bpy.data.objects.new("b", me)); me.materials.append(bpy.data.materials[mat])
    if biseau: modif(o, "BEVEL", width=min(biseau, min(t) * .45), segments=seg)
    M = Matrix.Translation(c) @ (rot or Matrix())
    me.transform(M); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.use_auto_smooth = True; me.auto_smooth_angle = .7
    f = 1 + R.uniform(-usure, usure)
    peindre(o, [x * f for x in col]); return o


def tube(pts, rs, col, n=8, mat="Peint", bouts=True):
    pts = [Vector(p) for p in pts]; rs = rs if hasattr(rs, "__len__") else [rs] * len(pts)
    v, f = [], []; ref = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if ref is None: ref = d.orthogonal().normalized()
        ref = (ref - d * ref.dot(d)).normalized(); b = d.cross(ref)
        for k in range(n):
            a = 2 * math.pi * k / n; v.append(p + (ref * math.cos(a) + b * math.sin(a)) * rs[i])
    for i in range(len(pts) - 1):
        for k in range(n):
            f.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    if bouts: f += [tuple(range(n))[::-1], tuple(range((len(pts) - 1) * n, len(pts) * n))]
    return mesh("t", v, f, col, mat)


def joindre(obs, nom):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = nom; o.data.name = nom; return o


def cuire_ao(o, dist=.6, force=.8, sol=False):
    """Occlusion dans les couleurs de sommets."""
    bpy.context.scene.world.light_settings.distance = dist
    me = o.data; extra = None
    if sol:
        extra = boite((0, 0, min(v.co.z for v in me.vertices) - .05), (40, 40, .06), (1, 1, 1), 0)
    a = me.color_attributes.new("ao", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = a
    actif(o); bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    n = len(me.vertices); q, c = np.empty(n * 4, "f4"), np.empty(n * 4, "f4")
    me.color_attributes["ao"].data.foreach_get("color", q); me.color_attributes["Col"].data.foreach_get("color", c)
    q = q.reshape(-1, 4); c = c.reshape(-1, 4)
    c[:, :3] *= (1 - force) + force * np.clip(q[:, :1] * 1.15, 0, 1)
    me.color_attributes["Col"].data.foreach_set("color", c.ravel())
    me.color_attributes.remove(me.color_attributes["ao"])
    me.color_attributes.active_color = me.color_attributes["Col"]
    me.color_attributes.render_color_index = 0
    if extra: bpy.data.objects.remove(extra)
    return o


def repere(nom, p, parent=None):
    e = lier(bpy.data.objects.new(nom, None)); e.location = p; e.empty_display_size = .1
    if parent: e.parent = parent
    return e


def exporter(nom, obs=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in (obs or bpy.context.scene.objects): o.select_set(True)
    tri = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    bpy.ops.export_scene.gltf(filepath=f"{SORTIE}/{nom}.glb", export_format="GLB", use_selection=True,
                              export_animations=False, export_image_format="NONE")
    print("LOT", nom, tri)


BOIS, BOIS_S, VERNIS = (.27, .21, .145), (.12, .10, .08), (.30, .15, .055)
ROUILLE, VERT, CREME = (.44, .115, .045), (.055, .115, .095), (.58, .55, .43)


def coque():
    NS, L, V = 30, 4.9, 6
    def st(t):
        b = .84 * (math.sin(math.pi * min(1, .30 + .70 * t) ** 1.0) ** .55 if t > .29 else .97 + .1 * (t - .29) - .55 * (.29 - t) ** 2 * 3)
        b = .84 * (1 - max(0, (t - .42) / .58) ** 2.5) * (1 - .26 * max(0, (.42 - t) / .42) ** 2)
        return max(b, .018), .46 + .30 * max(0, t - .35) ** 2 * 1.9 + .10 * (1 - t) ** 3, -.24 + .30 * max(0, t - .62) ** 2.2 * 4 + .10 * max(0, .25 - t)
    v, f, c = [], [], []; rows = V * 2 * 2
    for i in range(NS + 1):
        t = i / NS; b, h, k = st(t); y = -L / 2 + L * t + 0
        prof = []
        for s in range(V):
            for q, off in ((s / V, .017), ((s + 1) / V, 0.0)):
                a = q * math.pi / 2 * .93
                x = b * (math.sin(a) ** .72 if a > 0 else 0) + (off if q > 0 else .012)
                prof.append((x, k + (h - k) * (1 - math.cos(a)) ** .86, s))
        for sg in (1, -1):
            for x, z, s in prof:
                v.append((sg * x, y + (.18 * (z - k) / (h - k) if t > .97 else 0), z)); u = .92 + .16 * R.random()
                base = ROUILLE if s < 2 else VERT if s < 5 else CREME
                c.append([w * u for w in base])
    P = V * 2
    for i in range(NS):
        for sg in range(2):
            for j in range(P - 1):
                a = (i * 2 + sg) * P + j; d = a + 2 * P; q = (a, a + 1, d + 1, d)
                f.append(q if sg == 0 else q[::-1])
    # tableau arriere
    t0 = [sgp for sgp in range(P)]
    f.append(tuple(range(P))[::-1] + tuple(range(P, 2 * P)))
    ext = mesh("ext", v, f, c); modif(ext, "WELD", merge_threshold=.004)
    ext.data.use_auto_smooth = True; ext.data.auto_smooth_angle = .6
    if sum(p.normal.x * p.center.x * p.area for p in ext.data.polygons) < 0: ext.data.flip_normals()
    inte = ext.copy(); inte.data = ext.data.copy(); lier(inte)
    n = np.empty(len(inte.data.vertices) * 3, "f4"); inte.data.vertices.foreach_get("co", n); n = n.reshape(-1, 3)
    n[:, 0] *= .955; n[:, 2] = n[:, 2] * .97 + .03; n[:, 1] *= .987
    inte.data.vertices.foreach_set("co", n.ravel()); inte.data.flip_normals()
    peindre(inte, [[w * (.85 + .3 * R.random()) for w in BOIS] for _ in range(len(n))])
    P_ = [ext, inte]
    for sg in (1, -1):
        P_.append(tube([(sg * (st(i / 16)[0] + .012), -L / 2 + L * i / 16 + (.17 if i == 16 else 0), st(i / 16)[1] + .008) for i in range(17)], .027, VERNIS, 6))
    P_.append(tube([(-.60, -L / 2, st(0)[1] + .005), (.60, -L / 2, st(0)[1] + .005)], .028, VERNIS, 6))
    P_.append(tube([(0, L / 2 - .55, -.18), (0, L / 2 - .12, .02), (0, L / 2 + .10, .42), (0, L / 2 + .2, .90)], [.03, .034, .036, .03], VERNIS, 6))
    for i in range(3, 28, 3):  # membrures
        b, h, k = st(i / NS); y = -L / 2 + L * i / NS
        P_.append(tube([(b * .95 * math.sin(a) ** .72 * (1 if q > 0 else -1), y, k + .035 + (h - k - .05) * (1 - math.cos(a)) ** .86)
                        for q in range(-7, 8) for a in [abs(q) / 7 * math.pi / 2 * .93]], .016, BOIS_S, 5))
    for y, w in ((-1.45, .74), (-.15, .80), (1.15, .70)):
        P_.append(boite((0, y, .245), (w * 2, .27, .035), VERNIS, .012))
    for k in range(5): P_.append(boite((-.32 + k * .16, -.15, -.125), (.13, 3.3, .02), BOIS, .006))
    return P_, st


def barque():
    neuf(); P_, st = coque()
    # rames rangees
    for sg in (1, -1):
        P_.append(tube([(sg * .50, -1.7, .30), (sg * .46, .95, .33)], [.022, .026], BOIS, 7))
        P_.append(tube([(sg * .46, .93, .33), (sg * .455, 1.05, .33), (sg * .45, 1.5, .335), (sg * .449, 1.66, .335)], [.026, .05, .07, .02], CREME, 6))
        P_.append(tube([(sg * .80, -.32, .44), (sg * .80, -.32, .53)], .014, (.12, .11, .10), 6))
    P_.append(tube([(.12 + .10 * math.cos(a * .5) * (1 - a / 90), 1.75 + .10 * math.sin(a * .5) * (1 - a / 90), .02 + a * .0012) for a in range(60)], .013, (.42, .36, .24), 5))
    P_.append(boite((-.25, -.95, -.02), (.42, .27, .20), (.10, .17, .13), .03))           # caisse a leurres
    P_.append(tube([(.42, -2.42, .42), (.42, -2.58, .30), (.42, -2.62, -.28)], [.05, .055, .035], (.09, .09, .10), 7))
    P_.append(boite((.42, -2.60, .56), (.24, .34, .26), (.36, .09, .05), .07, 3))          # moteur
    o = cuire_ao(joindre(P_, "Coque"), .5)
    # canne et ligne
    canne = joindre([tube([(.58, -1.0, .42), (.95, -.55, 1.05), (1.45, .05, 1.68), (1.95, .55, 1.95)], [.017, .012, .008, .004], (.10, .075, .05), 6),
                     tube([(.66, -.93, .50), (.70, -.88, .56)], .042, (.10, .10, .11), 8)], "Canne")
    th = joindre([tube([(0, 0, -.13), (0, 0, -.125), (0, 0, .07), (0, 0, .085)], [.043, .048, .048, .036], (.55, .035, .025), 14),
                  tube([(0, 0, .085), (0, 0, .09), (0, 0, .135), (0, 0, .145)], [.034, .040, .038, .030], (.62, .60, .52), 14),
                  tube([(0, 0, -.095), (0, 0, -.075)], .0495, (.62, .60, .52), 14)], "Thermos")
    th.location = (.22, .02, .315); th.rotation_euler = (0, math.pi / 2, .35)
    lg = tube([(0, 0, -.09), (0, 0, -.06), (0, 0, .05), (0, 0, .08)], [.055, .06, .06, .03], (.10, .09, .08), 10)
    ve = tube([(0, 0, -.05), (0, 0, 0), (0, 0, .045)], [.050, .064, .05], (1, .6, .25), 10, "Lampe")
    an = tube([(.06 * math.cos(a), 0, .08 + .075 * math.sin(a)) for a in np.linspace(0, math.pi, 9)], .005, (.1, .09, .08), 5)
    la = joindre([lg, ve, an], "Lanterne"); la.location = (0, 2.02, .60)
    repere("PlaceCalum", (0, -1.42, -.12)); repere("PlaceIsla", (0, 1.12, -.10)); repere("BoutCanne", (1.95, .55, 1.95))
    exporter("barque")
    neuf(); P_, st = coque(); o = cuire_ao(joindre(P_, "Canot"), .5); modif(o, "DECIMATE", ratio=.45); exporter("canot")


def personnages():
    for nom, e, tri in (("calum", 1.06, 5200), ("isla", .80, 5000)):
        neuf(); D = np.load(f"{NPZ}/{nom}.npz")
        o = mesh(nom.capitalize(), D["v"], D["f"], D["c"])
        OSN = ["bassin", "torse", "tete", "bras_G", "avantbras_G", "bras_D", "avantbras_D"]
        for i, n in enumerate(OSN):
            g = o.vertex_groups.new(name=n)
            for k in np.nonzero(D["w"][:, i] > .02)[0]: g.add([int(k)], float(D["w"][k, i]), "REPLACE")
        d = o.vertex_groups.new(name="dense")
        d.add([v.index for v in o.data.vertices if v.co.z > 1.18 * e], .12, "REPLACE"); d.add([v.index for v in o.data.vertices if v.co.z <= 1.18 * e], 1, "REPLACE")
        modif(o, "DECIMATE", ratio=tri / len(o.data.polygons), vertex_group="dense", vertex_group_factor=1.0)
        o.vertex_groups.remove(o.vertex_groups["dense"]); cuire_ao(o, .25, .7)
        ma = .10 if nom == "isla" else .15
        T = dict(bassin=(None, (0, 0, .5)), torse=("bassin", (0, 0, .66)), tete=("torse", (0, .01, 1.17)),
                 bras_G=("torse", (-.205, 0, 1.075)), avantbras_G=("bras_G", (-.285, .065, .82)),
                 bras_D=("torse", (.205, 0, 1.075)), avantbras_D=("bras_D", (.285, .065, .82)))
        arm = bpy.data.armatures.new("Squelette"); rig = lier(bpy.data.objects.new("Squelette", arm)); actif(rig)
        bpy.ops.object.mode_set(mode="EDIT")
        for n, (p, h) in T.items():
            b = arm.edit_bones.new(n); b.head = Vector(h) * e; b.tail = b.head + Vector((0, .12, 0)); b.roll = 0
            if p: b.parent = arm.edit_bones[p]
        bpy.ops.object.mode_set(mode="OBJECT")
        o.modifiers.new("a", "ARMATURE").object = rig; o.parent = rig
        exporter(nom)
    neuf()
    noir, cuir = (.022, .022, .024), (.10, .055, .03)
    ap = joindre([boite((0, 0, 0), (.150, .052, .092), noir, .014, 3), boite((0, 0, .056), (.062, .046, .030), (.30, .30, .29), .010, 3),
                  tube([(0, .02, -.004), (0, .05, -.004), (0, .052, -.004), (0, .095, -.004)], [.036, .036, .031, .034], noir, 18),
                  tube([(0, .090, -.004), (0, .0965, -.004)], .027, (.10, .12, .20), 18),
                  tube([(.052, 0, .044), (.052, 0, .056)], .011, (.35, .35, .33), 10), tube([(-.052, 0, .044), (-.052, 0, .053)], .014, (.30, .30, .29), 10),
                  tube([(.09 * math.cos(a), -.02, .03 + .24 * math.sin(a)) for a in np.linspace(0, math.pi, 15)], .005, cuir, 5)], "Appareil")
    cuire_ao(ap, .06, .6); repere("Objectif", (0, .097, -.004)); exporter("appareil_photo")
    neuf(); P_ = []
    for x in (-1, 1):
        P_ += [tube([(x * .034, -.055, 0), (x * .034, -.035, 0), (x * .040, .03, -.004), (x * .046, .035, -.006), (x * .048, .095, -.008)], [.019, .017, .022, .031, .034], noir, 14),
               tube([(x * .048, .093, -.008), (x * .048, .0965, -.008)], .028, (.11, .10, .20), 14)]
    P_ += [tube([(-.03, .0, .0), (.03, .0, .0)], .013, noir, 8), tube([(.085 * math.cos(a), -.04, .01 - .26 * math.sin(a)) for a in np.linspace(0, math.pi, 15)], .004, cuir, 5)]
    cuire_ao(joindre(P_, "Jumelles"), .05, .6); exporter("jumelles")


def rochers():
    neuf(); obs = []
    for k in range(1, 5):
        D = np.load(f"{NPZ}/rocher{k}.npz"); o = mesh(f"Rocher{k}", D["v"], D["f"], D["c"])
        modif(o, "DECIMATE", ratio=760 / len(o.data.polygons)); cuire_ao(o, .8, .7)
        o.data.use_auto_smooth = True; o.data.auto_smooth_angle = .55; obs.append(o)
        q = o.copy(); q.data = o.data.copy(); lier(q); q.name = f"Rocher{k}_loin"; modif(q, "DECIMATE", ratio=.2)
    exporter("rochers")


def cartes(centre, r, n, cel, asp=1.0, noyau=None, pied=False):
    """Grappes de plans croises, normales gonflees depuis le coeur du feuillage."""
    v, f, uv, no = [], [], [], []; cx, cy = cel % 2 * .5, .5 - cel // 2 * .5
    for i in range(n):
        a = math.pi * (i + R.random() * .5) / n; inc = 0 if pied else R.uniform(-.65, .65)
        M = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(inc, 3, "X")
        b = len(v)
        for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            p = Vector(centre) + M @ Vector((x * r, 0, z * r * asp)); v.append(p)
            no.append((p - Vector(noyau or centre)).normalized() if not pied else Vector((0, 0, 1)))
            uv.append((cx + .5 * (x * .985 + 1) / 2, cy + .5 * (z * .985 + 1) / 2))
        f.append((b, b + 1, b + 2, b + 3))
    return v, f, uv, no


def feuillu(nom, amas, cel, col=(1, 1, 1), pied=False, noyau=None):
    V, F, U, NO = [], [], [], []
    for c, r, n in amas:
        v, f, u, no = cartes(c, r, n, cel, noyau=noyau, pied=pied); b = len(V)
        V += v; F += [tuple(i + b for i in q) for q in f]; U += u; NO += no
    zs = [p.z for p in V]; z0, z1 = min(zs), max(zs)
    # Couleur : rouge/vert/bleu = teinte, alpha = souplesse au vent.
    c = [[w * (.62 + .45 * (p.z - z0) / (z1 - z0 + 1e-3)) for w in col] for p in V]
    o = mesh(nom, V, F, c, "Feuillage", True, U)
    o.data.use_auto_smooth = True; o.data.normals_split_custom_set_from_vertices(NO)
    return o


def arbre_pin(k):
    h = R.uniform(10.5, 13.5); pts = [(R.uniform(-.25, .25) * i * .4, R.uniform(-.2, .2) * i * .4, h * i / 7) for i in range(8)]
    tr = [tube(pts, [.24 * (1 - i / 7.6) + .035 for i in range(8)], [[(.20, .12, .075), (.36, .17, .075)][z >= 24][q] for z in range(64) for q in range(3)] and (.24, .14, .085), 7)]
    am = []
    for i in range(19):
        z = h * R.uniform(.46, 1.0); a = i * 2.4 + R.uniform(-.4, .4); l = (1.35 - z / h) * R.uniform(3.0, 4.6) + .3
        b = Vector(pts[min(7, int(z / h * 7))]); b.z = z - .4; e = Vector((b.x + l * math.cos(a), b.y + l * math.sin(a), z + .35))
        tr.append(tube([b, (b + e) / 2 + Vector((0, 0, .12)), e], [.07, .05, .02], (.22, .125, .07), 5, bouts=False))
        am.append((e, R.uniform(1.6, 2.3), 3))
        if i % 2: am.append(((b + e) / 2 + Vector((0, 0, .3)), 1.5, 2))
    am.append(((pts[7][0], pts[7][1], h + .2), 1.4, 3))
    return joindre([joindre(tr, "tr"), feuillu("fe", am, 0, (1.05, 1.05, 1.0), noyau=(0, 0, h * .66))], f"Pin{k}")


def arbre_bouleau(k):
    T_ = []; am = []
    for j in range(R.choice((1, 2, 3))):
        a = R.uniform(0, 6.3); h = R.uniform(7.5, 10.5); dx, dy = math.cos(a) * j * 1.1, math.sin(a) * j * 1.1
        pts = [(dx * (i / 6) * 1.3 + R.uniform(-.1, .1), dy * (i / 6) * 1.3 + R.uniform(-.1, .1), h * i / 6) for i in range(7)]
        T_.append(tube(pts, [.115 * (1 - i / 6.6) + .018 for i in range(7)], [((.52, .50, .44) if R.random() < .78 else (.09, .08, .07)) for _ in range(49)], 7))
        for i in range(15):
            z = h * R.uniform(.30, 1.0); q = Vector(pts[min(6, int(z / h * 6))]); b = R.uniform(0, 6.3); l = R.uniform(.5, 1.7) * (1.35 - z / h) * 1.5
            am.append(((q.x + l * math.cos(b), q.y + l * math.sin(b), z), R.uniform(1.15, 1.75), 3))
    return joindre([joindre(T_, "tr"), feuillu("fe", am, 1, noyau=(0, 0, 5))], f"Bouleau{k}")


def vegetation():
    neuf(); obs = [arbre_pin(1), arbre_pin(2), arbre_bouleau(1), arbre_bouleau(2)]
    s = bpy.context.scene
    # Vignettes lointaines : chaque essence rendue une fois, de face.
    s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.75, .78, .8, 1)
    l = bpy.data.lights.new("s", "SUN"); l.energy = 1.6; lo = lier(bpy.data.objects.new("s", l)); lo.rotation_euler = (.6, .5, 0)
    s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = 256; s.cycles.samples = 40
    s.cycles.transparent_max_bounces = 24; s.view_settings.view_transform = "Standard"
    ims = []
    for o in obs:
        for q in obs: q.hide_render = q != o
        c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = 15; co = lier(bpy.data.objects.new("c", c))
        co.location = (0, -40, 7.4); co.rotation_euler = (math.pi / 2, 0, 0); s.camera = co
        p = f"{NPZ}/imp_{o.name}.png"; s.render.filepath = p; bpy.ops.render.render(write_still=True); ims.append(p)
    for o in list(s.objects):
        if o not in obs: bpy.data.objects.remove(o)
    R.seed(5)
    ex = [feuillu("Fougere", [((R.uniform(-.25, .25), R.uniform(-.25, .25), .48), .55, 3)], 2, pied=True),
          feuillu("Roseau", [((R.uniform(-.5, .5), R.uniform(-.5, .5), .72), .75, 2) for _ in range(3)], 3, pied=True)]
    exporter("vegetation")


def ponton():
    neuf(); P_ = []
    L = 17
    for i in range(int(L / .23)):
        P_.append(boite((R.uniform(-.03, .03), i * .23, 1.0 + R.uniform(-.008, .008)), (1.75 + R.uniform(-.07, .07), .195, .05), (.21, .195, .165), .012, 1, Matrix.Rotation(R.uniform(-.012, .012), 4, "Z"), usure=.25))
    for i in range(6):
        y = .5 + i * 3.1
        for x in (-.78, .78):
            h = 1.0 + (0.75 if i % 2 else .12)
            P_.append(tube([(x, y, -5.2), (x + R.uniform(-.03, .03), y, -.2), (x, y, .15), (x + R.uniform(-.03, .03), y, h)], [.12, .115, .11, .10], [(.055, .065, .045)] * 18 + [(.19, .17, .14)] * 18, 9))
        P_.append(tube([(-.95, y, .86), (.95, y, .86)], .075, (.17, .155, .13), 7))
        P_.append(tube([(-.78, y, .75), (.78, y, -1.2)], .045, (.13, .12, .10), 6))
    for x in (-.55, .55): P_.append(boite((x, L / 2 - .2, .90), (.11, L, .15), (.16, .145, .12), .02))
    P_.append(tube([(.80 + .05 * math.cos(a), 16 + .05 * math.sin(a), 1.35 + a * .008) for a in np.linspace(0, 25, 70)], .02, (.40, .34, .22), 5))
    cuire_ao(joindre(P_, "Ponton"), 1.0); exporter("ponton")


def rive():
    # Auberge chaulee : murs talutes, ardoises en rangs, lucarnes, cheminees.
    neuf(); P_ = []; chaux, ard = (.56, .55, .50), (.075, .085, .095)
    def corps(cx, lx, ly, h, faite):
        v = [(-lx / 2, -ly / 2, -1), (lx / 2, -ly / 2, -1), (lx / 2, ly / 2, -1), (-lx / 2, ly / 2, -1)]
        k = .985; v += [(-lx / 2 * k, -ly / 2 * k, h), (lx / 2 * k, -ly / 2 * k, h), (lx / 2 * k, ly / 2 * k, h), (-lx / 2 * k, ly / 2 * k, h), (-lx / 2 * k, 0, faite), (lx / 2 * k, 0, faite)]
        o = mesh("m", [(x + cx, y, z) for x, y, z in v], [(0, 1, 5, 4), (1, 2, 6, 9, 5), (2, 3, 7, 6), (3, 0, 4, 8, 7)], chaux, lisse=False)
        modif(o, "BEVEL", width=.07, segments=2); peindre(o, chaux); P_.append(o)
        n = 9
        for s in (-1, 1):
            for i in range(n):
                a, b = i / n, (i + 1) / n; y = lambda t: s * (ly / 2 + .35) * (1 - t); z = lambda t: h - .22 + (faite + .1 - h + .22) * t
                p = Vector((cx, (y(a) + y(b)) / 2, (z(a) + z(b)) / 2 + .06)); an = math.atan2(z(b) - z(a), y(b) - y(a))
                P_.append(boite(p, (lx + .5, math.hypot(y(b) - y(a), z(b) - z(a)) * 1.16, .07), ard, .02, 1, Matrix.Rotation(an + (.05 if s < 0 else -.05), 4, "X"), usure=.22))
        P_.append(tube([(cx - lx / 2 - .27, 0, faite + .14), (cx + lx / 2 + .27, 0, faite + .14)], .10, (.10, .10, .10), 7))
    corps(0, 13, 6.2, 5.0, 7.7); corps(9, 6, 5.0, 3.1, 5.2)
    for x in (-6, 0.4, 6, 11.5):
        z = 8.2 if x < 7 else 5.7
        P_.append(boite((x, 0, z), (.95, .75, 1.7), chaux, .05)); P_.append(boite((x, 0, z + .88), (1.1, .9, .12), (.20, .20, .19), .03))
        for q in (-.22, .22): P_.append(tube([(x + q, 0, z + .9), (x + q, 0, z + 1.3)], [.12, .10], (.36, .15, .08), 9))
    def fen(x, z, lum, w=.95, h=1.25, y=-3.1):
        P_.append(boite((x, y + .02, z), (w + .24, .12, h + .24), (.07, .10, .09), .03))
        P_.append(boite((x, y - .02, z), (w, .10, h), (1, .55, .2) if lum else (.045, .06, .07), .01, 1, mat="Lampe" if lum else "Peint", usure=0))
        for q in (-1, 0, 1): P_.append(boite((x + q * w / 3.05, y - .085, z), (.035, .03, h), (.55, .54, .48), .006, 1))
        for q in (-1, 0, 1): P_.append(boite((x, y - .085, z + q * h / 2.3), (w, .03, .035), (.55, .54, .48), .006, 1))
        P_.append(boite((x, y - .10, z - h / 2 - .11), (w + .34, .24, .08), (.30, .30, .28), .02))
    for i, x in enumerate((-5.1, -2.9, 2.9, 5.1)): fen(x, 1.55, i in (1, 2)); fen(x, 3.85, i == 3, .85, 1.0)
    fen(0, 3.85, False, .85, 1.0); fen(8, 1.5, True, y=-2.5); fen(10.4, 1.5, False, y=-2.5)
    P_.append(boite((0, -3.12, 1.1), (1.15, .16, 2.25), (.32, .07, .04), .03)); P_.append(boite((0, -3.55, 2.55), (1.9, 1.0, .12), ard, .03))
    P_.append(tube([(-7.6, -3.6, 0), (-7.6, -3.6, 3.7)], .06, (.10, .10, .10), 8)); P_.append(boite((-7.6, -3.6, 3.25), (.10, 1.25, .85), (.05, .12, .10), .05))
    P_.append(boite((-7.6, -3.6, 3.25), (.12, 1.05, .10), (.72, .52, .20), .02))
    cuire_ao(joindre(P_, "Auberge"), 1.6); exporter("auberge")

    # Voitures de l'epoque : profils tires, vitrages fuyants, chromes.
    neuf()
    def voiture(nom, col, prof, cab, L, larg=1.62):
        P_ = []
        def coque_(pr, w0, w1, c, bis):
            zs = [p[1] for p in pr]; z0, z1 = min(zs), max(zs); n = len(pr); v = []
            for s in (-1, 1):
                for y, z in pr: v.append((s * (w0 + (w1 - w0) * (z - z0) / (z1 - z0)) / 2, y, z))
            f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [((i + 1) % n, i, n + i, n + (i + 1) % n) for i in range(n)]
            o = mesh("c", v, f, c, lisse=True); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
            modif(o, "BEVEL", width=bis, segments=3); peindre(o, c); o.data.use_auto_smooth = True; o.data.auto_smooth_angle = .6; return o
        P_.append(coque_(prof, larg, larg * .96, col, .07)); P_.append(coque_(cab, larg * .93, larg * .74, (.030, .040, .046), .05))
        ys = [c[0] for c in cab]; zt = max(c[1] for c in cab); ta = [c[0] for c in cab if c[1] > zt - .02]
        P_.append(boite((0, (min(ta) + max(ta)) / 2, zt + .005), (larg * .75, max(ta) - min(ta) + .10, .05), col, .024, 2, usure=0))
        for s in (-1, 1):
            for yb, yt in ((min(ys), min(ta)), (max(ys), max(ta)), ((min(ys) + max(ys)) / 2, (min(ta) + max(ta)) / 2)):
                P_.append(tube([(s * larg * .464, yb, min(c[1] for c in cab) + .02), (s * larg * .375, yt, zt)], .034, col, 6))
            for y in (-L * .305, L * .31):
                P_.append(tube([(s * (larg / 2 - .20), y, .30), (s * (larg / 2 - .01), y, .30), (s * (larg / 2 + .012), y, .30)], [.30, .305, .27], (.022, .022, .024), 18))
                P_.append(tube([(s * (larg / 2 + .005), y, .30), (s * (larg / 2 + .022), y, .30)], [.19, .14], (.34, .34, .33), 14))
            P_.append(boite((s * larg * .35, L / 2 - .02, .60), (.30, .07, .15), (.62, .62, .55), .03)); P_.append(boite((s * larg * .38, -L / 2 + .02, .62), (.26, .06, .14), (.40, .03, .02), .02))
        for s in (-1, 1): P_.append(boite((0, s * (L / 2 + .02), .42), (larg * .99, .10, .11), (.25, .25, .25), .04))
        P_.append(boite((0, L / 2 - .01, .59), (larg * .42, .06, .13), (.05, .05, .05), .02))
        o = joindre(P_, nom); modif(o, "WELD", merge_threshold=.0005); return cuire_ao(o, .7, .8, sol=True)
    def berline(L, h): return ([(-L / 2, .24), (L / 2, .24), (L / 2 + .02, .55), (L / 2 - .08, .76), (L * .22, .86), (-L * .33, .88), (-L / 2 + .02, .84)], [(L * .23, .83), (L * .07, h), (-L * .20, h), (-L * .335, .85)])
    def hayon(L, h): return ([(-L / 2, .24), (L / 2, .24), (L / 2 + .02, .52), (L / 2 - .08, .74), (L * .21, .86), (-L / 2 + .02, .88)], [(L * .22, .83), (L * .05, h), (-L * .36, h), (-L * .485, .86)])
    voiture("Voiture1", (.32, .045, .03), *berline(4.25, 1.34), 4.25); voiture("Voiture2", (.42, .38, .24), *hayon(3.75, 1.36), 3.75, 1.56); voiture("Voiture3", (.05, .11, .17), *berline(4.4, 1.36), 4.4, 1.68)
    exporter("voitures")

    # Muret, reverbere, bouee, tronc noye.
    neuf(); P_ = []
    for r_ in range(3):
        x = -2.0
        while x < 2.0:
            w = R.uniform(.28, .58); P_.append(boite((x + w / 2, R.uniform(-.03, .03), .12 + r_ * .24), (w * .97, .40 - r_ * .05 + R.uniform(-.03, .03), .235), (.20, .20, .18), .06, 2, Matrix.Rotation(R.uniform(-.05, .05), 4, "Y"), usure=.3)); x += w
    cuire_ao(joindre(P_, "Muret"), .4)
    P_ = [tube([(0, 0, 0), (0, 0, .5), (0, 0, .55), (0, 0, 4.6), (0, .25, 5.0), (0, .8, 5.15)], [.10, .09, .055, .045, .04, .035], (.10, .13, .11), 9),
          tube([(0, .75, 5.17), (0, .85, 5.15), (0, 1.35, 5.13), (0, 1.42, 5.12)], [.05, .10, .10, .04], (.13, .14, .13), 9), boite((0, 1.1, 5.05), (.13, .46, .05), (1, .55, .2), .02, mat="Lampe")]
    joindre(P_, "Reverbere")
    P_ = [tube([(0, 0, -.42), (0, 0, -.35), (0, 0, 0), (0, 0, .30), (0, 0, .40)], [.10, .30, .42, .30, .10], [(.40, .09, .04)] * 80, 16), tube([(0, 0, .40), (0, 0, .62)], .03, (.12, .12, .12), 7),
          tube([(.09 * math.cos(a), 0, .70 + .09 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 14)], .018, (.12, .12, .12), 5), tube([(0, 0, -.02), (0, 0, .07)], .425, (.50, .47, .38), 16)]
    joindre(P_, "Bouee")
    P_ = [tube([(0, -4.6, .1), (.1, -3, .0), (-.05, -1, .1), (.12, 1.2, .22), (.05, 3.2, .5), (.2, 4.6, .8)], [.42, .36, .33, .28, .20, .10], (.095, .080, .055), 11)]
    for y, a, l in ((-4.4, .4, 1.6), (-4.5, 2.2, 1.4), (-4.4, 3.6, 1.5), (-4.5, 5.2, 1.3), (1.1, .8, 1.7), (2.0, 2.4, 1.4), (3.0, .2, 1.1), (-.8, 1.9, 1.0)):
        d = Vector((math.cos(a), -.25 if y < 0 else .55, math.sin(a) * .9)); b = Vector((.05, y, .12 + max(0, y) * .1))
        P_.append(tube([b, b + d * l * .5 + Vector((0, 0, .1)), b + d * l], [.13, .08, .02], (.085, .072, .05), 6))
    cuire_ao(joindre(P_, "Tronc"), .8)
    exporter("accessoires")


F = dict(barque=barque, personnages=personnages, rochers=rochers, vegetation=vegetation, ponton=ponton, rive=rive)
for l in LOTS or F: F[l]()
