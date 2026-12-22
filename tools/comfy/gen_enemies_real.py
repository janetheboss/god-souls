"""Realistic repaint of every enemy and boss frame, through the local ComfyUI (Wan 2.2 5B image-to-image).
Each frame keeps its design, pose and framing: it is restyled (unshifted sampling, DENOISE) from a written description of the
creature, the grey keyed out, and put back on its original canvas at its original place. Identical source frames render once.
Originals (art/enemies, art/enemies/detail) are left untouched; results go to art/enemies/real/<id>_<k>.png, which the game
prefers when present, and a creature is installed only when all its frames are done (no mixed styles mid-fight).
Bosses: every posed frame in art/bosses/<boss>/ is repainted the same way (BOSS_DENOISE, one seed per boss so his frames
match) into art/bosses_real/<boss>/ (same names and canvas, so frames.json's anchor still holds), also all-or-nothing.
Run: python tools/comfy/gen_enemies_real.py [id ...]     (raw renders in tools/_gen/real_foes/, skipped when present)
"""
import glob, hashlib, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import numpy as np
from scipy import ndimage as ndi
from PIL import Image
import i2v
from install_hero_attacks import key_out

ROOT = os.path.dirname(os.path.dirname(HERE))
RAW = os.path.join(ROOT, "tools", "_gen", "real_foes")
SIZE = 512
DENOISE = float(os.environ.get("DENOISE", "0.68"))   # with shift 1 (i2v.graph_i2i): keeps the design, repaints it realistic
STYLE = ("realistic dark fantasy digital painting, grim and menacing, highly detailed textures, dramatic rim lighting, "
         "same creature, same pose, same colours, plain flat grey background")
NEG = "pixel art, cartoon, anime, cute, text, watermark, frame, border, extra limbs, background scenery, floor, shadow, blurry"
# What each one is (read off its sprite), so the repaint keeps it. Only enemies the game spawns (scripts/data/enemies_data.gd).
DESC = {
    "ash_archer": "a hooded cultist archer in a ragged crimson robe drawing a red recurve bow",
    "ash_thrall": "a hooded undead swordsman, grey chainmail cowl over a skull face, long ragged crimson robe, curved steel scimitar",
    "astral_sentinel": "a holy knight in white and gold plate armour with a glowing halo, holding a long silver sword",
    "bramble_brute": "a hulking brute overgrown with a thick mossy green bramble mane, dark red flesh, huge fists",
    "chain_warden": "a massive armoured brute in black spiked plate with red glowing eyes and heavy chain-wrapped fists",
    "cinder_archer": "a hooded fire cultist in a dark crimson robe holding a flaming torch staff",
    "cursed_sentinel": "a hulking bronze-plated sentinel golem with a tall pointed helm and a great shield",
    "fallen_champion": "a fallen champion in dark gold-trimmed armour with a burning orange greatsword, skull helm",
    "forge_cultist": "a hooded forge cultist in black and red robes with gold trim, holding a long spear",
    "forge_sentinel": "a skeletal knight in a tattered red cape and bone-grey armour holding a tall blade",
    "forge_titan": "a horned infernal titan in black and red armour with a flaming axe",
    "gate_hound": "a black hellhound with glowing lava cracks over its body, a flaming tail and fiery mane, open jaws",
    "gate_warden": "a hulking red armoured warden with a massive crimson war hammer",
    "gilded_lancer": "a golden skeletal lancer in blue and gold armour with a long gilded halberd",
    "god_king": "an undead god-king in gold armour and a crimson cape with a crown and golden sceptre",
    "heart_tree": "a dead black tree demon with twisted roots and a glowing red heart in its trunk",
    "infernal_slime": "a living mound of fire and molten lava with a single glaring eye",
    "lava_hound": "a black lava hound with a mane of flame and glowing molten paws",
    "root_stalker": "a wooden root creature with a spiky bark crown wielding a gnarled club",
    "seraph_knight": "a winged seraph knight in silver plate armour with white feathered wings",
    "shade_stalker": "a shadow wraith of black smoke with a glowing red eye and a crimson scythe",
    "soul_leaper": "a purple chitinous demon beast with many tendrils and glowing violet veins",
    "soul_wraith": "a hooded purple and blue spectral wraith with a glowing face",
    "soulforge_mage": "a hooded red-robed mage holding a glowing violet orb",
    "spawnling": "a small red horned demon imp with spines",
    "spore_shaman": "a fungal shaman with a glowing green mushroom cap and a crooked staff",
    "storm_archon": "a golden winged archon in gilded armour holding a lightning spear",
    "storm_wisp": "a swirling blue storm spirit of lightning with a glowing skull face",
    "thorn_crawler": "a giant black thorned beetle with red-edged carapace and long horns",
    "throne_guard": "a royal guard in black and crimson armour with a gold-trimmed shield and spear",
    "void_acolyte": "a hooded void acolyte in deep purple robes holding glowing magenta void energy",
    "voidbeast": "a hunched black void beast with glowing violet outlines",
}

BOSS_DENOISE = 0.6
RESEED = {"soul_leaper_2": 17, "spore_shaman_2": 17, "cursed_sentinel_2": 17}   # frames whose first render broke (a bar, a blob, a floor slab)
BOSS = {
    "gate_warden": "a giant armoured knight warden in battered grey steel plate armour with a padlock-shaped great helm, steel greaves "
                   "on both legs, a huge barred iron cage shield with a glowing orange core and a heavy war hammer, a dark red tabard",
    "forge_titan": "a colossal iron forge golem with smoking chimney stacks on its shoulders, a glowing furnace grate in its chest, "
                   "riveted iron and brass plates, a leather smith apron, a huge forge hammer",
    "heart_tree": "a towering gaunt tree giant of dark gnarled bark with a crown of dead branches, glowing violet eyes and a "
                  "glowing violet crystal heart in its chest, long twig claws",
    "storm_archon": "a golden armoured angelic archon with huge white feathered wings, a crested gold helm, a glowing blue star "
                    "on the breastplate, a deep blue skirt and a crackling lightning spear",
    "god_king": "an undead god-king in long violet royal robes with gold spiked pauldrons, a horned crown and a violet void halo, "
                "a long staff topped with a glowing violet orb",
}

def boss_jobs(only):
    out = []
    for bid in BOSS:
        if only and bid not in only:
            continue
        for f in sorted(glob.glob(os.path.join(ROOT, "art", "bosses", bid, "*.png"))):
            out.append((bid, f, os.path.join(ROOT, "art", "bosses_real", bid, os.path.basename(f))))
    return out


def jobs(only):
    """(creature, source frame, output frame) for every frame of every described creature."""
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, "art", "enemies", "*_[0-9].png"))):
        base = os.path.basename(f)[:-4]
        eid = base.rsplit("_", 1)[0]
        if eid not in DESC or (only and eid not in only):
            continue
        det = os.path.join(ROOT, "art", "enemies", "detail", base + ".png")
        out.append((eid, det if os.path.exists(det) else f, os.path.join(ROOT, "art", "enemies", "real", base + ".png")))
    return out


def put_back(src, raw):
    """The restyled square mapped back onto the source canvas (inverse of i2v.prep), grey keyed out."""
    im = Image.open(src).convert("RGBA")
    bb = im.getbbox()
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    s = (SIZE * 0.8) / max(w, h)
    sw, sh = max(1, round(w * s)), max(1, round(h * s))
    x0, y0 = (SIZE - sw) // 2, (SIZE - sh) // 2
    rgb = np.asarray(Image.open(raw).convert("RGB"))[y0:y0 + sh, x0:x0 + sw]
    own = np.asarray(im.getchannel("A").crop(bb).resize((sw, sh), Image.LANCZOS)) > 24
    keep = ndi.binary_dilation(own, iterations=max(2, round(min(sw, sh) * 0.03)))   # its own silhouette, a little grown
    al = np.minimum(key_out(np.ascontiguousarray(rgb)), (keep * 255).astype(np.uint8))   # painted floors and strays go
    a = rgb.astype(int)
    al[~own & (a.max(-1) - a.min(-1) < 18) & (a.max(-1) > 50)] = 0   # grey cast shadow in the grown rim
    sq = Image.fromarray(np.dstack([rgb, al]), "RGBA").resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(sq, (bb[0], bb[1]))
    return out


def main(only):
    os.makedirs(RAW, exist_ok=True)
    js = jobs(only) + boss_jobs(only)
    by_src = {}
    for fid, src, dst in js:   # identical frames (idle/walk/hurt often are) render once
        by_src.setdefault(hashlib.md5(open(src, "rb").read()).hexdigest(), (fid, src, []))[2].append(dst)
    done = {}
    for n, (key, (fid, src, dsts)) in enumerate(by_src.items()):
        raw = os.path.join(RAW, f"{'boss_' if fid in BOSS else ''}{fid}__{key[:10]}.png")
        if not os.path.exists(raw):
            boss = fid in BOSS
            i2v.i2i(src, raw, f"{BOSS[fid] + ', a dark fantasy boss' if boss else DESC[fid]}, {STYLE}", seed=900 + sum(map(ord, fid)) + RESEED.get(os.path.basename(dsts[0])[:-4], 0),
                    denoise=BOSS_DENOISE if boss else DENOISE, size=SIZE, neg=NEG)
        im = put_back(src, raw)
        for d in dsts:
            done[d] = im
        print(f"{n + 1}/{len(by_src)} {fid}", flush=True)
    for fid in sorted({j[0] for j in js}):
        mine = [j for j in js if j[0] == fid]
        assert all(j[2] in done for j in mine)
        for _, _, dst in mine:
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            done[dst].save(dst)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
