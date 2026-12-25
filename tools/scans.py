"""What the rifts are built of: real stone, sand, snow, wood and iron, photographed by Poly Haven (polyhaven.com, all CC0: free for any use).
  python tools/scans.py fetch            the originals -> tools/_gen/scans/ (not in the repository)
  python tools/scans.py ground [art...]  -> art/world/ground_<art>_<a|b>.jpg, face_<art>.jpg, roof_<art>.jpg and their reliefs <name>_n.jpg
Every material goes through one hand: fine grain is gathered into strokes (a Kuwahara filter), the light is evened out so that its repeat is not
seen, and its colours are drawn into the few of its place, quieter than whoever fights on it.
"""
import concurrent.futures as cf, json, os, sys, urllib.request
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RAW = os.path.join(ROOT, "tools", "_gen", "scans"); OUT = os.path.join(ROOT, "art", "world")
AGENT = {"User-Agent": "game-asset-fetch/1.0"}

# art -> what lies there: a, b the two grounds, face the wall or cliff, roof its top: [scan, colour it leans to, how much, mean light, contrast, saturation]
G = {
    0: {"a": ["monastery_stone_floor", (150, 122, 104), .45, .30, .85, .7], "b": ["burned_ground_01", (120, 98, 88), .5, .21, .9, .6], "face": ["rock_face_04", (128, 98, 84), .5, .30, 1.0, .7], "roof": ["dark_rock_02", (120, 100, 92), .5, .22, 1.0, .6]},
    1: {"a": ["rock_tile_floor_02", (142, 108, 88), .45, .27, .95, .7], "b": ["metal_plate_02", (128, 106, 94), .4, .24, .9, .7], "face": ["castle_brick_07", (140, 92, 74), .4, .27, 1.05, .7], "roof": ["metal_plate_02", (110, 92, 84), .5, .18, 1.0, .5]},
    2: {"a": ["forest_ground_04", (112, 104, 74), .4, .27, .95, .8], "b": ["forrest_ground_01", (96, 106, 66), .5, .25, 1.0, .75], "face": ["mossy_rock", (104, 112, 88), .35, .27, 1.05, .8], "roof": ["aerial_rocks_04", (84, 100, 58), .4, .22, 1.0, .8]},
    3: {"a": ["large_grey_tiles", (142, 150, 170), .5, .36, .8, .5], "b": ["granite_tile_04", (128, 138, 164), .5, .29, .8, .5], "face": ["medieval_blocks_03", (130, 142, 166), .55, .33, 1.05, .4], "roof": ["medieval_blocks_03", (120, 130, 156), .5, .25, 1.0, .4]},
    4: {"a": ["large_floor_tiles_02", (124, 112, 122), .45, .25, .9, .5], "b": ["volcanic_rock_tiles", (124, 104, 108), .5, .19, .9, .5], "face": ["stone_block_wall", (128, 108, 110), .5, .27, 1.1, .6], "roof": ["rabdentse_ruins_wall", (110, 98, 104), .5, .2, 1.0, .5]},
    6: {"a": ["stone_pathway_02", (108, 122, 112), .45, .27, .95, .6], "b": ["mossy_cobblestone", (92, 118, 96), .5, .24, 1.0, .7], "face": ["mossy_stone_wall", (104, 122, 108), .4, .25, 1.05, .8], "roof": ["mossy_brick", (84, 104, 92), .5, .17, 1.0, .6]},
    7: {"a": ["snow_02", (160, 178, 206), .6, .5, .8, .5], "b": ["dry_riverbed_rock", (118, 134, 158), .6, .29, .95, .4], "face": ["marble_cliff_05", (120, 140, 170), .6, .33, 1.1, .4], "roof": ["snow_02", (150, 170, 204), .6, .4, .9, .5]},
    10: {"a": ["aerial_beach_01", (196, 156, 104), .7, .44, .9, .5], "b": ["mud_cracked_dry_03", (188, 146, 98), .45, .37, .9, .8], "face": ["marble_cliff_03", (182, 140, 96), .45, .35, 1.05, .8], "roof": ["marble_cliff_03", (182, 140, 96), .5, .3, 1.0, .8]},
    11: {"a": ["checkered_pavement_tiles", (140, 88, 80), .45, .26, .9, .7], "b": ["old_mosaic_floor", (126, 78, 72), .5, .2, .9, .6], "face": ["church_bricks_03", (132, 82, 74), .45, .25, 1.0, .7], "roof": ["roof_slates_03", (104, 84, 88), .5, .17, 1.0, .5]},
    12: {"a": ["dark_rock_02", (98, 116, 134), .5, .24, 1.05, .6], "b": ["ganges_river_pebbles", (92, 118, 128), .5, .21, .9, .6], "face": ["dark_rock", (92, 114, 136), .5, .23, 1.15, .5], "roof": ["dark_rock", (88, 108, 132), .5, .19, 1.0, .5]},
    13: {"a": ["cobblestone_floor_08", (126, 124, 102), .5, .29, .9, .5], "b": ["brown_mud_02", (104, 100, 74), .5, .2, .9, .7], "face": ["rough_plaster_brick", (136, 128, 102), .4, .31, 1.0, .7], "roof": ["roof_slates_03", (98, 100, 94), .5, .17, 1.05, .5]},
    14: {"a": ["rock_tile_floor", (146, 138, 164), .45, .33, .85, .6], "b": ["rocks_ground_08", (128, 116, 140), .5, .24, .9, .6], "face": ["marble_rock_03", (126, 112, 142), .5, .3, 1.1, .6], "roof": ["marble_rock_03", (126, 112, 142), .5, .3, 1.0, .6]},
    15: {"a": ["rock_pitted_mossy", (158, 100, 88), .8, .27, 1.05, .6], "b": ["bark_willow", (134, 62, 56), .8, .19, 1.0, .6], "face": ["bark_willow_02", (156, 92, 82), .8, .28, 1.1, .6], "roof": ["bark_willow", (124, 60, 56), .8, .17, 1.0, .6]},
    16: {"a": ["old_wooden_floor_02", (138, 100, 68), .4, .26, .9, .7], "b": ["herringbone_parquet", (130, 92, 60), .5, .21, .9, .6], "roof": ["dark_paneled_wood", (112, 82, 62), .5, .16, 1.0, .6]},
    "hub": {"a": ["large_floor_tiles_02", (140, 118, 106), .5, .28, .9, .6], "b": ["monastery_stone_floor", (130, 104, 92), .5, .24, .9, .6]},
}

def get(url, path):
    if os.path.exists(path): return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60).read(); open(path + ".part", "wb").write(data); os.replace(path + ".part", path)

def fetch_texture(n):
    f = json.load(urllib.request.urlopen(urllib.request.Request("https://api.polyhaven.com/files/" + n, headers=AGENT), timeout=30))
    for k, res in (("Diffuse", "2k"), ("nor_gl", "2k"), ("AO", "1k")):
        if k in f: get(f[k][res]["jpg"]["url"], os.path.join(RAW, n, k + ".jpg"))
    return n

MODELS = """gothic_statue horse_statue_01 lion_head marble_bust_01 bull_head brass_candleholders brass_vase_01 brass_vase_03 brass_pot_02 stone_fire_pit wine_barrel_01 wooden_crate_01 treasure_chest wooden_bucket_01
wicker_basket_01 ceramic_pot ceramic_vase_02 ceramic_vase_04 GothicCabinet_01 GothicCommode_01 wooden_bookshelf_worn book_encyclopedia_set_01 dead_tree_trunk_02 dead_quiver_trunk dead_quiver_branch_01 tree_stump_01 root_cluster_01 root_cluster_02 pine_roots
street_lamp_01 kite_shield large_iron_gate large_castle_door cannon_01 rock_07 rock_09 moon_rock_02 moon_rock_03 moon_rock_04 moon_rock_06 rock_moss_set_01 rock_moss_set_02 namaqualand_boulder_02 namaqualand_rocks_01 stone_01 boulder_01 quiver_tree_02 dry_branches_medium_01 lambis_shell barrel_stove wooden_barrels_01 antique_estoc brass_goblets wooden_crate_02 large_iron_gate""".split()

def fetch_model(n):
    f = json.load(urllib.request.urlopen(urllib.request.Request("https://api.polyhaven.com/files/" + n, headers=AGENT), timeout=30))["gltf"]["1k"]["gltf"]
    get(f["url"], os.path.join(RAW, "models", n, n + ".gltf"))
    for path, q in f["include"].items(): get(q["url"], os.path.join(RAW, "models", n, path))
    return n

def kuwahara(a, r):
    """each point takes the calmest of the four squares it is a corner of: grain becomes strokes, edges stay"""
    l = a.mean(-1); n = 2 * r + 1; best = np.full(l.shape, np.inf); out = np.zeros_like(a)
    for dy in (-r, r):
        for dx in (-r, r):
            sh = lambda q: np.roll(ndi.uniform_filter(q, n, mode="wrap"), (dy, dx), (0, 1))
            m = sh(l); v = sh(l * l) - m * m; w = v < best; best = np.where(w, v, best); out = np.where(w[..., None], np.stack([sh(a[..., i]) for i in range(3)], -1), out)
    return out

def material(scan, tint, lean, mean, contrast, sat, side=1024):
    a = np.asarray(Image.open(os.path.join(RAW, scan, "Diffuse.jpg")).convert("RGB").resize((side, side), Image.LANCZOS)).astype(float) / 255
    ao = os.path.join(RAW, scan, "AO.jpg")
    if os.path.exists(ao): a = a * (0.45 + 0.55 * np.asarray(Image.open(ao).convert("L").resize((side, side), Image.LANCZOS))[..., None] / 255.0)
    a = kuwahara(a, 3) * .8 + a * .2
    l = a @ (.3, .59, .11); wide = ndi.gaussian_filter(l, side / 7, mode="wrap"); a *= (l.mean() / wide)[..., None] ** .75
    l = (a @ (.3, .59, .11))[..., None]; c = l + (a - l) * sat; t = np.array(tint) / 255.0; t = t / (t @ (.3, .59, .11)); c = c * (1 - lean) + l * t * lean
    s = l.std() or 1; want = mean + (l - l.mean()) / s * min(s / l.mean(), .38) * mean * contrast      # as deep as it was, and no deeper than this place wants
    c *= np.clip(want, .015, 1) / np.maximum(l, .01)
    n = Image.open(os.path.join(RAW, scan, "nor_gl.jpg")).convert("RGB").resize((side, side), Image.LANCZOS)
    nn = np.asarray(n).astype(float); nn = np.stack([ndi.gaussian_filter(nn[..., i], 1.0, mode="wrap") for i in range(3)], -1)
    return Image.fromarray((np.clip(c, 0, 1) * 255).astype("uint8")), Image.fromarray(nn.astype("uint8"))

def extra():
    for name, row in (("bark", ("bark_willow_02", (112, 96, 82), .4, .28, 1.0, .5)), ("wood", ("old_wood_floor", (98, 78, 60), .5, .2, 1.0, .5))):
        pic, nrm = material(*row, 512); pic.save(os.path.join(OUT, name + ".jpg"), quality=90); nrm.save(os.path.join(OUT, name + "_n.jpg"), quality=92)

def ground(art):
    for part, row in G[art].items():
        name = f"ground_{art}_{part}" if part in "ab" else f"{part}_{art}"
        pic, nrm = material(*row); pic.save(os.path.join(OUT, name + ".jpg"), quality=90); nrm.save(os.path.join(OUT, name + "_n.jpg"), quality=92)
    return art

if __name__ == "__main__":
    if sys.argv[1] == "fetch":
        with cf.ThreadPoolExecutor(8) as e:
            for n in e.map(fetch_texture, sorted({r[0] for g in G.values() for r in g.values()} | {"bark_willow_02", "old_wood_floor"})): print(n, flush=True)
            for n in e.map(fetch_model, MODELS): print(n, flush=True)
    else:
        extra()
        with cf.ProcessPoolExecutor(4) as e: print(list(e.map(ground, [int(q) if q.isdigit() else q for q in sys.argv[2:]] or list(G))))
