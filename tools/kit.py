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

# --- what stands alone in the open: monuments, wrecks, remains (Terrain "marks"); each about 2.6 wide, its foot at 0 -----------------------------------
def steps(p, w, d, n, rise=.12, inn=.22):
    for i in range(n): p.box((0, 0, rise * (i + .5)), (w - inn * 2 * i, d - inn * 2 * i, rise))
    return n * rise
def candle(o, g, x, y, z, h): o.lathe([(.035, 0), (.04, h * .5), (.032, h)], 7, (x, y, z)); g.spike((x, y, z + h), (x, y, z + h + .1), .022, 5, rows=3)
def skull(o, c, r, turn=0.0):
    m = Matrix.Rotation(turn, 3, "Z"); at = lambda x, y, z: tuple(Vector(c) + m @ Vector((x * r, y * r, z * r)))
    o.ball(at(0, 0, .2), r, 2, (.82, 1, .86)); o.ball(at(0, -.72, -.32), r * .55, 2, (.9, .8, .8))
def colossus():      # the head of a fallen giant of stone, and his hand beside it
    p = Part(); p.ball((-.35, .1, .55), .78, 4, (.82, .95, 1.12)); bm = p.bm
    for v in bm.verts:
        x, y, z = v.co.x + .35, v.co.y - .1, v.co.z - .55
        if y < 0:
            for s in (-1, 1):
                d = math.hypot((x - s * .27) / 1.35, z - .15); v.co.y += .27 * math.exp(-(d / .12) ** 2)       # eyes
                d = math.hypot((x - s * .27) / 1.7, z - .36); v.co.y -= .17 * math.exp(-(d / .08) ** 2)     # brow
            v.co.y -= .34 * math.exp(-(x / .09) ** 2) * math.exp(-((z - .02) / .2) ** 2)      # nose
            v.co.y += .13 * math.exp(-((z + .31) / .04) ** 2) * math.exp(-(x / .24) ** 2); v.co.y -= .1 * math.exp(-((z + .55) / .16) ** 2) * math.exp(-(x / .22) ** 2)      # mouth, chin
    for a in range(9): t = math.pi * a / 8; p.box((-.35 + math.cos(t) * .72, .02, .98 + math.sin(t) * .42), (.2, .5, .34), (0, -t + math.pi / 2, 0), .55)      # his crown
    bmesh.ops.rotate(p.bm, cent=(-.35, .1, .4), matrix=Matrix.Rotation(-.3, 3, "Y") @ Matrix.Rotation(-.72, 3, "X"), verts=p.bm.verts)
    p.box((.95, -.1, .2), (.62, .5, .4), (.1, .15, .3))
    for k in range(4): x = .72 + k * .16; p.tube([(x, -.32, .3), (x + .02, -.62, .42), (x + .03, -.78, .22), (x + .02, -.8, .02)], [.085, .08, .07, .05], 7)
    p.tube([(.68, .0, .3), (.45, -.25, .4), (.42, -.45, .2)], [.1, .09, .06], 7)
    for _ in range(12): a = R.random() * 6.28; d = R.uniform(.9, 1.35); p.box((math.cos(a) * d, math.sin(a) * d * .7, .05), (R.uniform(.12, .34), R.uniform(.12, .3), R.uniform(.1, .2)), (R.uniform(-.4, .4), R.uniform(-.4, .4), R.random() * 3))
    p.worn(0, .022, .1, 3.0, .05); bake({"b": p}, "colossus", 0.0, budget=5200, smooth=55)
def sarcophagus():      # a tomb on steps, whoever lies in it carved on the lid; candles still burn
    p = Part(); z = steps(p, 2.5, 1.5, 2); p.box((0, 0, z + .26), (1.7, .72, .5), taper=1.06); p.box((0, 0, z + .54), (1.9, .88, .1)); p.box((0, 0, z + .04), (1.86, .86, .08))
    for x in (-.6, -.2, .2, .6): p.box((x, -.37, z + .27), (.26, .05, .3)); p.box((x, -.4, z + .27), (.05, .04, .34))
    p.box((-.05, 0, z + .66), (1.2, .34, .14), taper=.8); p.ball((.68, 0, z + .7), .14, 2); p.box((.1, 0, z + .76), (.7, .05, .05)); p.box((.32, 0, z + .77), (.05, .24, .05)); p.box((-.72, 0, z + .7), (.12, .26, .18)); p.worn(.016, .01, .13)
    o = Part(); g = Part()
    for x, y, h in ((-1.05, -.55, .2), (-.94, -.6, .12), (1.04, -.56, .24), (.95, -.62, .14), (1.1, -.46, .1), (-1.1, .5, .16)): candle(o, g, x, y, .14, h)
    bake({"b": p, "o": o, "g": g}, "sarcophagus", 0.0, reach=.6)
def altar():      # steps, a slab, a bowl of fire on it, skulls about its foot
    p = Part(); z = steps(p, 2.6, 1.9, 3); p.box((0, .1, z + .22), (.9, .5, .44), taper=.82); p.box((0, .1, z + .5), (1.4, .8, .13)); p.lathe([(.12, 0), (.1, .06), (.3, .14), (.36, .26), (.3, .26), (.2, .16)], 12, (0, .1, z + .56)); p.worn(.018, .012, .15)
    for s in (-1, 1): p.box((s * 1.0, .5, z + .1), (.26, .26, .9), taper=.7); p.box((s * 1.0, .5, z + .6), (.36, .36, .1))
    o = Part(); g = Part(); g.ball((0, .1, z + .76), .22, 2, (1.1, 1.1, .5))
    for k in range(9): a = -math.pi * (k + .5) / 9; d = 1.25; skull(o, (math.cos(a) * d, math.sin(a) * .95, .08), .1, R.uniform(-.5, .5))
    for x, h in ((-.52, .2), (-.4, .12), (.5, .16), (.6, .24)): candle(o, g, x, -.1, z + .56, h)
    bake({"b": p, "o": o, "g": g}, "altar", 0.0, reach=.7)
def anvil():      # as large as a cart, the hammer still leaning on it
    p = Part(); steps(p, 2.3, 1.5, 1, .2); p.worn(.02, .012, .2); i = Part(); i.box((0, 0, .32), (1.0, .66, .24), taper=.8); i.box((0, 0, .54), (.6, .4, .24)); i.box((.05, 0, .78), (1.3, .52, .26)); i.spike((.68, 0, .8), (1.32, 0, .84), .24, 8, rows=5); i.box((-.72, 0, .83), (.3, .42, .14))
    h = Vector((-.95, -.45, .3)); i.box((-.98, -.5, .38), (.5, .34, .34), (0, .3, .4)); i.tube([(-.9, -.42, .5), (-.45, -.12, 1.3)], [.05, .045], 7); i.worn(.02, .01, .16, chips=.02); g = Part()
    for _ in range(26): g.ball((R.uniform(-.2, .9), R.uniform(-.62, -.42), .22 + abs(R.gauss(0, .03))), R.uniform(.03, .08), 1)
    g.box((.15, -.02, .925), (.62, .12, .04)); bake({"b": p, "i": i, "g": g}, "anvil", 0.0, reach=.6)
def lighthammer():      # the knight's hammer of light: it lies flat, its head towards +x, the middle of its weight at the origin
    i = Part(); q = math.pi / 2; side = Matrix.Rotation(-q, 3, "X")
    i.box((.34, 0, 0), (.30, .36, .30))
    for d in (1, -1):      # two striking faces: a neck, then a broad face with a worn rim
        i.lathe([(.125, .15), (.125, .22), (.205, .27), (.215, .40), (.19, .43), (.15, .44)], 8, (.34, 0, 0), side if d > 0 else side.inverted(), math.pi / 8)
    i.worn(.014, .006, .08, 3.0, .012)
    y = Part()
    for d in (1, -1):
        y.lathe([(.222, .285), (.232, .30), (.232, .325), (.222, .34)], 8, (.34, 0, 0), side if d > 0 else side.inverted(), math.pi / 8)
        y.lathe([(.15, .165), (.155, .18), (.15, .195)], 8, (.34, 0, 0), side if d > 0 else side.inverted(), math.pi / 8)
    for z in (1, -1):      # a raised frame on its broad side
        for a, b in (((.34, .155, 0), (.27, .022)), ((.34, -.155, 0), (.27, .022))): y.box((a[0], a[1], z * .155), (b[0], b[1], .03))
        for x in (.215, .465): y.box((x, 0, z * .155), (.022, .33, .03))
    y.box((.52, 0, 0), (.07, .2, .2), taper=.9); y.spike((.53, 0, 0), (.70, 0, 0), .06, 6, 0, 0, 4)      # the thorn in front
    y.lathe([(.07, 0), (.075, .03), (.055, .07), (.05, .10)], 10, (.19, 0, 0), Matrix.Rotation(-q, 3, "Y"))      # the collar
    y.ball((-.70, 0, 0), .07, 2, (.9, 1, 1)); y.lathe([(.05, 0), (.055, .03), (.045, .05)], 10, (-.62, 0, 0), Matrix.Rotation(-q, 3, "Y")); y.worn(.006, .002, .07, 3.0, .004)
    w = Part(); w.tube([(.2 - .84 * k / 14, 0, 0) for k in range(15)], [.042 if k % 2 else .036 for k in range(15)], 8)
    for k in range(11):      # leather wound about it
        x = -.16 - k * .043; w.tube([(x + .022 * math.cos(t) * .5, math.cos(t) * .047, math.sin(t) * .047) for t in [math.tau * j / 9 for j in range(10)]], .014, 5)
    g = Part()
    for z in (1, -1):      # a sign cut into it, and light in it
        g.box((.34, 0, z * .158), (.19, .026, .022)); g.box((.34, 0, z * .158), (.026, .22, .022))
        for a in (1, -1): g.box((.34 + .06 * a, .06, z * .158), (.018, .07, .02), (0, 0, .78 * a)); g.box((.34 + .06 * a, -.06, z * .158), (.018, .07, .02), (0, 0, -.78 * a))
    bake({"i": i, "y": y, "w": w, "g": g}, "lighthammer", None, reach=.35, budget=1000, smooth=30)
def roots():      # the stump of a tree that was older than the gods, its roots like arches
    p = Part(); p.tube([(0, 0, -.1), (.02, 0, .4), (-.03, .02, .8), (.02, 0, 1.12)], [.78, .52, .46, .5], 16)
    for v in p.bm.verts:
        if v.co.z > 1.0: v.co.z += .5 * noise.noise(v.co * 3.7)
    for k in range(11):
        a = math.tau * k / 11 + R.uniform(-.2, .2); l = R.uniform(1.0, 1.45); h = R.uniform(.2, .55); c, s = math.cos(a), math.sin(a) * .78; b = R.uniform(-.25, .25)
        p.tube([(c * .3, s * .3, .55), (c * .62, s * .62, .3 + h * .5), (c * l * .7 - s * b, s * l * .7 + c * b, h * .5), (c * l, s * l, .06), (c * (l + .22), s * (l + .22), -.1)], [.2, .17, .12, .08, .02], 7)
    p.worn(0, .035, .16, 4, 0); g = Part(); m = Part()
    for k in range(7): a = R.random() * 6.28; d = R.uniform(.7, 1.2); r = R.uniform(.07, .15); x, y = math.cos(a) * d, math.sin(a) * d * .75; m.tube([(x, y, 0), (x, y, r * 1.6)], [r * .3, r * .25], 6); g.lathe([(r, 0), (r * .8, r * .4), (.02, r * .7)], 10, (x, y, r * 1.6))
    bake({"t": p, "o": m, "u": g}, "roots", 0.0, budget=4200, smooth=60)
def menhirs():      # standing stones, older than any road; signs burn in them
    p = Part(); g = Part()
    for k in range(6):
        a = math.tau * k / 6 + .3; x, y = math.cos(a) * 1.02, math.sin(a) * .74; h = R.uniform(.95, 1.6) if k not in (4,) else .5; t = -a + math.pi / 2; p.box((x, y, h / 2 - .05), (.42, .26, h), (R.uniform(-.09, .09), R.uniform(-.1, .1), -t + math.pi), .76)
        if h > .6:
            for q in range(3): g.box((x + R.uniform(-.06, .06), y - .16, h * (.35 + .18 * q)), (R.uniform(.05, .13), .03, .025), (0, R.choice((0, .8, -.8)), 0))
    p.lathe([(.5, 0), (.5, .16), (.42, .2)], 12); p.worn(.03, .035, .14, 2.6, .07); bake({"b": p, "g": g}, "menhirs", 0.0)
def orrery():      # brass rings about a small sun, turning no longer
    p = Part(); z = steps(p, 2.2, 1.7, 2); p.lathe([(.42, 0), (.3, .12), (.2, .3), (.26, .42), (.16, .5)], 12, (0, 0, z)); p.worn(.016, .01, .15); i = Part(); c = Vector((0, 0, z + 1.12))
    for r, a, b in ((.78, .3, .1), (.64, -.7, .5), (.5, 1.1, -.3)):
        m = Matrix.Rotation(a, 3, "X") @ Matrix.Rotation(b, 3, "Y"); i.tube([c + m @ Vector((math.cos(q) * r, math.sin(q) * r, 0)) for q in [math.tau * j / 28 for j in range(29)]], .03, 6); q = m @ Vector((r, 0, 0)); i.ball(tuple(c + q), .085, 2)
    i.tube([(0, 0, z + .45), (0, 0, z + 1.9)], .025, 6); g = Part(); g.ball(tuple(c), .19, 3); bake({"b": p, "i": i, "g": g}, "orrery", 0.0, reach=.5)
def skullbeast():      # the skull of something that ate elephants, horns and all
    o = Part(); o.ball((0, .25, .62), .62, 3, (.95, 1.0, .8)); o.box((0, -.5, .42), (.62, .95, .42), (.24, 0, 0), .8); o.ball((0, -.95, .3), .27, 2, (1.1, .8, .7))
    for s in (-1, 1): o.ball((s * .42, -.02, .6), .2, 2, (1, .8, .8)); o.tube([(s * .42, .3, .9), (s * .95, .42, 1.2), (s * 1.3, .2, 1.05), (s * 1.42, -.25, .62), (s * 1.24, -.6, .5)], [.2, .17, .13, .08, .01], 9, .85)
    for v in o.bm.verts:
        for s in (-1, 1):
            d = (v.co - Vector((s * .3, -.28, .66))).length
            if d < .24: v.co += Vector((-s * .1, .2, -.05)) * (1 - d / .24)
    for s in (-1, 1):
        for k in range(6): o.spike((s * .25, -.98 + k * .17, .22), (s * (.27 + .03 * k), -1.02 + k * .17, -.05), .06, 6, rows=3)
    o.worn(0, .022, .13, 3.4, .03); k = Part()
    for s in (-1, 1): k.ball((s * .27, -.27, .66), .135, 2)
    bake({"o": o, "k": k}, "skullbeast", 0.0, budget=4200, smooth=60)
def cart():      # it carried the dead; one wheel gave way
    w = Part(); t = .16
    for k in range(6): w.box((-.05, -.5 + k * .2, .52), (1.9, .18, .05), (0, t, 0))
    for s in (-1, 1):
        for z in (.68, .86): w.box((-.05, s * .58, z), (1.9, .05, .15), (0, t, 0))
        for x in (-.9, -.3, .3, .85): w.box((x, s * .62, .74 - x * t), (.07, .06, .5), (0, t, 0))
        w.tube([(.85, s * .3, .38), (1.5, s * .34, .1)], .045, 6)
    i = Part()
    for x, y, tilt in ((-.45, -.8, 0.0), (-.45, .8, 0.0), (.75, -1.05, 1.35)):
        m = Matrix.Rotation(tilt, 3, "X"); c = Vector((x, y, .42 if tilt == 0 else .08)); w.tube([c + m @ Vector((math.cos(q) * .4, 0, math.sin(q) * .4)) for q in [math.tau * j / 18 for j in range(19)]], .05, 6)
        for k in range(8): q = math.tau * k / 8; w.tube([c, c + m @ Vector((math.cos(q) * .4, 0, math.sin(q) * .4))], .026, 5)
        w.ball(tuple(c), .09, 1)
    s_ = Part()      # what lies on it under a cloth
    for k in range(5): s_.ball((-.75 + k * .33, R.uniform(-.2, .2), .74 - (-.75 + k * .33) * t), .3, 2, (1.1, 1.2, .62))
    s_.worn(0, .04, .14, 3, 0); w.lathe([(.2, 0), (.26, .2), (.26, .36), (.2, .56)], 12, (1.05, .55, 0)); w.lathe([(.18, -.28), (.24, 0), (.18, .28)], 12, (1.15, .02, .22), Matrix.Rotation(1.57, 3, "Y")); w.worn(.008, .006, .3, chips=.01); bake({"w": w, "o": s_}, "cart", 0.0, reach=.6, budget=4000)
def well():      # its rope is gone; something is still down there
    p = Part(); n = 14
    for r in range(3):
        for k in range(n): a = math.tau * (k + .5 * (r % 2)) / n; p.box((math.cos(a) * .66, math.sin(a) * .62, .11 + r * .2), (.24, .28, .19), (0, 0, a))
    p.worn(.02, .014, .14); w = Part()
    for s in (-1, 1): w.box((s * .74, 0, .85), (.12, .12, 1.7)); w.box((s * .6, 0, 1.3), (.07, .08, .5), (0, -s * .7, 0))
    w.box((0, 0, 1.42), (1.7, .1, .1)); w.lathe([(.1, -.45), (.1, .45)], 10, (0, 0, 1.2), Matrix.Rotation(1.57, 3, "Y"))
    for s in (-1, 1):
        for k in range(5): w.box((0, s * (.08 + k * .11), 1.78 - k * .1), (1.9, .15, .03), (-s * .72, 0, R.uniform(-.02, .02)))
    w.lathe([(.13, 0), (.17, .26), (.15, .26)], 10, (.82, -.62, 0)); w.worn(.008, .005, .3, chips=.01); g = Part(); g.lathe([(.02, .3), (.55, .3)], 14); bake({"b": p, "w": w, "q": g}, "well", 0.0, reach=.7)
def tomes():      # towers of books, a lectern among them, candles on whatever was at hand
    b = Part(); w = Part(); o = Part(); g = Part(); steps(w, 2.4, 1.6, 1, .1)
    for x, y, n in ((-.85, .1, 13), (-.5, .45, 19), (-.95, -.45, 6), (.8, .35, 17), (1.0, -.2, 9), (.45, .5, 11), (.62, -.5, 4), (-.35, -.55, 3)):
        z = .1; a = R.random()
        for k in range(n): h = R.uniform(.045, .095); a += R.uniform(-.3, .3); b.box((x + R.uniform(-.03, .03), y + R.uniform(-.03, .03), z + h / 2), (R.uniform(.3, .4), R.uniform(.22, .28), h - .006), (0, 0, a)); z += h
        if R.random() < .75: candle(o, g, x, y, z, R.uniform(.1, .2))
    w.box((0, -.05, .5), (.13, .13, .9)); w.box((0, -.05, .14), (.5, .4, .08)); w.box((0, -.1, 1.0), (.62, .46, .05), (.5, 0, 0)); w.worn(.008, .004, .3, chips=.005); o.box((-.13, -.12, 1.05), (.25, .36, .03), (.5, .1, 0)); o.box((.13, -.12, 1.05), (.25, .36, .03), (.5, -.1, 0)); bake({"p": b, "w": w, "o": o, "g": g}, "tomes", 0.0, reach=.5)
def fountain():      # it runs, though not with water, everywhere
    p = Part(); p.lathe([(1.18, 0), (1.18, .1), (1.06, .14), (1.06, .34), (1.16, .38), (1.16, .46), (1.0, .46), (.98, .24), (.1, .22)], 18, (0, 0, 0)); p.lathe([(.3, .2), (.18, .34), (.15, .7), (.24, .8), (.6, .92), (.64, 1.0), (.54, 1.0), (.4, .9), (.1, .88)], 16); p.lathe([(.12, .9), (.09, 1.2), (.2, 1.3), (.26, 1.36), (.18, 1.36)], 12)
    for v in p.bm.verts: v.co.y *= .86
    p.ball((0, 0, 1.48), .12, 2, (1, 1, 1.3)); p.worn(.014, .012, .14); u = Part(); u.lathe([(.02, .37), (1.02, .37)], 18); u.lathe([(.02, .965), (.56, .965)], 16)
    for v in u.bm.verts: v.co.y *= .86
    for k in range(6): a = math.tau * k / 6 + .2; u.tube([(math.cos(a) * .58, math.sin(a) * .5, .97), (math.cos(a) * .68, math.sin(a) * .58, .84), (math.cos(a) * .72, math.sin(a) * .62, .38)], [.03, .035, .05], 6)
    bake({"b": p, "q": u}, "fountain", 0.0, reach=.7)
def boat():      # wrecked, half her planks gone
    w = Part(); L = 1.45
    def hull(t, s, q): wide = .62 * (1 - abs(t) ** 2.4) + .03; return (t * L, s * wide * math.sin(q * 1.45 + .06), .12 + .62 * (1 - math.cos(q * 1.5)) + .34 * abs(t) ** 3)
    for s in (-1, 1):
        for k in range(6):
            if (s, k) in ((1, 3), (-1, 2)): continue
            q = (k + .5) / 6; a, b = (-1, 1) if (s, k) not in ((1, 4), (-1, 4), (-1, 3)) else ((-1, .1) if s > 0 else (-.2, 1)); w.tube([hull(a + (b - a) * j / 12, s, q) for j in range(13)], .062, 5, .7)
        for t in (-.7, -.4, -.1, .2, .5, .78): w.tube([hull(t, s, q / 6) for q in range(8)], .04, 5)
    w.tube([hull(-1, 0, 1), (-L * .98, 0, .3), (0, 0, .06), (L * .98, 0, .3), hull(1, 0, 1), (L * 1.06, 0, 1.35)], .07, 6); w.tube([(.15, .1, .2), (.3, .35, 1.0), (.35, .5, 1.55)], [.08, .07, .05], 7); w.box((-.45, 0, .5), (.2, 1.0, .05)); w.box((.55, 0, .52), (.2, .9, .05))
    bmesh.ops.rotate(w.bm, cent=(0, 0, .1), matrix=Matrix.Rotation(.26, 3, "X"), verts=w.bm.verts); w.worn(0, .012, .3, 4, .01); bake({"w": w}, "boat", 0.0, reach=.6, budget=4600)
def cage():      # on its gibbet, someone still in it
    p = Part(); steps(p, 1.7, 1.2, 1, .16); p.worn(.02, .012, .2); w = Part(); w.box((-.55, 0, 1.0), (.17, .17, 1.8)); w.box((-.1, 0, 1.84), (1.1, .14, .14)); w.box((-.3, 0, 1.56), (.09, .1, .6), (0, .75, 0)); w.worn(.01, .006, .2, chips=.01); i = Part(); c = (.3, 0)
    for z, r in ((.36, .3), (.8, .34), (1.2, .3)): i.tube([(c[0] + math.cos(q) * r, math.sin(q) * r, z) for q in [math.tau * j / 16 for j in range(17)]], .028, 5)
    for k in range(9): a = math.tau * k / 9; i.tube([(c[0] + math.cos(a) * .3, math.sin(a) * .3, .36), (c[0] + math.cos(a) * .34, math.sin(a) * .34, .8), (c[0] + math.cos(a) * .3, math.sin(a) * .3, 1.2), (c[0], 0, 1.5)], .02, 5)
    i.tube([(c[0], 0, 1.48), (c[0], 0, 1.8)], .03, 5); i.lathe([(.02, .34), (.3, .34)], 12, (c[0], 0, 0)); o = Part(); skull(o, (.3, -.02, .98), .12); o.tube([(.3, 0, .4), (.31, .02, .85)], .035, 6)
    for k in range(4): o.tube([(.3 + math.cos(q) * .13, .02 + math.sin(q) * .1, .58 + k * .07) for q in [math.tau * j / 10 for j in range(11)]], .016, 4)
    for s in (-1, 1): o.tube([(.3, 0, .4), (.3 + s * .12, -.2, .48), (.3 + s * .1, -.24, .36)], .024, 5)
    bake({"b": p, "w": w, "i": i, "o": o}, "cage", 0.0, reach=.5)
def heart():      # it has not stopped
    p = Part(); p.ball((0, 0, .72), .62, 4, (1, .85, 1.08)); p.ball((-.36, .05, 1.08), .34, 3); p.ball((.34, .08, 1.12), .28, 3)
    p.tube([(.05, .05, 1.2), (.12, .1, 1.55), (.42, .12, 1.72), (.62, .1, 1.5)], [.17, .15, .13, .1], 9); p.tube([(-.25, .05, 1.3), (-.42, .1, 1.65), (-.36, .2, 1.95)], [.12, .1, .07], 8)
    for k in range(9): a = math.tau * k / 9 + R.uniform(-.2, .2); l = R.uniform(1.0, 1.4); c, s = math.cos(a), math.sin(a) * .8; p.tube([(c * .4, s * .4, .5), (c * .75, s * .75, .3 + R.uniform(0, .25)), (c * l, s * l, .04), (c * (l + .25), s * (l + .25), -.08)], [.15, .11, .09, .02], 7)
    p.worn(0, .05, .13, 3.2, 0); u = Part()
    for k in range(8): a = R.random() * 6.28; b = R.uniform(-.4, .9); u.ball((math.cos(a) * math.cos(b) * .57, math.sin(a) * math.cos(b) * .5, .72 + math.sin(b) * .58), R.uniform(.06, .13), 2)
    bake({"m": p, "u": u}, "heart", 0.0, budget=4600, smooth=70)
def throne():      # broken, and too large for anyone who ever lived
    p = Part(); z = steps(p, 2.5, 1.8, 3, .11); p.box((0, .15, z + .2), (.95, .8, .4)); p.box((0, .52, z + .85), (.95, .18, 1.3), taper=.9)
    for s in (-1, 1): p.box((s * .52, .1, z + .42), (.18, .8, .5)); p.box((s * .52, -.28, z + .72), (.24, .24, .12)); p.spike((s * .4, .52, z + 1.4), (s * .55, .5, z + 1.95 - (.3 if s > 0 else 0)), .12, 5, rows=4)
    p.spike((0, .52, z + 1.4), (0, .5, z + 1.75), .15, 5, rows=4); p.box((.95, -.55, .3), (.3, .26, .2), (.3, .4, .6)); p.worn(.02, .016, .14); o = Part(); g = Part(); skull(o, (.05, .05, z + .52), .13, .3); skull(o, (-.9, -.6, .32), .1, -.4)
    for s in (-1, 1): candle(o, g, s * 1.0, -.35, .11 * 2, .2); candle(o, g, s * .9, -.45, .11 * 2, .12)
    bake({"b": p, "o": o, "g": g}, "throne", 0.0, reach=.8)
# --- what lies on the floor; nobody stumbles over it: no higher than a shin -------------------------------------------------------------------------------
def turf():      # a tuft of grass, blades bent every way
    p = Part()
    for k in range(17):
        a = R.random() * 6.28; d = R.uniform(0, .12); l = R.uniform(.1, .26); h = R.uniform(.12, .3); x, y = math.cos(a) * d, math.sin(a) * d; w = Vector((-math.sin(a), math.cos(a), 0)) * R.uniform(.011, .02); q = [Vector((x, y, 0)), Vector((x + math.cos(a) * l * .3, y + math.sin(a) * l * .3, h * .7)), Vector((x + math.cos(a) * l, y + math.sin(a) * l, h * R.uniform(.7, 1.05)))]
        v = [p.bm.verts.new(q[0] - w), p.bm.verts.new(q[0] + w), p.bm.verts.new(q[1] + w * .8), p.bm.verts.new(q[1] - w * .8), p.bm.verts.new(q[2])]; p.bm.faces.new([v[0], v[1], v[2], v[3]]); p.bm.faces.new([v[3], v[2], v[4]])
    bake({"l": p}, "turf", 0.0, reach=.2, smooth=90)
def fern():
    p = Part()
    for k in range(7):
        a = math.tau * k / 7 + R.uniform(-.3, .3); c, s = math.cos(a), math.sin(a); L = R.uniform(.26, .42); pr = None
        for j in range(8):
            t = j / 7; q = Vector((c * L * t, s * L * t, .2 * math.sin(t * 2.5))); w = Vector((-s, c, 0)) * (.085 * math.sin(math.pi * min(t + .12, 1)) + .004)
            now = (p.bm.verts.new(q - w * (1 if j % 2 else .5) - Vector((0, 0, .02))), p.bm.verts.new(q), p.bm.verts.new(q + w * (1 if j % 2 else .5) - Vector((0, 0, .02))))
            if pr: p.bm.faces.new([pr[0], pr[1], now[1], now[0]]); p.bm.faces.new([pr[1], pr[2], now[2], now[1]])
            pr = now
    bake({"l": p}, "fern", 0.0, reach=.2, smooth=90)
def flags():      # paving stones heaved up and broken
    p = Part()
    for k in range(9): a = R.random() * 6.28; d = .5 * math.sqrt(k / 9); s = R.uniform(.16, .36); p.box((math.cos(a) * d, math.sin(a) * d, .01 + R.uniform(0, .03)), (s, s * R.uniform(.6, 1), .07), (R.uniform(-.2, .2), R.uniform(-.2, .2), R.random() * 3))
    p.worn(.012, .01, .12, 3, .04); bake({"b": p}, "flags", 0.0, reach=.3)
def gravel():
    p = Part()
    for k in range(16): a = R.random() * 6.28; d = .42 * math.sqrt(R.random()); r = R.uniform(.025, .085) * (1.2 - d); p.ball((math.cos(a) * d, math.sin(a) * d, r * .3), r, 1, (R.uniform(.8, 1.3), R.uniform(.8, 1.2), .7))
    p.worn(0, .012, .1, 9, 0); bake({"b": p}, "gravel", 0.0, reach=.2)
def remains():      # a man, some time ago
    o = Part(); skull(o, (-.3, -.05, .07), .085, .6); o.tube([(-.2, 0, .05), (.0, .04, .06), (.16, .02, .05)], .022, 5)
    for k in range(5):
        x = -.14 + k * .055
        for s in (-1, 1): o.tube([(x, .02, .06), (x + .01, .02 + s * .08, .11 - k * .008), (x + .02, .02 + s * .12, .03)], .012, 4)
    for a, l, x, y in ((.4, .28, .2, -.08), (-.3, .3, .22, .1), (1.4, .2, -.12, .2), (2.2, .18, -.1, -.2), (.1, .26, .42, -.1), (-.1, .24, .45, .14)): d = Vector((math.cos(a), math.sin(a), 0)) * l / 2; c = Vector((x, y, .03)); o.tube([c - d, c + d], .02, 5); o.ball(tuple(c - d), .03, 1); o.ball(tuple(c + d), .03, 1)
    bake({"o": o}, "remains", 0.0, reach=.2, smooth=70)
def skulls():
    o = Part()
    for k in range(7): a = R.random() * 6.28; d = .24 * math.sqrt(k / 7); skull(o, (math.cos(a) * d, math.sin(a) * d, .07 + (.1 if k == 0 else 0)), .085, R.uniform(-1.2, 1.2))
    bake({"o": o}, "skulls", 0.0, reach=.25, smooth=70)
def creepers():      # roots that have found their way over the floor
    p = Part()
    for k in range(5):
        a = R.random() * 6.28; q = Vector((R.uniform(-.2, .2), R.uniform(-.2, .2), .02)); pts = [q.copy()]
        for j in range(8): a += R.uniform(-.55, .55); q = q + Vector((math.cos(a), math.sin(a), 0)) * .15; q.z = .015 + .05 * max(math.sin(j * 1.3 + k), 0); pts.append(q.copy())
        p.tube(pts, [.05 * (1 - j / 9.5) + .006 for j in range(9)], 6)
    p.worn(0, .008, .1, 8, 0); bake({"t": p}, "creepers", 0.0, reach=.2, smooth=70)
def lights():      # candles, stuck to the floor in their own wax
    o = Part(); g = Part()
    for k in range(8): a = R.random() * 6.28; d = .17 * math.sqrt(k / 8); h = R.uniform(.05, .2) * (1.1 - d * 3); candle(o, g, math.cos(a) * d, math.sin(a) * d, 0, h)
    o.ball((0, 0, 0), .2, 2, (1, .9, .12)); bake({"o": o, "g": g}, "lights", 0.0, reach=.15, smooth=60)
def folios():      # books someone dropped, some open
    b = Part(); o = Part()
    for k in range(6): a = R.random() * 6.28; d = .32 * math.sqrt(k / 6 + .05); b.box((math.cos(a) * d, math.sin(a) * d, .03 + R.uniform(0, .02)), (.2, .15, .05), (R.uniform(-.1, .1), R.uniform(-.1, .1), R.random() * 6))
    for x, y, a in ((.12, -.2, .4), (-.3, .1, 1.9)): q = Vector((math.cos(a), math.sin(a), 0)); [o.box((x + s * q.x * .07, y + s * q.y * .07, .035), (.14, .19, .02), (0, s * .16, a)) for s in (-1, 1)]
    for _ in range(9): o.box((R.uniform(-.5, .5), R.uniform(-.45, .45), .008), (.11, .15, .004), (R.uniform(-.06, .06), 0, R.random() * 6))
    bake({"p": b, "o": o}, "folios", 0.0, reach=.2)
def shards():
    p = Part()
    for k in range(9): a = R.random() * 6.28; d = .2 * math.sqrt(k / 9); h = R.uniform(.08, .24) * (1.2 - d * 2.4); up = Vector((math.cos(a) * .9, math.sin(a) * .9, 1)).normalized(); p.lathe([(.04, 0), (.045, h * .6), (.004, h)], 6, (math.cos(a) * d, math.sin(a) * d, -.01), up.to_track_quat("Z", "Y").to_matrix(), R.random())
    p.bm.normal_update(); bake({"c": p}, "shards", 0.0, reach=.2, smooth=10)
def scrap():      # iron: cogs, links, a blade
    i = Part()
    for x, y, r in ((-.2, .05, .14), (.16, .16, .09)):
        i.lathe([(r * .35, 0), (r, 0), (r, .035), (r * .35, .035)], 14, (x, y, .01))
        for k in range(9): a = math.tau * k / 9; i.box((x + math.cos(a) * r, y + math.sin(a) * r, .028), (.045, .035, .035), (0, 0, a))
    for k in range(5): x = .02 + k * .085; i.tube([(x + math.cos(q) * .055, -.2 + math.sin(q) * (.03 if k % 2 else .034) + .03 * math.sin(k * 1.7), .02 + (.02 if k % 2 else 0)) for q in [math.tau * j / 8 for j in range(9)]], .012, 4)
    i.box((.3, 0, .015), (.05, .5, .014), (0, 0, .5)); i.box((.42, -.2, .02), (.16, .03, .03), (0, 0, .5)); bake({"i": i}, "scrap", 0.0, reach=.15)
def growths():      # what the flesh grows where one walks
    p = Part(); u = Part()
    for k in range(5): a = R.random() * 6.28; d = .3 * math.sqrt(k / 5); r = R.uniform(.07, .15); p.ball((math.cos(a) * d, math.sin(a) * d, 0), r * 1.3, 2, (1.2, 1.1, .5)); u.ball((math.cos(a) * d, math.sin(a) * d, r * .42), r * .6, 2)
    p.worn(0, .015, .08, 7, 0); bake({"m": p, "u": u}, "growths", 0.0, reach=.2, smooth=70)

# --- six more places ------------------------------------------------------------------------------------------------
def cloth(p, a, b, drop, n=7, rows=6, torn=.35, wave=.05):
    """a torn sheet hung from a to b"""
    a = Vector(a); b = Vector(b); d = b - a; side = Vector((-d.y, d.x, 0)).normalized(); ends = [drop * R.uniform(1 - torn, 1) for _ in range(n + 1)]
    g = [[p.bm.verts.new(a + d * (i / n) + side * (wave * math.sin(i * 1.7 + j * .8) * j / rows) + Vector((R.uniform(-.012, .012), 0, -ends[i] * j / rows))) for j in range(rows + 1)] for i in range(n + 1)]
    for i in range(n):
        for j in range(rows):
            if j > 2 and R.random() < .09: continue
            p.bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
    return p
def wheel_of(p, c, r, m=None, spokes=8, rim=.05):
    m = m or Matrix(); c = Vector(c); p.tube([c + m @ Vector((math.cos(q) * r, 0, math.sin(q) * r)) for q in [math.tau * j / 20 for j in range(21)]], rim, 6); p.ball(tuple(c), rim * 2, 1)
    for k in range(spokes): q = math.tau * k / spokes; p.tube([c, c + m @ Vector((math.cos(q) * r, 0, math.sin(q) * r))], rim * .55, 5)
def wreck():      # a ship broke her back here; the ribs of her stand out of the sand
    w = Part(); L = 1.75
    def rib(t, s, q): wide = .8 * (1 - max(t, 0) ** 2.2 * .96) * (1 - .25 * max(-t, 0)); a = q * 1.75; return Vector((t * L + .1 * q, s * wide * math.sin(a), .95 * (1 - math.cos(a)) * (1 + .25 * abs(t)) - .12))
    for k in range(11):
        t = -.95 + k * .185
        for s in (-1, 1):
            far = (1.0 if s > 0 else .55) * R.uniform(.6, 1.0); w.tube([rib(t, s, far * j / 8) for j in range(9)], [.075 - .035 * j / 8 for j in range(9)], 6)
    for s, rows, a, b in ((1, 5, -.95, .62), (-1, 2, -.95, .3)):
        for k in range(rows):
            q = .12 + k * .15; z = b * R.uniform(.5, 1.0); w.tube([rib(a + (z - a) * j / 9, s, q) * 1.02 for j in range(10)], .066, 4, .45)
    w.tube([(-L, 0, .9), (-L * 1.0, 0, .05), (0, 0, -.1), (L * .9, 0, .05), (L * 1.12, 0, .55), (L * 1.24, 0, 1.3)], [.07, .09, .1, .1, .08, .05], 7)
    w.tube([(-.1, .05, 0), (.15, .1, 1.1), (.42, .15, 2.1)], [.11, .09, .07], 8); w.tube([(-.3, .1, 1.75), (1.0, .22, 1.35)], .045, 6); w.tube([(1.0, -.9, .03), (-.5, -1.05, .05)], [.05, .085], 7)
    w.snap(2.0, .07, 0); w.worn(0, .012, .3, 4, .012); p = Part(); cloth(p, (-.25, .07, 1.72), (.95, .19, 1.34), .75, 9, 7, .6, .07); bake({"w": w, "p": p}, "wreck", 0.0, reach=.6, budget=5200)
def anchor():      # of something far larger than the wreck beside it
    i = Part(); q = Matrix.Rotation(.5, 3, "Y"); f = lambda x, z: tuple(q @ Vector((x, 0, z)) + Vector((-.25, 0, .3)))
    i.tube([f(0, 0), f(0, 1.9)], [.1, .07], 8); i.tube([f(math.sin(a) * .85, .85 - math.cos(a) * .85) for a in [-1.25 + 2.5 * k / 12 for k in range(13)]], [.05 + .05 * math.sin(math.pi * k / 12) for k in range(13)], 8)
    for s in (-1, 1): a = 1.2 * s; i.box(f(math.sin(a) * .8, .85 - math.cos(a) * .8 + .04), (.28, .3, .06), (0, .5 - s * .9, 0))
    i.tube([f(0, 1.72) if s == 0 else tuple(Vector(f(0, 1.72)) + Vector((0, s, 0))) for s in (-.55, 0, .55)], .05, 7); i.tube([tuple(Vector(f(0, 2.05)) + q @ Vector((math.cos(a) * .15, 0, math.sin(a) * .15))) for a in [math.tau * k / 12 for k in range(13)]], .035, 6)
    for k in range(9): c = Vector((.95 + k * .12, -.1 - k * .05 + .06 * math.sin(k), .05)); i.tube([c + Vector((math.cos(a) * .085, math.sin(a) * (.045 if k % 2 else .02), math.sin(a) * (.01 if k % 2 else .045))) for a in [math.tau * j / 8 for j in range(9)]], .02, 5)
    i.worn(0, .012, .14, 6, .01); b = Part()
    for k in range(7): a = R.random() * 6.28; b.ball((-.2 + math.cos(a) * .6, math.sin(a) * .4, 0), R.uniform(.12, .26), 2, (1.2, 1, .7))
    b.worn(0, .03, .1, 4); bake({"i": i, "b": b}, "anchor", 0.0, reach=.5)
def pilings():      # what is left of a quay
    w = Part()
    for x, y, h in ((-.5, -.2, 1.0), (-.15, .15, 1.25), (.25, -.1, .8), (.55, .2, 1.1), (.05, -.45, .45)): w.tube([(x, y, -.6), (x + R.uniform(-.05, .05), y, h)], [.1, .085], 8)
    w.snap(.35, .08, .1); w.tube([(-.5, -.2, .6), (-.15, .15, .55), (.25, -.1, .5), (.55, .2, .62)], .028, 5); w.box((-.15, -.02, .78), (1.0, .14, .05), (0, .12, .5)); w.worn(0, .012, .16, 6, .012); bake({"w": w}, "pilings", 0.0, reach=.4)
def kelp():      # a heap of weed the tide left
    p = Part()
    for k in range(26):
        a = R.random() * 6.28; d = .2 * math.sqrt(R.random()); q = Vector((math.cos(a) * d * 1.5, math.sin(a) * d * .8, .012 + .05 * (1 - d * 4))); a = R.random() * 6.28; pr = None; broad = R.uniform(.016, .03)
        for j in range(6):
            a += R.uniform(-.9, .9); q = q + Vector((math.cos(a), math.sin(a), 0)) * .034; q.z = max(q.z - .006 + R.uniform(-.008, .012), .008); w = Vector((-math.sin(a), math.cos(a), R.uniform(-.5, .5))) * broad * math.sin(math.pi * (j + .7) / 6.4)
            now = (p.bm.verts.new(q - w), p.bm.verts.new(q + w))
            if pr: p.bm.faces.new((pr[0], pr[1], now[1], now[0]))
            pr = now
    bake({"l": p}, "kelp", 0.0, reach=.12, smooth=90)
def drift():      # what the sea gave back
    t = Part(); t.tube([(-.5, 0, .05), (-.2, .07, .07), (.1, .02, .05), (.45, -.1, .06)], [.035, .055, .05, .02], 7); t.tube([(-.1, .05, .07), (.05, .22, .13), (.1, .34, .11)], [.03, .022, .008], 6); t.tube([(-.3, -.2, .03), (.2, -.3, .04)], [.03, .018], 6); t.worn(0, .012, .09, 9, .01); bake({"t": t}, "drift", 0.0, reach=.2, smooth=70)
def boards_(turn, name):      # one cell of a walk over the water; he goes along x, or along y
    w = Part(); X, Y = (.6, .762); long, over = (X, Y) if not turn else (Y, X); n = 5; at = (lambda a, b, z: (a, b, z)) if not turn else (lambda a, b, z: (b, a, z))
    for k in range(n):
        a = -long / 2 + long * (k + .5) / n; l = over * R.uniform(.9, 1.06); s = (long / n * R.uniform(.82, .95), l, .05); w.box(at(a, R.uniform(-.025, .025), -.03 + R.uniform(-.008, .008)), s if not turn else (s[1], s[0], s[2]), (R.uniform(-.015, .015), R.uniform(-.015, .015), R.uniform(-.045, .045)))
    for s in (-1, 1): w.box(at(0, s * over * .3, -.1), (long, .08, .09) if not turn else (.08, long, .09))
    w.worn(.008, .006, .12, 7, .012); bake({"w": w}, name, None, reach=.25, budget=1400)
def boardsx(): boards_(False, "boardsx")
def boardsy(): boards_(True, "boardsy")
def post():      # it carries the walk, and a rope
    w = Part(); w.tube([(0, 0, -.9), (R.uniform(-.02, .02), 0, .42)], [.06, .05], 7); w.tube([(math.cos(a) * .06, math.sin(a) * .06, .3 + a * .004) for a in [math.tau * k / 8 for k in range(17)]], .016, 4); w.worn(0, .008, .1, 9, .01); bake({"w": w}, "post", None, reach=.2, budget=700)
def hut():      # somebody lives out here, on legs, and has a light in the window
    w = Part(); s = Part(); g = Part(); k_ = Part(); z = .75
    for x in (-.7, 0, .7):
        for y in (-.5, .5): w.tube([(x * 1.06, y * 1.06, -.3), (x, y, z)], .06, 7)
    for k in range(9): w.box((-.9 + k * .225, -.05, z), (.2, 1.5, .05), (0, 0, R.uniform(-.02, .02)))
    for k in range(9): x = -.68 + k * .17; w.box((x, -.45, z + .42 + R.uniform(-.02, .02)), (.155, .05, .84)) if k not in (2, 5, 6) else None
    for sx in (-1, 1):
        for k in range(6): w.box((sx * .76, -.38 + k * .17, z + .42), (.05, .155, .84))
    w.box((-.34, -.46, z + .74), (.2, .05, .2)); w.box((-.34, -.46, z + .13), (.2, .05, .28)); g.box((-.34, -.44, z + .45), (.17, .02, .34)); k_.box((.25, -.43, z + .38), (.34, .02, .76)); w.box((.25, -.46, z + .8), (.4, .06, .08))
    for sy in (-1, 1):
        for r in range(6):
            for k in range(8): s.box((-.92 + k * .262, sy * (.1 + r * .135), z + 1.42 - r * .115), (.27, .2, .045), (-sy * .72 + R.uniform(-.06, .06), 0, R.uniform(-.06, .06)))
    for k in range(4): w.box((.25, -.85 - k * .12, z - .12 - k * .17), (.42, .1, .04))
    w.tube([(.75, -.72, z), (.8, -.74, z + .75), (.62, -.76, z + .85)], .03, 5); g.ball((.62, -.76, z + .68), .05, 1); w.worn(.008, .007, .2, 6, .012); s.worn(0, .012, .16, 6, 0); bake({"w": w, "s": s, "g": g, "k": k_}, "hut", 0.0, reach=.7, budget=5200)
def reeds():
    p = Part(); t = Part()
    for k in range(20):
        a = R.random() * 6.28; d = .26 * math.sqrt(R.random()); h = R.uniform(.55, 1.15); l = R.uniform(.02, .22); x, y = math.cos(a) * d, math.sin(a) * d; w = Vector((-math.sin(a), math.cos(a), 0)) * .014; q = [Vector((x, y, 0)), Vector((x + math.cos(a) * l * .3, y + math.sin(a) * l * .3, h * .6)), Vector((x + math.cos(a) * l, y + math.sin(a) * l, h))]
        v = [p.bm.verts.new(q[0] - w), p.bm.verts.new(q[0] + w), p.bm.verts.new(q[1] + w), p.bm.verts.new(q[1] - w), p.bm.verts.new(q[2])]; p.bm.faces.new([v[0], v[1], v[2], v[3]]); p.bm.faces.new([v[3], v[2], v[4]])
        if k % 4 == 0: t.tube([(x, y, 0), (x, y, h * .98)], .008, 4); t.tube([(x, y, h * .9), (x, y, h * .93), (x, y, h * 1.06), (x, y, h * 1.09)], [.008, .028, .028, .006], 6)
    bake({"l": p, "t": t}, "reeds", 0.0, reach=.25, smooth=90)
def willow():      # it weeps
    t = Part(); l = Part(); trunk = [(0, 0, -.15), (.08, 0, .5), (-.04, .05, 1.1), (.1, .08, 1.7)]; t.tube(trunk, [.26, .18, .15, .11], 9)
    for k in range(6): a = math.tau * k / 6 + .3; t.tube([(0, 0, .25), (math.cos(a) * .3, math.sin(a) * .3, .06), (math.cos(a) * .62, math.sin(a) * .58, -.05)], [.12, .08, .02], 6)
    for k in range(9):
        a = math.tau * k / 9 + R.uniform(-.2, .2); r = R.uniform(.55, 1.0); top = Vector((.1, .08, 1.65)); e = Vector((math.cos(a) * r, math.sin(a) * r * .85, R.uniform(1.75, 2.25))); t.tube([top, top.lerp(e, .5) + Vector((0, 0, .22)), e], [.08, .045, .015], 6)
        for j in range(9):
            f = R.uniform(.35, 1.05); q = top.lerp(e, f) + Vector((R.uniform(-.1, .1), R.uniform(-.1, .1), .18 * math.sin(f * 3))); h = R.uniform(.6, 1.35); b = R.random() * 6.28; w = Vector((math.cos(b), math.sin(b), 0)) * .035; pr = None
            for m in range(6): c = q + Vector((math.cos(a), math.sin(a), 0)) * .05 * m - Vector((0, 0, h * (m / 5) ** 1.2)); u = w * (1 - m / 5.6) * (1.25 if m % 2 else .8); now = (l.bm.verts.new(c - u), l.bm.verts.new(c + u)); (l.bm.faces.new((pr[0], pr[1], now[1], now[0])) if pr else None); pr = now
    t.worn(0, .03, .14, 5, .01); bake({"t": t, "l": l}, "willow", 0.0, reach=.5, smooth=80, budget=5000)
def basalt():      # the lava cooled into pillars
    p = Part(); r = .21
    for a in range(-4, 5):
        for b in range(-3, 4):
            x = (a + b * .5) * r * 1.74; y = b * r * 1.5; d = math.hypot(x / 1.25, y / .85)
            if d > 1 or R.random() < d * .25: continue
            h = max(1.75 * (1 - d * .85) * R.uniform(.72, 1.1), .12); p.lathe([(r * .985, -.1), (r * .985, h), (r * .9, h + .02)], 6, (x, y, 0), Matrix.Rotation(R.uniform(-.03, .03), 3, "X"), math.pi / 6)
    p.worn(.012, .008, .3, 3, .03); bake({"b": p}, "basalt", 0.0, reach=.6, smooth=25, budget=5000)
def vent():      # the mountain breathes here
    p = Part(); rows = []; n = 20; g = Part()
    def at(k, r, z):
        a = math.tau * k / n; u = Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, z)); e = 1 + .16 * noise.noise(u); return (math.cos(a) * r * e, math.sin(a) * r * .88 * e, z + .07 * noise.noise(Vector((k * .9, z, 0))))
    for z, r in ((-.05, 1.15), (.12, .98), (.34, .74), (.62, .5), (.86, .36), (.98, .3), (.9, .22), (.7, .17)): rows.append([p.bm.verts.new(at(k, r, z)) for k in range(n)])
    for a, b in zip(rows, rows[1:]):
        for k in range(n): p.bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    p.worn(0, .05, .1, 4.5, 0); g.lathe([(.02, .76), (.24, .76)], 14)
    for a in (4.3, 5.1, 3.6): g.tube([(math.cos(a) * r * 1.03, math.sin(a) * r * .9, z) for r, z in ((.3, .97), (.4, .84), (.55, .6), (.8, .34), (1.05, .1))], [.035, .045, .035, .05, .03], 5, .6)
    bake({"b": p, "g": g}, "vent", 0.0, reach=.5, budget=4500)
def trebuchet():      # it has thrown its last
    w = Part(); i = Part(); b = Part()
    for s in (-1, 1):
        w.box((0, s * .5, .08), (2.3, .15, .15)); w.tube([(-.75, s * .5, .1), (0, s * .32, 1.55)], .075, 6); w.tube([(.75, s * .5, .1), (0, s * .32, 1.55)], .075, 6); w.box((0, s * .43, .72), (.95, .08, .1))
    for x in (-1.0, -.35, .35, 1.0): w.box((x, 0, .1), (.14, 1.15, .12))
    d = Vector((math.cos(.62), 0, math.sin(.62))); c = Vector((0, 0, 1.52)); w.tube([c - d * .7, c, c + d * 1.75], [.12, .1, .05], 7); i.tube([(0, -.42, 1.52), (0, .42, 1.52)], .05, 8); e = c - d * .7; w.box(tuple(e - Vector((0, 0, .32))), (.5, .5, .46)); i.box(tuple(e - Vector((0, 0, .2))), (.53, .53, .05)); i.box(tuple(e - Vector((0, 0, .46))), (.53, .53, .05))
    for k in range(6): b.ball((e.x + R.uniform(-.17, .17), R.uniform(-.17, .17), e.z - .05), .12, 2)
    t = c + d * 1.75; w.tube([t, t + Vector((.12, .03, -.5)), t + Vector((.02, .1, -1.05))], .014, 4)
    for k in range(5): b.ball((1.2 + R.uniform(-.2, .25), -.55 + R.uniform(-.2, .2), .1 + (.16 if k == 4 else 0)), .14, 2, (1, 1, .92))
    b.worn(0, .02, .1, 5); w.worn(.01, .007, .22, 5, .012); bake({"w": w, "i": i, "b": b}, "trebuchet", 0.0, reach=.6, budget=4200)
def stakes():      # sharpened, and set against horsemen
    w = Part(); w.tube([(-.8, 0, .36), (.8, 0, .36)], .07, 7)
    for k in range(7):
        x = -.72 + k * .24
        for s in (-1, 1): a = Vector((x + s * .05, s * .42, 0)); b = Vector((x + s * .05 + R.uniform(-.05, .05), -s * .42, R.uniform(.7, .9))); w.tube([a, a.lerp(b, .86), b], [.045, .04, .004], 6)
    w.worn(0, .008, .2, 8, .01); i = Part(); i.lathe([(.13, 0), (.15, .03), (.1, .12), (.02, .15)], 10, (.5, -.3, .0)); bake({"w": w, "i": i}, "stakes", 0.0, reach=.4)
def palisade():      # the trench's edge, 1.0 wide: stakes of every length, wattle between
    w = Part()
    for k in range(7): x = -.45 + k * .15; h = R.uniform(.75, 1.2); w.tube([(x, 0, -.1), (x + R.uniform(-.03, .03), .02, h * .88), (x, .02, h)], [.07, .062, .008], 7)
    for z in (.3, .62): w.tube([(-.52 + j * .13, (.075 if j % 2 else -.06), z + R.uniform(-.02, .02)) for j in range(9)], .028, 5)
    w.worn(0, .01, .14, 7, .012); bake({"w": w}, "palisade", 0.0, reach=.3, budget=1800)
def standard():      # nobody came back for it
    w = Part(); p = Part(); w.tube([(0, 0, -.1), (.12, 0, 1.3), (.32, .02, 2.25)], [.045, .04, .03], 7); w.tube([(-.1, -.02, 2.0), (.72, .04, 1.82)], .026, 6); cloth(p, (-.06, -.03, 1.98), (.68, .03, 1.82), 1.05, 8, 8, .55, .09); i = Part(); i.spike((.32, .02, 2.25), (.36, .02, 2.55), .05, 6, 0, 0, 3)
    for x, y, a in ((-.45, -.25, .5), (.55, -.3, -.7), (.35, .35, .3)): w.tube([(x, y, 0), (x + math.sin(a) * .5, y, math.cos(a) * .75)], .018, 5)
    i.ball((-.35, .1, .04), .17, 2, (1, 1, .7)); i.lathe([(.26, 0), (.25, .03), (.1, .07), (.02, .08)], 14, (.3, -.4, .01), Matrix.Rotation(.25, 3, "X")); w.worn(0, .006, .2, 8, .01); bake({"w": w, "p": p, "i": i}, "standard", 0.0, reach=.4)
def arrows():      # they fell where they fell
    w = Part(); l = Part()
    for k in range(7):
        a = R.random() * 6.28; d = .3 * math.sqrt(R.random()); x, y = math.cos(a) * d, math.sin(a) * d; t = Vector((R.uniform(-.25, .05), R.uniform(.05, .3), 1)).normalized(); h = R.uniform(.22, .36); w.tube([(x, y, 0), tuple(Vector((x, y, 0)) + t * h)], .008, 4); e = Vector((x, y, 0)) + t * h
        for s in range(3): q = Vector((math.cos(s * 2.09), math.sin(s * 2.09), 0)) * .024; l.bm.faces.new([l.bm.verts.new(v) for v in (e, e + q, e + q - t * .07, e - t * .08)])
    bake({"w": w, "p": l}, "arrows", 0.0, reach=.1, smooth=80)
def shields():      # and what they wore
    i = Part(); w = Part(); w.lathe([(.2, 0), (.2, .025), (.02, .045)], 14, (-.12, .05, .03), Matrix.Rotation(.18, 3, "Y")); i.lathe([(.06, 0), (.05, .04), (.01, .06)], 10, (-.12, .05, .065)); i.tube([(-.12 + math.cos(a) * .2, .05 + math.sin(a) * .2, .045 - math.cos(a) * .036) for a in [math.tau * k / 16 for k in range(17)]], .014, 5); i.box((.2, -.1, .02), (.5, .045, .012), (0, .03, .6)); i.box((.03, -.215, .025), (.03, .16, .025), (0, 0, .6)); i.ball((.22, .2, .03), .1, 2, (1, 1, .8)); w.tube([(-.35, -.25, .02), (.25, -.3, .03)], .014, 5); i.worn(0, .006, .1, 9, .008); bake({"i": i, "w": w}, "shields", 0.0, reach=.15)
def flight():      # one cell of stairs, two deep: each tread leans back to the ground, so that he can walk on it
    p = Part(); n = 7; D = 1.54
    for k in range(n):
        y = -D / 2 + D * (k + .5) / n; d = D / n; h = .1
        v = [p.bm.verts.new(q) for q in ((-.3, y - d / 2, -.05), (.3, y - d / 2, -.05), (.3, y - d / 2, h), (-.3, y - d / 2, h), (.3, y + d / 2, .012), (-.3, y + d / 2, .012))]; p.bm.faces.new((v[0], v[1], v[2], v[3])); p.bm.faces.new((v[3], v[2], v[4], v[5]))
    bmesh.ops.subdivide_edges(p.bm, edges=p.bm.edges[:], cuts=2, use_grid_fill=True)
    for v in p.bm.verts:
        if v.co.z > .05: c = noise.noise(v.co * 5); v.co.y += .025 * c; v.co.z -= .025 * max(noise.noise(v.co * 9), 0)
    bake({"b": p}, "flight", None, reach=.3, smooth=30, budget=2200)
def cheek():      # the wall beside a flight; it comes down with the steps, a bowl of fire on its foot
    p = Part(); g = Part()
    for k in range(5): h = .34 + k * .36; p.box((0, -.68 + k * .32, h / 2), (.34, .33, h)); p.box((0, -.68 + k * .32, h + .04), (.42, .36, .08))
    p.box((0, -.98, .32), (.46, .36, .64)); p.box((0, -.98, .67), (.54, .44, .08)); p.lathe([(.1, .7), (.2, .8), (.24, .92), (.18, .92), (.14, .84)], 12, (0, -.98, 0)); p.worn(.016, .01, .18, 4, .03); g.ball((0, -.98, .9), .14, 2, (1, 1, .6)); g.spike((0, -.98, .9), (.03, -.98, 1.22), .09, 6); bake({"b": p, "g": g}, "cheek", 0.0, reach=.5)
def belfry():      # one stroke for every thousand steps
    p = Part(); steps(p, 2.1, 1.3, 2, .12); i = Part(); w = Part()
    for s in (-1, 1): p.box((s * .78, 0, 1.0), (.24, .3, 1.6), (0, 0, 0), .86); p.box((s * .78, 0, .32), (.36, .42, .2))
    p.worn(.016, .01, .18, 4, .03); w.box((0, 0, 1.86), (2.2, .2, .18)); w.box((0, 0, 2.02), (1.6, .14, .1)); i.lathe([(.5, .55), (.52, .62), (.44, .74), (.39, 1.0), (.37, 1.25), (.3, 1.42), (.12, 1.52), (.02, 1.53)], 20); i.tube([(0, 0, 1.5), (0, 0, 1.8)], .05, 6)
    for z in (.72, 1.18): i.tube([(math.cos(a) * (.45 if z < 1 else .385), math.sin(a) * (.45 if z < 1 else .385), z) for a in [math.tau * k / 20 for k in range(21)]], .018, 5)
    w.tube([(-.1, -.75, .9), (.35, -.6, .95)], .06, 7); w.tube([(.1, -.66, .95), (.25, -.1, 1.8)], .012, 4); w.worn(.01, .007, .22, 5, .012); i.worn(0, .008, .14, 5, .006); bake({"b": p, "i": i, "w": w}, "belfry", 0.0, reach=.6, budget=4200)
def stele():      # every one who climbed has his name on it
    p = Part(); steps(p, 1.1, .8, 2, .12); p.box((0, 0, 1.05), (.72, .22, 1.62), (0, 0, 0), .92); p.lathe([(.33, -.11), (.33, .11)], 18, (0, 0, 1.84), Matrix.Rotation(1.571, 3, "X")); p.box((0, 0, .36), (.86, .36, .22)); p.worn(.016, .01, .14, 4, .03); k = Part()
    for c in range(4):
        for r in range(11):
            if R.random() < .8: k.box((-.24 + c * .16, -.118, 1.66 - r * .1), (R.uniform(.05, .09), .012, R.uniform(.03, .06)), (R.uniform(-.05, .05), R.uniform(-.3, .3), 0))
    bake({"b": p, "k": k}, "stele", 0.0, reach=.5)
def lamp():      # stone, with a flame in it
    p = Part(); g = Part(); p.lathe([(.3, 0), (.3, .1), (.16, .16), (.1, .24), (.1, .72), (.18, .8), (.3, .86), (.3, .92)], 8)
    for s in range(4): a = math.tau * (s + .5) / 4; p.box((math.cos(a) * .24, math.sin(a) * .24, 1.07), (.08, .08, .32), (0, 0, a))
    p.lathe([(.42, 1.22), (.4, 1.28), (.2, 1.42), (.07, 1.47), (.09, 1.56), (.02, 1.64)], 8); p.worn(.012, .01, .12, 5, .03); g.ball((0, 0, 1.06), .11, 2, (1, 1, 1.2)); bake({"b": p, "g": g}, "lamp", 0.0, reach=.4)
def cog_(p, c, r, teeth, thick, spokes=5, hub=.2, rim=.18, m=None):
    m = m or Matrix(); n = teeth * 4; ring = []
    for z in (-thick / 2, thick / 2):
        for rr in ([r * (1 - rim)] * n, [r * (1.0 if k % 4 in (0, 1) else .89) for k in range(n)]): ring.append([p.bm.verts.new(Vector(c) + m @ Vector((math.cos(math.tau * k / n) * rr[k], math.sin(math.tau * k / n) * rr[k], z))) for k in range(n)])
    for a, b in ((1, 0), (2, 3), (0, 2), (3, 1)):
        for k in range(n): p.bm.faces.new((ring[a][k], ring[a][(k + 1) % n], ring[b][(k + 1) % n], ring[b][k]))
    for s in range(spokes): a = math.tau * s / spokes; v = Vector((math.cos(a), math.sin(a), 0)); q = m.to_3x3() @ Matrix.Rotation(a, 3, "Z"); e = q.to_euler(); g = bmesh.ops.create_cube(p.bm, size=1.0)["verts"]; p._add(g, Matrix.Translation(Vector(c) + m @ (v * r * .5)) @ q.to_4x4() @ Matrix.Diagonal((r * .74, r * .11, thick * .7, 1)))
    p.lathe([(r * hub, -thick * .8), (r * hub, thick * .8), (r * hub * .5, thick * 1.1)], 14, c, m.to_3x3())
def cog():      # it lies flat, far down, and turns
    p = Part(); cog_(p, (0, 0, 0), 1.0, 22, .16); cog_(p, (0, 0, .14), .46, 14, .1, 3); bmesh.ops.recalc_face_normals(p.bm, faces=p.bm.faces); p.bm.normal_update(); bake({"j": p}, "cog", None, reach=.4, smooth=30, budget=5000)
def clockface():      # twice a man's height, and stopped
    i = Part(); g = Part(); p = Part(); steps(p, 2.0, .9, 1, .16); p.worn(.016, .01, .18, 4, .03); up = Matrix.Rotation(1.571, 3, "X"); c = Vector((0, 0, 1.28))
    i.lathe([(1.02, -.1), (1.08, -.06), (1.08, .06), (1.02, .1), (.92, .1), (.92, -.1)], 36, tuple(c), up); g.lathe([(.9, -.02), (.9, .02)], 32, (0, .06, 1.28), up); cog_(i, (.3, -.02, 1.12), .4, 14, .05, 4, m=up); cog_(i, (-.28, -.03, 1.48), .3, 12, .05, 4, m=up)
    for k in range(12): a = math.tau * k / 12; i.box((math.sin(a) * .8, -.1, 1.28 + math.cos(a) * .8), (.05, .05, .18), (0, a, 0))
    for a, l in ((.5, .72), (2.2, .5)): i.box((math.sin(a) * l * .42, -.16, 1.28 + math.cos(a) * l * .42), (.06, .03, l), (0, a, 0))
    for s in (-1, 1): i.tube([(s * .85, .1, .16), (s * .72, .2, .6), (s * .6, .1, .5)], .07, 7)
    bmesh.ops.recalc_face_normals(i.bm, faces=i.bm.faces); i.bm.normal_update(); bake({"i": i, "g": g, "b": p}, "clockface", 0.0, reach=.5, budget=5600)
def boiler():      # still warm
    i = Part(); g = Part(); lie = Matrix.Rotation(1.571, 3, "Y"); i.lathe([(.1, -1.0), (.4, -.96), (.52, -.84), (.52, .84), (.4, .96), (.1, 1.0)], 20, (0, 0, .72), lie)
    for x in (-.8, -.27, .27, .8):
        i.tube([(x, math.cos(a) * .535, .72 + math.sin(a) * .535) for a in [math.tau * k / 20 for k in range(21)]], .03, 5)
        for k in range(10): a = math.pi * k / 9; i.ball((x, -math.cos(a) * .56, .72 + math.sin(a) * .56), .022, 1)
    for x in (-.6, .6): i.box((x, 0, .14), (.18, .9, .28))
    i.lathe([(.16, 0), (.16, .5), (.22, .54), (.22, .62), (.14, .62)], 12, (-.45, .1, 1.2)); i.tube([(.55, .1, 1.2), (.55, .1, 1.5), (.75, .1, 1.66), (1.2, .1, 1.66), (1.32, .1, 1.5), (1.32, .1, 0)], .085, 9); i.tube([(.1, -.45, .9), (.1, -.72, .9), (.1, -.78, .7), (.1, -.78, 0)], .05, 8)
    i.lathe([(.22, 0), (.24, .05), (.18, .07)], 16, (-1.02, 0, .62), Matrix.Rotation(-1.571, 3, "Y")); g.box((.35, -.53, .72), (.22, .04, .2)); i.box((.35, -.54, .84), (.3, .06, .04)); i.box((.35, -.54, .6), (.3, .06, .04)); wheel_of(i, (.1, -.85, .95), .14, None, 5, .018); i.worn(0, .005, .2, 6, .004); bake({"i": i, "g": g}, "boiler", 0.0, reach=.5, budget=4600)
def pistons():      # three of them, the middle one stuck halfway
    i = Part(); p = Part(); p.box((0, 0, .12), (1.7, .7, .24)); p.worn(.016, .01, .2, 4, .03)
    for x, h in ((-.55, .9), (0, 1.25), (.55, .62)): i.lathe([(.24, .2), (.24, .78), (.28, .8), (.28, .88), (.1, .9)], 14, (x, 0, 0)); i.lathe([(.075, .85), (.075, .85 + h)], 10, (x, 0, 0)); i.lathe([(.17, 0), (.19, .04), (.17, .14)], 12, (x, 0, .85 + h)); i.tube([(x, -.24, .5), (x, -.42, .5), (x, -.42, .2)], .035, 6)
    i.worn(0, .004, .2, 6, .004); bake({"i": i, "b": p}, "pistons", 0.0, reach=.5, budget=3600)

ALL = {f.__name__: f for f in (wreck, anchor, pilings, kelp, drift, boardsx, boardsy, post, hut, reeds, willow, basalt, vent, trebuchet, stakes, palisade, standard, arrows, shields, flight, cheek, belfry, stele, lamp, cog, clockface, boiler, pistons, lighthammer, colossus, sarcophagus, altar, anvil, roots, menhirs, orrery, skullbeast, cart, well, tomes, fountain, boat, cage, heart, throne, turf, fern, flags, gravel, remains, skulls, creepers, lights, folios, shards, scrap, growths, chimney, dormer, column, arcade, pilaster, niche, gate, furnace, gear, chain, crucible, pillar, capital, spire, ruin, stub, stalagmites, needle, crystals, icicles, bones, tree, mushrooms, house, window, shelf, maw, isle, obelisk)}
for n in (list(ALL) if sys.argv[-1] == "all" else sys.argv[sys.argv.index("--") + 1:]):
    R = random.Random(sum(map(ord, n))); ALL[n]()
