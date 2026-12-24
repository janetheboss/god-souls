"""Every relic icon repainted in the grim style. Weapons start from the altar weapons (art/ui/pick_*.png), so a bow is a bow
and a gun has a barrel: the text-only renders (gen_relics.py) kept drawing swords. Each keeps its own metal, gem and culture.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_relics_real.py [id ...]   -> tools/_gen/real_w/<id>.png (cut out)
Then: python tools/compose_real_icons.py (takes real_w/ before real/)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance
from scipy import ndimage as ndi
import sdxl
from compose_real_icons import cutout
from gen_relics import CULTURE, NOUNS, SET_LOOK, SET_NOUN, h
from gen_picks_real import square
from paint_relics import relics, CULTURE_METAL

SIDE = 768            # they end as 128 px icons
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "real_w")
NOUN = {"sword": "a longsword", "spear": "a war spear with a long shaft", "hammer": "a two handed war maul with a massive block head", "bow": "a recurve war bow with a taut bowstring",
        "gun": "a gothic revolver pistol with a long barrel", "daggers": "a pair of crossed short daggers", "claws": "a black steel gauntlet with exactly three broad hooked serrated claw blades"}
GEM = "masterwork engraving, set with one small glowing orange ember gem"

WORN = {"ring": "a heavy ancient finger ring", "amulet": "an ancient amulet pendant on an iron chain", "head": "a battered medieval war helmet", "torso": "a battered medieval breastplate with pauldrons", "shoulders": "a matching pair of two empty battered medieval steel pauldrons, shoulder armour only",
        "arm": "a single battered plate gauntlet", "arm_l": "a single battered plate gauntlet", "arm_r": "a single battered plate gauntlet with a long bracer",
        "pants": "a wide medieval war belt with a big engraved buckle and hanging leather and steel tasset plates", "legs": "a pair of medieval plate sabatons with greaves"}
NEG = "toy, cartoon, hand, person, face, body, mannequin, bright shiny gold, plastic, rubber, modern shoes, text, frame, many objects"


# Words alone drew shields for boots and knights for gauntlets: these start from a picture of the right object.
# id: (folder under tools/_gen, picture, noun or "" for the kind's own)
BOOTS = "a pair of empty medieval plate armour boots with greaves"
GLOVE = "a single empty battered plate gauntlet"
START = {i: ("real", i, GLOVE) for i in ("m_hector", "m_hephaestus", "m_heracles", "m_jarn", "m_nuada", "m_pollux", "g_berserk_arml", "g_berserk_armr",
                                         "g_cyber_arml", "g_demon_arml", "g_demon_armr", "g_metal_arml")}
START.update({i: ("real", s, BOOTS) for i, s in {"l_achilles": "g_cyber_legs", "l_ajax": "g_berserk_legs", "l_hermod": "g_cyber_legs", "l_league": "l_perseus", "l_perseus": "g_hunt_legs",
                                                 "l_vidar": "l_perseus", "g_berserk_legs": "g_berserk_legs", "g_cyber_legs": "g_cyber_legs", "g_dragon_legs": "g_berserk_legs",
                                                 "g_hunt_legs": "g_hunt_legs", "g_storm_legs": "g_cyber_legs"}.items()})
START.update({i: ("real_w", "g_rev_torso", "an empty battered breastplate with pauldrons, no head") for i in ("g_berserk_torso", "g_cyber_torso", "g_dragon_torso", "g_metal_torso")})
START.update({
    "m_arachne": ("real", "m_nuada", GLOVE), "c_castor": ("real", "m_heracles", GLOVE), "c_pollux": ("real", "m_pollux", GLOVE),
    "g_dragon_arml": ("real", "g_berserk_armr", "a single empty clawed gauntlet of green scales"), "g_hunt_arml": ("real", "g_berserk_armr", "a single empty clawed leather gauntlet"),
    "g_holy_arml": ("real", "g_holy_arml", "a single skeletal bone hand relic with a cuff"), "g_storm_armr": ("real", "g_storm_armr", "a leather and steel quiver full of arrows"),
    "g_rev_pants": ("real", "g_rev_pants", "heavy iron shackles and chain"), "g_demon_pants": ("real", "g_berserk_pants", "empty black armoured leather trousers with a torn robe skirt"),
    "g_berserk_pants": ("real", "g_berserk_pants", "empty spiked black iron leg armour"), "p_aphrodite": ("real_w", "p_hippolyta", ""),
    "l_talaria": ("real_w", "l_theseus", "a pair of winged sandals"), "g_cyber_ring": ("real_w", "r_tyr", "a heavy finger ring, a single metal band with glowing circuit lines"),
    "g_metal_ring": ("real_w", "r_solomon", "a heavy finger ring with a silver skull on the band"), "g_rev_head": ("real_w", "h_ariadne", "an empty heavy black iron crown with tall spikes"),
    "h_minos": ("real_w", "h_ariadne", "an empty bronze crown with two bull horns"), "h_laurel": ("real_w", "h_ariadne", "a wreath crown of bronze laurel leaves"),
    "g_berserk_head": ("real_w", "h_awe", "an empty enclosed horned black iron helmet with a snarling beast visor, no shoulders"),
    "g_cyber_head": ("real_w", "h_awe", "an empty samurai kabuto helmet of black steel with a glowing red visor, no shoulders"),
    "g_demon_head": ("real_w", "g_rev_head", "an empty black crown of curved demon horns"),
    "g_dragon_head": ("real_w", "g_rev_head", "an empty crown of green dragon scales and dragon horns"),
    "g_holy_head": ("real_w", "g_rev_head", "an empty saint's crown of bone and aged gold with a broken halo"),
    "g_metal_head": ("real_w", "g_rev_head", "an empty crown of silver spikes, chains and small skulls"),
    "m_hermes": ("real", "m_pollux", GLOVE), "g_faces_ring": ("real_w", "r_tyr", "a heavy finger ring, a single gold metal band with a tiny laughing theatre mask on top"),
    "g_cyber_weapon": ("real_w", "_katana", "a Japanese katana sword with a long gently curved single edged blade and a round guard, glowing blue edge"),
    "a_isis": ("real_w", "_ankh", "an ankh shaped amulet pendant on a chain, looped cross of bronze"),
    "t_boar": ("real_w", "t_osiris", "empty armour of shaggy brown boar hide with tusks on the shoulders"),
    "r_proteus": ("real_w", "r_tyr", "a heavy finger ring, a single band of silver sea water frozen in motion with a small green glowing pearl"),
    "m_witching": ("real_w", "m_nuada", "a single empty black steel gauntlet with a glowing violet clock face on the back of the hand"),
    "s_empedocles": ("real_w", "_pauldrons", "two empty separate armour pauldrons side by side, one burning with fire and lightning, one of blue ice and violet shadow"),
})

START.update({
    "c_pilgrim": ("real_w", "a_harmonia", "an amulet pendant, a big knot of old rope and bronze wire on an iron chain"), "c_needle": ("real_w", "r_tyr", "a heavy finger ring with a small glowing brass compass on top"),
    "c_feast": ("real_w", "r_solomon", "a heavy gold finger ring with an open toothed mouth and a glowing red gem"), "c_famine": ("real_w", "r_solomon", "a thin gaunt bone finger ring with an empty black socket"),
    "c_briareus": ("real", "g_berserk_arml", "a single empty bronze gauntlet covered with many small bronze hands"), "c_kottos": ("real", "g_berserk_armr", "a single empty heavy bronze gauntlet with a huge clenched fist"),
    "c_drowned_mail": ("real_w", "g_rev_torso", "an empty breastplate overgrown with green barnacles, coral and seaweed, no head"), "c_drowned_belt": ("real_w", "p_hippolyta", "a wide belt with a big bronze gate shaped buckle, barnacles and seaweed"),
    "c_courser_shoes": ("real", "g_cyber_legs", BOOTS + " with silver horse shoes"), "c_courser_ring": ("real_w", "r_tyr", "a heavy silver finger ring shaped like a horse head with a bridle"),
    "c_koschei_ribs": ("real_w", "g_rev_torso", "an empty breastplate of bare black iron ribs with a green glow inside, no head"), "c_koschei_egg": ("real_w", "a_harmonia", "an amulet pendant, a green glowing egg pierced by a long needle, on a chain"),
    "c_graeae_eye": ("real_w", "a_harmonia", "an amulet pendant, one big pale glass eye in a grey silver setting, on a chain"), "c_graeae_hand": ("real", "m_nuada", "a single empty grey silver gauntlet with a glass eye in the palm"),
    "c_sword_hervor": ("real_w", "r_tyr", "a heavy iron finger ring with one drop of blood red ruby"), "c_spear_izanami": ("real_w", "r_tyr", "a heavy finger ring of pale jade and black iron"),
    "c_hammer_issun": ("real_w", "r_tyr", "a heavy gold finger ring wound around with a tiny needle sword"), "c_bow_sita": ("real_w", "r_tyr", "a heavy gold finger ring with a carved lotus and green leaves"),
    "c_gun_universe": ("real_w", "r_tyr", "a heavy bright finger ring of gold with a burning red rim"), "c_daggers_mehen": ("real_w", "r_tyr", "a heavy finger ring, a coiled green snake biting its tail"),
    "c_claws_beer": ("real_w", "r_tyr", "a heavy finger ring with a lioness head and a dark red gem"),
})

KIND_START = {"head": ("real_w", "h_awe", "an empty war helmet, no shoulders"), "torso": ("real_w", "g_rev_torso", "an empty battered breastplate with pauldrons, no head"),
              "legs": ("real", "g_cyber_legs", BOOTS), "shoulders": ("real_w", "_pauldrons", "two empty separate armour pauldrons side by side"), "arm_l": ("real", "g_berserk_arml", GLOVE), "arm_r": ("real", "g_berserk_armr", GLOVE)}   # the later sets
OLD_SETS = ("", "thought", "sunmoon", "twins", "holy", "dragon", "demon", "berserker", "cyber", "metal", "revenant", "wildhunt", "tempest")
HEADS = {"g_waste_head": "a horned animal skull helmet", "g_bell_head": "a tall bronze bishop mitre helmet", "g_eye_head": "an iron helmet with one round glass lens", "g_phoenix_head": "an iron helmet with a crest of burning feathers",
         "g_verdict_head": "a dark pointed hood of cloth and violet steel", "g_star_head": "a silver crown with a halo of light", "g_storms_head": "a smooth silver blue full face mask", "g_faces_head": "a laughing gold and black theatre mask with horns and bells",
         "g_names_head": "a black steel half mask with a crimson silk veil", "g_jade_head": "a carved green jade tribal mask with huge teeth", "g_brood_head": "a black chitin helmet with eight violet eyes", "g_moon_head": "a wolf head helmet with open jaws, grey fur"}


def katana():
    """A curved single-edged blade with a round guard, laid like the altar sword (hilt upper left)."""
    im = Image.new("RGBA", (1024, 1024)); d = ImageDraw.Draw(im)
    def at(t, o):   # t along the sword, o across it, with the blade's gentle curve
        o += 60 * 4 * (t - 0.5) ** 2 - 60
        return (90 + 840 * t + o * 0.7, 90 + 840 * t - o * 0.7)
    ts = np.linspace(0.27, 0.97, 40)
    d.polygon([at(t, 17) for t in ts] + [at(1.0, 17)] + [at(t, -17) for t in ts[::-1]], fill=(60, 66, 74, 255))
    d.polygon([at(t, -2) for t in ts] + [at(1.0, 17)] + [at(t, -17) for t in ts[::-1]], fill=(170, 182, 192, 255))
    hs = np.linspace(0.0, 0.25, 12)
    d.polygon([at(t, 17) for t in hs] + [at(t, -17) for t in hs[::-1]], fill=(28, 26, 30, 255))
    for t in hs[1:-1]:
        d.line([at(t, 17), at(t + 0.015, -17)], fill=(110, 30, 30, 255), width=7)
    d.polygon([at(0.25, 52), at(0.275, 52), at(0.275, -52), at(0.25, -52)], fill=(70, 72, 80, 255))
    return im


def pauldrons():
    """A pair of empty pauldrons: one cut out of a painted breastplate, and its mirror. Asked for in words they came with the whole chest."""
    im = Image.open(os.path.join(OUT, "g_bell_torso.png")).convert("RGBA")
    k = im.height / 420
    m = Image.new("L", im.size); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in ((2, 150), (12, 100), (38, 66), (86, 40), (112, 40), (128, 62), (120, 92), (100, 112), (84, 150), (80, 200), (74, 236), (40, 238), (2, 232))], fill=255)
    one = im.copy(); one.putalpha(Image.fromarray(np.minimum(np.asarray(m), np.asarray(im)[..., 3])))
    one = one.crop(one.getbbox()); one = one.resize((round(one.width * 560 / one.height), 560), Image.LANCZOS)
    out = Image.new("RGBA", (1024, 1024))
    out.paste(one, (490 - one.width, 230), one); two = one.transpose(Image.FLIP_LEFT_RIGHT); out.paste(two, (534, 230), two)
    return out


def ankh():
    im = Image.new("RGBA", (1024, 1024)); d = ImageDraw.Draw(im)
    for c, g in (((70, 50, 28, 255), 0), ((150, 112, 62, 255), 14)):
        d.ellipse((372 + g, 130 + g, 652 - g, 510 - g), fill=c)
        d.polygon([(480 + g, 480), (544 - g, 480), (580 - g, 940 - g), (444 + g, 940 - g)], fill=c)
        d.polygon([(250 + g, 480 + g), (774 - g, 480 + g), (774 - g, 580 - g), (250 + g, 580 - g)], fill=c)
    d.ellipse((440, 200, 584, 460), fill=(0, 0, 0, 0))
    d.ellipse((470, 488, 554, 572), fill=(30, 50, 120, 255))
    d.arc((482, 60, 542, 150), 0, 360, fill=(90, 90, 90, 255), width=14)
    return im


def start(folder, name):
    """The start picture cut out and dulled (the old renders are bright gold and neon on black), on a square canvas."""
    im = globals()[name[1:]]() if name[0] == "_" else Image.open(os.path.join(ROOT, "tools", "_gen", folder, name + ".png"))
    if folder == "real":
        im = cutout(im)
        solid = np.pad(np.asarray(im)[..., 3] > 90, 20)   # black steel on black came out full of holes
        solid = ndi.binary_closing(solid, iterations=9)
        lab, n = ndi.label(~solid)
        small = np.flatnonzero(np.bincount(lab.ravel()) < 6000)   # the middle of a shackle stays open
        solid = (solid | np.isin(lab, small[small > 0]))[20:-20, 20:-20]
        im.putalpha(Image.fromarray(np.where(solid, 255, 0).astype(np.uint8)))
        rgb = ImageEnhance.Brightness(ImageEnhance.Color(im.convert("RGB")).enhance(0.35)).enhance(0.75)
        rgb.putalpha(im.getchannel("A")); im = rgb
    im = im.crop(im.getbbox())
    k = 860 / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (1024, 1024))
    out.paste(im, ((1024 - im.width) // 2, (1024 - im.height) // 2))
    return out


def trident(im):
    """The altar spear with its head swapped for three sketched steel prongs on a crossbar: the two trident relics."""
    al = np.asarray(im)[..., 3]
    y, x = np.nonzero(al > 40)
    tip = np.array([x[np.argmax(x - y)], y[np.argmax(x - y)]], float)
    but = np.array([x[np.argmin(x - y)], y[np.argmin(x - y)]], float)
    u = (tip - but) / np.hypot(*(tip - but)); n = np.array([-u[1], u[0]]); L = np.hypot(*(tip - but))
    yy, xx = np.mgrid[0:im.height, 0:im.width]
    along = (xx - but[0]) * u[0] + (yy - but[1]) * u[1]
    im = im.copy(); im.putalpha(Image.fromarray(np.where(along < 0.72 * L, al, 0).astype(np.uint8)))
    pad = 60
    out = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad)); out.paste(im, (pad, pad))
    d = ImageDraw.Draw(out)
    pt = lambda t, side: tuple(but + pad + u * t * L + n * side * L)
    for shade, w in (((58, 56, 54, 255), 1.0), ((150, 148, 144, 255), 0.45)):   # dark steel, then a lit ridge
        d.polygon([pt(0.70, -0.12 * w), pt(0.75, -0.13), pt(0.76, 0.13), pt(0.70, 0.12 * w)] if w == 1.0 else [pt(0.72, -0.1), pt(0.735, -0.1), pt(0.735, 0.1), pt(0.72, 0.1)], fill=shade)
        for side, end in ((-0.115, 0.98), (0.0, 1.06), (0.115, 0.98)):
            r = 0.018 * w
            d.polygon([pt(0.72, side - r), pt(end - 0.13, side - r), pt(end - 0.10, side - 2 * r), pt(end, side), pt(end - 0.10, side + 2 * r), pt(end - 0.13, side + r), pt(0.72, side + r)], fill=shade)
    return out


def noun(r):
    if r["id"] in SET_NOUN:
        return SET_NOUN[r["id"]]
    if not r["set"]:
        for key, n in NOUNS:
            if key in r["name"].lower() and r["kind"] not in ("pants", "arm"):
                return n
    return WORN[r["kind"]]


def main(only):
    os.makedirs(OUT, exist_ok=True)
    for r in relics():
        o = os.path.join(OUT, r["id"] + ".png")
        if (only and r["id"] not in only) or (not only and os.path.exists(o)):
            continue
        cul = r["myth"].split(":")[0].split(" ")[0]
        metal = CULTURE_METAL.get(cul, ["iron", "steel", "bronze", "silver"])
        look = SET_LOOK.get(r["set"]) or f"made of dark tarnished {metal[h(r['id'], len(metal))]}, {CULTURE.get(cul, 'dark fantasy')}, {GEM}"
        tail = "photorealistic dark fantasy, plain flat grey background"
        seed = 5 + h(r["id"], 1000) + int(os.environ.get("SEED_OFFSET", "0"))
        first = START.get(r["id"]) or (KIND_START.get(r["kind"]) if r["set"] not in OLD_SETS or r["kind"] == "shoulders" else None)
        if first:
            folder, name, n = first
            n = HEADS.get(r["id"], n)
            sdxl.i2i(start(folder, name).resize((SIDE, SIDE), Image.LANCZOS), o, f"{n or noun(r)}, single object, {look}, ancient grim relic, worn, scratched and tarnished, {tail}",
                     seed=seed, denoise=0.55 if name == "_katana" else 0.8 if r["id"] in HEADS else 0.62 if r["kind"] == "shoulders" else 0.7 if r["kind"] == "head" else 0.66, cut=True, neg=NEG)
            sdxl.trim(o)
            print(r["id"], flush=True)
            continue
        if r["kind"] != "weapon":
            sdxl.t2i(o, f"{noun(r)}, single object, {look}, ancient grim relic, worn, scratched and tarnished, {tail}", seed=seed, cut=True, neg=NEG)
            print(r["id"], flush=True)
            continue
        src = Image.open(os.path.join(ROOT, "art", "ui", "pick_claw.png" if r["weapon"] == "claws" else f"pick_{r['weapon']}.png")).convert("RGBA")
        fork = r["id"] in ("w_spear_trident", "w_spear_trishula")
        if fork:
            src = trident(src)
        src = square(src).resize((SIDE, SIDE), Image.LANCZOS)
        denoise = 0.63 if r["weapon"] == "claws" else 0.5 if fork else 0.68 if r["set"] else 0.64   # more loses claw blades and prongs
        sdxl.i2i(src, o, f"{'a war trident with three prongs' if fork else NOUN[r['weapon']]}, {look}, ancient grim relic weapon, worn and scratched, {tail}",
                 seed=seed, denoise=denoise, cut=True, neg="toy, cartoon, hand, person, bright shiny gold, multiple weapons, text")
        print(r["id"], flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
