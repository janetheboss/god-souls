"""The realistic hero's base image: every movement and attack clip is animated from this one picture, so it is locked.
Render candidates: python tools/comfy/gen_hero_base.py          -> tools/_gen/hero_base/cand_<n>.png
Repaint the locked one with SDXL (same stance, richer armour): python tools/comfy/gen_hero_base.py repaint
                   -> tools/_gen/hero_base/re_<denoise>_<n>.png;  pick=re_<...> locks it (the old base is kept as base_v1.png)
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


RE = ("full body side view of a grim armoured champion facing right, standing in a relaxed ready stance, empty gauntlets, heavy layered "
      "blackened steel plate armour with engraved gothic trim and worn leather straps, spiked pauldron, closed horned dark helm with a narrow "
      "faint red eye slit, long tattered dark crimson cape, plain flat grey background")


def repaint():
    import sdxl
    from PIL import Image
    src = Image.open(os.path.join(OUT, "base_v1.png" if os.path.exists(os.path.join(OUT, "base_v1.png")) else "base.png")).convert("RGB")
    big = src.resize((1024, 1024), Image.LANCZOS)
    for d in (0.5, 0.6, 0.7):
        for n in range(2):
            sdxl.i2i(big, os.path.join(OUT, f"re_{int(d * 100)}_{n}.png"), RE, seed=40 + n * 31, denoise=d, neg="weapon, sword, shield, front view, floor, shadow on wall")
            print("repaint", d, n, flush=True)


if __name__ == "__main__":
    if sys.argv[1:] == ["repaint"]:
        repaint(); sys.exit()
    if len(sys.argv) > 1 and sys.argv[1].startswith("pick=re_"):
        from PIL import Image
        v1, b = os.path.join(OUT, "base_v1.png"), os.path.join(OUT, "base.png")
        if not os.path.exists(v1):
            shutil.copy(b, v1)
        import sdxl
        cut = os.path.join(OUT, "base_cut.png")   # on clean flat grey: a painted floor shadow would be animated along
        sdxl.cut_file(os.path.join(OUT, sys.argv[1][5:] + ".png"), cut)
        im = Image.open(cut).convert("RGBA")
        im.putalpha(im.getchannel("A").point(lambda v: max(0, min(255, (v - 30) * 255 // 215))))
        bg = Image.new("RGBA", im.size, (128, 128, 128, 255)); bg.alpha_composite(im)
        bg.convert("RGB").resize((704, 704), Image.LANCZOS).save(b)
        print("locked", sys.argv[1]); sys.exit()
    if len(sys.argv) > 1 and sys.argv[1].startswith("pick="):
        shutil.copy(os.path.join(OUT, f"cand_{sys.argv[1][5:]}.png"), os.path.join(OUT, "base.png"))
        print("locked", sys.argv[1])
    else:
        render()
