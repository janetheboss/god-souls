"""What the rifts are built of: real stone, sand, snow, wood and iron, photographed by Poly Haven (polyhaven.com, all CC0: free for any use).
  python tools/scans.py fetch            the originals -> tools/_gen/scans/ (not in the repository)
  python tools/scans.py ground [art...]  -> art/world/ground_<art>_<a|b>.jpg, face_<art>.jpg, roof_<art>.jpg and their reliefs <name>_n.jpg
Every material goes through one hand: its grain becomes brush strokes, its joints are drawn and its edges lit (hand.py, the same that paints icons and props), the light is evened out so that its repeat is not
seen, and its colours are drawn into the few of its place, quieter than whoever fights on it.
"""
import concurrent.futures as cf, json, os, sys, urllib.request, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageFilter
import hand
from scipy import ndimage as ndi
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RAW = os.environ.get("RAW_DIR") or os.path.join(ROOT, "tools", "_gen", "scans"); OUT = os.environ.get("OUT_DIR") or os.path.join(ROOT, "art", "world")
AGENT = {"User-Agent": "game-asset-fetch/1.0"}

# art -> what lies there: a, b the two grounds, face the wall or cliff, roof its top: [scan, colour it leans to, how much, mean light, contrast, saturation]
G = {
    0: {"a": ["monastery_stone_floor", (112, 106, 108), .45, .26, .85, .7], "b": ["burned_ground_01", (92, 86, 88), .5, .17, .9, .6], "face": ["rock_face_04", (114, 102, 100), .5, .27, 1.0, .7], "roof": ["dark_rock_02", (96, 92, 98), .5, .21, 1.0, .6]},
    1: {"a": ["large_grey_tiles", (104, 108, 118), .55, .25, .95, .5], "b": ["metal_plate_02", (122, 104, 94), .4, .2, 1.0, .7], "face": ["medieval_blocks_03", (116, 106, 102), .5, .25, 1.15, .5], "roof": ["large_floor_tiles_02", (96, 96, 104), .5, .2, 1.0, .5]},
    2: {"a": ["forest_ground_04", (106, 98, 80), .3, .24, .95, .8], "b": ["forrest_ground_01", (84, 104, 66), .45, .21, 1.0, .75], "face": ["mossy_rock", (104, 112, 102), .25, .28, 1.05, .8], "roof": ["aerial_rocks_04", (84, 98, 72), .4, .22, 1.0, .8]},
    3: {"a": ["large_grey_tiles", (150, 154, 166), .5, .38, .8, .55], "b": ["granite_tile_04", (176, 152, 112), .5, .29, .8, .55], "face": ["medieval_blocks_03", (152, 152, 162), .5, .36, 1.05, .55], "roof": ["medieval_blocks_03", (120, 130, 156), .5, .25, 1.0, .4]},
    4: {"a": ["large_floor_tiles_02", (92, 88, 102), .6, .21, .9, .55], "b": ["volcanic_rock_tiles", (80, 70, 84), .5, .15, .9, .55], "face": ["stone_block_wall", (106, 98, 116), .6, .25, 1.1, .6], "roof": ["rabdentse_ruins_wall", (84, 78, 94), .5, .19, 1.0, .55]},
    6: {"a": ["stone_pathway_02", (114, 116, 112), .4, .26, .95, .6], "b": ["mossy_cobblestone", (90, 108, 92), .4, .2, 1.0, .7], "face": ["mossy_stone_wall", (110, 116, 112), .35, .27, 1.05, .8], "roof": ["mossy_brick", (98, 106, 100), .4, .2, 1.0, .6]},
    7: {"a": ["snow_02", (172, 186, 212), .6, .48, .8, .55], "b": ["dry_riverbed_rock", (104, 116, 138), .6, .25, .95, .55], "face": ["marble_cliff_05", (128, 150, 186), .6, .34, 1.1, .55], "roof": ["snow_02", (150, 168, 200), .6, .38, .9, .55]},
    10: {"a": ["aerial_beach_01", (206, 172, 126), .7, .42, .9, .55], "b": ["mud_cracked_dry_03", (190, 150, 106), .4, .33, .9, .8], "face": ["marble_cliff_03", (188, 146, 110), .35, .33, 1.05, .8], "roof": ["marble_cliff_03", (196, 158, 118), .4, .34, 1.0, .8]},
    11: {"a": ["checkered_pavement_tiles", (150, 140, 136), .4, .27, .9, .7], "b": ["old_mosaic_floor", (124, 104, 98), .5, .19, .9, .6], "face": ["medieval_blocks_03", (150, 136, 132), .5, .29, 1.0, .7], "roof": ["roof_slates_03", (110, 108, 120), .5, .2, 1.0, .55]},
    12: {"a": ["dark_rock_02", (92, 104, 130), .5, .23, 1.05, .6], "b": ["ganges_river_pebbles", (92, 110, 132), .4, .2, .9, .6], "face": ["dark_rock", (92, 104, 136), .5, .24, 1.15, .55], "roof": ["dark_rock", (84, 96, 124), .5, .2, 1.0, .55]},
    13: {"a": ["cobblestone_floor_08", (120, 122, 118), .4, .27, .9, .55], "b": ["brown_mud_02", (96, 92, 78), .4, .18, .9, .7], "face": ["rough_plaster_brick", (136, 128, 114), .3, .3, 1.0, .7], "roof": ["roof_slates_03", (98, 106, 120), .4, .21, 1.05, .55]},
    14: {"a": ["rock_tile_floor", (154, 148, 162), .4, .34, .85, .6], "b": ["rocks_ground_08", (120, 108, 132), .5, .23, .9, .6], "face": ["marble_rock_03", (126, 114, 142), .5, .3, 1.1, .6], "roof": ["marble_rock_03", (126, 112, 142), .5, .3, 1.0, .6]},
    15: {"a": ["rock_pitted_mossy", (150, 92, 84), .75, .25, 1.05, .6], "b": ["bark_willow", (122, 56, 54), .8, .17, 1.0, .6], "face": ["bark_willow_02", (150, 88, 82), .8, .27, 1.1, .6], "roof": ["bark_willow", (128, 70, 66), .8, .2, 1.0, .6]},
    16: {"a": ["old_wooden_floor_02", (134, 102, 76), .35, .25, .9, .7], "b": ["herringbone_parquet", (124, 92, 66), .45, .19, .9, .6], "roof": ["dark_paneled_wood", (104, 84, 72), .45, .18, 1.0, .6]},
    17: {"a": ["damp_beach_sand", (168, 158, 138), .55, .36, .9, .6], "b": ["coast_sand_01", (150, 142, 128), .5, .27, 1.0, .6], "face": ["cliff_side", (126, 122, 120), .75, .27, 1.1, .5], "roof": ["rock_ground_02", (112, 116, 116), .5, .2, 1.0, .6]},
    18: {"a": ["brown_mud_leaves_01", (112, 110, 78), .35, .24, 1.0, .75], "b": ["brown_mud_03", (88, 84, 66), .5, .15, 1.05, .7], "face": ["brown_mud_03", (92, 80, 62), .5, .17, 1.1, .7], "roof": ["mud_forest", (86, 90, 62), .4, .2, 1.0, .7]},
    19: {"a": ["dark_rock_02", (74, 68, 72), .6, .15, 1.0, .5], "b": ["brown_mud_rocks_01", (96, 84, 82), .6, .2, 1.05, .5], "face": ["dark_rock_02", (88, 76, 76), .6, .19, 1.15, .5], "roof": ["rocks_ground_02", (82, 74, 76), .6, .17, 1.0, .5]},
    20: {"a": ["muddy_tracks", (116, 98, 78), .6, .23, 1.0, .6], "b": ["brown_mud_03", (96, 84, 70), .5, .16, 1.05, .6], "face": ["brown_mud_dry", (122, 100, 76), .5, .24, 1.1, .65], "roof": ["withered_grass", (116, 110, 82), .45, .23, 1.0, .7]},
    21: {"a": ["grassy_cobblestone", (152, 138, 116), .4, .33, .95, .7], "b": ["stone_pathway", (134, 126, 112), .45, .25, .95, .6], "face": ["mossy_sandstone", (160, 146, 122), .4, .33, 1.05, .7], "roof": ["large_sandstone_blocks_01", (136, 128, 108), .4, .26, 1.0, .7]},
    22: {"a": ["rusty_metal_grid", (142, 112, 72), .7, .24, 1.05, .6], "b": ["metal_plate", (96, 90, 84), .6, .15, 1.0, .5], "face": ["rusty_metal_04", (132, 98, 62), .65, .23, 1.1, .6], "roof": ["rust_coarse_01", (122, 88, 58), .5, .2, 1.0, .6]},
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

def material(scan, tint, lean, mean, contrast, sat, out=2048):
    side = min(out, 1024)      # a brush needs no more; its relief stays as fine as it was
    a = np.asarray(Image.open(os.path.join(RAW, scan, "Diffuse.jpg")).convert("RGB").resize((side, side), Image.LANCZOS)).astype(float) / 255
    ao = os.path.join(RAW, scan, "AO.jpg")
    if os.path.exists(ao): a = a * (0.45 + 0.55 * np.asarray(Image.open(ao).convert("L").resize((side, side), Image.LANCZOS))[..., None] / 255.0)
    a = kuwahara(a, 2) * .3 + a * .7; g = a @ (.3, .59, .11); a = np.clip(a * (1 + .65 * (g - ndi.gaussian_filter(g, 1.6 * side / 1024, mode="wrap")) / np.maximum(g, .06))[..., None], 0, 1)      # every chip and grain of it
    l = a @ (.3, .59, .11); wide = ndi.gaussian_filter(l, side / 7, mode="wrap"); a *= (l.mean() / wide)[..., None] ** .75
    l = (a @ (.3, .59, .11))[..., None]; c = l + (a - l) * sat; t = np.array(tint) / 255.0; t = t / (t @ (.3, .59, .11)); c = c * (1 - lean) + l * t * lean
    s = l.std() or 1; want = mean + (l - l.mean()) / s * min(s / l.mean(), .38) * mean * contrast      # as deep as it was, and no deeper than this place wants
    c *= np.clip(want, .015, 1) / np.maximum(l, .01)
    n = Image.open(os.path.join(RAW, scan, "nor_gl.jpg")).convert("RGB").resize((out, out), Image.LANCZOS)
    nn = np.asarray(n).astype(float); nn = np.stack([ndi.gaussian_filter(nn[..., i], .6, mode="wrap") for i in range(3)], -1)
    p = hand.ground(np.clip(c, 0, 1) * 255, zlib.crc32(scan.encode()) % 9999)      # photographed, and then painted
    p = Image.fromarray(p.astype("uint8")).resize((out, out), Image.BICUBIC).filter(ImageFilter.UnsharpMask(1.6, 60, 2)); nn = 128 + (nn - 128) * np.array([.8, .8, 1.0])
    return p, Image.fromarray(np.clip(nn, 0, 255).astype("uint8"))

def extra():
    for name, row in (("bark", ("bark_willow_02", (112, 96, 82), .4, .28, 1.0, .5)), ("wood", ("old_wood_floor", (98, 78, 60), .5, .2, 1.0, .5))):
        pic, nrm = material(*row, 512); pic.save(os.path.join(OUT, name + ".jpg"), quality=86); nrm.save(os.path.join(OUT, name + "_n.jpg"), quality=86)

def ground(art):
    for part, row in G[art].items():
        name = f"ground_{art}_{part}" if part in "ab" else f"{part}_{art}"
        pic, nrm = material(*row); pic.save(os.path.join(OUT, name + ".jpg"), quality=86); nrm.save(os.path.join(OUT, name + "_n.jpg"), quality=86)
    return art

if __name__ == "__main__":
    if sys.argv[1] == "fetch":
        with cf.ThreadPoolExecutor(8) as e:
            for n in e.map(fetch_texture, sorted({r[0] for g in G.values() for r in g.values()} | {"bark_willow_02", "old_wood_floor"})): print(n, flush=True)
            for n in e.map(fetch_model, MODELS): print(n, flush=True)
    else:
        extra()
        with cf.ProcessPoolExecutor(int(os.environ.get("JOBS", 3))) as e: print(list(e.map(ground, [int(q) if q.isdigit() else q for q in sys.argv[2:]] or list(G))))
