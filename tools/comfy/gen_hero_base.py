"""The realistic hero's base image: every movement and attack clip is animated from this one picture, so it is locked.
Render candidates: python tools/comfy/gen_hero_base.py          -> tools/_gen/hero_base/cand_<n>.png
Lock one:          python tools/comfy/gen_hero_base.py pick=<n> -> tools/_gen/hero_base/base.png
"""
import os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import i2v

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "hero_base")
N = int(os.environ.get("BASE_N", "6"))
# his established look (dark armoured knight, crimson cape), rendered realistic instead of pixel art
PROMPT = ("full body side view of a dark armored knight warrior facing right, standing in a relaxed ready stance, empty hands, "
          "blackened steel plate armor with crimson trim and small gold details, hooded dark helm, long tattered crimson cape, "
          "realistic dark fantasy digital painting, highly detailed, dramatic rim lighting, the whole figure visible from head to feet, "
          "plain flat grey background")
NEG = ("pixel art, cartoon, anime, chibi, text, watermark, frame, border, cropped, cut off feet, weapon, shield, "
       "multiple people, front view, back view, background scenery, floor pattern, blurry")


def render():
    os.makedirs(OUT, exist_ok=True)
    for n in range(N):
        out = os.path.join(OUT, f"cand_{n}.png")
        if not os.path.exists(out):
            i2v.t2i(out, PROMPT, seed=501 + n * 31, w=704, h=704, neg=NEG)
            print("cand", n, flush=True)
    print("done", flush=True)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1].startswith("pick="):
        shutil.copy(os.path.join(OUT, f"cand_{sys.argv[1][5:]}.png"), os.path.join(OUT, "base.png"))
        print("locked", sys.argv[1])
    else:
        render()
