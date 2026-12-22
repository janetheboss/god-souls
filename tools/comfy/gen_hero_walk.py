"""The hero's walk and run cycles: Wan 2.2 clips that start mid-stride (a late frame of an earlier take), so he is already
moving and steps through whole cycles; tools/install_hero_moves.py cuts the loops from walkm__s*/ and runm__s*/.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hero_walk.py [walkm|runm]   (SEED_FROM=a SEEDS=b)
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image
from gen_foe_moves import clip

ROOT = os.path.dirname(os.path.dirname(HERE))
MOVES = os.path.join(ROOT, "tools", "_gen", "hero_moves")
LOOK = "side view, the camera pans with him keeping him centred at the same distance, same character, same armour and torn crimson cape, realistic dark fantasy, plain flat grey background"
# The shared negative bans camera movement, and a walker who may not leave the frame stops after a step: the camera may follow him.
NEG = "blurry, low quality, extra limbs, text, watermark, standing still, stopping, feet together, static pose, zoom in, camera moving closer, turning around"
TAKES = {
    "walkm": ("run__s0/f022.png", "the armored knight walks forward at a steady even pace and never stops, step after step, left leg then right leg, arms swinging gently, cape swaying, "),
    "runm": ("run__s4/f029.png", "the armored knight keeps sprinting forward at full speed and never stops, stride after stride, left leg then right leg swinging past each other, knees high, "
                                 "bent arms pumping, torso leaning forward, cape flying behind him, "),
}

if __name__ == "__main__":
    for tag, (start, prompt) in TAKES.items():
        if sys.argv[1:] and tag not in sys.argv[1:]:
            continue
        for k in range(int(os.environ.get("SEED_FROM", "0")), int(os.environ.get("SEEDS", "2"))):
            d = os.path.join(MOVES, f"{tag}__s{k}")
            if os.path.exists(os.path.join(d, "f048.png")):
                continue
            im = Image.open(os.path.join(MOVES, start)).convert("RGBA")   # the frame as it is: same scale as every other clip
            print(tag, k, clip(im, d, prompt + LOOK, 303 + k * 29, 704, 49, NEG), flush=True)
    print("done", flush=True)
