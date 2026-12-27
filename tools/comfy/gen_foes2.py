"""Creatures painted anew to be made solid (2026-12-27): each with a silhouette nobody mistakes for another's. Front view, arms well away from the body, so that
rig3d finds every joint in the same place. Run (ComfyUI on 127.0.0.1:8188): python tools/comfy/gen_foes2.py [id ...]   -> tools/_gen/foes2/<id>_<take>.png     TAKES=0,1,2
"""
import os, sys, zlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import sdxl
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "tools", "_gen", "foes2")
POSE = "full body front view of one single {}, standing upright on two legs facing the viewer in a wide A-pose, both long arms held straight and well away from the body, empty open clawed hands, legs apart, "
TAIL = ", dark fantasy action game monster concept sheet, single figure, plain flat grey background, even soft studio light, whole figure in frame with space around it, highly detailed painterly realism, strong readable silhouette"
NO = "weapon, sword, shield, staff, multiple creatures, two figures, cropped, side view, crossed arms, hands on hips, text, watermark, nude, blurry, cape between arms, webbed arms, cute, cartoon, smile, photo"
FOE = {
    "spawnling": POSE.format("small demonic imp") + "(huge horned head as wide as its shoulders:1.4) with a gaping mouth full of needle teeth and small burning yellow eyes, dark red leathery skin with black ash markings, thin wiry arms with oversized hooked claws, round belly, short bowed goat legs, row of bone spikes down the back",
    "seraph_knight": POSE.format("fallen angel knight") + "tarnished white and gold ornate plate armour from neck to feet, closed winged great helm with a burning blue visor slit, (two broad folded steel feathered wings rising high behind the shoulders:1.4), broken golden halo ring behind the helm, huge layered shoulder plates",
    "forge_cultist": POSE.format("burly forge cultist") + "(a black iron furnace mask with a glowing orange grille covering the whole head:1.4), thick neck, broad bare soot covered shoulders with branded scars, heavy long scorched leather smith apron with iron studs down to the ankles, chains round the waist, iron bracers, big boots",
    "bramble_brute": POSE.format("colossal hulking forest troll") + "(body woven of thick twisted black roots and thorny bark:1.4), enormous shoulders overgrown with moss and long curved thorns, tiny sunken head with glowing green eyes between the shoulders, gigantic fists of knotted wood, trunk like legs, glowing green sap in the cracks",
    "blood_leech": POSE.format("hunched leech demon") + "(head is one round lamprey mouth ring full of concentric teeth, no eyes:1.5), slick dark crimson wet segmented skin, swollen translucent red sacs along the shoulders, long thin arms ending in three hooked claws, thin strong legs",
    "storm_wisp": POSE.format("storm elemental") + "(an empty cracked bronze helmet and breastplate floating round a body of dark blue thundercloud:1.4) with bright blue white lightning veins, bronze gauntlets, bronze greaves, crackling blue light in the eye holes",
    "soul_leaper": POSE.format("lean demonic beast man") + "long bone white skull face with swept back horns, black violet leathery skin stretched over ribs, glowing violet cracks on chest and arms, very long arms with scythe like bone blades growing from the forearms, digitigrade legs, spines on the shoulders",
    "stitched_ogre": POSE.format("gigantic fat undead butcher ogre") + "(a stained burlap sack hood with one glowing red eye hole over a small head:1.4), enormous swollen belly of patchwork grey and red hide sewn with thick black stitches and iron staples, bloody leather apron, meat hooks and chains on iron shoulder rings, massive arms, thick legs",
    "carrion_rat": POSE.format("plague rat man") + "(big rat head with a long snout, chisel teeth, torn ears and milky eyes:1.3), hunched shoulders with mangy brown black fur, ragged dirty hood and rags, rope belt with bones, bandaged forearms, long filthy claws, clawed rat feet",
    "root_stalker": POSE.format("tall thin wood wraith") + "(a deer skull head with wide branching antlers hung with moss:1.5), gaunt body of dead pale wood and roots, hollow ribcage with a green glowing heart inside, very long arms with twig fingers, bark legs",
    "ash_thrall": POSE.format("burnt undead soldier") + "charred skeleton in broken rusted iron half armour, dented iron helmet, exposed ribs with glowing embers inside, scraps of burnt red cloth round the hips, one spiked shoulder guard, bony hands and feet",
    "infernal_slime": "front view of one single (big dome shaped blob of molten lava monster:1.5), thick cooled black crust plates floating on glowing orange magma, (half melted human skulls and rib bones sticking out of it:1.3), a wide dripping glowing maw, no limbs, no legs, no arms, wide puddle at the base",
    "tome_mimic": "front view of one single monster that is (a giant ancient closed grimoire book standing upright:1.4) bound in dark cracked leather with heavy black iron corners and chains, (a vertical split in the cover opened as a jagged mouth with long fangs and a glowing ember throat:1.4), many small glowing orange eyes in the leather, four short thick clawed iron legs below, two long thin clawed arms at the sides held away",
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for t in [int(q) for q in os.environ.get("TAKES", "0,1,2").split(",")]:
        for n in sys.argv[1:] or list(FOE):
            out = os.path.join(OUT, f"{n}_{t}.png")
            if os.path.exists(out): continue
            sdxl.t2i(out, FOE[n] + TAIL, seed=7000 + zlib.crc32(n.encode()) % 9000 + t * 977, w=1024, h=1024, neg=NO + (", legs, feet, arms" if n == "infernal_slime" else ""), style=""); print(n, t, flush=True)
