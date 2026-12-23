"""The skill trees' pictures (SDXL): stats, great powers, potion, dash, and every rune -> art/icons/tree/<name>.png (96 px, unframed: the
tree draws its own frames). A rune is its ability's painting repainted in the rune's own matter, so the three look like siblings.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_tree_icons.py [name ...]   (SEED=n re-rolls)   "compose": only cut again
"""
import os, re, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageEnhance
import sdxl
from gen_skill_icons import PIC, RAW as SKILL_RAW

ROOT = os.path.dirname(os.path.dirname(HERE))
RAW, OUT = os.path.join(ROOT, "tools", "_gen", "tree"), os.path.join(ROOT, "art", "icons", "tree")
LOOK = ", dark fantasy action rpg passive skill icon, one bold centred symbol filling the picture, engraved metal and painted light, dramatic rim light, dark smoky background, realistic oil painting, high contrast"
NEG = "text, letters, frame, border, ui, person, hands, many small details, clutter, white background, photo, cartoon, flat vector"
ART = {
    "stat_damage": "two crossed bloody war swords", "stat_crit": "a single glowing golden eye with a slit pupil inside a cracked skull socket", "stat_attack_speed": "three motion blurred silver blade slashes",
    "stat_range": "a long spear head stretching forward with a trail of light", "stat_max_health": "a beating crimson heart bound in black iron bands", "stat_armor": "a battered steel tower shield with rivets",
    "stat_lifesteal": "a fanged silver chalice overflowing with red blood", "stat_move_speed": "a winged steel boot running, trail of dust", "stat_dash_cd": "a ghostly pale blue silhouette streak dashing",
    "stat_special_cd": "an hourglass of black iron with glowing blue sand", "stat_special_dmg": "a violet star exploding with energy", "stat_burn": "a burning ember coal with orange flames",
    "stat_heal_recv": "a green glowing leaf growing out of a healed wound in stone", "stat_proj_speed": "a steel arrow flying with a bright white trail", "stat_skill_dmg": "a floating open grimoire with violet flames rising from its pages",
    "stat_power_gain": "a swirling orb of deep blue mana liquid", "potion": "a round glass flask of glowing red healing potion with a skull stopper", "dash": "two overlapping ghostly blue afterimages of a running cloaked figure",
    "pow_sp_windcut": "a pale crescent wind blade cutting through the dark", "pow_sp_riposte": "a cracked shield with a burning red sword bursting through it", "pow_sp_radiance": "a brilliant golden ray of light piercing downward",
    "pow_thunder": "a forked blue lightning bolt striking a skull", "pow_echo": "a sword with two ghostly echoes of itself behind it", "pow_lifesteal": "vampire fangs dripping blood", "pow_sp_barbs": "a barbed bloody spearhead with hooks",
    "pow_sp_reach": "a very long glowing spear tip", "pow_sp_gungnir": "a spectral blue spear flying through the storm", "pow_ghost": "a pale hooded ghost warrior", "pow_armor": "an iron gauntlet turned to grey stone",
    "pow_sp_quake": "the ground cracking open in glowing orange fissures", "pow_sp_sunder": "a steel breastplate split in two", "pow_sp_storm": "a war hammer crackling with lightning", "pow_nova": "a skull exploding into red fire",
    "pow_sp_split": "one arrow splitting into three", "pow_sp_mark": "a glowing red hunter's crosshair mark burned on a skull", "pow_sp_plague": "a green dripping poisoned arrowhead with flies", "pow_pierce": "an arrow piercing through three shields",
    "pow_dash_dist": "a swirling white gust of wind", "pow_sp_bolt": "a golden thunderbolt trident exploding", "pow_sp_static": "an iron sphere charged with blue sparks", "pow_sp_chakra": "a spinning golden bladed disc",
    "pow_sp_execute": "a bloody executioner's sickle over a skull", "pow_sp_mistletoe": "a single thorned mistletoe dart glowing green", "pow_sp_answer": "a silver dagger bursting out of shadow", "pow_sp_frenzy": "a roaring red beast face made of rage",
    "pow_sp_maul": "deep triple claw wounds torn through black steel", "pow_sp_chimera": "a chimera head breathing fire",
}
TINT = {"frost": "made of blue ice and frost, cold pale blue light", "fire": "burning in orange flames, molten embers", "storm": "crackling with yellow white lightning", "shadow": "dripping with toxic green poison"}


def runes():
    """name -> (ability, prompt, denoise) from SkillsData."""
    s = open(os.path.join(ROOT, "scripts", "data", "skills_data.gd"), encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'\{"id": "(\w+)".*?"runes": \[(.*?)\]\}', s, re.S):
        for k, r in enumerate(re.findall(r'\{"name": ("[^"]+".*?)\}(?:,?\s*(?=\{"name")|\s*$)', m[2], re.S)):
            name, say, el = re.match(r'"([^"]+)"', r)[1], re.search(r'"say": "([^"]+)', r)[1], re.search(r'"el": "(\w+)"', r)
            look = TINT[el[1]] if el else ["wider and brighter, golden light", "heavier, darker, massive, blood red light", "swift, thin, many motion trails, pale silver light"][k]
            out[f"rune_{m[1]}_{k}"] = (m[1], f"{name}, {PIC[m[1]]}, {look}", 0.72 if el else 0.62)
    return out


def compose(n):
    im = Image.open(os.path.join(RAW, n + ".png")).convert("RGB")
    c = round(im.width * 0.07)
    im = ImageEnhance.Contrast(ImageEnhance.Brightness(im.crop((c, c, im.width - c, im.height - c))).enhance(1.15)).enhance(1.14).resize((96, 96), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, n + ".png"))


if __name__ == "__main__":
    R = runes()
    assert len(R) == 84, len(R)
    only = [a for a in sys.argv[1:] if a != "compose"]
    os.makedirs(RAW, exist_ok=True)
    for n in [*ART, *R]:
        p = os.path.join(RAW, n + ".png")
        if "compose" not in sys.argv and ((only and n in only) or (not only and not os.path.exists(p))):
            seed = zlib.crc32(n.encode()) % 100000 + int(os.environ.get("SEED", "0")) * 977
            if n in ART:
                sdxl.t2i(p, ART[n] + LOOK, seed=seed, w=768, h=768, neg=NEG)
            else:
                a, prompt, dn = R[n]
                sdxl.i2i(Image.open(os.path.join(SKILL_RAW, a + ".png")).convert("RGBA").resize((768, 768)), p, prompt + LOOK, seed=seed, denoise=dn, neg=NEG)
            print(n, flush=True)
        if os.path.exists(p):
            compose(n)
    print("done", flush=True)
