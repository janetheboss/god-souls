"""What stands in the lobby, as real things: both altars, the great chest, the wager table, the rift gate, a column of skulls, a brazier and the
round stone everything stands on. Painted (SDXL), then made solid by gen_3d.py and copied to art/models/p_<name>.glb (Hub._furnish places them).
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_lobby.py paint [name ...]   then   solid name:take ...   -> tools/_gen/lobby/, tools/_gen/m3d/
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
import sdxl
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "tools", "_gen", "lobby")
MINI = "studio product photo of a small resin tabletop miniature of "       # else a tree comes with its forest and a gate with its castle
END = ", one single object standing alone, whole object in frame with space around it, front view from slightly above, plain flat light grey background, even soft studio light, highly detailed dark fantasy realism, sculpted, heavy solid shapes"
SAY = {
    "powers": MINI + "a gothic altar shrine of black stone and old gold, a hooded skeleton saint in heavy stone robes sits on a high backed throne of bones holding a great sword upright before it, melted candles and skulls on the steps at its foot, the complete throne with its pointed top is visible, compact and heavy" + END,
    "paths": MINI + "one ancient gnarled black dead tree growing out of a round carved stone altar, a few thick twisted branches reaching up like arms, no leaves, a round hollow in the middle of the trunk with one glowing crimson crystal heart in it, heavy roots gripping the round stone base" + END,
    "chest": "a huge ornate treasure chest of dark iron and black wood with a round vaulted lid, closed, golden lion head clasp in the middle, golden edges and rivets, heavy corner fittings, short claw feet" + END,
    "wager": MINI + "a heavy round gambling table of black wood with a thick brass rim, standing on one massive carved pedestal with four lion feet, a flat dark red felt top, on it lies one big ivory white human skull, a few low piles of gold coins and three playing cards, no candles" + END,
    "gate": MINI + "one free standing gate arch of black stone, two massive square pillars carved with skulls joined by a thick pointed arch with a huge horned skull at its top, the opening in the middle is completely empty and shows only the plain grey background, a wide flat stone step at its foot" + END,
    "pillar": "a tall square gothic stone column, four sides each with three niches holding skulls, heavy carved capital on top and heavy base below, weathered dark grey stone, exactly vertical" + END,
    "brazier": MINI + "an unlit empty black iron brazier, a wide deep round bowl filled to the rim with dark grey cold lumps of coal, on three thick curved clawed legs, short spikes along its rim" + END,
}
# the top of the round stones, seen straight from above: laid on a turned mesh (Hub._dais)
DAIS = "one round ancient stone floor medallion seen exactly from above, perfectly circular, concentric rings of carved runes and gold inlay, a star of eight points in the middle, worn dark grey stone, chipped edges, plain black background, top down orthographic view, even flat light, highly detailed game texture"
NO = "forest, trees in the background, castle, buildings, courtyard, landscape, fog, person, multiple objects, collage, building, room, wall, text, watermark, frame, blurry, cropped, cut off, colourful background, fire, flames, smoke, floor, shadow"
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); names = sys.argv[2:]
    if sys.argv[1] == "paint":
        for n in names or list(SAY) + ["dais"]:
            for t in range(3):
                sdxl.t2i(os.path.join(OUT, f"{n}_{t}.png"), DAIS if n == "dais" else SAY[n], seed=8800 + 53 * (list(SAY) + ["dais"]).index(n) + t + 1000 * int(os.environ.get("SEED", "0")), w=768 if n == "pillar" else 1024, h=1024, neg=NO, style=""); print(n, t, flush=True)
    else:
        import gen_3d
        for a in names:
            n, t = a.split(":"); cut = os.path.join(OUT, f"cut_{n}.png"); sdxl.cut_file(os.path.join(OUT, f"{n}_{t}.png"), cut)
            p = np.asarray(Image.open(cut).convert("RGBA")).astype(float) / 255; p[..., :3] = .06 + .94 * p[..., :3] ** .74
            Image.fromarray((p * 255).clip(0, 255).astype("uint8")).save(cut)
            try: gen_3d.make("p_" + n, cut, {"powers": 44000, "paths": 44000, "gate": 40000, "pillar": 14000, "brazier": 14000}.get(n, 26000))
            except BaseException as e: print("FAILED", n, repr(e)[:300], flush=True)
    print("done", flush=True)
