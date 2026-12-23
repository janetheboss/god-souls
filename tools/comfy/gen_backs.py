"""What each set puts on the hero's back from four pieces on (LookData), and two helpers items call: SDXL cut-outs.
-> art/hero/worn/back_<set>.png, art/allies/real/<kind>.png   Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_backs.py [name ...]   (SEED=n)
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
    "dragon": "one large green dragon wing spread open, bronze bones, torn membrane",
    "demon": "one large black demon bat wing spread open, glowing violet veins, chains",
    "berserker": "a fan of long jagged black iron spikes and broken swords radiating upward, glowing red cracks",
    "cyber": "a fan of five sleek steel blades on a mechanical spine, glowing electric blue edges",
    "waste": "a tall tattered rust red war banner on a bone pole with a horned skull on top",
    "metal": "a fan of polished steel spikes and hanging chains with small silver skulls, purple glow",
    "revenant": "a crown of tall black iron spikes wreathed in ghostly green soul fire",
    "bell": "a great bronze church bell hanging in a small gothic iron frame, golden light",
    "wildhunt": "huge branching antlers with feathers, bones and emerald charms, spread like a fan",
    "tempest": "a fan of glowing blue arrows of light with lightning between them",
    "eye": "a brass and iron clockwork arm holding one big round glowing pale blue glass eye",
    "phoenix": "one large phoenix wing spread open made of burning orange feathers and embers",
    "verdict": "four large floating crystals in an arc, one red, one white, one blue, one violet, joined by thin silver light",
    "star": "a broken ring of blinding white light with snapped silver chains hanging from it",
    "storms": "long curling ribbons of cyan wind and lightning flowing backward",
    "faces": "three gold and black theatre masks, laughing, weeping and screaming, on trailing dark ribbons",
    "names": "seven long crimson paper talisman strips with black ink writing, fluttering upward in a fan",
    "jade": "a tribal totem fan of green jade teeth, bones and small skulls with green smoke",
    "brood": "four long black hooked spider legs arching upward and outward from one point",
    "moon": "a large thin silver crescent moon with grey wolf fur and cold blue light",
}
ALLY = {"double": "a hooded knight in dark steel armour with a dark golden cape lunging forward with two daggers, translucent golden ghost, full body, side view facing right",
        "spider": "a giant black spider with violet eyes and a pale hourglass mark, side view facing right"}

if __name__ == "__main__":
    os.makedirs(RAW, exist_ok=True)
    only = sys.argv[1:]
    for name, p in list(BACK.items()) + list(ALLY.items()):
        raw = os.path.join(RAW, name + ".png")
        if (only and name not in only) or (not only and os.path.exists(raw)):
            continue
        neg = "person, man, armour, face, body, mannequin, text, frame, floor" if name in BACK else "text, frame, floor, several"
        sdxl.t2i(raw, f"{p}, single object", seed=zlib.crc32(name.encode()) % 99999 + 977 * int(os.environ.get("SEED", "0")), w=832, h=832, cut=True, neg=neg)
        im = Image.open(raw).convert("RGBA"); im.thumbnail((260, 260) if name in BACK else (300, 300), Image.LANCZOS)
        rgb = ImageEnhance.Brightness(im.convert("RGB")).enhance(1.25); rgb.putalpha(im.getchannel("A"))
        rgb.save(os.path.join(ROOT, "art", *(("hero", "worn", f"back_{name}.png") if name in BACK else ("allies", "real", f"{name}.png"))))
        print(name, flush=True)
    print("done", flush=True)
