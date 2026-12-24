"""The weapon altar's pictures: each weapon laid out in a painted scene of its own (local ComfyUI, tools/comfy/sdxl.py).
Only the place is painted there; the weapon (art/ui/pick_<id>.png, gen_altar_weapons.py) is set into it as it is, with its glow, the light of
the place on it, its shadow and what drifts through the air. The right third stays dark: the altar screen writes there.
Render:  python tools/comfy/gen_altar_scenes.py [id ...]      -> tools/_gen/altar4/<id>__<take>.png   (TAKES=3, FROM=0)
Install: python tools/comfy/gen_altar_scenes.py sword=2 ...    -> art/ui/altar_<id>.jpg
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdxl
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "altar4")
W, H = 1232, 560      # the screen's frame is 660 x 300
SIDE = "wide view, the right third of the picture is empty deep shadow"
NEG = "person, hand, face, monster, bright daylight, white background, floating, modern"
# id: (the empty place, the weapon in words, how far it leans (degrees, clockwise), its size against the picture's height, where its middle lies)
SCENES = {
    "sword": ("a throne of black skulls and cracked obsidian above a lake of lava, red embers rising, demonic cathedral pillars in smoke",
              "an enormous jagged black demon greatsword split by glowing molten crimson cracks", 52, 1.75, (0.38, 0.5)),
    "spear": ("a vast ossuary crypt with walls of skulls, pale green ghost fire in bone braziers, drifting mist, an altar of ribs",
              "a monstrous necromancer war spear with a huge barbed bone blade and a glowing green heart", 58, 1.85, (0.38, 0.5)),
    "hammer": ("a ruined golden cathedral struck by a shaft of holy light, shattered marble floor, dust and floating rubble, broken statues of kings",
               "a colossal war maul with a head of black stone and iron shaped like a cathedral tower with golden glowing cracks", 50, 1.6, (0.37, 0.5)),
    "bow": ("a frozen mountain peak above the clouds under a sky full of blue stars and a great comet, standing stones, falling snow",
            "a great winged longbow of dark star metal with silver feathers and a glowing blue star gem", 30, 1.12, (0.37, 0.5)),
    "gun": ("a dragon's treasure vault, heaps of gold coins and black powder kegs, burning lanterns, warm smoke, iron chains",
            "a huge ornate gothic hand cannon with a barrel shaped like a roaring dragon head of black steel and gold", 0, 0.92, (0.37, 0.52)),
    "daggers": ("a rainy gothic rooftop at midnight under a huge violet moon, ravens, dripping gargoyles, far away candle lit windows",
                "a pair of crossed wicked curved assassin daggers of black glass with glowing violet edges", 0, 1.0, (0.37, 0.5)),
    "claws": ("a frozen wolf shrine in a dark pine forest at night, turquoise northern lights, totems of bone and antler, snow",
              "a pair of armoured beast claw gauntlets with long curved obsidian talons and snarling wolf skulls", 0, 0.98, (0.37, 0.52)),
}


# what lights it: its own glow, the light of the place, what drifts through the air
LIGHT = {"sword": ((255, 84, 30), (255, 168, 120), "embers"), "spear": ((60, 255, 120), (170, 235, 190), "mist"), "hammer": ((255, 200, 96), (255, 226, 178), "embers"),
         "bow": ((90, 170, 255), (190, 214, 255), "snow"), "gun": ((255, 150, 50), (255, 206, 150), "embers"), "daggers": ((170, 80, 255), (206, 186, 255), "rain"),
         "claws": ((50, 235, 225), (180, 236, 236), "snow")}


def lay(bg, wid, ang, size, mid):
    """The weapon as it was painted, set into its place: a glow behind it, the place's light on it, its shadow, and what drifts before it."""
    glow, air, drift = LIGHT[wid]; rng = np.random.default_rng(len(wid) * 7)
    w = Image.open(os.path.join(ROOT, "art", "ui", f"pick_{wid}.png")).convert("RGBA").rotate(-ang, Image.BICUBIC, expand=True); w = w.crop(w.getbbox())
    k = min(size * H / max(w.height, w.width * 0.62), H * 0.965 / w.height, W * 0.66 / w.width); w = w.resize((int(w.width * k), int(w.height * k)), Image.LANCZOS)
    at = (max(int(mid[0] * W - w.width / 2), 0), max(int(mid[1] * H - w.height / 2), 0))
    place = np.asarray(bg.convert("RGB").resize((W, H), Image.LANCZOS)).astype(float); soft = np.asarray(bg.convert("RGB").resize((W, H)).filter(ImageFilter.GaussianBlur(2.2))).astype(float)
    a = np.zeros((H, W)); a[at[1]:at[1] + w.height, at[0]:at[0] + w.width] = np.asarray(w.getchannel("A"))[: H - at[1], : W - at[0]] / 255.0
    blur = lambda m, r: np.asarray(Image.fromarray((m.clip(0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))).astype(float)[..., None] / 255
    out = soft * 0.72      # the place steps back a little out of focus
    halo = blur(a, 70) * 0.75 + blur(a, 26) * 0.4; out = 255 - (255 - out) * (1 - halo * np.array(glow) / 255 * 0.72)
    out = out * (1 - np.roll(blur(a, 9), (12, 9), (0, 1)) * 0.6)
    c = np.zeros((H, W, 3)); c[at[1]:at[1] + w.height, at[0]:at[0] + w.width] = np.asarray(w.convert("RGB")).astype(float)[: H - at[1], : W - at[0]]
    c = 255 * (c / 255) ** 0.8 * 1.12; c = c * (0.55 + 0.45 * np.array(air) / 255)      # lifted out of the dark, in the light of the place
    gy, gx = np.gradient(blur(a, 2.2)[..., 0]); rim = np.clip((gx + gy) * 9, 0, 1)[..., None]; c = c + rim * np.array(air) * 0.5      # its upper left edges catch it
    hot = (c.max(-1, keepdims=True) - c.min(-1, keepdims=True)) / 255; hot = np.clip((hot - 0.42) * 2.2, 0, 1) * a[..., None]      # what shines of itself, shines
    out = out * (1 - a[..., None]) + c * a[..., None]; out = 255 - (255 - out) * (1 - blur(hot[..., 0], 13) * np.array(glow) / 255 * 0.95)
    lay_ = Image.new("RGB", (W, H)); d = ImageDraw.Draw(lay_); n = {"embers": 90, "snow": 130, "rain": 210, "mist": 0}[drift]
    for _ in range(n):
        x, y, z = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(0.2, 1.0)
        if drift == "rain": d.line([(x, y), (x - 5 - 9 * z, y + 22 + 34 * z)], fill=tuple(int(v * 0.32 * z) for v in air), width=1)
        else: r = (1.0 + 2.4 * z ** 3); d.ellipse([x - r, y - r, x + r, y + r], fill=tuple(int(v * (0.35 + 0.65 * z)) for v in (glow if drift == "embers" else air)))
    lay_ = lay_.filter(ImageFilter.GaussianBlur(0.7)); fl = np.asarray(lay_).astype(float) + np.asarray(lay_.filter(ImageFilter.GaussianBlur(6))).astype(float) * 1.6
    if drift == "mist":
        m = Image.fromarray((rng.random((9, 16)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC); fl = np.asarray(m).astype(float)[..., None] / 255 * np.array(glow) * 0.30 * np.linspace(0, 1, H)[:, None, None] ** 1.6
    out = 255 - (255 - out.clip(0, 255)) * (1 - fl.clip(0, 255) / 255)
    yy, xx = np.mgrid[0:H, 0:W]; out = out * (1 - 0.5 * np.clip(np.hypot((xx - W * 0.4) / (W * 0.72), (yy - H * 0.5) / (H * 0.78)) - 0.45, 0, 1))[..., None]
    return Image.fromarray(out.clip(0, 255).astype("uint8"))


def render(ids):
    os.makedirs(OUT, exist_ok=True); first, takes = int(os.environ.get("FROM", "0")), int(os.environ.get("TAKES", "1"))
    for t in range(first, first + takes):
        for wid in ids:
            place, words, ang, size, mid = SCENES[wid]; bg = os.path.join(OUT, f"bg_{wid}__{t}.png")
            if not os.path.exists(bg): sdxl.t2i(bg, f"{place}, epic wide view, nobody there, {SIDE}", seed=700 + t * 31 + len(place), w=W, h=H, neg=NEG + ", sword, weapon")
            lay(Image.open(bg), wid, ang, size, mid).save(os.path.join(OUT, f"{wid}__{t}.png")); print(wid, t, flush=True)
    print("done", flush=True)


def install(picks):
    for p in picks:
        wid, t = p.split("=")
        Image.open(os.path.join(OUT, f"{wid}__{t}.png")).convert("RGB").save(os.path.join(ROOT, "art", "ui", f"altar_{wid}.jpg"), quality=93)
        print("installed", p)


if __name__ == "__main__":
    a = sys.argv[1:]
    install(a) if a and "=" in a[0] else render(a or list(SCENES))
