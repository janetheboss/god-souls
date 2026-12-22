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
OUT = os.path.join(ROOT, "tools", "_gen", os.environ.get("ALTAR_DIR", "altar"))
N = int(os.environ.get("ALTAR_N", "4"))
STYLE = ("legendary dark fantasy weapon, game item art, ultra detailed realistic digital painting, engraved metal, "
         "dramatic rim light, centered, isolated on pure black background")
LONG = "lying diagonally, the entire weapon visible from end to end"
NEG = ("text, watermark, letters, hand, person, face, body, blurry, cartoon, pixel art, toy, plastic, frame, border, "
       "multiple weapons, floor, table, cropped, cut off, modern, low detail, coin, emblem")
# the hero's palette: blackened steel, crimson, gold
WEAPONS = {
    "sword": "greatsword with a long straight blackened steel blade etched with glowing crimson runes along the fuller, ornate gold crossguard shaped like spread demon wings, red leather wrapped grip, ruby pommel",
    "spear": "war spear with a long leaf-shaped blackened steel spearhead etched with glowing crimson runes, gold collar, long dark iron-banded wooden shaft, red cloth tassel below the head",
    "hammer": "two-handed war hammer, a heavy brick-shaped blackened steel hammer head with flat striking faces trimmed in gold and a glowing crimson rune, long iron-banded shaft with a red leather grip",
    "bow": "recurve longbow with elegant curved limbs of black wood and blackened steel inlaid with gold filigree, a glowing crimson gem at the grip, a thin taut bowstring joining both tips",
    "gun": "gothic six-shot revolver pistol in exact side view facing right, long octagonal engraved blackened steel barrel, a large round revolving cylinder with six chambers, cocked hammer, trigger guard, curved dark wood grip with gold inlay, glowing crimson runes",
    "daggers": "a single short dagger in side view, a short broad double-edged blackened steel blade no longer than the hand, glowing crimson runes, small ornate gold crossguard, red leather wrapped grip, gold pommel, a stubby knife not a sword",
    "claws": "an armoured blackened steel gauntlet seen from the side, three long straight parallel razor-sharp steel blades extending forward from between the knuckles, the blades twice as long as the hand, gold trim, glowing crimson runes",
}
LONG_KIND = ("sword", "spear", "hammer", "bow")
NEG_EXTRA = {"daggers": ", sword, long blade, spear, two daggers", "claws": ", curved claws, fingers, talons, hand bones",
             "gun": ", rifle, long gun, musket, flintlock"}


def render():
    os.makedirs(OUT, exist_ok=True)
    for w, desc in WEAPONS.items():
        long = w in LONG_KIND
        for n in range(N):
            out = os.path.join(OUT, f"{w}_{n}.png")
            if os.path.exists(out):
                continue
            i2v.t2i(out, f"{desc}, {LONG + ', ' if long else ''}{STYLE}", seed=101 + n * 17 + len(w), w=768 if long else 640, h=768 if long else 640, neg=NEG + NEG_EXTRA.get(w, ""))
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
