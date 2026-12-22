"""Still paintings through the local ComfyUI (127.0.0.1 only): SDXL (DreamShaper XL Turbo v2 SFW, openrail++) with an
optional BiRefNet cutout (MIT). One style for the whole game: every prompt goes through STYLE / NEG.
  t2i(out, prompt, seed, w, h, cut=True)    paint; cut: transparent background, cropped to the subject
  i2i(src, out, prompt, seed, denoise, ...)  repaint src
"""
import io, os, uuid
import numpy as np
from PIL import Image
import i2v

CKPT = "DreamShaperXL_Turbo_V2-SFW.safetensors"
STYLE = ("grim gothic dark fantasy, realistic oil painting concept art, weathered and battle worn, muted desaturated colours, "
         "deep shadows, warm light from the upper left, intricate detail, sharp focus")
NEG = ("cartoon, anime, pixel art, cel shading, thick outlines, bright saturated colours, cute, toy, plastic, 3d render, text, letters, "
       "watermark, signature, frame, border, blurry, lowres, deformed, extra limbs")
ALONE = "single isolated subject, full body in frame, centered, plain flat light grey studio background"


def graph(prompt, seed, w, h, neg, cut, image=None, denoise=1.0, steps=8, cfg=2.0):
    g = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": CKPT}},
        "2": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["1", 1]}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"text": neg, "clip": ["1", 1]}},
        "4": {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}},
        "5": {"class_type": "KSampler", "inputs": {"model": ["1", 0], "seed": seed, "steps": steps, "cfg": cfg, "sampler_name": "dpmpp_sde",
              "scheduler": "karras", "positive": ["2", 0], "negative": ["3", 0], "latent_image": ["4", 0], "denoise": denoise}},
        "6": {"class_type": "VAEDecodeTiled", "inputs": {"samples": ["5", 0], "vae": ["1", 2], "tile_size": 512, "overlap": 64,
              "temporal_size": 64, "temporal_overlap": 8}},
        "7": {"class_type": "SaveImage", "inputs": {"images": ["6", 0], "filename_prefix": "sdxl/s"}},
    }
    if image:
        g["8"] = {"class_type": "LoadImage", "inputs": {"image": image}}
        g["4"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["8", 0], "vae": ["1", 2]}}
    if cut:
        g.update(cut_nodes(["6", 0]))
        g["7"]["inputs"]["images"] = ["c4", 0]
    return g


def cut_nodes(img):
    """BiRefNet cutout of node output img; node "c4" is the transparent picture (or batch of frames)."""
    return {
        "c1": {"class_type": "LoadBackgroundRemovalModel", "inputs": {"bg_removal_name": "birefnet.safetensors"}},
        "c2": {"class_type": "RemoveBackground", "inputs": {"bg_removal_model": ["c1", 0], "image": img, "resolution": 1024}},
        "c3": {"class_type": "InvertMask", "inputs": {"mask": ["c2", 0]}},   # JoinImageWithAlpha takes a transparency mask
        "c4": {"class_type": "JoinImageWithAlpha", "inputs": {"image": img, "alpha": ["c3", 0]}},
    }


def _go(g, out, timeout=900):
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    return i2v._fetch(i2v._json("/prompt", {"prompt": g})["prompt_id"], out, timeout)


def _up(im):
    b = io.BytesIO(); im.save(b, "PNG")
    return i2v.upload(b.getvalue(), f"sx_{uuid.uuid4().hex[:12]}.png")


def t2i(out, prompt, seed=1, w=1024, h=1024, cut=False, neg="", style=STYLE):
    p = f"{prompt}, {ALONE + ', ' if cut else ''}{style}"
    _go(graph(p, seed, w, h, NEG + (", " + neg if neg else ""), cut), out)
    return trim(out) if cut else out


def i2i(src, out, prompt, seed=1, denoise=0.55, cut=False, neg="", style=STYLE):
    """src: an RGB(A) PIL image or path whose sides are multiples of 8."""
    im = src if isinstance(src, Image.Image) else Image.open(src)
    if im.mode == "RGBA":
        bg = Image.new("RGB", im.size, (150, 150, 150)); bg.paste(im, (0, 0), im); im = bg
    g = graph(f"{prompt}, {style}", seed, 0, 0, NEG + (", " + neg if neg else ""), cut, _up(im.convert("RGB")), denoise, steps=max(8, round(6 / denoise)))
    return _go(g, out)


def cut_file(src, out):
    """Transparent-background copy of a picture (same canvas)."""
    g = {"8": {"class_type": "LoadImage", "inputs": {"image": _up(Image.open(src).convert("RGB"))}}, **cut_nodes(["8", 0]),
         "7": {"class_type": "SaveImage", "inputs": {"images": ["c4", 0], "filename_prefix": "sdxl/c"}}}
    return _go(g, out)


def trim(path, pad=4):
    """Cropped to what is visible, faint matte haze dropped."""
    a = np.asarray(Image.open(path).convert("RGBA")).copy()
    al = a[..., 3].astype(float)
    a[..., 3] = np.clip((al - 20) * 255 / 225, 0, 255).astype(np.uint8)
    im = Image.fromarray(a)
    bb = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    if bb:
        im = im.crop((max(bb[0] - pad, 0), max(bb[1] - pad, 0), min(bb[2] + pad, im.width), min(bb[3] + pad, im.height)))
    im.save(path)
    return path
