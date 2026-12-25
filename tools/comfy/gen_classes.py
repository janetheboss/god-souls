"""The bodies of the classes and of the druid's shapes, painted to be made solid (tools/comfy/gen_3d.py), and the five portraits of the altar.
Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_classes.py body|face [name...]   -> tools/_gen/classes/<name>_<take>.png     TAKES=0,1,2
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import sdxl
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "tools", "_gen", "classes")
MAN = "full body front view of one heroic dark fantasy {} standing upright facing the viewer in a wide A-pose, both arms held straight and well away from the body, empty open hands, legs apart, "
BEAST = "full body front view of one towering muscular dark fantasy {} standing upright on two legs like a man, facing the viewer in a wide A-pose, both long arms held straight and well away from the body, empty open clawed hands, legs apart, "
TAIL = ", character concept sheet single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism"
NO = "weapon, sword, shield, staff, bow, multiple people, cropped, side view, crossed arms, hands on hips, text, watermark, nude, blurry, extra limbs, wings"
BODY = {
    "hunter": MAN.format("demon hunter") + "deep pointed hood shadowing the whole face, glowing amber eyes in the shadow, fitted dark leather and blackened steel scale armour, tall collar, layered spiked shoulder guards, crossed belts with bolts and vials, long ragged dark red split cloak hanging behind to the ankles, high armoured boots",
    "druid": MAN.format("druid, a huge broad shouldered bearded wild man") + "heavy bear fur mantle over massive shoulders, antler crown on a leather hood, thick braided beard, bone and bronze talismans, layered hide and carved leather armour, bronze bracers, broad belt with a wolf skull buckle, fur trimmed boots",
    "monk": MAN.format("warrior monk") + "shaven head with sacred tattoos, long braided beard, big wooden prayer beads around the neck, one shoulder covered by ornate bronze armour, saffron orange and deep blue layered robes tied with a broad rope sash, wrapped forearms, cloth hanging in panels between the legs, bound boots",
    "mage": MAN.format("sorcerer") + "tall ornate high collar, long layered robe of midnight blue and gold embroidery open at the front over fitted dark leather, glowing blue rune gems on chest and belt, silver filigree shoulder guards, long hair, short dark beard, wide sleeves tied back at the elbow, long cloth tails, armoured boots",
    "bear": BEAST.format("werebear") + "enormous brown bear head with a snarling jaw and scars, thick shaggy brown fur, colossal chest and shoulders, carved bone and bronze shoulder plates tied with rope, broad leather war belt with stone runes, heavy paws",
    "wolf": BEAST.format("werewolf") + "lean savage grey wolf head with bared fangs and glowing pale eyes, shaggy silver grey fur, long powerful arms, torn leather harness with bone trophies, wrapped forearms, long hind legs",
    "stag": BEAST.format("stag spirit guardian") + "noble stag head with vast branching antlers wrapped in glowing green vines, dark fur mantle, carved bark armour with moss and glowing green runes on chest and shoulders, long robe of leaves and hide hanging from the belt, hoofed legs",
}
ITEM_NO = "person, hand, character, text, watermark, multiple views, blurry, cropped, frame"
HELD = {
    "staff": "one single ornate wizard staff standing exactly vertical, full length visible, dark twisted ancient wood with silver bands, a large glowing blue crystal held in a claw of silver at the top, front view, plain flat grey background, even soft studio light, highly detailed painterly realism",
    "axe": "one single huge two handed viking war axe standing exactly vertical, full length visible, broad single bearded steel blade engraved with a snarling beast, long dark wooden haft wrapped in leather and fur, front view, plain flat grey background, even soft studio light, highly detailed painterly realism",
}
FACE = "epic dark fantasy oil painting, dramatic half length portrait of {}, rim light, deep shadows, embers in the air, dark blurred background, painterly brush strokes, masterpiece, highly detailed"
FACES = {
    "hunter": FACE.format("a demon hunter in a deep dark hood, glowing amber eyes in the shadow of the hood, crossbow raised, spiked leather and black steel, crimson cloak, red glow behind"),
    "druid": FACE.format("a huge bearded druid with a bear fur mantle and antler crown, bone talismans, a spectral roaring bear of green light rising behind him, green misty forest glow"),
    "monk": FACE.format("a warrior monk with a shaven tattooed head and long beard, big prayer beads, saffron and blue robes, fists wreathed in golden light, ghostly spirit fists behind him, golden glow"),
    "mage": FACE.format("a sorcerer with a high ornate collar and long hair, midnight blue and gold robes, one hand holding a ball of fire and the other a storm of ice shards and lightning, blue and orange glow"),
    "knight": FACE.format("a holy knight in heavy ornate silver and gold plate armour with a horned great helm, a massive tower shield and a broad sword, crimson cape, golden holy light behind him"),
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); what = {"body": BODY, "held": HELD, "face": FACES}[sys.argv[1]]
    for n in sys.argv[2:] or list(what):
        for t in [int(q) for q in os.environ.get("TAKES", "0,1,2").split(",")]:
            tall = sys.argv[1] == "face"
            sdxl.t2i(os.path.join(OUT, f"{sys.argv[1]}_{n}_{t}.png"), what[n] + (TAIL if sys.argv[1] == "body" else ""), seed=4100 + 37 * list(what).index(n) + t, w=832 if tall else 1024, h=1024,
                     neg=NO if sys.argv[1] == "body" else ITEM_NO if sys.argv[1] == "held" else "text, watermark, frame, blurry, deformed hands, extra fingers, multiple people, nude", style=""); print(n, t, flush=True)
