"""A painting becomes a solid, textured model: TRELLIS.2 (MIT) through the local ComfyUI, then decimated, unwrapped and baked.
Run: python tools/comfy/gen_3d.py <name> <painting.png> [faces]   -> tools/_gen/m3d/<name>.glb
"""
import json, os, sys, time, urllib.parse, urllib.request, uuid
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import i2v
from PIL import Image
import sdxl

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "tools", "_gen", "m3d")


def square(im, side=1024, pad=1.1):
    """The figure alone on black, centred: what the model was taught on."""
    im = im.convert("RGBA").crop(im.convert("RGBA").getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    k = side / (max(im.size) * pad)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    bg = Image.new("RGB", (side, side)); bg.paste(im, ((side - im.width) // 2, (side - im.height) // 2), im)
    return bg


def graph(image, name, faces, seed=42, res=512, tex=1024):
    n = lambda t, **k: {"class_type": t, "inputs": k}
    ks = lambda model, pos, neg, lat, sd, steps, cfg, sch="normal": n("KSampler", model=model, positive=pos, negative=neg, latent_image=lat, seed=sd, steps=steps, cfg=cfg, sampler_name="euler", scheduler=sch, denoise=1.0)
    g = {
        "img": n("LoadImage", image=image),
        "clip": n("CLIPVisionLoader", clip_name="dino_v3_vit_l.safetensors"),
        "unet": n("UNETLoader", unet_name="trellis_2_int8_convrot.safetensors", weight_dtype="default"),
        "svae": n("VAELoader", vae_name="trellis_2_shape_vae_bf16.safetensors"),
        "tvae": n("VAELoader", vae_name="trellis_2_texture_vae_bf16.safetensors"),
        "cond": n("Trellis2Conditioning", clip_vision_model=["clip", 0], image=["img", 0]),
        # what is solid
        "m1a": n("CFGOverride", model=["unet", 0], cfg=1.0, start_percent=0.667, end_percent=1.0),
        "m1b": n("RescaleCFG", model=["m1a", 0], multiplier=0.7),
        "m1": n("ModelSamplingSD3", model=["m1b", 0], shift=5.0),
        "l0": n("EmptyTrellis2LatentStructure", batch_size=1),
        "s1": ks(["m1", 0], ["cond", 0], ["cond", 1], ["l0", 0], seed, STEPS, 7.5),
        "vox": n("VaeDecodeStructureTrellis2", samples=["s1", 0], vae=["svae", 0], resolution="32"),
        # its shape, coarse and then fine
        "m2a": n("CFGOverride", model=["unet", 0], cfg=1.0, start_percent=0.769, end_percent=1.0),
        "m2": n("RescaleCFG", model=["m2a", 0], multiplier=0.5),
        "sh": n("Trellis2ShapeStage", positive=["cond", 0], negative=["cond", 1], voxel=["vox", 0]),
        "s2": ks(["m2", 0], ["sh", 0], ["sh", 1], ["sh", 2], seed, STEPS, 7.5),
        "up": n("Trellis2UpsampleStage", positive=["sh", 0], negative=["sh", 1], shape_latent=["s2", 0], vae=["svae", 0], target_resolution=res),
        "s3": ks(["m2", 0], ["up", 0], ["up", 1], ["up", 2], seed, 12, 7.5, "simple"),
        "mesh": n("VaeDecodeShapeTrellis", samples=["s3", 0], vae=["svae", 0]),
        # its colours
        "tx": n("Trellis2TextureStage", positive=["up", 0], negative=["up", 1], shape_latent=["s3", 0]),
        "s4": ks(["unet", 0], ["tx", 0], ["tx", 1], ["tx", 2], seed, STEPS, 1.0),
        "col": n("VaeDecodeTextureTrellis", samples=["s4", 0], vae=["tvae", 0], shape_subdivides=["mesh", 1]),
        # a light game model with the fine one's detail in its textures
        "hi": n("RemeshMesh", mesh=["mesh", 0], resolution=512, sign_mode="solid", **{k: v for k, v in SOLID.items()}, band=1.0, project_back=0.0, fix_poles=False, smooth_iters=0, drop_small_components=0.01, precluster_max_verts=20000000),
        "lo": n("DecimateMesh", mesh=["hi", 0], target_face_count=faces, placement_mode="midpoint"),
        "ls": n("MeshSmoothNormals", mesh=["lo", 0], crease_angle=180.0),
        "uv": n("UnwrapMesh", mesh=["ls", 0], segmenter="pec", resolution=tex, padding=3, weld_distance=0.0002),
        "bt": n("BakeTextureFromVoxel", mesh=["uv", 0], voxel_colors=["col", 0], reference_mesh=["mesh", 0], texture_size=tex),
        "bn": n("BakeNormalMapFromMesh", low_poly=["uv", 0], high_poly=["hi", 0], resolution=tex, cage_distance=0.05, ignore_backfaces=True),
        "ap": n("ApplyTextureToMesh", mesh=["uv", 0], base_color=["bt", 0], metallic=["bt", 1], roughness=["bt", 2], normal_map=["bn", 0]),
        "out": n("SaveGLB", mesh=["ap", 0], filename_prefix=f"m3d/{name}"),
    }
    if res <= 512:      # the coarse shape is the shape: on a 6 GB card the fine one takes a quarter of an hour
        for k in ("up", "s3"): del g[k]
        g["mesh"]["inputs"]["samples"] = ["s2", 0]
        g["tx"]["inputs"] = {"positive": ["sh", 0], "negative": ["sh", 1], "shape_latent": ["s2", 0]}
    return g


STEPS = int(os.environ.get("STEPS", "8"))
SOLID = {"sign_mode.fill": 20, "sign_mode.qef": False}   # the "solid" sign mode's own inputs


def make(name, painting, faces=24000, seed=42, mirror=False):
    os.makedirs(OUT, exist_ok=True)
    im = Image.open(painting)
    if mirror:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    t0 = time.time()
    pid = i2v._json("/prompt", {"prompt": graph(sdxl._up(square(im)), name, faces, seed)})["prompt_id"]
    while time.time() - t0 < 3600:
        h = i2v._json(f"/history/{pid}")
        if pid in h:
            if h[pid].get("status", {}).get("status_str") == "error":
                raise SystemExit(json.dumps(h[pid]["status"]["messages"][-1])[:1500])
            files = [i for o in h[pid]["outputs"].values() for v in o.values() if isinstance(v, list) for i in v if isinstance(i, dict) and str(i.get("filename", "")).endswith(".glb")]
            q = urllib.parse.urlencode({"filename": files[0]["filename"], "subfolder": files[0]["subfolder"], "type": files[0]["type"]})
            out = os.path.join(OUT, name + ".glb")
            open(out, "wb").write(urllib.request.urlopen(f"{i2v.URL}/view?{q}", timeout=60).read())
            print(name, os.path.getsize(out) // 1024, "KB", round(time.time() - t0), "s", flush=True)
            return out
        time.sleep(2)


if __name__ == "__main__":
    make(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 24000, int(os.environ.get("SEED", "42")))
