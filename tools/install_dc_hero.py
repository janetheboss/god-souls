"""Turns the Dead Cells-style hero clips (tools/comfy/gen_dc_hero.py -> tools/_gen/dch_clip_<name>/fNNN.png) into the game's hero
frames. Each set is cut from the grey background, kept at the clip's own coordinates (static camera, so no jitter), cropped to the
set's union box with the feet on the bottom edge, scaled so the standing figure is FIG px tall (the Player's SHEET_H / RUN_H /
ATTACKS ref), then given the Dead Cells pixel pass (tools/deadcells_hero.style, ~68 art px tall).
Writes art/hero/sheet/{idle,walk,run,dash,dead}_NN.png and art/hero/<weapon>/{light,special}_NN.png.
Run: python tools/install_dc_hero.py"""
import glob, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from cut_generated import cut
from deadcells_hero import style

ROOT = os.path.join(os.path.dirname(__file__), "..")
G = os.path.join(ROOT, "tools", "_gen")
FIG = 270.0          # standing figure height in every frame set (Player.SHEET_H)
BLOCK = 4            # ~68 art px for the figure: Dead Cells scale
WEAPONS = ["sword", "spear", "hammer", "bow", "gun", "daggers", "claws"]


def clip(name):
    d = os.path.join(G, f"dch_clip_{name}")
    return [os.path.join(d, f) for f in sorted(os.listdir(d)) if f.endswith(".png")]


def build(paths, out_names, scale):
    frames = [cut(p, 0, trim=False) for p in paths]   # keep each frame's own coordinates so a set stays registered
    boxes = [f.getbbox() for f in frames if f.getbbox()]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    for f, name in zip(frames, out_names):
        f = f.crop((x0, y0, x1, y1))
        f = f.resize((max(1, round(f.width * scale)), max(1, round(f.height * scale))), Image.LANCZOS)
        style(f, BLOCK).save(name)


def pick(paths, lo, hi, n):
    idx = np.linspace(lo, min(hi, len(paths) - 1), n).round().astype(int)
    return [paths[i] for i in idx]


def main():
    sheet = os.path.join(ROOT, "art", "hero", "sheet")
    idle = clip("idle")
    stand = cut(idle[0], 0)
    scale = FIG / stand.height                            # every clip shares the 512 px frame scale
    loop = pick(idle, 0, 16, 5)
    loop = loop + loop[-2:0:-1]                            # ping-pong breathing loop, 8 frames
    build(loop, [os.path.join(sheet, f"idle_{i:02d}.png") for i in range(8)], scale)
    run = clip("run")
    run_pick = pick(run, 10, 32, 12)                       # skip the start-up from standing
    build(run_pick, [os.path.join(sheet, f"run_{i:02d}.png") for i in range(12)], scale)
    build(run_pick, [os.path.join(sheet, f"walk_{i:02d}.png") for i in range(12)], scale)
    build(pick(clip("dash"), 4, 16, 4), [os.path.join(sheet, f"dash_{i:02d}.png") for i in range(4)], scale)
    build(pick(clip("death"), 0, 32, 6), [os.path.join(sheet, f"dead_{i:02d}.png") for i in range(6)], scale)
    for w in WEAPONS:
        d = os.path.join(ROOT, "art", "hero", w)
        for old in glob.glob(os.path.join(d, "*.png")):
            os.remove(old)                                 # the old sheet-cut frames (rebuildable from art/source with extract_*)
        build(pick(clip(f"{w}_light"), 4, 32, 8), [os.path.join(d, f"light_{i:02d}.png") for i in range(8)], scale)
        build(pick(clip(f"{w}_special"), 4, 32, 8), [os.path.join(d, f"special_{i:02d}.png") for i in range(8)], scale)
    print("hero frames written, figure", FIG, "px, scale %.3f" % scale)


if __name__ == "__main__":
    main()
