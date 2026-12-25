"""Which model lies on the ground for which item -> art/models/loot.json {id: [model, "#tint"]}.
Helms and pauldrons have their own (wr_<id>), a weapon is its family's (w_<family>); of the rest each takes, among the models built for
its kind, the one whose picture is most like its own, tinted towards its own colours. Run after building models (rig3d.py wr_<id>...).
"""
import json, os, re, sys
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); M = os.path.join(ROOT, "art", "models")
sys.path.insert(0, os.path.join(ROOT, "tools"))
rows = re.findall(r'\["(\w+)", "[^"]+", "(?:legendary|set)", "(\w+)", "(\w*)"', open(os.path.join(ROOT, "scripts", "data", "relics_data.gd"), encoding="utf-8").read())
from paint_relics import plain
rows += [(r["id"], r["kind"], r["weapon"]) for r in plain() if os.path.exists(os.path.join(ROOT, "tools", "_gen", "icons", "item", r["id"] + "_cut.png"))]
GROUP = {"arm_l": "arm", "arm_r": "arm"}; FAMILY = {"daggers": "dagger", "claws": "claw"}


def look(i):
    im = Image.open(os.path.join(ROOT, "tools", "_gen", "icons", "item", i + "_cut.png")).convert("RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 90 else 0).getbbox())
    sq = Image.new("RGBA", (max(im.size),) * 2); sq.paste(im, ((sq.width - im.width) // 2, (sq.height - im.height) // 2)); a = np.asarray(sq.resize((24, 24), Image.BOX), float) / 255
    return a[..., :3] * a[..., 3:], a[..., 3] > 0.4


def tint(i, j):
    """what turns j's mean colour towards i's, half way and never dark"""
    (a, x), (b, y) = look(i), look(j)
    q = (a[x].mean(0) + 0.05) / (b[y].mean(0) + 0.05); q = 1 + (q / q.max() - 1) * 0.75
    return "#%02x%02x%02x" % tuple(int(255 * v) for v in np.clip(q, 0.3, 1))


kinds = {i: GROUP.get(k, k) for i, k, _ in rows}; own = {i for i in kinds if os.path.exists(os.path.join(M, f"wr_{i}.glb"))}; out = {}
for i, k, w in rows:
    if w == "orb":        # a ball of glass the game makes itself (Puppets.ball), in the colour of its picture
        a, x = look(i); c = (a[x] * (np.ptp(a[x], axis=1) ** 2)[:, None]).sum(0); c = c / max(c.max(), 1e-6); out[i] = ["w_orb", "#%02x%02x%02x" % tuple(int(255 * v) for v in c)]; continue
    if k == "weapon": out[i] = ["w_" + FAMILY.get(w, w), "#ffffff"]; continue
    if i in own: out[i] = ["wr_" + i, "#ffffff"]; continue
    mates = [j for j in own if kinds[j] == kinds[i]]
    if not mates: continue
    a, x = look(i)
    j = min(mates, key=lambda j: (np.abs(look(j)[1].astype(float) - x).mean() * 2 + np.abs(look(j)[0] - a).mean(), j))
    out[i] = ["wr_" + j, tint(i, j)]
json.dump(out, open(os.path.join(M, "loot.json"), "w", newline="\n"), indent=0, sort_keys=True)
print(len(out), "of", len(rows), "items;", {k: sum(kinds[i] == k for i in out) for k in sorted(set(kinds.values()))})
