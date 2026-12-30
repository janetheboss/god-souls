"""The painting behind the start page. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_title.py [idea ...]   -> tools/_gen/title/<idea>_<take>.png"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import sdxl
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "tools", "_gen", "title")
TAIL = ", epic dark fantasy key art, grim gothic oil painting, dramatic composition, the left third of the picture dark and empty, glowing embers in the air, crimson and gold light against deep black shadows, rich painterly brush strokes, masterpiece, intricate detail, sharp focus, cinematic wide shot"
NO = "text, letters, title, logo, watermark, signature, frame, border, blurry, deformed, extra limbs, extra fingers, cartoon, anime, 3d render, modern, bright daylight, nude, cleavage"
IDEAS = {
    "wager": "a colossal horned demon lord in black and gold armour leans out of the darkness over a stone table heaped with gold coins and bones, burning eyes, holding out one glowing coin between his claws, facing a small lone armoured knight with a crimson cape seen from behind who stands before the table with drawn sword",
    "gate": "a lone armoured knight with a long torn crimson cape and a great sword seen from behind, standing on broken cathedral steps before a gigantic gothic gate of carved skulls, a swirling crimson rift burning in the gate, the enormous silhouette of a horned demon with glowing eyes looming inside the rift",
    "throne": "a giant horned demon king sits on a throne of skulls and molten gold in a ruined cathedral, one elbow on his knee, burning eyes looking at the viewer, a pile of gold coins and playing dice at his feet, huge broken stained glass window glowing red behind him",
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for t in [int(q) for q in os.environ.get("TAKES", "0,1").split(",")]:
        for n in sys.argv[1:] or list(IDEAS):
            out = os.path.join(OUT, f"{n}_{t}.png")
            if not os.path.exists(out): sdxl.t2i(out, IDEAS[n] + TAIL, seed=4100 + zlib.crc32(n.encode()) % 9000 + t * 619, w=1344, h=768, neg=NO, style=""); print(n, t, flush=True)
    print("title done", flush=True)
