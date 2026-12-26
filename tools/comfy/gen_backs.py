"""What each set puts on the hero's back from four pieces on (LookData), and two helpers items call: SDXL cut-outs.
-> art/hero/worn/back_<set>.png, art/allies/real/<kind>.png   Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_backs.py [name ...]   (SEED=n)   "compose": only cut again
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageEnhance
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(ROOT, "tools", "_gen", "backs")
BACK = {
    "holy": "a broken golden halo, a large ornate ring of aged gold with long sun rays, cracked and missing a piece",
    "dragon": "one single severed dragon wing, only the wing, long bronze finger bones with torn green membrane stretched between them, spread like a sail",
    "demon": "one single severed demon wing, only the wing, long black finger bones with torn black leather membrane, glowing violet veins, spread like a sail",
    "berserker": "a fan of nine long jagged black iron spikes joined at the bottom, like a peacock tail of blades, glowing red cracks",
    "cyber": "a fan of five sleek steel blades on a mechanical spine, glowing electric blue edges",
    "waste": "a tall tattered rust red war banner on a bone pole with a horned skull on top",
    "metal": "a fan of polished steel spikes and hanging chains with small silver skulls, purple glow",
    "revenant": "a crown of tall black iron spikes wreathed in ghostly green soul fire",
    "bell": "one big old bronze church bell with engraved prayers and golden light inside",
    "wildhunt": "huge branching antlers with feathers, bones and emerald charms, spread like a fan",
    "tempest": "nine steel arrows with blue feathers fanned out like a peacock tail, joined at the bottom, crackling blue lightning",
    "eye": "a brass and iron clockwork arm holding one big round glowing pale blue glass eye",
    "phoenix": "one large phoenix wing spread open made of burning orange feathers and embers",
    "verdict": "four large floating crystals in an arc, one red, one white, one blue, one violet, joined by thin silver light",
    "star": "a radiant silver starburst, eight long thin blades of white light around a small broken silver ring",
    "storms": "two very long curved red and gold pheasant tail feathers in a wide v shape, joined at the bottom by one small golden cloud ornament",
    "faces": "a large ring of big dark wooden prayer beads around golden lotus petals",
    "names": "a fan of seven red paper firework rockets with burning fuses, joined at the bottom",
    "knives": "a fan of nine slender steel throwing knives joined at the bottom, crimson silk ribbons",
    "jade": "a tribal totem fan of green jade teeth, bones and small skulls with green smoke",
    "brood": "four long black hooked spider legs arching upward and outward from one point",
    "moon": "a large thin silver crescent moon with grey wolf fur and cold blue light",
}
# only this part of the painting (shares of its width and height): no stands, pillars or bodies; "flip" where it must sweep back
CROP = {"dragon": (0.33, 0.08, 1.0, 1.0, "flip"), "bell": (0.14, 0.06, 0.75, 0.84), "phoenix": (0.0, 0.0, 1.0, 0.6), "revenant": (0.0, 0.0, 1.0, 0.64), "cyber": (0.0, 0.0, 1.0, 0.7), "berserker": (0.0, 0.0, 1.0, 0.66)}
ALLY = {"double": "a hooded knight in dark steel armour with a dark golden cape lunging forward with two daggers, translucent golden ghost, full body, side view facing right",
        "spider": "a giant black spider with violet eyes and a pale hourglass mark, side view facing right"}

if __name__ == "__main__":
    os.makedirs(RAW, exist_ok=True)
    only = [a for a in sys.argv[1:] if a != "compose"]
    for name, p in list(BACK.items()) + list(ALLY.items()):
        raw = os.path.join(RAW, name + ".png")
        if "compose" not in sys.argv and ((only and name in only) or (not only and not os.path.exists(raw))):
            neg = "person, man, woman, archer, armour, face, body, creature, dragon head, animal, bat, mannequin, text, frame, floor" if name in BACK else "text, frame, floor, several"
            sdxl.t2i(raw, f"{p}, single object", seed=zlib.crc32(name.encode()) % 99999 + 977 * int(os.environ.get("SEED", "0")), w=832, h=832, cut=True, neg=neg)
            print(name, flush=True)
        if not os.path.exists(raw):
            continue
        im = Image.open(raw).convert("RGBA")
        if name in CROP:
            c = CROP[name]; im = im.crop((int(c[0] * im.width), int(c[1] * im.height), int(c[2] * im.width), int(c[3] * im.height)))
            if len(c) > 4: im = im.transpose(Image.FLIP_LEFT_RIGHT)
            im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
        im.thumbnail((260, 260) if name in BACK else (300, 300), Image.LANCZOS)
        rgb = ImageEnhance.Brightness(im.convert("RGB")).enhance(1.25); rgb.putalpha(im.getchannel("A"))
        rgb.save(os.path.join(ROOT, "art", *(("hero", "worn", f"back_{name}.png") if name in BACK else ("allies", "real", f"{name}.png"))))
    print("done", flush=True)
