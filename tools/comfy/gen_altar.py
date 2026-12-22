"""Altar weapons: several painted candidates per weapon through the local ComfyUI, then the chosen one installed.
Render:  python tools/comfy/gen_altar.py                -> tools/_gen/altar/<weapon>_<n>.png (skips existing)
Install: python tools/comfy/gen_altar.py sword=2 bow=0  -> art/ui/pick_<weapon>.png (black background cut away)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import i2v
from PIL import Image
from compose_real_icons import cutout, crop_fit

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "altar")
N = int(os.environ.get("ALTAR_N", "4"))
STYLE = ("legendary dark fantasy weapon, game item art, ultra detailed realistic digital painting, engraved metal, "
         "dramatic rim light, centered, isolated on pure black background")
LONG = "lying diagonally, the entire weapon visible from end to end"
NEG = ("text, watermark, letters, hand, person, face, body, blurry, cartoon, pixel art, toy, plastic, frame, border, "
       "multiple weapons, floor, table, cropped, cut off, modern, low detail, coin, emblem")
# the hero's palette: blackened steel, crimson, gold
WEAPONS = {
    "sword": "greatsword with a long blackened steel blade etched with glowing crimson runes along the fuller, ornate gold crossguard shaped like spread demon wings, red leather wrapped grip, ruby pommel",
    "spear": "war spear with a long ornate blackened steel spearhead etched with glowing crimson runes and small barbed side blades, gold collar, long dark iron-banded shaft, red cloth tassel",
    "hammer": "two-handed war maul with a massive ornate blackened steel hammer head trimmed in gold with a glowing crimson rune, a spike on the back, long iron-banded shaft with a red leather grip",
    "bow": "recurve longbow with elegant curved limbs of black wood and blackened steel inlaid with gold filigree, a glowing crimson gem at the grip, a thin taut bowstring joining both tips",
    "gun": "gothic hand cannon pistol in side view, long engraved blackened steel barrel, gold filigree, glowing crimson runes, dark wood grip with gold inlay",
    "daggers": "pair of crossed curved daggers, blackened steel blades etched with glowing crimson runes, ornate gold hilts, red leather grips",
    "claws": "clawed gauntlet, blackened steel plate armoured glove with four long curved razor claw blades from the knuckles, gold trim, glowing crimson runes",
}
LONG_KIND = ("sword", "spear", "hammer", "bow")


def render():
    os.makedirs(OUT, exist_ok=True)
    for w, desc in WEAPONS.items():
        long = w in LONG_KIND
        for n in range(N):
            out = os.path.join(OUT, f"{w}_{n}.png")
            if os.path.exists(out):
                continue
            i2v.t2i(out, f"{desc}, {LONG + ', ' if long else ''}{STYLE}", seed=101 + n * 17 + len(w), w=768 if long else 640, h=768 if long else 640, neg=NEG)
            print(w, n, flush=True)
    print("done", flush=True)


def install(picks):
    for p in picks:
        w, n = p.split("=")
        im = crop_fit(cutout(Image.open(os.path.join(OUT, f"{w}_{n}.png"))), 512)   # 512: the altar shows it large
        assert im is not None, p
        im.save(os.path.join(ROOT, "art", "ui", f"pick_{w}.png"))
        print("installed", w, n)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        install(sys.argv[1:])
    else:
        render()
