"""The weapon altar's pictures: each weapon laid out in a painted scene of its own (local ComfyUI, tools/comfy/sdxl.py).
The weapon is the one he holds (art/ui/pick_<id>.png): it is laid over an empty painted altar and both are painted over
together, so light and shadow belong to one picture. The right third stays dark: the altar screen writes there.
Render:  python tools/comfy/gen_altar_scenes.py [id ...]      -> tools/_gen/altar3/<id>__<take>.png   (TAKES=3, FROM=0)
Install: python tools/comfy/gen_altar_scenes.py sword=2 ...    -> art/ui/altar_<id>.jpg
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sdxl
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "altar3")
W, H = 1232, 560      # the screen's frame is 660 x 300
SIDE = "wide view, the right third of the picture is empty deep shadow"
NEG = "person, hand, face, monster, bright daylight, white background, floating, modern"
# id: (the empty place, the weapon in words, its angle there, its size against the picture's height, where its middle lies)
SCENES = {
    "sword": ("an ancient cracked stone altar draped with torn crimson cloth, broken iron chains, burnt down candles, a shaft of cold light falling from above, ruined cathedral behind",
              "an ornate greatsword with a bright steel blade, gold crossguard and red leather grip lying across the altar", 38, 1.25, (0.37, 0.52)),
    "spear": ("a bone altar built of skulls and ribs in a dark crypt, pale green ghost light, drifting mist, grave candles",
              "a long war spear with an ornate dark steel head and a wooden shaft resting across the bones", 32, 1.45, (0.36, 0.5)),
    "hammer": ("a cracked anvil shaped altar of black rock, molten glowing cracks spreading through the stone floor, golden sparks, a forge cathedral behind",
               "a huge spiked black iron war hammer with a long wooden shaft lying on the cracked rock", 26, 1.3, (0.36, 0.5)),
    "bow": ("a mossy stone altar on a night cliff under a sky full of stars, fallen arrows, blue starlight, silver mist",
            "an elegant curved bow of black wood with gold filigree and a taut string lying on the stone", 0, 1.0, (0.35, 0.5)),
    "gun": ("a dark wooden altar table with scattered brass bullets, burning ritual candles, melted wax, open spell book, golden smoke",
            "an engraved steel revolver with a carved dark wood grip lying on the table", 0, 0.72, (0.36, 0.52)),
    "daggers": ("an altar of black marble with a silver offering bowl of dark red wine, violet shadows, thin smoke, one candle",
                "two crossed daggers with bright curved steel blades and red leather grips lying on the marble", 0, 0.98, (0.36, 0.5)),
    "claws": ("a savage totem altar of tree roots, wolf skulls, feathers and burning herbs, fireflies and embers, deep night forest",
              "a pair of black armoured gauntlets with three long steel blades each and a red gem, resting on the roots", 0, 0.95, (0.36, 0.52)),
}


def lay(bg, wid, ang, size, mid):
    """The weapon on the altar with its own soft shadow under it."""
    w = Image.open(os.path.join(ROOT, "art", "ui", f"pick_{wid}.png")).convert("RGBA").rotate(ang - (0 if ang == 0 else 45), Image.BICUBIC, expand=True)
    w = w.crop(w.getbbox())
    k = size * H / max(w.height, 1) if ang == 0 else size * H / max(w.width, w.height) * 1.2
    k = min(k, H * 0.96 / w.height, W * 0.62 / w.width)
    w = w.resize((int(w.width * k), int(w.height * k)), Image.LANCZOS)
    at = (int(mid[0] * W - w.width / 2), int(mid[1] * H - w.height / 2))
    dark = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    dark.paste((0, 0, 0, 190), (at[0] + 10, at[1] + 16), w.getchannel("A"))
    out = Image.alpha_composite(bg.convert("RGBA"), dark.filter(ImageFilter.GaussianBlur(11)))
    out.alpha_composite(w, (max(at[0], 0), max(at[1], 0)))
    return out.convert("RGB")


def render(ids):
    os.makedirs(OUT, exist_ok=True)
    first, takes = int(os.environ.get("FROM", "0")), int(os.environ.get("TAKES", "3"))
    for t in range(first, first + takes):
        for wid in ids:
            place, words, ang, size, mid = SCENES[wid]
            out = os.path.join(OUT, f"{wid}__{t}.png")
            if os.path.exists(out):
                continue
            bg = os.path.join(OUT, f"bg_{wid}__{t}.png")
            sdxl.t2i(bg, f"{place}, seen from above at an angle, empty altar top, {SIDE}", seed=700 + t * 31 + len(place), w=W, h=H, neg=NEG + ", sword, weapon")
            sdxl.i2i(lay(Image.open(bg), wid, ang, size, mid), out, f"{words}, {place}, {SIDE}", seed=40 + t, denoise=float(os.environ.get("DENOISE", "0.42")), neg=NEG)
            print(wid, t, flush=True)
    print("done", flush=True)


def install(picks):
    for p in picks:
        wid, t = p.split("=")
        Image.open(os.path.join(OUT, f"{wid}__{t}.png")).convert("RGB").save(os.path.join(ROOT, "art", "ui", f"altar_{wid}.jpg"), quality=93)
        print("installed", p)


if __name__ == "__main__":
    a = sys.argv[1:]
    install(a) if a and "=" in a[0] else render(a or list(SCENES))
