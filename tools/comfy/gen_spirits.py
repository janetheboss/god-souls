"""The hunter's cat and wolf, the knight's war horse, the mage's elemental and four stands and the monk's five temple pillars, his golden hands and his lotus seat: painted, then (bodies3d.py's way) made solid by gen_3d.py.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_spirits.py paint|solid [name[:take] ...]   or: fist (the closed hand, out of the open one)   -> tools/_gen/spirits/, tools/_gen/m3d/
The elemental then goes through tools/rig3d.py like every body; the pillars are copied to art/models/p_<name>.glb.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
import sdxl
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "tools", "_gen", "spirits")
PILLAR = "one single tall stone temple pillar standing exactly vertical, full length visible from base to top, {}, square carved base, weathered pale stone with traces of red lacquer and gold leaf, front view, plain flat grey background, even soft studio light, highly detailed painterly realism"
SAY = {
    "elemental": "full body front view of one towering muscular elemental spirit guardian of pale white marble and crystal, smooth faceless mask with two empty glowing eyes, crown of sharp crystal shards, colossal shoulders and huge arms with segmented crystal armour plates, big clenched fists, glowing cracks running over the bare stone chest, narrow waist, broad belt of runes with hanging stone plates, standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, legs apart, character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism",
    # what the elemental truly is, once a set calls it by its name (HelpersData.STANDS)
    "stand_star": "full body front view of one towering bare chested muscular titan spirit, skin deep indigo blue like a night sky sprinkled with tiny glowing stars, short swept back white hair, golden sun shaped shoulder guards, golden bracers, broad golden belt with a short dark blue cloth skirt, bare indigo legs with golden greaves, stern noble face with glowing golden eyes, empty hands clenched into big fists, standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, legs apart, character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism",
    "stand_dawn": "full body front view of one tall majestic guardian spirit of polished gold and white porcelain armour, statue of a dawn deity, small crown of sun rays, calm mask face with rose glowing eyes, folded scarab wing plates on the shoulders, engraved climbing vines and flowers, long white and gold cloth panels at the belt, open hands, standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, legs apart, character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism",
    "stand_fuse": "full body front view of one lean broad shouldered golem spirit of ash grey stone with glowing orange lava cracks all over, smooth blank face mask with two glowing eyes, a riveted black iron vest, huge black iron gauntlets, coiled fuse cords around the forearms, belt of small round black bombs, stone legs with iron boots, empty hands clenched into fists, standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, legs apart, character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism",
    "stand_king": "full body front view of one huge heavy golem spirit of dark steel plates and clear glowing blue ice, tall crown of icicles, stern frozen face with an ice beard, a round glowing hourglass of ice set in the breastplate, massive ice shoulder plates, colossal ice gauntlets, short armoured skirt, thick armoured legs, empty hands clenched into fists, standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, legs apart, character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism",
    "bell": PILLAR.format("a huge ornate bronze temple bell hanging at the top under a small carved roof, bands of engraved sutras"),
    "dragon": PILLAR.format("one great scaled dragon carved coiling around it from bottom to top, its roaring horned head with open jaws leaning out at the top"),
    "tiger": PILLAR.format("one large carved roaring tiger crouching on top of it with bared fangs, lightning patterns carved along the shaft"),
    "turtle": "one massive stone statue of a giant tortoise with a mossy rocky carapace carrying a short thick carved stone pillar on its back, sturdy legs, plain flat grey background, front three quarter view, even soft studio light, highly detailed painterly realism",
    "wind": PILLAR.format("one slender serpentine cloud dragon with long whiskers and a flowing mane carved winding around it, swirling carved wind and cloud patterns, jade green and white, its elegant head raised above the top"),
    "palm": "one single giant golden open hand of a temple statue, palm facing the viewer, fingers straight up and close together, thumb slightly apart, mystic sigils engraved in the palm, ornate bracelet at the wrist, polished ancient gold with dark patina in the lines, cut off cleanly below the wrist, plain flat grey background, even soft studio light, highly detailed realistic sculpture",
    "pet_cat": "one single sleek black panther cat with yellow glowing eyes, short glossy black fur, lean and muscular, long tail, standing on four legs, whole animal visible from nose to tail, front three quarter view, plain flat light grey background, even soft studio light, highly detailed realistic",
    "pet_wolf": "one single big dark grey wolf, thick rough fur, bared fangs, amber eyes, a leather collar with iron studs, standing on four legs, whole animal visible from nose to tail, front three quarter view, plain flat light grey background, even soft studio light, highly detailed realistic",
    "horse": "one single powerful armoured medieval war horse, ornate steel barding with gilded edges on head neck and chest, long mane, empty saddle, standing on four straight legs, whole animal visible, front three quarter view, plain flat light grey background, even soft studio light, highly detailed realistic",
    "lotus": "one single carved stone lotus flower throne, wide open, three rings of pointed curling petals around a flat round seat in the middle, pale rose marble with gilded petal edges, seen from slightly above, plain flat grey background, even soft studio light, highly detailed realistic sculpture",
}


def fist(src, out):
    """The open palm, its fingers curled in: everything above the knuckles is wound round a rod lying across the palm. (No painter here can close a hand.)"""
    import json, struct
    b = bytearray(open(src, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 28 + n
    def view(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        return np.frombuffer(b, "<f4", a["count"] * 3, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 3), a
    for m in j["meshes"]:
        for q in m["primitives"]:
            P, a = view(q["attributes"]["POSITION"]); N, _ = view(q["attributes"]["NORMAL"]); P, N = P.copy(), N.copy()
            thumb = np.clip((P[:, 0] - .1) / .06, 0, 1) * (P[:, 1] < .22)      # it folds over them
            ang = np.where(P[:, 1] > .06, np.clip(P[:, 1] - .06, 0, None) / .088, 0) * (1 - thumb)
            r, y, z = .1 - P[:, 2] * .75, P[:, 1], P[:, 2]
            on = ang > 0
            P[:, 1] = np.where(on, .06 + r * np.sin(ang), y); P[:, 2] = np.where(on, .1 - r * np.cos(ang), z)
            c, s = np.cos(ang), np.sin(ang); N[:, 1], N[:, 2] = N[:, 1] * c - N[:, 2] * s, N[:, 1] * s + N[:, 2] * c
            t = thumb * 1.25; c, s = np.cos(t), np.sin(t); x, z = P[:, 0] - .1, P[:, 2] + .02
            P[:, 0], P[:, 2] = .1 + x * c - z * s, -.02 + x * s + z * c + thumb * .06
            for arr, i in ((P, q["attributes"]["POSITION"]), (N, q["attributes"]["NORMAL"])):
                _, a = view(i); v = j["bufferViews"][a["bufferView"]]; o = base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
                b[o:o + arr.size * 4] = arr.astype("<f4").tobytes()
    open(out, "wb").write(bytes(b)); print("fist", out)


BODIES = ("elemental", "stand_star", "stand_dawn", "stand_fuse", "stand_king", "pet_cat", "pet_wolf", "horse")      # what walks: through tools/rig3d.py
NO = "cape, cloak, robe, sword, staff, person, multiple views, two pillars, building, text, watermark, frame, blurry, cropped, cut off, colourful background, weapon, nude"
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); names = sys.argv[2:] or list(SAY)
    if sys.argv[1] == "paint":
        for n in names:
            for t in range(3):
                sdxl.t2i(os.path.join(OUT, f"{n}_{t}.png"), SAY[n], seed=7300 + 41 * list(SAY).index(n) + t, w=1024 if n in BODIES + ("turtle", "lotus") else 768, h=1024, neg=NO, style=""); print(n, t, flush=True)
    elif sys.argv[1] == "fist":
        M = os.path.join(os.path.dirname(os.path.dirname(HERE)), "art", "models"); fist(os.path.join(M, "p_palm.glb"), os.path.join(M, "p_fist.glb"))
    else:
        import gen_3d
        for a in names:
            n, t = a.split(":"); cut = os.path.join(OUT, f"cut_{n}.png"); sdxl.cut_file(os.path.join(OUT, f"{n}_{t}.png"), cut)
            p = np.asarray(Image.open(cut).convert("RGBA")).astype(float) / 255; p[..., :3] = .07 + .93 * p[..., :3] ** .72
            Image.fromarray((p * 255).clip(0, 255).astype("uint8")).save(cut)
            try: gen_3d.make(n if n in BODIES else "p_" + n, cut, 40000 if n in BODIES else 9000 if n in ("palm", "lotus") else 16000)
            except BaseException as e: print("FAILED", n, repr(e)[:300], flush=True)
