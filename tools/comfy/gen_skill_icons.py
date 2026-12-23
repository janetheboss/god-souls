"""The ability icons (SDXL): one strong picture of the skill in its colour on black -> art/icons/skills/<id>.png (128 px, framed).
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_skill_icons.py [id ...]   (SEED=n re-rolls)   "compose": only frame again
"""
import os, re, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageEnhance
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
RAW, OUT = os.path.join(ROOT, "tools", "_gen", "skills"), os.path.join(ROOT, "art", "icons", "skills")
PIC = {
    "reaping_circle": "a circular whirl of a spinning steel longsword, motion trail forming a full bright ring",
    "oath_wave": "a tall crescent wave of golden light sweeping forward",
    "falling_judgement": "a golden longsword plunging straight down into cracked ground, shockwave of light",
    "crimson_rush": "a single long horizontal crimson slash of blood and fire",
    "ring_of_blades": "five glowing spectral swords arranged in a circle pointing outward",
    "oathbreakers_cry": "a roaring horned steel helmet with a red shockwave bursting from its mouth",
    "skewering_line": "a glowing white spear flying point first, piercing trail",
    "spear_rain": "many golden spears falling from a dark sky",
    "vaulting_thrust": "a spear driven down into shattered stone, radiating cracks",
    "phantom_phalanx": "a row of violet ghostly spear points thrusting forward",
    "storm_pin": "a spear standing in the ground crackling with blue lightning",
    "hunters_vow": "a golden glowing eye behind a spear tip",
    "earthrender": "the ground splitting open in a jagged glowing fissure, stone shards",
    "falling_star": "a burning meteor falling with a trail of fire",
    "deep_pull": "a dark violet spiral vortex pulling rocks inward",
    "molten_ground": "a pool of bubbling lava with bright cracks seen from above",
    "thunderclap": "a war hammer striking with a burst of blue lightning in all directions",
    "stone_blood": "a clenched fist made of cracked stone with glowing veins",
    "splinter_volley": "a fan of nine arrows spreading outward",
    "arrow_storm": "hundreds of glowing arrows falling diagonally from a dark thunder cloud, no people",
    "winters_edge": "an ice arrow stuck in frozen ground, frost crystals spreading",
    "piercing_star": "one arrow of blazing golden light like a comet",
    "vault_back": "a swirl of wind and dust with an arrow through it",
    "spirit_falcon": "a ghostly pale blue falcon diving with spread wings",
    "bullet_storm": "a ring of glowing bullets bursting outward from a muzzle flash",
    "ricochet": "a glowing blue bullet bouncing between three skulls, zigzag trail",
    "watcher": "an iron gun turret with one glowing violet eye",
    "powder_keg": "a wooden powder keg with a burning fuse, sparks",
    "smoke_step": "a dark hooded silhouette dissolving into violet smoke",
    "cold_blood": "a revolver covered in frost, cold blue mist",
    "fan_of_knives": "many throwing knives flying outward in a circle",
    "shadow_step": "two glowing daggers emerging from a violet shadow portal",
    "death_blossom": "a blooming flower made of crimson blade slashes",
    "crimson_thread": "one thin horizontal line of glowing red light slicing the dark, sparks and blood drops",
    "drowning_mist": "a toxic green poison cloud shaped like a skull",
    "blade_echoes": "six ghostly violet daggers circling",
    "blood_howl": "a howling wolf head made of blood red mist",
    "savage_leap": "three parallel glowing red scratch marks ripped through black stone",
    "wildfire": "wild orange flames spreading over the ground",
    "ghost_pack": "three pale blue spirit wolves running",
    "carnage": "many glowing red slash marks crossing each other, torn wounds of light in the dark",
    "rending_gale": "three white curved blades of wind flying forward",
    "grave_bloom": "a skeleton ribcage bursting open with toxic green light and flying bone shards",
    "host_below": "many skeletal hands and bone blades erupting upward out of cracked ground, violet glow",
    "circling_bells": "a glowing golden war hammer spinning along a spiral trail of light",
    "day_of_stones": "several huge burning boulders falling from a red sky",
    "hungry_dark": "a black hole with a glowing violet ring swallowing stones",
    "falling_sun": "a blazing sun crashing into dark ground, huge fiery shockwave",
    "bursting_wound": "three glowing red cuts bursting with blood and light",
    "drawn_breath": "pale blue mist spiralling inward into a small bright point, two dagger silhouettes",
    "seven_names": "seven violet blade slashes crossing in the dark like a star",
    "locust_crown": "a crown made of swarming green glowing locusts",
    "great_hunt": "four pale blue ghost wolves charging forward, glowing eyes",
}
LOOK = ", dark fantasy game skill icon, one bold centred symbol filling the picture, strong glow, black background, painterly, high contrast"
NEG = "text, letters, frame, border, ui, person, face, hands, many small details, clutter, white background, photo"


def compose(i):
    im = Image.open(os.path.join(RAW, i + ".png")).convert("RGB")
    c = round(im.width * 0.05)
    im = ImageEnhance.Contrast(ImageEnhance.Color(im.crop((c, c, im.width - c, im.height - c))).enhance(1.15)).enhance(1.12).resize((128, 128), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    y, x = np.mgrid[0:128, 0:128]
    d = np.minimum(np.minimum(x, 127 - x), np.minimum(y, 127 - y))
    a *= np.clip(0.35 + d / 16.0, 0, 1)[..., None]                       # edges sink into the slot
    lit = np.where(x + y < 127, 1.2, 0.65)[..., None]
    a[(d >= 1) & (d < 4)] = (np.array([112, 88, 52]) * lit)[(d >= 1) & (d < 4)]
    a[d < 1] = 6
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(OUT, i + ".png"))


if __name__ == "__main__":
    ids = list(PIC)   # the abilities on the bar, and the pictures of what items and sets set off
    only = [a for a in sys.argv[1:] if a != "compose"]
    os.makedirs(RAW, exist_ok=True)
    for i in ids:
        p = os.path.join(RAW, i + ".png")
        if "compose" not in sys.argv and ((only and i in only) or (not only and not os.path.exists(p))):
            sdxl.t2i(p, PIC[i] + LOOK, seed=zlib.crc32(i.encode()) % 100000 + int(os.environ.get("SEED", "0")) * 977, w=768, h=768, neg=NEG)
            print(i, flush=True)
        if os.path.exists(p):
            compose(i)
    print("done", flush=True)
