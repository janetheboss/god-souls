"""The knight's giant swords: a slab of iron taller than he is, with a grip for both hands. Made and painted in Blender -> art/models/w_slab.glb (Ascalon), w_slab_gold.glb (Hrotti), and a picture of each for its icon.
  blender -b --factory-startup -P tools/slab.py
Grip at the origin, its point along +z, broad along y, as all w_*.glb (Puppets.HOLDS)."""
import bpy, bmesh, math, os, random
from mathutils import Vector, noise
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = os.path.join(ROOT, "art", "models"); PIC = os.path.join(ROOT, "tools", "_gen", "slab"); os.makedirs(PIC, exist_ok=True)

def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def obj(name, bm, mat, smooth=False):
    me = bpy.data.meshes.new(name); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = smooth
    return o
def box(bm, c, s, rot=None):
    v = bmesh.ops.create_cube(bm, size=1)["verts"]; bmesh.ops.scale(bm, vec=s, verts=v)
    if rot: bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=rot, verts=v)
    bmesh.ops.translate(bm, vec=c, verts=v); return v

def blade(R, teeth):
    """a slab: rows across it, edge - bevel - face - face - bevel - edge; the edges are hacked about"""
    N = 96; L0, L1 = .16, 2.3; rows = []; bm = bmesh.new(); seed = Vector((R.random() * 9, 3, 1))
    nick = {R.randrange(6, N - 8): R.uniform(.02, .05) for _ in range(6)}; nick2 = {R.randrange(6, N - 8): R.uniform(.015, .04) for _ in range(5)}
    for i in range(N + 1):
        f = i / N; z = L0 + (L1 - L0) * f; half = .205 + .03 * f
        a = -half; b = half                                    # the point: cut off aslant, as by one blow of an axe
        if f > .86: q = (f - .86) / .14; a = -half * (1 - q * .97); b = half * (1 - q ** 1.7 * .97)
        a0 = a; b0 = b      # where the grindstone stopped: the notches are in the edge alone
        a += nick.get(i, 0) + .006 * noise.noise(Vector((z * 9, 0, 0)) + seed); b -= nick2.get(i, 0) + .006 * noise.noise(Vector((z * 9, 5, 0)) + seed)
        if teeth and .1 < f < .62: a -= .055 * (1 - abs(((i % 6) / 6) * 2 - 1)) ** 1.4      # its back is a saw
        t = .034 * (1 - .35 * f) + .004 * noise.noise(Vector((z * 4, 1, 2)) + seed); m = (a0 + b0) / 2; w = (b0 - a0) / 2; row = []; g = min(.07, w * .5)
        for y, x in ((a, 0), (a0 + g, t), (m, t * 1.03), (b0 - g, t), (b, 0), (b0 - g, -t), (m, -t * 1.03), (a0 + g, -t)): row.append(bm.verts.new((x, y, z)))
        rows.append(row)
    for p, q in zip(rows, rows[1:]):
        for k in range(8): bm.faces.new((p[k], p[(k + 1) % 8], q[(k + 1) % 8], q[k]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1]); return bm

def nodes(mat, colour, rough, metal, bump):
    mat.use_nodes = True; nt = mat.node_tree; n = nt.nodes; b = n["Principled BSDF"]; b.inputs["Metallic"].default_value = metal
    co = n.new("ShaderNodeTexCoord"); big = n.new("ShaderNodeTexNoise"); big.inputs["Scale"].default_value = 5; big.inputs["Detail"].default_value = 9; big.inputs["Roughness"].default_value = .68
    fine = n.new("ShaderNodeTexNoise"); fine.inputs["Scale"].default_value = 42; fine.inputs["Detail"].default_value = 6
    map_ = n.new("ShaderNodeMapping"); map_.inputs["Scale"].default_value = (1, 1, .28)           # the hammer and the grindstone went along it
    nt.links.new(co.outputs["Object"], map_.inputs[0]); nt.links.new(map_.outputs[0], big.inputs["Vector"]); nt.links.new(map_.outputs[0], fine.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB"); e = ramp.color_ramp.elements; e[0].position = .3; e[1].position = .72; e[0].color = (*colour[0], 1); e[1].color = (*colour[1], 1); nt.links.new(big.outputs["Fac"], ramp.inputs[0])
    geo = n.new("ShaderNodeNewGeometry"); wear = n.new("ShaderNodeValToRGB"); w = wear.color_ramp.elements; w[0].position = .515; w[1].position = .58; w[0].color = (0, 0, 0, 1); w[1].color = (1, 1, 1, 1); nt.links.new(geo.outputs["Pointiness"], wear.inputs[0])
    mix = n.new("ShaderNodeMixRGB"); mix.inputs[2].default_value = (*colour[2], 1); nt.links.new(wear.outputs[0], mix.inputs[0]); nt.links.new(ramp.outputs[0], mix.inputs[1])
    dirt = n.new("ShaderNodeMixRGB"); dirt.blend_type = "MULTIPLY"; dirt.inputs[0].default_value = .55; nt.links.new(mix.outputs[0], dirt.inputs[1]); nt.links.new(fine.outputs["Fac"], dirt.inputs[2])
    gain = n.new("ShaderNodeMixRGB"); gain.blend_type = "MULTIPLY"; gain.inputs[0].default_value = 1; gain.inputs[2].default_value = (1.05, 1.05, 1.1, 1); nt.links.new(dirt.outputs[0], gain.inputs[1]); nt.links.new(gain.outputs[0], b.inputs["Base Color"])
    rr = n.new("ShaderNodeMapRange"); rr.inputs[3].default_value = rough[0]; rr.inputs[4].default_value = rough[1]; nt.links.new(fine.outputs["Fac"], rr.inputs[0]); nt.links.new(rr.outputs[0], b.inputs["Roughness"])
    add = n.new("ShaderNodeMath"); add.operation = "MULTIPLY_ADD"; add.inputs[1].default_value = .35; nt.links.new(fine.outputs["Fac"], add.inputs[0]); nt.links.new(big.outputs["Fac"], add.inputs[2])
    bu = n.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = bump; bu.inputs["Distance"].default_value = .02; nt.links.new(add.outputs[0], bu.inputs["Height"]); nt.links.new(bu.outputs[0], b.inputs["Normal"]); return mat

def sword(name, gold):
    wipe(); R = random.Random(5 if gold else 2); M = lambda k: bpy.data.materials.new(k)
    iron = nodes(M("iron"), ((.035, .037, .045), (.12, .125, .145), (.55, .57, .63)) if not gold else ((.03, .025, .03), (.13, .11, .12), (.6, .5, .36)), (.34, .62), .9, .5)
    dark = nodes(M("dark"), ((.02, .02, .024), (.075, .075, .085), (.35, .36, .4)), (.4, .7), .85, .4)
    trim = nodes(M("trim"), ((.3, .15, .03), (.72, .44, .12), (1, .8, .42)), (.25, .5), .95, .3) if gold else dark
    wrap = nodes(M("wrap"), ((.06, .035, .022), (.19, .115, .07), (.34, .24, .16)) if not gold else ((.08, .012, .01), (.26, .04, .03), (.45, .16, .1)), (.75, .95), 0, .8)
    parts = [obj("blade", blade(R, gold), iron)]
    bm = bmesh.new(); box(bm, (0, 0, .12), (.13, .5, .085)); box(bm, (0, .25, .135), (.15, .07, .12)); box(bm, (0, -.25, .135), (.15, .07, .12)); box(bm, (0, 0, .2), (.098, .36, .1))      # a guard like a door hinge
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.012, segments=1, affect="EDGES"); parts.append(obj("guard", bm, trim))
    bm = bmesh.new()
    for z, w in ((.34, .44), (.47, .445)): box(bm, (0, 0, z), (.088, w, .045))      # two straps hold blade and tang together
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.006, segments=1, affect="EDGES")
    for z in (.34, .47):
        for y in (-.14, 0, .14):
            for x in (1, -1): v = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.02)["verts"]; bmesh.ops.translate(bm, vec=(x * .046, y, z), verts=v)
    parts.append(obj("straps", bm, trim if gold else dark))
    bm = bmesh.new(); pts = 40; ring = 8; rows = []
    for i in range(pts + 1):
        z = .09 - .58 * i / pts; r = .036 + .007 * abs(math.sin(i * math.pi / 2.5)) + .004 * math.sin(i * .5); rows.append([bm.verts.new((r * .85 * math.cos(math.tau * k / ring + i * .2), r * math.sin(math.tau * k / ring + i * .2), z)) for k in range(ring)])
    for p, q in zip(rows, rows[1:]):
        for k in range(ring): bm.faces.new((p[k], q[k], q[(k + 1) % ring], p[(k + 1) % ring]))
    parts.append(obj("grip", bm, wrap))
    bm = bmesh.new(); box(bm, (0, 0, -.535), (.1, .12, .1)); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.022, segments=1, affect="EDGES"); parts.append(obj("pommel", bm, trim))
    if not gold:      # three links of a chain that somebody meant to hold it with
        bm = bmesh.new()
        for j in range(3):
            c = Vector((0, 0, -.62 - j * .075)); rows = []
            for i in range(12):
                a = math.tau * i / 12; p = Vector((0, math.cos(a) * .026, math.sin(a) * .045)) if j % 2 else Vector((math.cos(a) * .026, 0, math.sin(a) * .045)); out = p.normalized(); side = Vector((1, 0, 0)) if j % 2 else Vector((0, 1, 0))
                rows.append([bm.verts.new(c + p + (out * math.cos(math.tau * k / 5) + side * math.sin(math.tau * k / 5)) * .009) for k in range(5)])
            for i in range(12):
                for k in range(5): bm.faces.new((rows[i][k], rows[(i + 1) % 12][k], rows[(i + 1) % 12][(k + 1) % 5], rows[i][(k + 1) % 5]))
        parts.append(obj("chain", bm, dark, True))
    # one body, one picture on it
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.device = "CPU"
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = "Body"
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.1, island_margin=.006); bpy.ops.object.mode_set(mode="OBJECT")
    picture(o, name)
    im = {k: bpy.data.images.new(k, 1024, 1024, is_data=k != "c") for k in ("c", "n")}; sc.render.bake.margin = 6; sc.render.bake.use_pass_direct = False; sc.render.bake.use_pass_indirect = False
    def bake(kind, img, **kw):
        for m in o.data.materials: t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im[img]; m.node_tree.nodes.active = t
        bpy.ops.object.bake(type=kind, **kw)
    metals = {m.name: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value for m in o.data.materials}
    for m in o.data.materials: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0      # metal has no colour of its own to a baker
    bake("DIFFUSE", "c", pass_filter={"COLOR"}); bake("NORMAL", "n")
    for m in o.data.materials: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = metals[m.name]
    one = bpy.data.materials.new("slab"); one.use_nodes = True; nt = one.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Metallic"].default_value = 0; b.inputs["Roughness"].default_value = .55
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = im["c"]; nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = im["n"]; nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
    for k, i in im.items(): i.filepath_raw = os.path.join(PIC, name + "_" + k + ".png"); i.file_format = "PNG"; i.save(); i.pack()
    o.data.materials.clear(); o.data.materials.append(one)
    for p in o.data.polygons: p.material_index = 0
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, export_yup=False, export_image_format="AUTO", export_animations=False)
    plain(os.path.join(OUT, name + ".glb"))
    print("SLAB", name, len(o.data.polygons))

def plain(path):
    """the pictures in it without names, as all the others have them: with names Godot takes only the first"""
    import struct, json
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n])
    for i in j["images"]: i.pop("name", None)
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); rest = b[20 + n:]; open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(t) + len(rest)) + struct.pack("<II", len(t), 0x4E4F534A) + t + rest)

def picture(o, name):
    """as an icon wants it: aslant, its point down to the left, on nothing"""
    sc = bpy.context.scene; cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 2.5; c = bpy.data.objects.new("c", cam); bpy.context.collection.objects.link(c); sc.camera = c
    c.location = (5, 0, .87); c.rotation_euler = (math.pi / 2, math.radians(135), math.pi / 2); lamps = []
    for at, e, col in (((4, -3, 4), 150, (1, .93, .82)), ((3, 4, 1), 110, (.6, .72, 1)), ((2.5, -1, -3), 70, (1, .6, .35))):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = 2; l.color = col; q = bpy.data.objects.new("l", l); q.location = at; q.rotation_euler = (Vector((0, 0, .9)) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(q); lamps.append(q)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.5, .52, .6, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .32
    sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 640; sc.cycles.samples = 48; sc.render.filepath = os.path.join(PIC, name + "_cut.png"); sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; bpy.ops.render.render(write_still=True); sc.cycles.samples = 12
    for q in lamps + [c]: bpy.data.objects.remove(q)

sword("w_slab", False); sword("w_slab_gold", True)
