"""New Dead Cells-style hero through the local ComfyUI (Wan 2.2 5B). One key image, then every animation is a short clip animated
from it (so it stays one character), later pixelated to Dead Cells scale by tools/install_dc_hero.py.
Stages: stills (key image candidates) | ready (key image -> holding each weapon) | clips (idle, run, dash, death, attacks).
Output: tools/_gen/dch_*. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_dc_hero.py <stage>"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import i2v

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
G = os.path.join(ROOT, "tools", "_gen")
HERO = ("a lean agile dark warrior hero with a hood and a crimson scarf, black and dark-steel armour with gold trim, "
        "a long tattered crimson cape, full body, side view facing right")
LOOK = ("in the style of a modern pixel art action platformer like Dead Cells, 3D-rendered pixel art look, strong rim light, "
        "saturated colours, crisp shapes, plain flat grey background, single character, centered")
NEG = "blurry, photo, text, watermark, multiple characters, cropped, frame, border, background scenery, floor, shadow, deformed"
TAIL = ", same character, same colours, smooth motion, static camera, plain flat grey background"
KEY = os.path.join(G, "dch_key.png")       # the chosen key image (copied from a still candidate)
WEAPONS = {"sword": "a longsword", "spear": "a long spear", "hammer": "a huge two-handed war hammer", "bow": "a recurve bow",
           "gun": "a heavy gothic pistol", "daggers": "two daggers, one in each hand", "claws": "clawed gauntlets with long steel blades"}
CLIPS = {   # name -> (start image, action prompt, frames)
    "idle": (KEY, "stands in a ready stance breathing slowly, cape swaying gently", 17),
    "run": (KEY, "runs fast in place facing right, legs pumping, arms swinging, cape streaming behind", 33),
    "dash": (KEY, "dashes forward in a fast low lunge with a burst of speed", 17),
    "death": (KEY, "is struck down, staggers, falls to his knees and collapses on the ground", 33),
}
for w, held in WEAPONS.items():
    rd = os.path.join(G, f"dch_ready_{w}.png")
    CLIPS[f"{w}_light"] = (rd, f"attacks with {held} in a fast three-hit combo, big powerful swings", 33)
    CLIPS[f"{w}_special"] = (rd, f"performs a powerful special attack with {held}, spinning strike with a burst of energy", 33)


def stills():
    for seed in (3, 11, 29, 47):
        p = os.path.join(G, f"dch_still_{seed}.png")
        if not os.path.exists(p):
            i2v.t2i(p, f"{HERO}, standing ready, {LOOK}", seed=seed, w=512, h=640, neg=NEG); print(p, flush=True)


def ready():
    """Key image -> the same hero holding each weapon (last frame of a short 'draws the weapon' clip)."""
    for w, held in WEAPONS.items():
        out = os.path.join(G, f"dch_drawclip_{w}")
        if not os.path.exists(os.path.join(out, "f016.png")):
            i2v.run(KEY, out, f"{HERO}, draws {held} and holds it ready in a fighting stance{TAIL}", 7, 512, 17)
        from PIL import Image
        Image.open(os.path.join(out, "f016.png")).save(os.path.join(G, f"dch_ready_{w}.png")); print(w, "ready", flush=True)


def clips():
    for name, (start, act, n) in CLIPS.items():
        out = os.path.join(G, f"dch_clip_{name}")
        if not os.path.exists(os.path.join(out, f"f{n - 1:03d}.png")):
            i2v.run(start, out, f"{HERO}, {act}{TAIL}", 9, 512, n); print(name, flush=True)


if __name__ == "__main__":
    {"stills": stills, "ready": ready, "clips": clips}[sys.argv[1]]()
