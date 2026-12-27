"""The parts the places are built of, made in Blender and dressed by the game in the stone, iron or wood of the place they stand in (Terrain "k<material>:<name>").
  blender -b --factory-startup -P tools/kit.py -- <name ...|all>      -> tools/_gen/kit/<name>.bin;  then: godot --headless --path . -s tools/kit_res.gd -> art/models/kit/<name>.res
One unit is 100 px of ground; z is up, a part looks towards -y (in the game: south, at us). Its foot, or its middle, is at the origin. Shading is in the vertex colours.
"""
import bpy, bmesh, math, os, sys, random, struct
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = os.path.join(ROOT, "tools", "_gen", "kit"); os.makedirs(OUT, exist_ok=True)
WALL = 1.917; DOWN = 4.873      # a wall's height; the depth under a hall
R = random.Random(1)

class Part:
    def __init__(s): s.bm = bmesh.new()
    def _add(s, geom, m):
        bmesh.ops.transform(s.bm, matrix=m, verts=geom); return s
    def box(s, c, size, rot=(0, 0, 0), taper=1.0):
        v = bmesh.ops.create_cube(s.bm, size=1.0)["verts"]
        for q in v:
            if q.co.z > 0: q.co.x *= taper; q.co.y *= taper
        m = Matrix.Translation(c) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((*size, 1)); return s._add(v, m)
    def lathe(s, prof, n=12, c=(0, 0, 0), rot=None, turn=0.0):
        """prof: [(radius, height)] from the foot up"""
        rows = []
        for r, z in prof: rows.append([s.bm.verts.new((r * math.cos(turn + math.tau * i / n), r * math.sin(turn + math.tau * i / n), z)) for i in range(n)])
        for a, b in zip(rows, rows[1:]):
            for i in range(n): s.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        s.bm.faces.new(list(reversed(rows[0]))); s.bm.faces.new(rows[-1])
        m = Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix()); return s._add([v for row in rows for v in row], m)
    def tube(s, pts, rad, n=8, flat=1.0):
        """a tube along pts; rad: a number or one for each point"""
        pts = [Vector(p) for p in pts]; rad = rad if isinstance(rad, (list, tuple)) else [rad] * len(pts); rows = []; a = None
        for i, p in enumerate(pts):      # its frame is carried along, so that it never twists
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = (Vector((0, 0, 1)).cross(d) if abs(d.z) < .8 else Vector((1, 0, 0)).cross(d)) if a is None else a - d * a.dot(d); a.normalize(); b = d.cross(a)
            rows.append([s.bm.verts.new(p + (a * math.cos(math.tau * k / n) + b * math.sin(math.tau * k / n) * flat) * rad[i]) for k in range(n)])
        for a, b in zip(rows, rows[1:]):
            for i in range(n): s.bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        s.bm.faces.new(list(reversed(rows[0]))); s.bm.faces.new(rows[-1]); return s
    def arch(s, w, spring, thick, deep, y=0.0, pointed=0.0, n=9, wedge=True, skip=()):
        """voussoirs over an opening w wide whose arc begins at height `spring`; pointed: how far the two centres are drawn apart"""
        r = w / 2 * (1 + pointed); off = w / 2 * pointed
        for side in (-1, 1):
            a0 = 0.0; a1 = math.acos(off / r) if pointed else math.pi / 2
            for i in range(n):
                if (side, i) in skip: continue
                a = a0 + (a1 - a0) * (i + .5) / n; rr = r + thick / 2; x = math.cos(a) * rr - off; z = math.sin(a) * rr + spring; long = (a1 - a0) / n * rr
                s.box((side * x, y + (R.uniform(-.012, .012) if wedge else 0), z), (thick * R.uniform(.96, 1.06), deep, long * .97), (0, -side * a, 0))
        return s
    def snap(s, z0, amp, lean=.35):
        """what stands above z0 is broken off, aslant and jagged"""
        bmesh.ops.triangulate(s.bm, faces=s.bm.faces); top = [f for f in s.bm.faces if all(v.co.z > z0 for v in f.verts)]
        bmesh.ops.subdivide_edges(s.bm, edges=list({e for f in top for e in f.edges}), cuts=3, use_grid_fill=True); seed = Vector((R.random() * 9, R.random() * 9, 0))
        for v in s.bm.verts:
            if v.co.z > z0: v.co.z += lean * v.co.x + amp * (noise.noise(v.co * 4.5 + seed) + .5 * noise.noise(v.co * 11 + seed))
        return s
    def pane(s, w, foot, spring, y, pointed=0.0, n=8):
        """a flat sheet that fills an arch"""
        r = w / 2 * (1 + pointed); off = w / 2 * pointed; a1 = math.acos(off / r) if pointed else math.pi / 2; right = [(math.cos(a1 * i / n) * r - off, math.sin(a1 * i / n) * r + spring) for i in range(n + 1)]
        s.bm.faces.new([s.bm.verts.new((x, y, z)) for x, z in [(-w / 2, foot), (w / 2, foot)] + right + [(-x, z) for x, z in reversed(right[:-1])]]); return s
    def ball(s, c, r, sub=2, squash=(1, 1, 1)):
        v = bmesh.ops.create_icosphere(s.bm, subdivisions=sub, radius=1.0)["verts"]; return s._add(v, Matrix.Translation(c) @ Matrix.Diagonal((r * squash[0], r * squash[1], r * squash[2], 1)))
    def spike(s, foot, tip, r, n=6, bend=0.0, rough=.12, rows=6):
        a = Vector(foot); b = Vector(tip); side = Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0)) * bend; pts = [a.lerp(b, i / rows) + side * math.sin(math.pi * i / rows) for i in range(rows + 1)]
        return s.tube(pts, [max(r * (1 - i / rows) ** .8 * R.uniform(1 - rough, 1 + rough), .006) for i in range(rows + 1)], n)
    def worn(s, bevel=.018, amp=.012, grain=.16, scale=2.2, chips=.03):
        """edges knocked off, faces no longer flat"""
        bm = s.bm; bm.normal_update()
        if bevel:
            e = [q for q in bm.edges if len(q.link_faces) == 2 and q.calc_face_angle(0) > .5]
            bmesh.ops.bevel(bm, geom=e, offset=bevel, offset_type="OFFSET", segments=1, profile=.5, affect="EDGES", clamp_overlap=True)
        for _ in range(4):
            e = [q for q in bm.edges if q.calc_length() > grain * 1.6]
            if not e: break
            bmesh.ops.subdivide_edges(bm, edges=e, cuts=1, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces); bm.normal_update(); seed = Vector((R.random() * 9, R.random() * 9, R.random() * 9))
        for v in bm.verts:
            n = noise.noise(v.co * scale + seed); m = noise.noise(v.co * scale * 3.1 + seed); sharp = max((q.calc_face_angle(0) for q in v.link_edges if len(q.link_faces) == 2), default=0)
            v.co += v.normal * (n * amp + m * amp * .5) - v.normal * (chips * max(m, 0) ** 1.5 * (1.5 if sharp > .5 else 0))
        return s

def bake(parts, name, floor=None, reach=.9, budget=3500, smooth=38):
    """parts: {letter of the material: Part}. All shade one another; each is written by itself."""
    trees = []; meshes = {}
    for k, p in parts.items():
        me = bpy.data.meshes.new(name + k); p.bm.normal_update(); bmesh.ops.triangulate(p.bm, faces=p.bm.faces); p.bm.to_mesh(me); ob = bpy.data.objects.new(name + k, me); bpy.context.collection.objects.link(ob)
        if len(me.polygons) > budget:
            d = ob.modifiers.new("d", "DECIMATE"); d.ratio = budget / len(me.polygons); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = me
        bm = bmesh.new(); bm.from_mesh(me); trees.append(BVHTree.FromBMesh(bm)); bm.free(); meshes[k] = me
    if floor is not None:
        bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=50); bmesh.ops.translate(bm, vec=(0, 0, floor), verts=bm.verts); trees.append(BVHTree.FromBMesh(bm)); bm.free()
    rr = random.Random(7); rays = []
    while len(rays) < 40:
        d = Vector((rr.gauss(0, 1), rr.gauss(0, 1), rr.gauss(0, 1))); d.normalize(); rays.append(d)
    f = open(os.path.join(OUT, name + ".bin"), "wb"); f.write(struct.pack("<i", len(meshes)))
    for k, me in meshes.items():
        dark = []
        for v in me.vertices:
            n = v.normal; o = v.co + n * .012; lost = 0.0; all_ = 0.0
            for d in rays:
                c = d.dot(n)
                if c < 0: d = -d; c = -c
                all_ += c; near = min((h[3] for h in (t.ray_cast(o, d, reach) for t in trees) if h[0] is not None), default=None)
                if near is not None: lost += c * (1 - near / reach)
            dark.append(max(1 - 1.25 * lost / max(all_, .01), .1))
        me.calc_loop_triangles(); norm = me.polygons; pos = []; nor = []; col = []; idx = []; seen = {}
        cosm = math.cos(math.radians(smooth)); fn = [p.normal.copy() for p in me.polygons]; area = [p.area for p in me.polygons]; at = [[] for _ in me.vertices]
        for p in me.polygons:
            for v in p.vertices: at[v].append(p.index)
        for p in me.polygons:
            tri = []
            for v in p.vertices:
                n = Vector((0, 0, 0))
                for q in at[v]:
                    if fn[q].dot(fn[p.index]) > cosm: n += fn[q] * area[q]
                n = n.normalized() if n.length > 0 else fn[p.index]; key = (v, round(n.x, 2), round(n.y, 2), round(n.z, 2))
                if key not in seen:
                    seen[key] = len(pos) // 3; c = me.vertices[v].co; pos += [c.x, c.z, -c.y]; nor += [n.x, n.z, -n.y]; col.append(dark[v])
                tri.append(seen[key])
            idx += [tri[0], tri[2], tri[1]]      # the game winds the other way
        f.write(struct.pack("<cii", k.encode(), len(col), len(idx))); f.write(struct.pack(f"<{len(pos)}f", *pos)); f.write(struct.pack(f"<{len(nor)}f", *nor)); f.write(struct.pack(f"<{len(col)}f", *col)); f.write(struct.pack(f"<{len(idx)}i", *idx))
        print("KIT", name, k, len(idx) // 3)
    f.close()

# --- what hands built ----------------------------------------------------------------------------------------------
def ashlar(p, w, h, y, deep, rows, x0=0.0, z0=0.0, gap=.012, hole=None):
    """courses of hewn stone, w wide and h high about x0, their faces at y; hole(x, z): there is none here"""
    z = z0
    for i in range(rows):
        hh = h / rows; x = x0 - w / 2 - (R.uniform(.1, .3) if i % 2 else 0)
        while x < x0 + w / 2 - .02:
            l = R.uniform(.3, .55); a = max(x, x0 - w / 2); b = min(x + l, x0 + w / 2)
            if b - a > .05 and not (hole and hole((a + b) / 2, z + hh / 2)): p.box(((a + b) / 2, y + deep / 2 + R.uniform(-.012, .012), z + hh / 2), (b - a - gap, deep, hh - gap))
            x += l
        z += hh

def arcade():      # what carries a hall over the depth, 2.4 wide; its crown at 0, its foot 4.9 down
    p = Part(); w = 2.4; D = DOWN; op = 1.5; spring = -1.75
    p.box((0, .3, -D / 2), (w, .1, D))
    for s in (-1, 1):
        x = s * (op / 2 + .225); ashlar(p, .45, D + spring, -.1, .5, 9, x, -D)
        p.box((x, .1, spring + .06), (.56, .58, .13)); p.box((x, .06, -D + .14), (.62, .62, .3))
    p.arch(op, spring + .13, .26, .46, y=.12)
    ashlar(p, w, .5, .02, .3, 2, 0, -.62); p.box((0, .02, -.06), (w, .5, .12)); p.box((0, .06, -.7), (w, .36, .08))
    ashlar(p, w, 1.1, .1, .2, 4, 0, spring + .1, hole=lambda x, z: math.hypot(x, z - spring - .13) < op / 2 + .24)
    p.worn(.02, .014, .3); bake({"b": p}, "arcade", budget=2600)

def pilaster():
    p = Part(); p.box((0, -.02, .1), (.5, .34, .2)); p.box((0, -.01, .25), (.42, .28, .1)); ashlar(p, .32, 1.2, -.13, .24, 4, 0, .3)
    p.box((0, -.02, 1.55), (.42, .3, .1)); p.box((0, -.04, 1.68), (.52, .38, .15)); p.box((0, -.02, 1.82), (.4, .3, .12)); p.box((0, 0, 1.98), (.3, .26, .2), taper=.3); p.worn(.02, .012, .16); bake({"b": p}, "pilaster", 0.0)

def niche(name="niche", pointed=.55, w=.92):      # a blind arch, someone's figure gone from it
    p = Part(); sp = .95
    for s in (-1, 1): p.lathe([(.15, 0), (.15, .1), (.1, .14), (.085, .2), (.085, .82), (.12, .88), (.14, sp)], 10, (s * (w / 2 + .1), -.06, 0))
    p.arch(w, sp, .17, .26, y=-.02, pointed=pointed, n=6); p.arch(w * .82, sp, .07, .16, y=.06, pointed=pointed, n=6); p.box((0, -.04, .06), (w + .5, .34, .12)); p.box((0, .02, .2), (.42, .2, .18)); p.worn(.015, .009, .15)
    q = Part(); q.pane(w, 0, sp, .1, pointed); bake({"b": p, "k": q}, name, 0.0)

def gate():      # a barred gate as high as the wall
    p = Part(); w = 1.3; sp = 1.0
    for s in (-1, 1): ashlar(p, .4, sp, -.16, .34, 4, s * (w / 2 + .2), 0); p.box((s * (w / 2 + .2), -.01, sp + .04), (.48, .4, .1))
    p.arch(w, sp + .08, .24, .34, y=.0, n=7); p.box((0, -.06, sp + .08 + w / 2 + .13), (.26, .42, .36), taper=1.25); p.box((0, -.05, .03), (w + .9, .44, .06)); p.worn(.018, .012, .16)
    i = Part()
    for k in range(7): x = -w / 2 + w * (k + .5) / 7; i.box((x, .05, .85), (.045, .05, 1.7)); i.spike((x, .05, .12), (x, .05, .0), .035, 4)
    for z in (.3, .72, 1.14): i.box((0, .03, z), (w, .035, .06))
    for k in range(7):
        for z in (.3, .72, 1.14): i.ball((-w / 2 + w * (k + .5) / 7, .0, z), .03, 1)
    q = Part(); q.pane(w, 0, sp + .08, .12); i.bm.normal_update(); bake({"b": p, "i": i, "k": q}, "gate", 0.0)

def furnace():      # the mouth of a furnace, iron doors thrown open, a chimney over it
    p = Part(); w = 1.0; sp = .5
    for s in (-1, 1): ashlar(p, .42, 1.1, -.3, .5, 4, s * (w / 2 + .21), 0)
    p.arch(w, sp, .2, .44, y=-.12, n=6); ashlar(p, 1.84, .5, -.24, .44, 2, 0, 1.12); p.box((0, -.08, 1.66), (2.0, .52, .12)); p.box((0, .02, 1.95), (1.4, .44, .5), taper=.62); p.box((0, .05, 2.35), (.76, .36, .4)); p.box((0, .05, 2.58), (.9, .44, .1)); p.box((0, -.2, .04), (2.1, .6, .08)); p.worn(.02, .014, .17)
    i = Part()
    for s in (-1, 1): i.box((s * (w / 2 + .1), -.5, .5), (.05, .5, .86), (0, 0, s * .5)); i.box((s * (w / 2 + .13), -.52, .3), (.03, .52, .07), (0, 0, s * .5)); i.box((s * (w / 2 + .13), -.52, .7), (.03, .52, .07), (0, 0, s * .5))
    for k in range(6): i.box((-w / 2 + w * (k + .5) / 6, -.24, .2), (.035, .05, .34))
    i.box((0, -.25, .34), (w, .05, .05)); g = Part()
    for k in range(26): g.ball((R.uniform(-.44, .44), R.uniform(-.12, .1), .08 + abs(R.gauss(0, .1))), R.uniform(.06, .13), 1, (1, 1, .8))
    g.box((0, .14, .5), (w, .02, 1.0)); bake({"b": p, "i": i, "g": g}, "furnace", 0.0)

def gear():      # a cog as high as a man and a half, standing on its rim
    i = Part(); r = .95; n = 14
    for k in range(n): a = math.tau * k / n; i.box((math.cos(a) * r, 0, math.sin(a) * r), (.24, .2, .2), (0, -a, 0), 1); i.box((math.cos(a + .22) * (r - .17), 0, math.sin(a + .22) * (r - .17)), (.2, .16, .46), (0, -a - .22, 0))
    for k in range(5): a = math.tau * k / 5 + .3; i.box((math.cos(a) * .42, 0, math.sin(a) * .42), (.72, .11, .15), (0, -a, 0))
    rot = Matrix.Rotation(math.pi / 2, 3, "X"); i.lathe([(.22, -.15), (.22, .15)], 12, rot=rot); i.lathe([(.1, -.24), (.1, .24)], 8, rot=rot); i.worn(.012, .006, .2, chips=.01); bake({"i": i}, "gear", reach=.5)

def chain():      # a hanging length of heavy links, three units along x, sagging
    i = Part(); L = 3.0; n = 17
    for k in range(n):
        t = (k + .5) / n; x = (t - .5) * L; z = -.55 * (1 - (2 * t - 1) ** 2); dz = .55 * 4 * (2 * t - 1) / L; a = math.atan(dz); d = Vector((math.cos(a), 0, math.sin(a))); u = Vector((-math.sin(a), 0, math.cos(a))) if k % 2 else Vector((0, 1, 0))
        ring = [Vector((x, 0, z)) + d * (.13 * math.cos(q)) + u * (.065 * math.sin(q)) for q in [math.tau * j / 10 for j in range(11)]]; i.tube(ring, .024, 5)
    bake({"i": i}, "chain", reach=.3)

def crucible():      # a pot of molten metal in its fork
    i = Part(); i.lathe([(.3, 0), (.46, .1), (.56, .34), (.58, .62), (.64, .66), (.64, .74), (.54, .74), (.52, .6), (.1, .58)], 16); i.box((0, 0, .4), (1.42, .1, .12)); g = Part(); g.lathe([(.5, .64), (.5, .66)], 16)
    for s in (-1, 1): i.box((s * .72, 0, .75), (.09, .12, .85)); i.box((s * .5, 0, .02), (.3, .5, .08))
    i.box((0, 0, 1.2), (1.5, .12, .1)); i.worn(.01, .006, .2, chips=.01); bake({"i": i, "g": g}, "crucible", 0.0, reach=.5)

def pillar():      # a colossus of a column out of the depth, broken off; its top at 0
    p = Part(); D = DOWN; n = 14
    prof = [(.78, -D), (.78, -D + .3), (.66, -D + .4), (.6, -D + .6), (.54, -1.0), (.52, -.35)]; p.lathe(prof, n)
    for z in (-D * .3, -D * .52, -D * .74): p.lathe([(.62, z - .09), (.66, z), (.62, z + .09)], n)
    p.snap(-.4, .5, .3)
    p.worn(.03, .03, .3, 1.4, .06); bake({"b": p}, "pillar", reach=1.0, budget=1800)

def capital():      # a whole one, with its capital; its top at 0
    p = Part(); D = DOWN; p.lathe([(.8, -D), (.8, -D + .35), (.62, -D + .5), (.5, -.95), (.5, -.8), (.56, -.76), (.5, -.7), (.52, -.55), (.72, -.25)], 16)
    for k in range(8): a = math.tau * k / 8; p.spike((math.cos(a) * .5, math.sin(a) * .5, -.6), (math.cos(a) * .84, math.sin(a) * .84, -.3), .12, 5, rows=3)
    p.box((0, 0, -.16), (1.6, 1.6, .16)); p.box((0, 0, -.04), (1.44, 1.44, .1)); p.worn(.025, .016, .3, 1.6); bake({"b": p}, "capital", reach=1.0, budget=1800)

def spire():      # a pinnacle for a wall's crown
    p = Part(); p.box((0, 0, .1), (.4, .34, .2)); p.box((0, 0, .32), (.28, .26, .26)); p.box((0, 0, .47), (.38, .34, .06)); p.box((0, 0, .8), (.27, .25, .62), taper=.12)
    for s in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        for z in (.58, .74, .9): t = 1 - (z - .5) / .62; p.ball((s[0] * .13 * t, s[1] * .12 * t, z), .045, 1)
    p.ball((0, 0, 1.13), .06, 1); p.worn(.012, .007, .15); bake({"b": p}, "spire", 0.0)

def ruin():      # what is left of an arch: two legs, one with the spring of the vault still on it
    p = Part()
    ashlar(p, .5, 1.7, -.25, .5, 6, -1.0, 0); p.box((-1.0, 0, 1.76), (.62, .6, .13)); ashlar(p, .5, .9, -.25, .5, 3, 1.0, 0); p.box((1.0, .02, 1.02), (.4, .4, .22), (.1, .15, .2))
    p.arch(1.5, 1.82, .28, .46, n=7, skip=[(1, k) for k in range(7)] + [(-1, 5), (-1, 6)])
    for _ in range(9): p.box((R.uniform(-.6, 1.4), R.uniform(-.6, .4), .08), (R.uniform(.16, .36), R.uniform(.14, .26), R.uniform(.12, .22)), (R.uniform(-.4, .4), R.uniform(-.4, .4), R.random() * 3))
    p.worn(.025, .02, .17); bake({"b": p}, "ruin", 0.0)

def column():      # whole, for the middle of a hall
    p = Part(); p.box((0, 0, .08), (.74, .74, .16)); p.box((0, 0, .21), (.6, .6, .1)); p.lathe([(.27, .26), (.3, .3), (.27, .36), (.22, .42), (.205, 1.55), (.25, 1.6), (.22, 1.65), (.3, 1.86)], 12)
    for a in range(4): t = math.tau * a / 4 + math.pi / 4; p.lathe([(.1, .26), (.1, .34), (.07, .4), (.065, 1.55), (.1, 1.62), (.12, 1.82)], 8, (math.cos(t) * .2, math.sin(t) * .2, 0))
    p.box((0, 0, 1.92), (.72, .72, .12)); p.box((0, 0, 2.03), (.6, .6, .1)); p.box((0, 0, 1.0), (.5, .5, .07)); p.worn(.016, .01, .13); bake({"b": p}, "column", 0.0)

def stub():      # a broken column, its drums beside it
    p = Part(); p.box((0, 0, .08), (.66, .66, .16)); p.lathe([(.29, .16), (.29, .22), (.24, .28), (.23, .85), (.22, 1.1)], 14)
    p.snap(.98, .22)
    p.lathe([(.23, -.2), (.23, .2)], 12, (.62, -.12, .22), Matrix.Rotation(1.57, 3, "Y") @ Matrix.Rotation(.3, 3, "X")); p.worn(.02, .015, .14); bake({"b": p}, "stub", 0.0)

# --- what grew -----------------------------------------------------------------------------------------------------
def spires(name, n, tall, r, bend=.06, seg=7, wide=.5, amp=.05, lean=.12):
    p = Part()
    for k in range(n):
        a = R.random() * 6.28; d = wide * math.sqrt(k / n); h = tall * (1 - .62 * k / n) * R.uniform(.8, 1.1); f = (math.cos(a) * d, math.sin(a) * d * .8, -.1)
        p.spike(f, (f[0] + R.uniform(-lean, lean) * h + f[0] * .2, f[1] + R.uniform(-lean, lean) * h, h), r * (1 - .5 * k / n), seg, bend, .16, 7)
    p.worn(0, amp, .22, 2.4, 0); return p
def stalagmites(): bake({"b": spires("stalagmites", 8, 1.5, .24)}, "stalagmites", 0.0)
def needle():      # its highest point at 0
    p = spires("needle", 5, 5.6, .85, .2, 9, .7, .12, .03); top = max(v.co.z for v in p.bm.verts); bmesh.ops.translate(p.bm, vec=(0, 0, -top), verts=p.bm.verts); bake({"b": p}, "needle", reach=1.2, budget=1500)
def chimney():
    b = Part(); ashlar(b, .5, .75, -.24, .46, 3, 0, 0); b.box((0, 0, .8), (.64, .62, .1)); w = Part()
    for x in (-.13, .13): b.lathe([(.09, .85), (.075, 1.08), (.1, 1.1)], 8, (x, 0, 0))
    b.worn(.014, .01, .16); bake({"b": b}, "chimney", 0.0)
def dormer():      # a window in a roof, somebody up late
    w = Part(); p = Part(); g = Part(); w.box((0, 0, .28), (.72, .7, .56))
    for s in (-1, 1):
        for i in range(4): t = (i + .5) / 4; p.box((s * .46 * (1 - t), 0, .58 + .36 * t), (.17, .92, .035), (0, s * .68, 0))
    w.box((0, -.02, .66), (.42, .72, .3), taper=.1); g.box((0, -.36, .33), (.4, .03, .36)); w.box((0, -.38, .33), (.035, .03, .38)); w.box((0, -.38, .33), (.42, .03, .035)); w.box((0, -.4, .11), (.56, .1, .06)); w.worn(.01, .004, .4, chips=0); p.bm.normal_update()
    bake({"w": w, "s": p, "g": g}, "dormer", 0.0)
def crystals():
    p = Part()
    for k in range(11):
        a = R.random() * 6.28; d = .34 * math.sqrt(k / 11); h = 1.35 * (1 - .6 * k / 11) * R.uniform(.8, 1.1); r = .15 * (1 - .45 * k / 11); lean = .75 if k else .1
        f = Vector((math.cos(a) * d, math.sin(a) * d * .8, -.08)); up = Vector((math.cos(a) * lean * R.uniform(.3, 1), math.sin(a) * lean * R.uniform(.3, 1), 1)).normalized(); q = up.to_track_quat("Z", "Y").to_matrix(); p.lathe([(r * .8, 0), (r, h * .3), (r * .92, h * .78), (.01, h)], 6, f, q, R.random())
    p.bm.normal_update(); bake({"c": p}, "crystals", 0.0, smooth=10)
def icicles():      # a fringe hanging from a wall's crown, 1.2 wide, its top at 0
    p = Part()
    for k in range(17): x = -.6 + 1.2 * (k + R.uniform(.2, .8)) / 17; h = R.uniform(.14, .72); p.spike((x, R.uniform(-.06, .02), .05), (x + R.uniform(-.02, .02), R.uniform(-.06, 0), -h), R.uniform(.03, .062), 6, rows=4)
    bake({"c": p}, "icicles", reach=.3, smooth=60)
def bones():      # ribs of something vast, half sunk; 3 wide
    p = Part()
    for s in (-1, 1):
        for k in range(5): y = -.9 + k * .45; h = 1.9 - abs(k - 2) * .22; pts = [(s * (1.05 * math.sin(math.pi * t * .62 + .25) + .02), y + .12 * math.sin(t * 3), h * (1 - (1 - t) ** 1.6) - .12) for t in [j / 9 for j in range(10)]]; p.tube(pts, [.11 * (1 - .62 * j / 9) + .015 for j in range(10)], 7, .7)
    for k in range(9): p.ball((R.uniform(-.05, .05), -1.3 + k * .32, .04), .17, 2, (1.15, .8, .8)); p.box((0, -1.3 + k * .32, .2), (.06, .12, .24), (R.uniform(-.2, .2), 0, 0), .4)
    p.worn(0, .02, .3, 3, 0); bake({"o": p}, "bones", 0.0, smooth=60)
def tree():      # dead and black, 2.6 high
    p = Part()
    def limb(a, d, l, r, deep):
        pts = [Vector(a)]; q = Vector(d).normalized()
        for k in range(5): q = (q + Vector((R.uniform(-.3, .3), R.uniform(-.3, .3), R.uniform(-.1, .22)))).normalized(); pts.append(pts[-1] + q * l / 5)
        p.tube(pts, [r * (1 - .13 * k) for k in range(6)], 7 if deep < 2 else 5)
        if deep < 3:
            for k in range(3 if deep < 2 else 2): j = R.randint(2, 5); s = Vector((R.uniform(-1, 1), R.uniform(-.8, .8), R.uniform(.1, .8))); limb(pts[j], q * .4 + s, l * R.uniform(.5, .72), r * (1 - .13 * j) * .62, deep + 1)
    limb((0, 0, -.05), (.1, 0, 1), 1.2, .23, 0); limb((.02, 0, .55), (.8, -.1, .9), 1.1, .13, 1); limb((-.02, 0, .7), (-.9, .1, .8), 1.15, .13, 1); limb((0, 0, .95), (.2, .5, 1), 1.0, .11, 1)
    for k in range(9): a = math.tau * k / 9 + R.uniform(-.3, .3); l = R.uniform(.32, .62); p.tube([(math.cos(a) * .06, math.sin(a) * .06, .42), (math.cos(a) * .19, math.sin(a) * .19, .13), (math.cos(a + .2) * l * .7, math.sin(a + .2) * l * .7, .02), (math.cos(a) * l, math.sin(a) * l, -.05)], [.1, .085, .05, .012], 6)
    p.worn(0, .02, .3, 4, 0); bake({"t": p}, "tree", 0.0, budget=4200, smooth=60)
def mushrooms():
    p = Part(); g = Part()
    for k in range(6):
        a = R.random() * 6.28; d = .55 * math.sqrt(k / 6); x, y = math.cos(a) * d, math.sin(a) * d * .8; h = 1.25 * (1 - .13 * k) * R.uniform(.7, 1.05); r = .5 * (1 - .12 * k); tip = (x + R.uniform(-.1, .1), y, h); p.tube([(x, y, -.05), (x * 1.05, y, h * .5), tip], [.11 * r / .4, .075 * r / .4, .085 * r / .4], 8)
        g.lathe([(r * .16, -.02), (r * .96, -.04), (r, .02), (r * .86, .14), (r * .5, .25), (.03, .3)], 14, tip, Matrix.Rotation(R.uniform(-.2, .2), 3, "X"))
    bake({"o": p, "u": g}, "mushrooms", 0.0, smooth=60)
# --- a dead city, a cathedral, a library, what is under the skin, a broken sky ------------------------------------
def house():      # a roof seen from above, 3.2 wide and 2.6 deep, its eaves at 0; ridge along x
    p = Part(); w = Part(); g = Part(); W = 3.3; D = 2.7; H = 1.35; n = 9
    for s in (-1, 1):
        for i in range(n):
            t = (i + .5) / n; y = s * D / 2 * (1 - t); z = H * t; x = -W / 2
            while x < W / 2 - .03:
                l = min(R.uniform(.2, .34), W / 2 - x)
                if R.random() > .035: p.box((x + l / 2, y, z + .03 + R.uniform(0, .02)), (l - .012, D / 2 / n * 1.55, .035), (-s * (math.atan2(H, D / 2) - .07), 0, R.uniform(-.03, .03)))
                x += l
    w.box((0, 0, -.1), (W * .96, D * .94, .2)); w.box((0, 0, H + .06), (W, .12, .08))
    for s in (-1, 1): w.box((s * W * .47, -D / 4, H / 2), (.07, D / 2 * 1.13, .1), (math.atan2(H, D / 2), 0, 0)); w.box((s * W * .47, D / 4, H / 2), (.07, D / 2 * 1.13, .1), (-math.atan2(H, D / 2), 0, 0))
    b = Part(); ashlar(b, .46, 1.0, -.2, .42, 4, W * .27, H * .62); b.box((W * .27, .0, H * .62 + 1.04), (.6, .56, .1))
    w.box((-W * .22, -D * .3, H * .5), (.66, .6, .5)); w.box((-W * .22, -D * .34, H * .5 + .33), (.8, .74, .06), (.32, 0, 0)); g.box((-W * .22, -D * .3 - .31, H * .5 + .02), (.36, .02, .32)); w.box((-W * .22, -D * .3 - .325, H * .5 + .02), (.03, .02, .34)); w.box((-W * .22, -D * .3 - .325, H * .5 + .02), (.38, .02, .03))
    r = Part(); X = W * .9; Y = D * .84; foot = -3.4; r.box((0, 0, foot / 2), (X, Y, -foot))      # its body, timber-framed
    for z in (-.16, -1.15, -2.2): w.box((0, -Y / 2, z), (X + .06, .1, .13))
    for x in (-.5, -.25, 0, .25, .5): w.box((X * x, -Y / 2, foot / 2), (.12, .1, -foot))
    for x, t in ((-.375, .5), (.375, -.5)): w.box((X * x, -Y / 2, -.65), (.08, .08, 1.05), (0, t, 0))
    for x in (-.125, .125):
        for z in (-.66, -1.66): g.box((X * x, -Y / 2 - .02, z), (.4, .03, .5)); w.box((X * x, -Y / 2 - .04, z), (.035, .04, .52)); w.box((X * x, -Y / 2 - .04, z), (.42, .04, .035)); w.box((X * x, -Y / 2 - .04, z - .29), (.56, .12, .06))
    p.bm.normal_update(); w.worn(.01, .004, .5, chips=0); b.worn(.015, .01, .2); bake({"s": p, "w": w, "b": b, "g": g, "r": r}, "house", reach=.8, budget=2400)
def window():      # a tall church window with light behind its glass, as high as the wall
    p = Part(); w = .78; sp = .98; p.arch(w, sp, .14, .24, y=-.02, pointed=.6, n=7)
    for s in (-1, 1): ashlar(p, .16, sp - .2, -.13, .24, 5, s * (w / 2 + .08), .2)
    p.box((0, -.05, .14), (w + .44, .34, .13)); p.box((0, 0, .68), (.05, .1, .98))
    for z in (.5, .82): p.box((0, .01, z), (w, .06, .03))
    for a in range(10): t = math.tau * a / 10; p.box((math.cos(t) * .12, 0, sp + .3 + math.sin(t) * .12), (.045, .1, .08), (0, -t, 0))
    p.worn(.01, .006, .16); q = Part(); q.pane(w, .2, sp, .06, .6); bake({"b": p, "v": q}, "window", 0.0)
def shelf():      # a case of books, as high as the wall
    w = Part(); b = Part(); W = 1.5; H = 1.86
    for s in (-1, 1): w.box((s * W / 2, -.08, H / 2), (.09, .4, H))
    for k in range(6): w.box((0, -.08, .06 + k * (H - .14) / 5), (W, .38, .05))
    w.box((0, -.1, H + .02), (W + .2, .48, .1)); w.box((0, .1, H / 2), (W, .03, H)); w.box((0, -.12, H + .12), (W * .6, .3, .12), taper=.6); w.worn(.01, .004, .5, chips=0)
    for k in range(5):
        x = -W / 2 + .07; z = .09 + k * (H - .14) / 5
        while x < W / 2 - .09:
            t = R.uniform(.035, .085); h = R.uniform(.2, .31)
            if R.random() > .12: b.box((x + t / 2, -.1 + R.uniform(-.03, .03), z + h / 2), (t - .006, .24, h), (0, R.uniform(-.05, .05) if R.random() > .15 else .24, 0))
            x += t
    bake({"w": w, "p": b}, "shelf", 0.0, reach=.5, budget=3000)
def maw():      # ribs of living meat over a wall, with teeth
    p = Part(); o = Part()
    for k in range(7): x = -1.0 + k / 3.0; p.tube([(x, .1, -.05), (x + .03, -.16, .5), (x - .02, -.2, 1.1), (x + .04, -.05, 1.7), (x, .25, 2.0)], [.17, .11, .1, .12, .08], 8)
    for k in range(5): p.ball((R.uniform(-1, 1), -.1, R.uniform(.2, 1.6)), R.uniform(.09, .19), 2)
    for k in range(9): x = -1 + k / 4; o.spike((x, -.1, 1.92), (x + R.uniform(-.05, .05), -.32, 1.92 - R.uniform(.25, .5)), .065, 6, .05, rows=4)
    p.worn(0, .035, .2, 3, 0); g = Part()
    for k in range(4): g.ball((R.uniform(-.9, .9), -.2, R.uniform(.3, 1.5)), R.uniform(.07, .13), 2)
    bake({"m": p, "o": o, "u": g}, "maw", 0.0, smooth=70)
def isle():      # a rock adrift, a scrap of a hall still on it; the ground at 0
    p = Part(); p.ball((0, 0, -.75), 1.3, 3, (1.1, .9, .62)); bm = p.bm
    for v in bm.verts:
        if v.co.z > -.2: v.co.z = -.12 + noise.noise(v.co * 2) * .05
        else: v.co.z = -.2 + (v.co.z + .2) * (1.6 + 1.1 * noise.noise(v.co * 1.7)); v.co.x *= .9; v.co.y *= .9
    p.worn(0, .16, .2, 1.8, 0); b = Part(); b.lathe([(.2, -.12), (.2, 0), (.15, .06), (.14, 1.05)], 10, (-.5, .2, 0)); b.lathe([(.2, -.12), (.2, 0), (.15, .06), (.14, .5)], 10, (.45, .25, 0)); b.box((-.5, .2, 1.12), (.42, .42, .12)); b.box((-.05, .2, 1.24), (1.1, .34, .13), (0, .06, 0))
    for _ in range(8): b.box((R.uniform(-.9, .9), R.uniform(-.7, .3), -.06), (R.uniform(.14, .3), R.uniform(.14, .3), R.uniform(.08, .2)), (R.uniform(-.3, .3), R.uniform(-.3, .3), R.random() * 3))
    b.worn(.015, .012, .16); bake({"r": p, "b": b}, "isle", reach=.8, budget=2000)
def obelisk():
    p = Part(); p.box((0, 0, .1), (.8, .8, .2)); p.box((0, 0, .26), (.62, .62, .14)); p.box((0, 0, 1.25), (.46, .46, 1.9), taper=.68); p.box((0, 0, 2.32), (.31, .31, .26), taper=.05); p.worn(.018, .01, .2); g = Part()
    for z in (.7, 1.0, 1.3, 1.6, 1.9): w = .13 * R.uniform(.7, 1.1); y = -.235 + (z - .3) * .038; g.box((0, y, z), (w, .02, .03)); g.box((R.choice((-1, 1)) * w * .4, y, z + .06), (.03, .02, .13))
    bake({"b": p, "g": g}, "obelisk", 0.0)

ALL = {f.__name__: f for f in (chimney, dormer, column, arcade, pilaster, niche, gate, furnace, gear, chain, crucible, pillar, capital, spire, ruin, stub, stalagmites, needle, crystals, icicles, bones, tree, mushrooms, house, window, shelf, maw, isle, obelisk)}
for n in (list(ALL) if sys.argv[-1] == "all" else sys.argv[sys.argv.index("--") + 1:]):
    R = random.Random(sum(map(ord, n))); ALL[n]()
