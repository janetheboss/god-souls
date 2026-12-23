"""Helms and pauldrons as he wears them: the item paintings (tools/_gen/real_w/, gen_relics_real.py) cut small -> art/hero/worn/<id>.png.
Of a pair of pauldrons only the near one. Run after painting items: python tools/install_worn.py
"""
import os, re
from PIL import Image, ImageChops, ImageDraw, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW, OUT = os.path.join(ROOT, "tools", "_gen", "real_w"), os.path.join(ROOT, "art", "hero", "worn")
os.makedirs(OUT, exist_ok=True)
rows = re.findall(r'\["(\w+)", "[^"]+", "(?:legendary|set)", "(head|shoulders)"', open(os.path.join(ROOT, "scripts", "data", "relics_data.gd"), encoding="utf-8").read())
n = 0
for i, kind in rows:
    p = os.path.join(RAW, i + ".png")
    if not os.path.exists(p):
        print("not painted yet:", i); continue
    im = Image.open(p).convert("RGBA")
    if kind == "shoulders":
        im = im.crop((0, 0, im.width // 2, im.height))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox())
    im.thumbnail((150, 150), Image.LANCZOS)
    rgb = ImageEnhance.Contrast(ImageEnhance.Brightness(im.convert("RGB")).enhance(1.35)).enhance(1.08)   # he is a few dozen pixels tall: dark detail would only be a smudge
    rgb.putalpha(im.getchannel("A")); rgb.save(os.path.join(OUT, i + ".png")); n += 1
# the owner's sets have no pauldrons of their own: the near one off their breastplates (all painted from one pose, but for two)
PAD = ((2, 150), (12, 100), (38, 66), (86, 40), (112, 40), (128, 62), (120, 92), (100, 112), (84, 150), (80, 200), (74, 236), (40, 238), (2, 232))
for sid, src in {"rev": "g_rev_torso", "berserk": "g_berserk_torso", "cyber": "g_cyber_torso", "dragon": "g_dragon_torso", "metal": "g_metal_torso", "holy": "t_karna", "demon": "t_nemean", "hunt": "g_hunt_torso", "storm": "g_storm_torso"}.items():
    im = Image.open(os.path.join(RAW, src + ".png")).convert("RGBA")
    k = im.height / 420
    m = Image.new("L", im.size); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in PAD], fill=255)
    im.putalpha(ImageChops.darker(m, im.getchannel("A")))
    im = im.crop(im.getchannel("A").getbbox()); im.thumbnail((150, 150), Image.LANCZOS)
    rgb = ImageEnhance.Brightness(im.convert("RGB")).enhance(1.4); rgb.putalpha(im.getchannel("A")); rgb.save(os.path.join(OUT, f"pad_{sid}.png")); n += 1
print(n, "installed")
