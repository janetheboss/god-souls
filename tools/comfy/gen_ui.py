"""What the screens are carved from: the sculptures that hold the orbs, frames, plaques, crests, portraits, scenes.
Run (ComfyUI on 127.0.0.1): python tools/comfy/gen_ui.py [name ...]  (TAKE=n) -> tools/_gen/ui/<name>__<take>.png ; tools/ui_from_paint.py cuts them into art/ui.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import sdxl

OUT = os.path.join(os.path.dirname(HERE), "_gen", "ui")
OBJ = ", single object, centered, plain solid black background, front view, dark fantasy game interface art, hand painted, dramatic warm key light, cold rim light, highly detailed sculpted relief"
SCENE = ", dark fantasy oil painting, epic gothic concept art, dramatic light, deep shadows, painterly brush strokes, rich colour, highly detailed"
NEG = "text, letters, watermark, signature, logo, blurry, cartoon, anime, modern, photo of a person, nude"
P = {   # name: (prompt, w, h)
    "orb_l": ("an ornate sculpture of a crouching horned gargoyle of black iron and old gold embracing one large perfectly round glowing red glass sphere held in front of its chest, claws around the sphere, wings folded behind" + OBJ, 1024, 1024),
    "orb_r": ("an ornate sculpture of a hooded winged stone angel of pale worn silver embracing one large perfectly round glowing blue glass sphere held in front of its chest, hands around the sphere, wings folded behind" + OBJ, 1024, 1024),
    "frame": ("a square ornate gothic picture frame of blackened iron and old gold, carved thorns and filigree, small horned skulls at the four corners, completely empty pure black middle, thin even border" + OBJ, 1024, 1024),
    "frame_thin": ("a square thin ornate frame of blackened bronze with gold filigree corners, completely empty pure black middle, very thin border" + OBJ, 1024, 1024),
    "slot": ("a small square inventory slot, thick bevelled dark bronze rim with worn gold edges and tiny rivets, sunken empty black stone middle, seen straight on" + OBJ, 1024, 1024),
    "button": ("one long horizontal plaque of deep crimson enamel in a dark gold frame, pointed carved gold ornaments at the left and right ends, empty smooth middle, seen straight on" + OBJ, 1536, 640),
    "bar": ("one long horizontal carved gothic stone and gold ornament ledge, filigree, thorns, a horned skull in the middle of its top edge, symmetrical, seen straight on" + OBJ, 1536, 640),
    "bossbar": ("one long thin horizontal health bar frame of black iron and gold, spiked ends, a horned demon skull crest in the middle above it, empty black slot along its length, symmetrical, seen straight on" + OBJ, 1536, 640),
    "crest": ("a horizontal symmetrical ornament divider, a small horned skull in the middle with gold filigree and thorn scrolls spreading to both sides, seen straight on" + OBJ, 1536, 640),
    "victory": ("a lone armoured knight with a torn crimson cape standing on a mountain of slain demons, sword raised, golden light breaking through black clouds over a gothic citadel" + SCENE, 1344, 768),
    "defeat": ("a fallen knight's horned helm and broken sword lying in ash before a colossal demonic shadow with burning eyes, dying embers, black smoke, red light" + SCENE, 1344, 768),
    "ferryman": ("portrait bust of an ancient hooded ferryman of the dead, gaunt skull face deep in the hood, pale glowing eyes, holding a lantern with green soul fire, tattered grey cloak, black river mist behind" + SCENE, 1024, 1024),
    "keeper": ("portrait bust of a sinister masked keeper of wagers, ornate golden devil mask, dark blue hooded coat with a crimson sash, holding fanned playing cards and gold coins, candle light, gambling den in hell behind" + SCENE, 1024, 1024),
    "b_gate": ("a colossal black iron gate with a swirling rift of red and violet light in it, chains, stairs, tiny knight before it, wide panorama" + SCENE, 1536, 640),
    "b_table": ("a demon's gambling table seen from the player's seat, clawed hands stacking gold coins and glowing shards, bone dice, candles, dark hall, wide panorama" + SCENE, 1536, 640),
    "b_shrine": ("a giant black stone demon hand rising from the ground with a golden flame over its claws, three small lights around it, ruined hall, wide panorama" + SCENE, 1536, 640),
    "b_pause": ("a resting knight with a crimson cape kneeling by a campfire in vast dark gothic ruins, sword planted in the ground, wide panorama" + SCENE, 1536, 640),
    # tall ones behind a pane of a page; what is written stands on their dark lower half
    "p_gate": ("a colossal gothic archway carved with horned skulls, a swirling rift of red light burning inside it, broken stairs leading up, a tiny lone knight standing before it, seen from far below, the lower half in deep black shadow" + SCENE, 832, 1152),
    "p_powers": ("an ancient golden altar in a dark crypt niche, carved with winged beasts, a floating crown of amber light above it, hundreds of candles, incense smoke, symmetrical, seen straight on, the lower half in deep black shadow" + SCENE, 832, 1152),
    "p_doll": ("an empty suit of dark plate armour standing in a gothic stone niche, seen straight on, symmetrical, full figure, faint cold light from above, very dark, almost black background" + SCENE, 832, 1152),
    "p_forge": ("a demonic forge, a heavy black anvil with a sword breaking apart on it into flying glowing red crystal shards, embers, chains hanging from above, molten light, the lower half in deep black shadow" + SCENE, 832, 1152),
    "leather": ("flat surface of old dark brown leather embossed with faint gothic filigree, worn, very dark, even lighting, seamless texture, top down", 1024, 1024),
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); t = int(os.environ.get("TAKE", "0"))
    for n in sys.argv[1:] or list(P):
        raw = os.path.join(OUT, f"{n}__{t}.png"); p, w, h = P[n]
        if not os.path.exists(raw): sdxl.t2i(raw, p, seed=5200 + 41 * t + len(n) * 7, w=w, h=h, neg=NEG, style=""); print(n, t, flush=True)
    print("done", flush=True)
