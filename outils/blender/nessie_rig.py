"""Maillage de jeu, squelette, textures cuites et export GLB de Nessie.

Usage : blender -b -P nessie_rig.py -- forme.npz sortie.glb [apercu.png]
"""
import math
import sys
import bpy
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, glb = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
col = sc.collection
D = np.load(src)


def objet(nom, v, f):
    me = bpy.data.meshes.new(nom)
    me.from_pydata(v.tolist(), [], f.tolist())
    me.update()
    o = bpy.data.objects.new(nom, me)
    col.objects.link(o)
    return o


def actif(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


haut = objet("haut", D["v"], D["f"])
actif(haut)
bpy.ops.object.shade_smooth()
m = haut.modifiers.new("l", "SMOOTH"); m.factor = .5; m.iterations = 2
bpy.ops.object.modifier_apply(modifier="l")

bas = haut.copy(); bas.data = haut.data.copy(); bas.name = "Nessie"; col.objects.link(bas)
actif(bas)
# La tete garde plus de triangles que le reste.
vg = bas.vertex_groups.new(name="dense")
for v in bas.data.vertices:
    vg.add([v.index], .07 if v.co.y > 6.2 else 1.0, "REPLACE")
m = bas.modifiers.new("d", "DECIMATE")
m.ratio = 13500 / len(bas.data.polygons)
m.vertex_group = "dense"; m.vertex_group_factor = 1.0
bpy.ops.object.modifier_apply(modifier="d")
bas.vertex_groups.clear()
bpy.ops.object.shade_smooth()
print("TRIANGLES", len(bas.data.polygons))

# --- UV ---
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=.006, area_weight=.3)
bpy.ops.object.mode_set(mode="OBJECT")
# La tete est vue de pres : ses ilots recoivent deux fois plus de texels.
uv = bas.data.uv_layers.active.data
for p in bas.data.polygons:
    if p.center.y > 6.25:
        for li in p.loop_indices:
            uv[li].uv = uv[li].uv * 2.1
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(margin=.004)
bpy.ops.object.mode_set(mode="OBJECT")


# --- Peau procedurale, cuite ensuite dans deux textures ---
def materiau_peau():
    mt = bpy.data.materials.new("peau_source"); mt.use_nodes = True
    nt = mt.node_tree; N = nt.nodes; L = nt.links; N.clear()
    def n(t, **k):
        x = N.new(t)
        for a, b in k.items():
            setattr(x, a, b)
        return x
    geo = n("ShaderNodeNewGeometry"); sep = n("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Position"], sep.inputs[0])
    nor = n("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Normal"], nor.inputs[0])
    def bruit(ech, det, dist=0.0):
        b = n("ShaderNodeTexNoise"); b.inputs["Scale"].default_value = ech
        b.inputs["Detail"].default_value = det; b.inputs["Distortion"].default_value = dist
        L.new(geo.outputs["Position"], b.inputs["Vector"]); return b.outputs["Fac"]
    def rampe(src_, pts):
        r = n("ShaderNodeValToRGB"); e = r.color_ramp.elements
        e[0].position, e[0].color = pts[0][0], (*pts[0][1], 1)
        e[1].position, e[1].color = pts[-1][0], (*pts[-1][1], 1)
        for p, c in pts[1:-1]:
            q = e.new(p); q.color = (*c, 1)
        L.new(src_, r.inputs[0]); return r.outputs[0]
    def mix(fac, a, b, mode="MIX"):
        x = n("ShaderNodeMixRGB", blend_type=mode)
        for i, val in enumerate((fac, a, b)):
            if hasattr(val, "links"):
                L.new(val, x.inputs[i])
            else:
                x.inputs[i].default_value = val if i == 0 else (*val, 1)
        return x.outputs[0]
    def math_(op, a, b=0.0, c=0.0):
        x = n("ShaderNodeMath", operation=op)
        for i, val in enumerate((a, b, c)):
            if hasattr(val, "links"): L.new(val, x.inputs[i])
            else: x.inputs[i].default_value = val
        return x.outputs[0]
    # Dos tourbe et ardoise, ventre pale, marbrures.
    dos = rampe(bruit(1.1, 6, .6), [(.34, (.016, .030, .030)), (.52, (.036, .062, .060)), (.70, (.085, .115, .098))])
    ventre = rampe(bruit(2.3, 4, .3), [(.3, (.17, .19, .145)), (.7, (.31, .31, .225))])
    ombre = math_("ADD", math_("MULTIPLY", nor.outputs["Z"], -1.0), math_("MULTIPLY", bruit(1.6, 5, .8), .9))
    couleur = mix(rampe(ombre, [(.72, (0, 0, 0)), (1.18, (1, 1, 1))]), dos, ventre)
    # Taches fines, denses sur les flancs.
    vor = n("ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = 3.4
    vor.inputs["Randomness"].default_value = 1.0
    L.new(geo.outputs["Position"], vor.inputs["Vector"])
    taches = rampe(math_("ADD", vor.outputs["Distance"], math_("MULTIPLY", bruit(7, 3), .35)), [(.30, (1, 1, 1)), (.42, (0, 0, 0))])
    couleur = mix(math_("MULTIPLY", taches, .42), couleur, (.16, .185, .14))
    # Algues ternes sur l'echine.
    algue = math_("MULTIPLY", rampe(nor.outputs["Z"], [(.55, (0, 0, 0)), (.95, (1, 1, 1))]), rampe(bruit(2.7, 7, 1.0), [(.52, (0, 0, 0)), (.66, (1, 1, 1))]))
    couleur = mix(math_("MULTIPLY", algue, .5), couleur, (.075, .095, .035))
    # Museau plus clair.
    mus = rampe(math_("MULTIPLY", math_("SUBTRACT", sep.outputs["Y"], 7.05), 1.6), [(0., (0, 0, 0)), (1., (1, 1, 1))])
    couleur = mix(math_("MULTIPLY", mus, .28), couleur, (.20, .21, .165))
    # Cicatrice claire autour de l'entaille, nageoire avant gauche.
    def dist(px, py):
        a = math_("SUBTRACT", sep.outputs["X"], px); b = math_("SUBTRACT", sep.outputs["Y"], py)
        return math_("SQRT", math_("ADD", math_("MULTIPLY", a, a), math_("MULTIPLY", b, b)))
    cic = rampe(math_("ADD", dist(-2.34, .27), math_("MULTIPLY", bruit(9, 3), .10)), [(.30, (1, 1, 1)), (.44, (0, 0, 0))])
    couleur = mix(math_("MULTIPLY", cic, .88), couleur, (.62, .60, .47))
    # Relief : plis en travers du cou, grain de cuir.
    grain = bruit(26, 5, .2)
    pli = n("ShaderNodeTexWave", bands_direction="Y"); pli.inputs["Scale"].default_value = 2.1
    pli.inputs["Distortion"].default_value = 3.5; pli.inputs["Detail"].default_value = 3
    L.new(geo.outputs["Position"], pli.inputs["Vector"])
    vor2 = n("ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE"); vor2.inputs["Scale"].default_value = 17
    L.new(geo.outputs["Position"], vor2.inputs["Vector"])
    ecaille = rampe(vor2.outputs["Distance"], [(0., (0, 0, 0)), (.16, (1, 1, 1))])
    relief = math_("ADD", math_("MULTIPLY", grain, .5), math_("ADD", math_("MULTIPLY", pli.outputs["Fac"], .30), math_("MULTIPLY", ecaille, .32)))
    creux = mix(.55, (1, 1, 1), rampe(ecaille, [(0., (.45, .45, .45)), (1., (1, 1, 1))]), "MULTIPLY")
    couleur = mix(1.0, couleur, creux, "MULTIPLY")
    # Les plis profonds (bouche, narines, aisselles) restent sombres.
    couleur = mix(1.0, couleur, rampe(geo.outputs["Pointiness"], [(.41, (.04, .04, .04)), (.49, (1, 1, 1))]), "MULTIPLY")
    bmp = n("ShaderNodeBump"); bmp.inputs["Strength"].default_value = .55; bmp.inputs["Distance"].default_value = .05
    L.new(relief, bmp.inputs["Height"])
    bs = n("ShaderNodeBsdfPrincipled"); bs.inputs["Roughness"].default_value = .42
    L.new(couleur, bs.inputs["Base Color"]); L.new(bmp.outputs[0], bs.inputs["Normal"])
    out = n("ShaderNodeOutputMaterial"); L.new(bs.outputs[0], out.inputs[0])
    return mt

haut.data.materials.append(materiau_peau())
peau = bpy.data.materials.new("Peau"); peau.use_nodes = True
bas.data.materials.append(peau)
nt = peau.node_tree
TAILLE = 1024
imgs = {}
for nom, cs in (("nessie_couleur", "sRGB"), ("nessie_relief", "Non-Color")):
    im = bpy.data.images.new(nom, TAILLE, TAILLE); im.colorspace_settings.name = cs
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; imgs[nom] = (im, t)
sc.render.engine = "CYCLES"; sc.cycles.samples = 4; sc.cycles.use_denoising = False; sc.cycles.device = "CPU"
sc.render.bake.use_selected_to_active = True
sc.render.bake.cage_extrusion = .018; sc.render.bake.max_ray_distance = .05; sc.render.bake.margin = 24
sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = False
bpy.ops.object.select_all(action="DESELECT"); haut.select_set(True); bas.select_set(True)
bpy.context.view_layer.objects.active = bas
for nom, typ in (("nessie_couleur", "DIFFUSE"), ("nessie_relief", "NORMAL")):
    nt.nodes.active = imgs[nom][1]
    bpy.ops.object.bake(type=typ, pass_filter={"COLOR"} if typ == "DIFFUSE" else set())
bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = .38
nt.links.new(imgs["nessie_couleur"][1].outputs[0], bs.inputs["Base Color"])
nm = nt.nodes.new("ShaderNodeNormalMap")
nt.links.new(imgs["nessie_relief"][1].outputs[0], nm.inputs["Color"])
nt.links.new(nm.outputs[0], bs.inputs["Normal"])
bpy.data.objects.remove(haut)


# --- Yeux et paupieres ---
def simple(nom, rgb, rough):
    mt = bpy.data.materials.new(nom); mt.use_nodes = True
    b = mt.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rough
    return mt

m_oeil, m_iris, m_pup, m_paup = simple("Oeil", (.05, .045, .03), .08), simple("Iris", (.62, .36, .07), .12), \
    simple("Pupille", (.004, .004, .004), .05), simple("Paupiere", (.030, .044, .038), .85)
pieces = []
for s, c in ((-1, "G"), (1, "D")):
    centre = Vector((s * .178, 6.955, .487))
    regard = Vector((s * .93, .36, .10)).normalized()
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=20, radius=.079, location=centre)
    o = bpy.context.object
    # Anneaux complets autour du pole : iris et pupille restent ronds.
    haut_z = [p.center.z / .079 for p in o.data.polygons]
    for mt in (m_oeil, m_iris, m_pup): o.data.materials.append(mt)
    for p, z in zip(o.data.polygons, haut_z):
        p.material_index = 2 if z > .945 else 1 if z > .76 else 0
    o.rotation_mode = "QUATERNION"; o.rotation_quaternion = regard.to_track_quat("Z", "Y")
    actif(o); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.shade_smooth()
    o["os"] = "tete"; pieces.append(o)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=.089, location=(0, 0, 0))
    p_ = bpy.context.object; actif(p_)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(p_.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -.004], context="VERTS"); bm.to_mesh(p_.data); bm.free()
    p_.location = centre; bpy.ops.object.transform_apply(location=True); bpy.ops.object.shade_smooth()
    p_.data.materials.append(m_paup); p_["os"] = "paupiere_" + c; pieces.append(p_)

# --- Squelette : tous les os pointent vers +Y, donc meme repere au repos ---
OS = [("racine", None, (0, 0, 0)), ("poitrine", "racine", (0, .5, 0))]
cou_y = [1.95, 2.55, 3.15, 3.72, 4.28, 4.83, 5.37, 5.9]
par = "poitrine"
for i, y in enumerate(cou_y):
    OS.append((f"cou{i+1}", par, (0, y, float(np.interp(y, [1.6, 2.3, 3.1, 4.2, 5.3, 6.25], [.03, .1, .16, .22, .28, .34]))))); par = f"cou{i+1}"
OS += [("tete", par, (0, 6.45, .36)), ("machoire", "tete", (0, 6.72, .30)),
       ("paupiere_G", "tete", (-.178, 6.955, .487)), ("paupiere_D", "tete", (.178, 6.955, .487)),
       ("bassin", "racine", (0, -.5, 0))]
q_y = [-2.2, -2.95, -3.7, -4.45, -5.2, -5.95, -6.7]
par = "bassin"
for i, y in enumerate(q_y):
    OS.append((f"queue{i+1}", par, (0, y, 0))); par = f"queue{i+1}"
for s, c in ((-1, "G"), (1, "D")):
    OS += [(f"nag_av_{c}", "poitrine", (s * .78, 1.35, -.32)), (f"nag_av2_{c}", f"nag_av_{c}", (s * 1.95, .95, -.50)),
           (f"nag_ar_{c}", "bassin", (s * .66, -1.78, -.28)), (f"nag_ar2_{c}", f"nag_ar_{c}", (s * 1.6, -2.2, -.42))]
arm = bpy.data.armatures.new("Squelette"); rig = bpy.data.objects.new("Squelette", arm); col.objects.link(rig)
actif(rig); bpy.ops.object.mode_set(mode="EDIT")
for nom, p, tete in OS:
    b = arm.edit_bones.new(nom); b.head = tete; b.tail = Vector(tete) + Vector((0, .3, 0)); b.roll = 0
    if p: b.parent = arm.edit_bones[p]
bpy.ops.object.mode_set(mode="OBJECT")

# --- Poids calcules par position ---
V = np.array([v.co[:] for v in bas.data.vertices])
chaine = ["queue7", "queue6", "queue5", "queue4", "queue3", "queue2", "queue1", "bassin", "racine", "poitrine"] + \
    [f"cou{i}" for i in range(1, 9)] + ["tete"]
fronts = q_y[::-1] + [-.5, .5] + cou_y + [6.45]
larg = [.32] * 6 + [.42, .75, .75, .55] + [.30] * 7 + [.16]
def sm(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
W = {n: np.zeros(len(V)) for n, _, _ in OS}
cumul = [np.ones(len(V))]
for fr, l in zip(fronts, larg):
    cumul.append(sm((V[:, 1] - (fr - l)) / (2 * l)))
for i, nom in enumerate(chaine):
    W[nom] += cumul[i] - (cumul[i + 1] if i + 1 < len(cumul) else 0)
for s, c in ((-1, "G"), (1, "D")):
    px = V[:, 0] * s
    for pre, rx, r2, y0, y1 in (("nag_av", .80, 1.95, -.9, 2.3), ("nag_ar", .64, 1.6, -4.0, -1.0)):
        dans = (V[:, 1] > y0) & (V[:, 1] < y1) & (V[:, 2] < .25)
        a = sm((px - rx) / .50) * dans
        b = sm((px - (r2 - .35)) / .7) * dans
        for n in W: W[n] *= (1 - a)
        W[f"{pre}_{c}"] += a * (1 - b); W[f"{pre}2_{c}"] += a * b
mach = sm((.338 - V[:, 2]) / .03) * sm((V[:, 1] - 6.74) / .16)
W["machoire"] += W["tete"] * mach; W["tete"] *= 1 - mach
tot = sum(W.values())
for n, w in W.items():
    g = bas.vertex_groups.new(name=n)
    for i in np.nonzero(w > .004)[0]:
        g.add([int(i)], float(w[i] / tot[i]), "REPLACE")
for o in pieces:
    g = o.vertex_groups.new(name=o["os"]); g.add(range(len(o.data.vertices)), 1.0, "REPLACE")
bpy.ops.object.select_all(action="DESELECT")
for o in pieces + [bas]: o.select_set(True)
bpy.context.view_layer.objects.active = bas; bpy.ops.object.join()
bas.modifiers.new("Armature", "ARMATURE").object = rig; bas.parent = rig
actif(bas); bpy.ops.object.vertex_group_limit_total(limit=4)

if len(args) > 2:
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.35, .42, .46, 1)
    l = bpy.data.lights.new("s", "SUN"); l.energy = 3.5; lo = bpy.data.objects.new("s", l); col.objects.link(lo)
    lo.rotation_euler = (.7, .3, .4)
    sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.resolution_x, sc.render.resolution_y = 900, 480
    for i, (pos, cib, foc) in enumerate((((-9, 9, 9), (-.8, .4, 0), 34), ((-1.7, 9.1, 1.0), (0, 6.95, .42), 50))):
        c = bpy.data.cameras.new("c"); c.lens = foc; co = bpy.data.objects.new("c", c); col.objects.link(co)
        co.location = pos; co.rotation_euler = (Vector(cib) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.camera = co; sc.render.filepath = args[2].replace(".png", f"_{i}.png"); bpy.ops.render.render(write_still=True)

bpy.ops.object.select_all(action="DESELECT"); rig.select_set(True); bas.select_set(True)
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False,
                          export_tangents=True, export_image_format="AUTO")
print("EXPORT", glb)
