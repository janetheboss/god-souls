"""Creatures built by hand, piece by piece, of scanned stone, brass, wood, mud and straw (tools/scans.py fetches those), for what no painting gets right: machines, wicker, masonry.
  blender -b --factory-startup -P tools/kit_foes.py -- <id ...>     -> tools/_gen/m3d/<id>.glb and its joints in tools/_gen/built/<id>.json (tools/rig_marks.json); then tools/rig3d.py <id>
One unit is about a man's half height; z up, it looks towards -y, its right hand at -x. Colour and shade are baked into one picture.
"""
import bpy, bmesh, math, os, sys, random, json
from mathutils import Vector, Matrix, noise
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
src = open(os.path.join(HERE, "kit.py"), encoding="utf8").read(); ns = {"__file__": os.path.join(HERE, "kit.py"), "__name__": "kit"}; exec(compile(src[:src.index("\nALL = {")], "kit.py", "exec"), ns)
Part = ns["Part"]; wheel_of = ns["wheel_of"]; cog_ = ns["cog_"]
OUT = os.environ.get("M3D_DIR") or os.path.join(ROOT, "tools", "_gen", "m3d"); MARKS = os.path.join(ROOT, "tools", "_gen", "built"); RAW = [os.path.join(ROOT, "tools", "_gen", "scans")] + os.environ.get("RAW_MORE", "").split(";")
SIZE = 1280
R = random.Random(1)

def scan(n):
    for d in RAW:
        p = os.path.join(d, n, "Diffuse.jpg")
        if os.path.exists(p): return p
    raise SystemExit("no scan " + n)

def stuff(name, col, pic=None, scale=1.0, lean=.5):
    """a scanned surface laid on from all sides, drawn towards a colour; without a picture the colour alone"""
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 1.0; b.inputs["Specular IOR Level"].default_value = 0.0
    if pic is None: b.inputs["Base Color"].default_value = (*col, 1); return m
    c = t.nodes.new("ShaderNodeTexCoord"); mp = t.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale,) * 3; im = t.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(scan(pic), check_existing=True); im.projection = "BOX"; im.projection_blend = .25
    hs = t.nodes.new("ShaderNodeHueSaturation"); hs.inputs["Saturation"].default_value = 1 - lean; mul = t.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs["Factor"].default_value = 1.0; mul.inputs[7].default_value = (*col, 1)
    t.links.new(c.outputs["Object"], mp.inputs["Vector"]); t.links.new(mp.outputs["Vector"], im.inputs["Vector"]); t.links.new(im.outputs["Color"], hs.inputs["Color"]); t.links.new(hs.outputs["Color"], mul.inputs[6]); t.links.new(mul.outputs[2], b.inputs["Base Color"]); return m

def remesh(p, size, smooth=3):
    """lumps grown into one body"""
    me = bpy.data.meshes.new("r"); p.bm.to_mesh(me); ob = bpy.data.objects.new("r", me); bpy.context.collection.objects.link(ob); q = ob.modifiers.new("r", "REMESH"); q.mode = "VOXEL"; q.voxel_size = size; s = ob.modifiers.new("s", "SMOOTH"); s.iterations = smooth; s.factor = .5
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob); p.bm = bmesh.new(); p.bm.from_mesh(out); return p

def finish(name, parts, marks, budget=26000, smooth=35):
    """parts: [(Part, material)]; marks: {joint: (x, y, z) in our own units}, or a beast's whole entry with points for chains"""
    obs = []
    for i, (p, m) in enumerate(parts):
        me = bpy.data.meshes.new(f"{name}{i}"); bmesh.ops.recalc_face_normals(p.bm, faces=p.bm.faces); p.bm.to_mesh(me); me.materials.append(m); ob = bpy.data.objects.new(f"{name}{i}", me); bpy.context.collection.objects.link(ob); obs.append(ob)
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); ob = obs[0]; ob.name = name
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode="OBJECT"); n = len(ob.data.polygons)
    if n > budget: d = ob.modifiers.new("d", "DECIMATE"); d.ratio = budget / n; bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002); bpy.ops.object.mode_set(mode="OBJECT"); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(smooth))
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 12; sc.render.bake.margin = 6; sc.render.threads_mode = "FIXED"; sc.render.threads = int(os.environ.get("THREADS", 4)); pics = {}
    sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = .35
    for kind in ("DIFFUSE", "AO"):
        im = bpy.data.images.new(kind, SIZE, SIZE); pics[kind] = im
        for s in ob.material_slots: t = s.material.node_tree; q = t.nodes.get("bake") or t.nodes.new("ShaderNodeTexImage"); q.name = "bake"; q.image = im; t.nodes.active = q; q.select = True
        if kind == "DIFFUSE": bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"})
        else: bpy.ops.object.bake(type="AO")
    a = np.empty(SIZE * SIZE * 4, np.float32); pics["DIFFUSE"].pixels.foreach_get(a); o = np.empty(SIZE * SIZE * 4, np.float32); pics["AO"].pixels.foreach_get(o); a = a.reshape(-1, 4); o = o.reshape(-1, 4); a[:, :3] *= (.28 + .72 * o[:, :1] ** 1.3); a[:, 3] = 1
    done = bpy.data.images.new("skin", SIZE, SIZE); done.pixels.foreach_set(a.ravel()); done.pack()
    m = bpy.data.materials.new("skin"); m.use_nodes = True; t = m.node_tree; q = t.nodes.new("ShaderNodeTexImage"); q.image = done; t.links.new(q.outputs["Color"], t.nodes["Principled BSDF"].inputs["Base Color"]); ob.data.materials.clear(); ob.data.materials.append(m)
    V = np.array([v.co for v in ob.data.vertices]); lo, hi = V.min(0), V.max(0); f = lambda p: [round(float((p[0] - lo[0]) / (hi[0] - lo[0])), 4), round(float((hi[2] - p[2]) / (hi[2] - lo[2])), 4), round(float((hi[1] - p[1]) / (hi[1] - lo[1])), 4)]
    row = {k: (v if not isinstance(v, tuple) else f(v) + ([1] if "chains" not in marks else [])) for k, v in marks.items() if k != "chains"}
    if "chains" in marks: row["chains"] = {k: [f(p) for p in v] for k, v in marks["chains"].items()}
    os.makedirs(MARKS, exist_ok=True); json.dump({name: row}, open(os.path.join(MARKS, name + ".json"), "w"))
    for o in list(bpy.data.objects):
        if o is not ob: bpy.data.objects.remove(o)
    ob.select_set(True); bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, export_image_format="AUTO", export_normals=True, export_materials="EXPORT"); print("BUILT", name, len(ob.data.polygons))

def man(hips, neck, head, top, sh, el, wr, fi, hp, kn, an, to):
    d = {"hips": hips, "neck": neck, "head": head, "top": top}
    for s, k in (("R", -1), ("L", 1)):
        for n, p in (("shoulder", sh), ("elbow", el), ("wrist", wr), ("fingers", fi), ("hip", hp), ("knee", kn), ("ankle", an), ("toe", to)): d[n + s] = (k * p[0], p[1], p[2])
    return d
lim = lambda a, b, f: tuple(Vector(a).lerp(Vector(b), f))

def along(p, a, b, size, taper=1.0, twist=0.0):
    """a block whose long side runs from a to b"""
    a = Vector(a); b = Vector(b); d = b - a; q = d.to_track_quat("Z", "Y").to_matrix().to_4x4(); v = bmesh.ops.create_cube(p.bm, size=1.0)["verts"]
    for k in v:
        if k.co.z > 0: k.co.x *= taper; k.co.y *= taper
    return p._add(v, Matrix.Translation((a + b) / 2) @ q @ Matrix.Rotation(twist, 4, "Z") @ Matrix.Diagonal((size[0], size[1], d.length, 1)))

# --- What Guards the Steps: squared blocks, one on the other, a temple's roof for a crown -----------------------------
def step_colossus():
    s = Part(); d = Part(); g = Part(); J = man((0, 0, 1.0), (0, 0, 1.68), (0, -.02, 1.78), (0, 0, 2.32), (.52, 0, 1.56), (.72, 0, 1.12), (.8, -.06, .74), (.83, -.1, .46), (.2, 0, .96), (.25, -.02, .52), (.27, .02, .1), (.28, -.28, .03))
    s.box((0, 0, .98), (.62, .4, .24)); s.box((0, .01, 1.19), (.5, .36, .17)); s.box((0, 0, 1.45), (.92, .5, .36), taper=1.06); s.box((0, -.02, 1.66), (.34, .32, .1))
    s.box((0, -.02, 1.88), (.38, .38, .34)); s.box((0, -.23, 1.97), (.4, .08, .09)); s.box((.02, -.24, 1.86), (.08, .1, .16)); s.box((0, -.22, 1.76), (.26, .06, .05)); d.box((-.09, -.205, 1.91), (.1, .03, .05)); d.box((.1, -.205, 1.91), (.1, .03, .05))
    for k, (w, h) in enumerate(((.56, .06), (.44, .06), (.3, .07), (.14, .1))): s.box((0, -.02, 2.08 + k * .065), (w, w, h), taper=.82)
    for x in (-1, 1):
        sh, el, wr, fi = J["shoulderL"], J["elbowL"], J["wristL"], J["fingersL"]; f = lambda p: (p[0] * x, p[1], p[2])
        s.box(f((.58, 0, 1.58)), (.36, .46, .32), (0, x * .12, 0)); s.box(f((.58, 0, 1.77)), (.42, .5, .06), (0, x * .12, 0)); along(s, f(lim(sh, el, .28)), f(lim(sh, el, .9)), (.25, .28)); along(s, f(lim(el, wr, .06)), f(lim(el, wr, .96)), (.3, .32), 1.12); along(s, f(lim(el, wr, .55)), f(lim(el, wr, .75)), (.38, .4))
        s.box(f(lim(wr, fi, .42)), (.3, .32, .24), (0, x * .08, 0))
        for k in range(3): s.box(f((fi[0] - .09 + k * .09, fi[1] - .06, fi[2] + .02)), (.08, .17, .16))
        s.box(f((fi[0] - .17, fi[1] - .08, fi[2] + .14)), (.08, .12, .18))
        hp, kn, an = J["hipL"], J["kneeL"], J["ankleL"]; along(s, f(lim(hp, kn, .05)), f(lim(hp, kn, .92)), (.3, .34), .94); s.box(f((kn[0], -.1, kn[2])), (.24, .2, .2)); along(s, f(lim(kn, an, .1)), f(lim(kn, an, .96)), (.3, .32), 1.12); s.box(f((.28, -.06, .08)), (.36, .52, .16)); s.box(f((.28, -.3, .05)), (.3, .14, .1))
        for k in range(4): d.box(f((.16 + .1 * k, -.256, 1.5)), (.05, .02, .2))      # what was carved into them
        for k in range(3): d.box(f((.25, -.18, .78 - k * .08)), (.18, .02, .03))
    for k in range(5): d.box((-.2 + k * .1, -.256, 1.32), (.06, .02, .05))
    s.worn(.022, .012, .07, 5, .05)
    for v in s.bm.verts:      # half of the face is gone
        if v.co.z > 1.72 and v.co.z < 2.08 and v.co.x > .06 and v.co.y < -.1: v.co.y += .09 + .05 * noise.noise(v.co * 9); v.co.z += .02 * noise.noise(v.co * 7)
    for k in range(13):      # ivy
        a = R.uniform(0, math.tau); q = Vector((math.cos(a) * .47, math.sin(a) * .27, R.uniform(1.5, 1.72))); q = Vector((max(min(q.x, .5), -.5), -.27 if q.y < 0 else .27, q.z)); pts = [q.copy()]
        for j in range(R.randint(5, 9)): q = q + Vector((R.uniform(-.05, .05), R.uniform(-.008, .004) * (1 if q.y < 0 else -1), -R.uniform(.05, .09))); pts.append(q.copy())
        g.tube(pts, .009, 4)
        for p in pts:
            for _ in range(3): c = p + Vector((R.uniform(-.045, .045), -.012 if q.y < 0 else .012, R.uniform(-.04, .04))); g.ball(tuple(c), R.uniform(.022, .036), 1, (1, .35, 1.1))
    for _ in range(46): x = R.uniform(-.7, .7); g.ball((x, R.uniform(-.18, .2), 1.8 if abs(x) > .42 else (2.1 if abs(x) < .25 else 1.64)), R.uniform(.03, .06), 1, (1.2, 1.2, .35))
    finish("step_colossus", [(s, stuff("stone", (1.25, 1.12, .92), "mossy_sandstone", .8, .35)), (d, stuff("cut", (.35, .3, .24), "mossy_sandstone", 1.2, .4)), (g, stuff("ivy", (1.1, 1.6, .5), "mud_forest", 1.5, .5))], J)

# --- the Smith Under the Mountain: pillars of basalt, and what they keep in -----------------------------------------------
def bundle(p, a, b, r, wide, n, jag=.12, hot=None):
    """six-sided pillars side by side from a to b"""
    a = Vector(a); b = Vector(b); d = b - a; q = d.to_track_quat("Z", "Y").to_matrix(); spots = [(0, 0)] + [(math.cos(math.tau * k / 6) * 1.76, math.sin(math.tau * k / 6) * 1.76) for k in range(6)] + [(math.cos(math.tau * (k + .5) / 6) * 3.05, math.sin(math.tau * (k + .5) / 6) * 3.05) for k in range(6)] + [(math.cos(math.tau * k / 6) * 3.5, math.sin(math.tau * k / 6) * 3.5) for k in range(6)]
    for x, y in spots[:n]:
        lo, hi = R.uniform(-jag, jag) * .6, R.uniform(-jag, jag); s = R.uniform(.93, 1.0) * r; c = a + q @ Vector((x * r * wide, y * r, lo)); p.lathe([(s, 0), (s, d.length + hi - lo), (s * .84, d.length + hi - lo + r * .1)], 6, tuple(c), q, math.pi / 6)
def mountain_smith():
    b = Part(); h = Part(); l = Part(); i = Part(); J = man((0, 0, .98), (0, -.06, 1.68), (0, -.14, 1.78), (0, -.1, 2.3), (.5, 0, 1.54), (.72, .0, 1.1), (.82, -.08, .74), (.86, -.14, .44), (.2, 0, .94), (.24, -.04, .5), (.26, .02, .1), (.27, -.26, .03))
    bundle(b, (0, 0, .92), (0, 0, 1.2), .1, 1.5, 13, .05); bundle(b, (0, .03, 1.16), (0, .03, 1.62), .125, 1.6, 19, .1)
    for x in (-1, 1):      # they stand up out of his shoulders and back
        for k in range(7): a = R.uniform(.42, .66); b.lathe([(.075, 0), (.075, 1), (.06, 1.02)], 6, (x * a, R.uniform(.02, .24), 1.5), (Matrix.Rotation(x * R.uniform(.1, .5), 3, "Y") @ Matrix.Rotation(-R.uniform(0, .25), 3, "X") @ Matrix.Diagonal((1, 1, R.uniform(.2, .5)))), R.random())
    for k in range(5): b.lathe([(.08, 0), (.08, 1), (.065, 1.02)], 6, (R.uniform(-.3, .3), .24, 1.45), Matrix.Rotation(-R.uniform(.15, .4), 3, "X") @ Matrix.Diagonal((1, 1, R.uniform(.3, .55))), R.random())
    b.box((0, -.14, 1.98), (.36, .38, .4), (.08, 0, 0)); b.box((0, -.36, 2.06), (.44, .12, .1), (.35, 0, 0)); b.box((0, -.38, 1.95), (.1, .13, .15)); b.box((0, -.02, 2.17), (.36, .32, .12)); h.ball((-.1, -.335, 1.985), .032, 2); h.ball((.1, -.335, 1.985), .032, 2)
    for k in range(6): b.lathe([(.05, 0), (.05, 1), (.04, 1.03)], 6, (-.15 + k * .06, .0 + R.uniform(-.06, .08), 2.16), Matrix.Rotation(R.uniform(-.2, .2), 3, "Y") @ Matrix.Diagonal((1, 1, R.uniform(.1, .24))), R.random())
    for k in range(19): x = -.18 + .02 * k; t = .56 * (1 - abs(x) / .25) + .1; i2 = Vector((x * 1.15, -.35 - R.uniform(0, .05), 1.87)); b.spike(tuple(i2), (x * .8, -.44 - R.uniform(0, .05), 1.87 - t), .042, 6, .02, .1, 4)
    for x in (-1, 1):
        f = lambda p: (p[0] * x, p[1], p[2]); sh, el, wr, fi = J["shoulderL"], J["elbowL"], J["wristL"], J["fingersL"]; bundle(b, f(lim(sh, el, .02)), f(lim(sh, el, .96)), .09, 1, 7, .06); bundle(b, f(lim(el, wr, 0)), f(lim(el, wr, .98)), .1 if x > 0 else .115, 1, 7, .06); b.ball(f(el), .12, 2)
        big = 1.0 if x > 0 else 1.55; b.ball(f(lim(wr, fi, .5)), .17 * big, 2, (1, 1, .95))
        for k in range(4): b.box(f((fi[0] - .1 * big + k * .067 * big, fi[1] - .1 * big, fi[2] + .05)), (.06 * big, .15 * big, .13 * big), (.2, 0, 0))
        hp, kn, an = J["hipL"], J["kneeL"], J["ankleL"]; bundle(b, f(hp), f(kn), .095, 1, 7, .05); bundle(b, f(kn), f(an), .1, 1, 7, .04); b.ball(f((kn[0], -.08, kn[2])), .13, 2); b.box(f((.27, -.08, .08)), (.3, .46, .16), taper=.85)
    b.worn(.01, .012, .09, 6, .03)
    for k in range(9): x = -.32 + k * .08; l.box((x, -.27 - .02 * math.cos(x * 5), .95), (.083, .03, .78 - abs(x) * .35), (-.05, 0, R.uniform(-.03, .03)))
    l.box((0, -.28, 1.31), (.66, .05, .09)); l.tube([(-.3, -.27, 1.34), (-.26, -.2, 1.62), (-.18, .0, 1.72)], .03, 5); l.tube([(.3, -.27, 1.34), (.26, -.2, 1.62), (.18, .0, 1.72)], .03, 5); l.worn(.006, .012, .08, 7, .02)
    for k in range(9): i.ball((-.3 + k * .075, -.31, 1.31), .017, 1)
    i.tube([(-.46, -.26, .66), (-.36, -.31, 1.24)], .02, 6); i.box((-.47, -.27, .66), (.2, .12, .13), (0, .18, 0)); h.ball((0, .0, 1.42), .36, 2, (1.1, .62, .8)); h.ball((0, 0, 1.08), .24, 2, (1, .7, .7))
    for x in (-1, 1): h.tube([(x * J["elbowL"][0], 0, 1.16), (x * J["elbowL"][0], 0, 1.04)], .09, 8)
    finish("mountain_smith", [(b, stuff("basalt", (2.5, 2.2, 2.1), "dark_rock_02", 1.1, .6)), (h, stuff("fire", (1.0, .2, .02))), (l, stuff("hide", (.5, .3, .18), "brown_mud_dry", 1.3, .4)), (i, stuff("iron", (.55, .5, .48), "rusty_metal_04", 1.0, .6))], J)

# --- the Peat Hulk: a heap that got up ------------------------------------------------------------------------------------
def peat_hulk():
    m = Part(); w = Part(); o = Part(); g = Part(); e = Part(); J = man((0, 0, .72), (0, -.12, 1.3), (0, -.24, 1.34), (0, -.24, 1.56), (.5, -.04, 1.26), (.78, -.08, .84), (.86, -.22, .46), (.88, -.3, .2), (.24, 0, .66), (.3, -.06, .36), (.32, 0, .1), (.33, -.24, .03))
    for c, r in (((0, .02, .82), .42), ((0, .06, 1.1), .5), ((-.3, .1, 1.24), .32), ((.3, .1, 1.24), .32), ((0, .2, 1.3), .36), ((0, -.24, 1.38), .17)): m.ball(c, r, 2)
    for x in (-1, 1):
        f = lambda p: (p[0] * x, p[1], p[2])
        for a, b_, r0, r1 in (("shoulderL", "elbowL", .24, .17), ("elbowL", "wristL", .18, .2), ("wristL", "fingersL", .2, .2), ("hipL", "kneeL", .24, .2), ("kneeL", "ankleL", .2, .22), ("ankleL", "toeL", .18, .14)):
            for k in range(5): m.ball(f(lim(J[a], J[b_], k / 4)), r0 + (r1 - r0) * k / 4, 1)
        for k in range(3): m.ball(f((.8 + k * .08, -.34, .14)), .07, 1)
    for _ in range(26): a = R.uniform(0, math.tau); z = R.uniform(.7, 1.4); m.ball((math.cos(a) * .46, .06 + math.sin(a) * .42, z), R.uniform(.06, .14), 1)
    remesh(m, .032, 2)
    for v in m.bm.verts: n = noise.noise(v.co * 5) * .05 + noise.noise(v.co * 13) * .022; v.co += v.normal * n; v.co.z -= max(noise.noise(Vector((v.co.x * 14, v.co.y * 14, v.co.z * 2))), 0) * .05
    for _ in range(26):      # roots that hang out of it
        a = R.uniform(0, math.tau); q = Vector((math.cos(a) * .48, .06 + math.sin(a) * .44, R.uniform(.7, 1.3))); pts = [q.copy()]
        for j in range(6): q = q + Vector((math.cos(a) * .03 * (3 - j) + R.uniform(-.03, .03), math.sin(a) * .03 * (3 - j) + R.uniform(-.03, .03), -.05 - .01 * j)); pts.append(q.copy())
        w.tube(pts, [.016 * (1 - j / 7) + .004 for j in range(7)], 5)
    w.box((.3, .3, 1.5), (.13, .035, .8), (-.35, .3, .2)); w.box((-.18, .36, 1.44), (.12, .035, .6), (-.5, -.25, 0)); w.tube([(-.42, .1, 1.3), (-.66, .22, 1.96)], .024, 6); wheel_of(w, (.02, .46, 1.16), .36, Matrix.Rotation(.35, 3, "X") @ Matrix.Rotation(.3, 3, "Y"), 8, .034); w.worn(.004, .008, .08, 8, .02)
    o.ball((.34, -.3, 1.16), .085, 2, (1, .9, 1)); o.ball((.34, -.35, 1.1), .05, 2, (1, 1, .8)); o.tube([(-.3, -.4, 1.0), (-.12, -.42, .92)], .024, 6); o.ball((-.3, -.4, 1.0), .035, 1); o.ball((-.12, -.42, .92), .035, 1)
    for k in range(4): o.tube([(-.4 + k * .07, -.3, .78), (-.37 + k * .07, -.43, .74), (-.36 + k * .07, -.38, .62)], .013, 5)
    i = Part(); i.box((-.7, .245, 2.05), (.17, .03, .24), (-.15, -.33, 0)); i.worn(.004, .004, .06, 8, .01)
    for _ in range(120):      # grass on its back
        a = R.uniform(0, math.tau); d = math.sqrt(R.random()) * .5; x, y = math.cos(a) * d, .12 + math.sin(a) * d * .7; z = 1.52 - d * d * .7; l = R.uniform(.1, .26); t = Vector((x + R.uniform(-.12, .12), y + R.uniform(-.1, .1), z + l)); q = Vector((x, y, z - .06)); s = Vector((math.cos(a + 1.6), math.sin(a + 1.6), 0)) * .011
        vs = [g.bm.verts.new(q - s), g.bm.verts.new(q + s), g.bm.verts.new(t)]; g.bm.faces.new(vs); g.bm.faces.new([g.bm.verts.new(v.co) for v in reversed(vs)])
    for x in (-.06, .065): e.ball((x, -.385, 1.43), .021, 2)
    finish("peat_hulk", [(m, stuff("peat", (.62, .5, .4), "brown_mud_03", .9, .3)), (w, stuff("wood", (.62, .46, .33), "old_wood_floor", 1.6, .3)), (o, stuff("bone", (.72, .64, .48))), (i, stuff("iron", (.5, .4, .34), "rusty_metal_04", 1.2, .3)), (g, stuff("grass", (.42, .46, .16))), (e, stuff("eye", (1.0, .6, .05)))], J)

# --- the Wicker Man: rods round rods, and a fire inside -------------------------------------------------------------------
def wicker(p, a, b, r0, r1, n=14, rows=7, loose=.06):
    a = Vector(a); b = Vector(b); d = b - a; q = d.to_track_quat("Z", "Y").to_matrix(); belly = lambda t: (r0 + (r1 - r0) * t) * (1 + .12 * math.sin(math.pi * t)); L = d.length
    for k in range(n):
        u = math.tau * k / n; o = R.uniform(.1, .5) * (1 if k % 2 else -1); p.tube([a + q @ Vector((math.cos(u + o * t) * belly(t), math.sin(u + o * t) * belly(t), L * t)) for t in [-.03 - R.uniform(0, loose) / L, .2, .45, .7, 1.02 + R.uniform(0, loose) / L]], [.011, .013, .013, .012, .007], 4)
    for j in range(rows):
        t = (j + .5) / rows; r = belly(t); p.tube([a + q @ Vector((math.cos(u) * (r + (.011 if (m + j) % 2 else -.007)), math.sin(u) * (r + (.011 if (m + j) % 2 else -.007)), L * t + R.uniform(-.008, .008))) for m, u in enumerate([math.tau * k / 16 for k in range(17)])], .0105, 4)
def reed_wicker():
    s = Part(); t = Part(); h = Part(); c = Part(); J = man((0, 0, 1.02), (0, 0, 1.6), (0, -.02, 1.66), (0, 0, 2.04), (.3, 0, 1.52), (.52, 0, 1.2), (.72, -.04, .9), (.82, -.06, .74), (.14, 0, .98), (.18, -.02, .54), (.2, .02, .1), (.21, -.18, .03))
    wicker(s, (0, 0, .94), (0, 0, 1.2), .2, .17, 20, 5); wicker(s, (0, 0, 1.16), (0, 0, 1.58), .18, .27, 24, 8); wicker(s, (0, 0, 1.56), (0, -.01, 1.68), .09, .09, 10, 3); wicker(s, (0, -.02, 1.68), (0, -.02, 1.98), .13, .1, 18, 7); h.ball((0, 0, 1.36), .17, 2, (1, .8, 1.15)); h.ball((0, -.02, 1.83), .088, 2)
    for x in (-.05, .05): c.ball((x, -.135, 1.85), .032, 2, (1, .6, 1.2)); h.ball((x, -.15, 1.85), .014, 1)
    for x in (-1, 1):
        f = lambda p: (p[0] * x, p[1], p[2])
        for a, b, r0, r1, n, rows in (("shoulderL", "elbowL", .085, .065, 12, 6), ("elbowL", "wristL", .065, .055, 11, 6), ("hipL", "kneeL", .11, .08, 13, 7), ("kneeL", "ankleL", .08, .065, 12, 7)): wicker(s, f(J[a]), f(J[b]), r0, r1, n, rows)
        for k in range(5): d = Vector((.09, (k - 2) * .035 - .02, -.13 - .02 * (k % 2))); w = Vector(f(J["wristL"])); s.tube([w, w + Vector((d.x * x * .5, d.y * .7, d.z * .5)), w + Vector((d.x * x, d.y - .03, d.z * 1.35))], [.016, .013, .004], 5)
        wicker(s, f((.2, .06, .05)), f((.21, -.2, .045)), .06, .045, 9, 4); t.ball(f(J["shoulderL"]), .06, 1)
        for name, z, r, n, L in (("shoulderL", 0, .11, 34, .2), ("wristL", .02, .07, 22, .13), ("ankleL", .05, .08, 24, .13), ("kneeL", 0, .09, 16, .1)):      # straw where it was tied
            o = Vector(f(J[name])) + Vector((0, 0, z))
            for _ in range(n): u = R.uniform(0, math.tau); e = Vector((math.cos(u), math.sin(u), R.uniform(-1.3, .25))) * L * R.uniform(.6, 1.1); t.tube([o + Vector((math.cos(u), math.sin(u), 0)) * r * .6, o + Vector((math.cos(u), math.sin(u), 0)) * r * .6 + e * .6, o + Vector((math.cos(u), math.sin(u), 0)) * r * .6 + e + Vector((0, 0, -.03))], [.006, .005, .002], 3)
            s.tube([o + Vector((math.cos(u), math.sin(u), 0)) * r for u in [math.tau * k / 12 for k in range(13)]], .014, 5)
    for _ in range(54): u = R.uniform(0, math.tau); t.tube([(math.cos(u) * .2, math.sin(u) * .17, 1.02), (math.cos(u) * .29, math.sin(u) * .25, .86), (math.cos(u) * .31, math.sin(u) * .27, .68 + R.uniform(-.06, .06))], [.007, .006, .002], 3)
    for k in range(30): u = R.uniform(0, math.tau); t.tube([(math.cos(u) * .09, -.02 + math.sin(u) * .09, 1.95), (math.cos(u) * .14, -.02 + math.sin(u) * .13, 2.03), (math.cos(u) * .2, -.02 + math.sin(u) * .18, 2.05 + R.uniform(-.06, .1))], [.008, .006, .002], 3)
    for k in range(5): a = R.uniform(-1, 1); cl = ns["cloth"](c, (a * .2 - .05, -.24 + abs(a) * .05, 1.5 - k * .09), (a * .2 + .07, -.25 + abs(a) * .05, 1.49 - k * .09), .22, 3, 4, .5, .02) if k < 3 else None
    finish("reed_wicker", [(s, stuff("rods", (.95, .68, .42), "old_wood_floor", 2.2, .3)), (t, stuff("straw", (.78, .62, .3))), (h, stuff("ember", (1.0, .3, .03))), (c, stuff("rag", (.09, .07, .06)))], J, 30000)

# --- the Spring Spider: a watch on eight legs -----------------------------------------------------------------------------
def spring_spider():
    b = Part(); i = Part(); f = Part(); k_ = Part(); e = Part(); tilt = Matrix.Rotation(.42, 3, "X"); c = Vector((0, .1, .62)); at = lambda x, y, z: tuple(c + tilt @ Vector((x, y, z)))
    b.lathe([(.05, -.24), (.24, -.22), (.4, -.13), (.45, -.02), (.45, .07), (.42, .1), (.38, .1), (.38, .075)], 36, tuple(c), tilt); f.lathe([(.01, .074), (.375, .074), (.375, .08)], 36, tuple(c), tilt)
    for h in range(12): a = math.tau * h / 12; long = .07 if h % 3 == 0 else .04; v = bmesh.ops.create_cube(k_.bm, size=1.0)["verts"]; k_._add(v, Matrix.Translation(Vector(at(math.sin(a) * .31, math.cos(a) * .31, .084))) @ tilt.to_4x4() @ Matrix.Rotation(-a, 4, "Z") @ Matrix.Diagonal((.02 if h % 3 == 0 else .012, long, .008, 1)))
    for a, l, w in ((.9, .25, .018), (2.7, .17, .026)): v = bmesh.ops.create_cube(k_.bm, size=1.0)["verts"]; k_._add(v, Matrix.Translation(Vector(at(math.sin(a) * l * .42, math.cos(a) * l * .42, .094))) @ tilt.to_4x4() @ Matrix.Rotation(-a, 4, "Z") @ Matrix.Diagonal((w, l, .008, 1)))
    b.lathe([(.03, .08), (.03, .11), (.01, .115)], 12, tuple(c), tilt)
    for h in range(18): a = math.tau * h / 18; b.ball(at(math.cos(a) * .452, math.sin(a) * .452, .03), .016, 1)
    i.tube([at(0, .4, .02), at(0, .56, .1)], .035, 8); i.tube([at(math.cos(a) * .1, .66 + math.sin(a) * .09, .14) for a in [math.tau * h / 14 for h in range(15)]], .022, 6)      # its key
    for h in (-1, 1): cog_(b, at(h * .24, -.12, -.2), .13, 12, .03, 4, m=tilt.to_4x4())
    b.box((0, -.42, .52), (.24, .2, .17), (.2, 0, 0)); b.lathe([(.07, 0), (.075, .05), (.06, .07)], 14, (-.06, -.52, .55), Matrix.Rotation(1.75, 3, "X")); b.lathe([(.05, 0), (.055, .05), (.045, .07)], 14, (.07, -.52, .55), Matrix.Rotation(1.75, 3, "X")); e.ball((-.06, -.58, .56), .045, 2, (1, .5, 1)); e.ball((.07, -.57, .56), .033, 2, (1, .5, 1))
    for x in (-1, 1): i.tube([(x * .08, -.5, .46), (x * .15, -.64, .4), (x * .06, -.74, .34)], [.028, .024, .004], 6)
    ch = {"body": [(0, .3, .6), (0, -.05, .6), (0, -.36, .56)], "head": [(0, -.36, .56), (0, -.72, .44)]}; n = 0
    for x in (-1, 1):
        for q in range(4):
            a = [-.95, -.32, .3, .9][q]; d = Vector((x * math.cos(a), math.sin(a), 0)); root = Vector((x * .3 * math.cos(a), .06 + math.sin(a) * .32, .5)); kn = root + d * .42 + Vector((0, 0, .36)); an = root + d * .78 + Vector((0, 0, -.1)); ft = root + d * .98; ft.z = 0
            i.tube([root, kn], [.036, .028], 7); i.tube([kn, an], [.028, .022], 7); i.tube([an, ft], [.022, .004], 6); b.ball(tuple(root), .055, 2); b.ball(tuple(kn), .045, 2); b.ball(tuple(an), .034, 2)
            u = (kn - root); w = u.normalized().cross(Vector((0, 0, 1))).normalized(); vv = u.normalized().cross(w)      # a coil round each thigh
            i.tube([root + u * (.15 + .6 * m / 40) + (w * math.cos(m * .95) + vv * math.sin(m * .95)) * .05 for m in range(41)], .008, 4)
            pair = "00" if (q + (x > 0)) % 2 == 0 else "50"; ch[f"leg{pair}_{'R' if x < 0 else 'L'}{q}{'f' if q < 2 else 'b'}"] = [tuple(root), tuple(kn), tuple(an), tuple(ft)]
    finish("spring_spider", [(b, stuff("brass", (1.15, .8, .42), "rusty_metal_04", 1.3, .55)), (i, stuff("iron", (.5, .47, .46), "metal_plate", 1.6, .6)), (f, stuff("enamel", (.82, .78, .66))), (k_, stuff("black", (.03, .025, .02))), (e, stuff("eye", (1.0, .1, .03)))], {"kind": "bug", "root": (0, .1, .6), "chains": ch}, 24000)

# --- the Gravemaker: what was left on the field, in the shape of a man --------------------------------------------------------
def shield(face, iron, c, r, look, kind=0):
    """round or long, its face towards `look`, a boss and an iron rim"""
    q = Vector(look).normalized().to_track_quat("Z", "Y").to_matrix(); c = Vector(c); spin = Matrix.Rotation(R.uniform(-.5, .5), 3, "Z"); q = q @ spin
    if kind == 0:
        face.lathe([(r, -.02), (r, .012), (r * .6, .04), (.01, .055)], 20, tuple(c), q); iron.tube([c + q @ Vector((math.cos(a) * r, math.sin(a) * r, .004)) for a in [math.tau * k / 24 for k in range(25)]], .017, 5); iron.lathe([(r * .26, .03), (r * .24, .07), (r * .12, .1), (.005, .11)], 12, tuple(c), q)
        for k in range(8): a = math.tau * k / 8; iron.ball(tuple(c + q @ Vector((math.cos(a) * r * .8, math.sin(a) * r * .8, .03))), .012, 1)
    else:
        w, h = r * .8, r * 1.35; rim = [(-w, h * .7), (0, h * .8), (w, h * .7), (w * .95, 0), (w * .5, -h * .65), (0, -h), (-w * .5, -h * .65), (-w * .95, 0)]; mid = face.bm.verts.new(c + q @ Vector((0, 0, .07))); vs = [face.bm.verts.new(c + q @ Vector((x, y, 0))) for x, y in rim]; low = [face.bm.verts.new(c + q @ Vector((x, y, -.03))) for x, y in rim]
        for k in range(8): face.bm.faces.new((vs[k], vs[(k + 1) % 8], mid)); face.bm.faces.new((vs[(k + 1) % 8], vs[k], low[k], low[(k + 1) % 8]))
        iron.tube([c + q @ Vector((x, y, 0)) for x, y in rim + rim[:1]], .015, 5); iron.tube([c + q @ Vector((0, h * .8, .01)), c + q @ Vector((0, 0, .08)), c + q @ Vector((0, -h, .01))], .012, 4)
def helm(iron, c, r, look):
    q = Vector(look).normalized().to_track_quat("Z", "Y").to_matrix(); iron.lathe([(r, -r * .9), (r * 1.02, 0), (r * .85, r * .6), (r * .4, r * .95), (.01, r * 1.08)], 14, tuple(c), q); iron.lathe([(r * 1.35, -r * .25), (r * 1.3, -r * .2), (r, -r * .12)], 14, tuple(c), q)
def gravemaker():
    w = Part(); i = Part(); a_ = Part(); b_ = Part(); c_ = Part(); h = Part(); o = Part(); J = man((0, 0, .98), (0, -.04, 1.62), (0, -.1, 1.72), (0, -.02, 2.08), (.54, 0, 1.54), (.76, 0, 1.1), (.84, -.06, .72), (.88, -.1, .42), (.22, 0, .94), (.27, -.02, .5), (.29, .02, .1), (.3, -.28, .03))
    for x in (-.16, 0, .16): along(w, (x, .02, .84), (x * 1.5, .04, 1.62), (.14, .16))
    for z, l in ((.92, .62), (1.24, .8), (1.56, 1.16)): along(w, (-l / 2, .03, z), (l / 2, .03, z), (.13, .15))
    faces = (a_, b_, c_); spots = [((0, -.24, 1.36), .25, (0, -1, .12), 0), ((-.27, -.2, 1.16), .2, (-.45, -1, 0), 0), ((.27, -.2, 1.18), .21, (.4, -1, .1), 1), ((-.28, -.19, 1.5), .2, (-.4, -1, .3), 1), ((.27, -.19, 1.52), .19, (.5, -1, .3), 0), ((0, -.2, 1.02), .17, (0, -1, -.15), 1), ((0, .22, 1.4), .28, (0, 1, .1), 0), ((-.28, .2, 1.2), .2, (-.5, 1, 0), 1), ((.28, .2, 1.2), .2, (.5, 1, 0), 0), ((-.4, 0, 1.2), .19, (-1, 0, .1), 0), ((.4, 0, 1.2), .19, (1, 0, .1), 1), ((-.26, .2, 1.58), .19, (-.3, 1, .4), 0), ((.28, .2, 1.58), .2, (.4, 1, .4), 1)]
    for k, (c, r, look, kind) in enumerate(spots): shield(faces[k % 3], i, c, r, look, kind)
    for x in (-1, 1):
        f = lambda p: (p[0] * x, p[1], p[2]); wheel_of(w, f((.6, 0, 1.68)), .3, Matrix.Rotation(1.571, 3, "X") @ Matrix.Rotation(x * .5, 3, "Y").inverted(), 8, .036); i.ball(f((.6, 0, 1.69)), .08, 2); shield(faces[int(x > 0)], i, f((.66, -.05, 1.6)), .2, f((.8, -.35, .7)), 0)
        sh, el, wr, fi = J["shoulderL"], J["elbowL"], J["wristL"], J["fingersL"]
        for d in ((-.06, -.05), (.06, -.04), (0, .07)): along(w, f((sh[0] + d[0], d[1], sh[2])), f((el[0] + d[0], el[1] + d[1], el[2])), (.1, .1), 1.0, R.uniform(0, 1))
        for t in (.3, .8): q = lim(sh, el, t); i.tube([f((q[0] + math.cos(u) * .14, q[1] + math.sin(u) * .14, q[2] + math.cos(u) * .05)) for u in [math.tau * k / 14 for k in range(15)]], .022, 5)
        if x < 0:      # a ram for an arm
            d = (Vector(wr) - Vector(el)).normalized(); e0 = Vector(el) - d * .1; e1 = Vector(wr) + d * .34; w.tube([f(e0), f(e0.lerp(e1, .5)), f(e1)], [.15, .165, .16], 12)
            for t in (.12, .4, .68): q = e0.lerp(e1, t); u1 = d.cross(Vector((0, 1, 0))).normalized(); u2 = d.cross(u1); i.tube([f(q + u1 * math.cos(u) * .172 + u2 * math.sin(u) * .172) for u in [math.tau * k / 18 for k in range(19)]], .024, 5)
            qq = Vector(f(d)).to_track_quat("Z", "Y").to_matrix(); i.lathe([(.19, -.08), (.2, .05), (.15, .14), (.06, .2), (.01, .21)], 14, f(e1), qq)
            for u in range(6): a = math.tau * u / 6; i.spike(tuple(Vector(f(e1)) + qq @ Vector((math.cos(a) * .17, math.sin(a) * .17, .04))), tuple(Vector(f(e1)) + qq @ Vector((math.cos(a) * .27, math.sin(a) * .27, .12))), .03, 5, 0, 0, 2)
        else:
            for d in ((-.06, -.05), (.06, -.04), (0, .07)): along(w, f((el[0] + d[0], el[1] + d[1], el[2])), f((wr[0] + d[0], wr[1] + d[1], wr[2])), (.11, .11), 1.0, R.uniform(0, 1))
            for c, r in (((wr[0], wr[1], wr[2] - .12), .14), ((wr[0] - .1, wr[1] - .1, wr[2] - .16), .11), ((wr[0] + .1, wr[1] - .08, wr[2] - .15), .11), ((wr[0], wr[1] - .1, wr[2] - .26), .11), ((wr[0], wr[1] + .09, wr[2] - .2), .11)): helm(i, f(c), r, f((R.uniform(-.5, .9), -1, -.4)))      # a fist of helmets
            shield(b_, i, f((lim(el, wr, .5)[0] + .14, -.05, lim(el, wr, .5)[2])), .19, f((1, -.5, .1)), 1)
        hp, kn, an = J["hipL"], J["kneeL"], J["ankleL"]
        for d in ((-.07, -.05), (.07, -.05), (-.05, .08), (.07, .08)): along(w, f((hp[0] + d[0], d[1], hp[2])), f((kn[0] + d[0], kn[1] + d[1], kn[2] - .02)), (.11, .11), 1, R.uniform(-.2, .2)); along(w, f((kn[0] + d[0], kn[1] + d[1], kn[2])), f((an[0] + d[0], an[1] + d[1], an[2] - .03)), (.12, .12), 1, R.uniform(-.2, .2))
        for q, r in ((lim(hp, kn, .4), .17), (lim(kn, an, .35), .18), (lim(kn, an, .85), .18)): i.tube([f((q[0] + math.cos(u) * r, q[1] + .01 + math.sin(u) * r, q[2])) for u in [math.tau * k / 16 for k in range(17)]], .024, 5)
        shield(faces[int(x < 0)], i, f((kn[0], -.16, kn[2] + .02)), .15, f((.1, -1, .1)), 0); i.box(f((.3, -.06, .07)), (.32, .5, .14), taper=.8)
        for k in range(3): i.spike(f((.2 + .1 * k, -.28, .06)), f((.2 + .1 * k, -.42, .03)), .035, 5, 0, 0, 2)
    i.lathe([(.2, 1.62), (.215, 1.66), (.22, 1.9), (.18, 2.0), (.09, 2.06), (.01, 2.08)], 16, (0, -.08, 0)); i.lathe([(.27, 1.66), (.27, 1.69), (.22, 1.7)], 16, (0, -.08, 0)); h.box((0, -.28, 1.85), (.22, .05, .035)); h.box((0, -.28, 1.78), (.03, .05, .12))      # a cauldron, and something looks out
    for x, z in ((-.09, 1.94), (.09, 1.94), (-.14, 1.74), (.14, 1.74)): i.ball((x, -.27, z), .018, 1)
    for k in range(13):      # the points of all that was thrown at it
        x = R.uniform(-.4, .4); tip = Vector((x * 1.9 + R.uniform(-.15, .15), .25 + R.uniform(.1, .5), R.uniform(1.95, 2.5))); foot = Vector((x, .14, 1.4)); w.tube([foot, tip], [.018, .014], 5)
        d = (tip - foot).normalized(); q = d.to_track_quat("Z", "Y").to_matrix()
        if k % 3: i.lathe([(.02, 0), (.045, .05), (.005, .22)], 4, tuple(tip), q @ Matrix.Diagonal((1, .35, 1)))
        else: ns["cloth"](c_, tip - d * .05, tip - d * .05 + Vector((.3 * (1 if x > 0 else -1), .05, .02)), .4, 5, 6, .6, .06)
    for k in range(3):      # chains round it all
        z = 1.1 + .2 * k
        for m in range(26): u = math.tau * m / 26; p0 = Vector((math.cos(u) * .47, .0 + math.sin(u) * .34, z + .08 * math.sin(u * 2 + k))); t0 = Vector((-math.sin(u) * .47, math.cos(u) * .34, 0)).normalized(); n0 = Vector((math.cos(u), math.sin(u), 0)) if m % 2 else Vector((0, 0, 1)); i.tube([p0 + t0 * math.cos(v) * .05 + n0 * math.sin(v) * .026 for v in [math.tau * g / 8 for g in range(9)]], .0105, 4)
    for c, r in (((-.2, -.36, .84), .085), ((.16, -.34, .8), .08)): o.ball(c, r, 2, (1, .9, 1)); o.ball((c[0], c[1] - .04, c[2] - r * .8), r * .6, 1)
    w.worn(.008, .01, .1, 7, .02); i.worn(0, .004, .2, 8, .006)
    finish("gravemaker", [(w, stuff("wood", (.7, .55, .42), "old_wood_floor", 1.5, .35)), (i, stuff("iron", (.62, .56, .52), "rusty_metal_04", 1.0, .45)), (a_, stuff("red", (.5, .13, .09), "old_wood_floor", 1.5, .6)), (b_, stuff("blue", (.16, .24, .34), "old_wood_floor", 1.5, .7)), (c_, stuff("ochre", (.62, .46, .2), "old_wood_floor", 1.5, .5)), (h, stuff("glow", (1.0, .35, .05))), (o, stuff("bone", (.68, .6, .45)))], J, 30000)

ALL = {f.__name__: f for f in (gravemaker, step_colossus, mountain_smith, peat_hulk, reed_wicker, spring_spider)}
for n in sys.argv[sys.argv.index("--") + 1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); R.seed(sum(map(ord, n))); ns["R"].seed(7); ALL[n]()
