"""The great chest of the lobby -> art/props/real/great_chest.png.   Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_chest.py [takes]
Every take is kept in tools/_gen/chest/; the one named by PICK=n (default 0) is installed.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from PIL import Image, ImageEnhance
import sdxl
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "tools", "_gen", "chest")
SAY = ("one single gigantic ancient treasure chest standing alone, wide open, heavy curved lid raised, black iron bands and golden ornaments, carved dark wood, lion head corners, heaps of gold coins, a jewelled sword hilt, a crown and glowing "
       "gems inside, warm golden light rising out of it, front view slightly from above, huge and heavy")
NO = sdxl.NEG + ", person, hands, room, scenery, wall, second chest, small, cropped, cut off, keys"
for i in range(int(sys.argv[1]) if len(sys.argv) > 1 else 0):
    p = os.path.join(OUT, f"c{i}.png"); sdxl.t2i(p, SAY, seed=4100 + i * 37, w=1024, h=1024, cut=True, neg=NO); print(p, flush=True)
p = os.path.join(OUT, f"c{os.environ.get('PICK', '0')}.png")
if os.path.exists(p):
    im = Image.open(p).convert("RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()); im.thumbnail((640, 560), Image.LANCZOS)
    a = im.getchannel("A"); im = ImageEnhance.Color(ImageEnhance.Contrast(ImageEnhance.Brightness(im.convert("RGB")).enhance(.62)).enhance(1.2)).enhance(1.35); im.putalpha(a)      # the hall is lit by fires
    im.save(os.path.join(ROOT, "art", "props", "real", "great_chest.png")); print("installed", im.size)
