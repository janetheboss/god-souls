"""The realistic hero's walk: Wan 2.2 clips that start mid-stride (a late frame of an earlier walk take), so he is already
walking and steps through whole cycles; tools/install_hero_moves.py cuts the loop (walk).
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_hero_walk.py
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import i2v

ROOT = os.path.dirname(os.path.dirname(HERE))
MOVES = os.path.join(ROOT, "tools", "_gen", "hero_moves")
STARTS = {"a": "walk__s2/f032.png", "b": "walk__s4/f032.png"}   # mid-stride, feet apart
LOOK = "same character, same armour and crimson cape, realistic dark fantasy, plain flat grey background"
# The shared negative bans camera movement, so a walker who may not leave the frame stops after a step: either he walks
# in place, or the camera may follow him. Both ban standing still.
TAKES = {
    "walkp": ("the armored knight walks in place on the spot as if on a treadmill, a steady endless walking cycle, left leg "
              "steps forward then right leg steps forward, arms swinging gently, cape swaying, side view, " + LOOK,
              "blurry, low quality, extra limbs, text, watermark, camera movement, standing still, stopping, feet together"),
    "walkt": ("the armored knight walks forward at a steady even pace and never stops, step after step, left leg then right "
              "leg, arms swinging gently, cape swaying, side view, the camera pans with him keeping him centred, " + LOOK,
              "blurry, low quality, extra limbs, text, watermark, standing still, stopping, feet together, static pose"),
}
START = os.path.join(MOVES, "walk__s2/f032.png")   # mid-stride, feet apart

for tag, (prompt, neg) in TAKES.items():
    for k in range(int(os.environ.get("SEEDS", "2"))):
        d = os.path.join(MOVES, f"{tag}__s{k}")
        if os.path.exists(os.path.join(d, "f048.png")):
            continue
        print(tag, k, i2v.run(START, d, prompt, seed=303 + k * 29, size=704, frames=49, neg=neg, cut=True), flush=True)
print("done", flush=True)
