"""Bakes humanoid enemy sprites from the supplied hero frames (same art style): cape/glow hue-shifted to the enemy's color,
armor desaturated + tinted, so each enemy reads as a corrupted kin of the hero. Run: python tools/bake_enemies.py"""
import os, colorsys, numpy as np
from PIL import Image
ROOT = os.path.join(os.path.dirname(__file__), "..", "art")
# id: (rgb color from EnemiesData, behavior)
E = {"ash_thrall": ((.55,.4,.35),"melee"), "cinder_archer": ((1,.5,.2),"ranged"), "chain_warden": ((.5,.5,.6),"melee"),
 "drowned_acolyte": ((.2,.6,.6),"melee"), "brine_spitter": ((.3,.9,.8),"lobber"), "reliquary_guard": ((.6,.85,.9),"ranged"),
 "spore_shaman": ((.7,.9,.3),"lobber"), "root_stalker": ((.45,.3,.2),"melee"), "bramble_brute": ((.3,.55,.25),"melee"),
 "astral_sentinel": ((.9,.85,.5),"ranged"), "storm_wisp": ((.4,.6,1),"lobber"), "seraph_knight": ((.95,.95,1),"melee"),
 "gate_hound": ((.9,.25,.2),"charger"), "tide_lurker": ((.15,.45,.7),"charger"), "thorn_crawler": ((.4,.7,.2),"charger"),
 "gilded_lancer": ((1,.85,.3),"charger"), "shade_stalker": ((.3,.1,.4),"charger"), "void_acolyte": ((.6,.2,.8),"ranged"), "throne_guard": ((.7,.1,.2),"melee"), "fallen_champion": ((1,.7,.2),"lobber")}
FRAMES = {"melee": (0, 1, 5, 12), "ranged": (0, 1, 10, 12), "lobber": (0, 1, 15, 12), "charger": (2, 3, 3, 12)}  # idle, walk, tele, hurt
def recolor(im, col):
    a = np.asarray(im.convert("RGBA")).astype(np.float32) / 255.0
    rgb = a[..., :3]; al = a[..., 3]
    mx = rgb.max(-1); mn = rgb.min(-1); d = mx - mn + 1e-6
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
    s = d / (mx + 1e-6)
    ch, cs, cv = colorsys.rgb_to_hsv(*col)
    red = ((h < 0.06) | (h > 0.94)) & (s > 0.45) & (mx > 0.25)          # cape, slash glow, trim highlights
    # recolor red parts into the enemy color (keep their shading)
    nh = np.full_like(h, ch); ns = np.clip(s * (0.4 + cs), 0, 1); nv = mx * (0.7 + 0.5 * cv)
    out = rgb.copy()
    def hsv2rgb(hh, ss, vv):
        i = np.floor(hh * 6).astype(int) % 6; f = hh * 6 - np.floor(hh * 6)
        p = vv * (1 - ss); q = vv * (1 - f * ss); t = vv * (1 - (1 - f) * ss)
        R = np.choose(i, [vv, q, p, p, t, vv]); G = np.choose(i, [t, vv, vv, q, p, p]); B = np.choose(i, [p, p, t, vv, vv, q])
        return np.stack([R, G, B], -1)
    out[red] = hsv2rgb(nh, ns, nv)[red]
    rest = ~red
    grey = (mx[..., None] * np.ones(3))
    out[rest] = (0.55 * rgb + 0.45 * grey)[rest] * (0.75 + 0.25 * np.array(col) * 1.6)[None, None, :].reshape(1, 1, 3).repeat(rgb.shape[0], 0).repeat(rgb.shape[1], 1)[rest] if False else (0.55 * rgb + 0.45 * grey)[rest] * (0.8 + 0.5 * np.array(col))
    out = np.clip(out, 0, 1)
    return Image.fromarray((np.dstack([out, al]) * 255).astype(np.uint8), "RGBA")
if __name__ == "__main__":
    fr = {i: Image.open(os.path.join(ROOT, "hero", f"f{i:02d}.png")) for i in (0, 1, 2, 3, 5, 10, 12, 15)}
    for id, (col, beh) in E.items():
        for k, src in enumerate(FRAMES[beh]):
            recolor(fr[src], col).save(os.path.join(ROOT, "enemies", f"{id}_{k}.png"))
    print("baked", len(E))
