"""Wan 2.2 5B image-to-video through a local ComfyUI (127.0.0.1 only). Saves every frame as PNG.
  python tools/comfy/i2v.py start.png out_dir "prompt" [seed] [size] [frames]
The start image is flattened onto flat grey (so the background is easy to key out later) and letterboxed to size x size.
"""
import io, json, os, sys, time, urllib.parse, urllib.request, uuid
from PIL import Image

URL = os.environ.get("COMFY_URL", "http://127.0.0.1:8188")
assert URL.startswith(("http://127.0.0.1", "http://localhost")), "refusing non-local ComfyUI URL"
BG = (128, 128, 128)
NEG = "blurry, low quality, extra limbs, text, watermark, static, camera movement, background scenery"


def graph(image_name, prompt, seed, size, frames, neg=NEG):
    return {
        "1": {"class_type": "UNETLoader", "inputs": {"unet_name": "wan2.2_ti2v_5B_fp16.safetensors", "weight_dtype": "fp8_e4m3fn"}},
        "2": {"class_type": "CLIPLoader", "inputs": {"clip_name": "umt5_xxl_fp8_e4m3fn_scaled.safetensors", "type": "wan"}},
        "3": {"class_type": "VAELoader", "inputs": {"vae_name": "wan2.2_vae.safetensors"}},
        "4": {"class_type": "ModelSamplingSD3", "inputs": {"model": ["1", 0], "shift": 8.0}},
        "5": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["2", 0]}},
        "6": {"class_type": "CLIPTextEncode", "inputs": {"text": neg, "clip": ["2", 0]}},
        "7": {"class_type": "LoadImage", "inputs": {"image": image_name}},
        "8": {"class_type": "Wan22ImageToVideoLatent", "inputs": {"vae": ["3", 0], "width": size, "height": size,
              "length": frames, "batch_size": 1, "start_image": ["7", 0]}},
        "9": {"class_type": "KSampler", "inputs": {"model": ["4", 0], "seed": seed, "steps": 20, "cfg": 5.0,
              "sampler_name": "uni_pc", "scheduler": "simple", "positive": ["5", 0], "negative": ["6", 0],
              "latent_image": ["8", 0], "denoise": 1.0}},
        "10": {"class_type": "VAEDecodeTiled", "inputs": {"samples": ["9", 0], "vae": ["3", 0], "tile_size": 384, "overlap": 64,
               "temporal_size": 64, "temporal_overlap": 8}},   # tiled: the plain decode thrashes when another app holds VRAM
        "11": {"class_type": "SaveImage", "inputs": {"images": ["10", 0], "filename_prefix": "i2v/frame"}},
    }


def graph_t2i(prompt, seed, w, h, neg=NEG):
    """Single still image: the same Wan 2.2 5B graph with no start image and a 1-frame latent."""
    g = graph("", prompt, seed, w, 1)
    del g["7"]
    g["8"]["inputs"].pop("start_image"); g["8"]["inputs"]["height"] = h
    g["6"]["inputs"]["text"] = neg
    return g


def graph_i2i(image_name, prompt, seed, denoise, neg=NEG):
    """Restyle one still: the image encoded, then resampled at `denoise` (keeps its shapes and pose, repaints the surface)."""
    g = graph(image_name, prompt, seed, 0, 1)
    del g["8"]
    g["12"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["7", 0], "vae": ["3", 0]}}
    g["9"]["inputs"]["latent_image"] = ["12", 0]
    g["9"]["inputs"]["denoise"] = denoise
    g["6"]["inputs"]["text"] = neg
    g["4"]["inputs"]["shift"] = 1.0   # unshifted: at shift 8 even denoise 0.35 is ~0.8 noise and replaces the subject
    return g


def i2i(in_png, out_png, prompt, seed=1, denoise=0.55, size=512, neg=NEG, timeout=900, blur=2.0):
    """in_png flattened onto grey and fitted into size x size (see prep), restyled, saved as out_png (size x size)."""
    from PIL import ImageFilter
    im = Image.open(io.BytesIO(prep(in_png, size))).filter(ImageFilter.GaussianBlur(blur))   # soften the pixel grid
    buf = io.BytesIO(); im.save(buf, "PNG")
    name = upload(buf.getvalue(), f"i2i_{uuid.uuid4().hex[:12]}.png")
    return _fetch(_json("/prompt", {"prompt": graph_i2i(name, prompt, seed, denoise, neg)})["prompt_id"], out_png, timeout)


def t2i(out_png, prompt, seed=1, w=512, h=512, neg=NEG, timeout=900):
    return _fetch(_json("/prompt", {"prompt": graph_t2i(prompt, seed, w, h, neg)})["prompt_id"], out_png, timeout)


def _fetch(pid, out_png, timeout):
    t0 = time.time()
    while time.time() - t0 < timeout:
        hh = _json(f"/history/{pid}")
        if pid in hh:
            st = hh[pid].get("status", {})
            if st.get("status_str") == "error":
                raise RuntimeError(json.dumps(st.get("messages", [])[-1])[:800])
            i = [i for o in hh[pid]["outputs"].values() for i in o.get("images", [])][0]
            q = urllib.parse.urlencode({"filename": i["filename"], "subfolder": i["subfolder"], "type": i["type"]})
            open(out_png, "wb").write(urllib.request.urlopen(f"{URL}/view?{q}", timeout=60).read())
            return out_png
        time.sleep(2)
    raise TimeoutError("ComfyUI run timed out")


def _json(path, data=None):
    req = urllib.request.Request(URL + path, None if data is None else json.dumps(data).encode(),
                                 {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req, timeout=60))


def upload(png_bytes, name):
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="image"; filename="{name}"\r\nContent-Type: image/png\r\n\r\n'
            ).encode() + png_bytes + f'\r\n--{b}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{b}--\r\n'.encode()
    req = urllib.request.Request(URL + "/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={b}"})
    return json.load(urllib.request.urlopen(req, timeout=60))["name"]


def prep(path, size):
    im = Image.open(path).convert("RGBA")
    im = im.crop(im.getbbox())
    s = (size * 0.8) / max(im.size)
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    canvas = Image.new("RGB", (size, size), BG)
    canvas.paste(im, ((size - im.width) // 2, (size - im.height) // 2), im)
    buf = io.BytesIO(); canvas.save(buf, "PNG")
    return buf.getvalue()


def run(start, out_dir, prompt, seed=1, size=512, frames=33, timeout=1800, neg=NEG, cut=False):
    """cut: the frames come back with BiRefNet's alpha."""
    os.makedirs(out_dir, exist_ok=True)
    name = upload(prep(start, size), f"i2v_{uuid.uuid4().hex[:12]}.png")   # unique: parallel runs must not overwrite each other's start image
    g = graph(name, prompt, seed, size, frames, neg)
    if cut:
        import sdxl
        g.update(sdxl.cut_nodes(["10", 0]))
        g["11"]["inputs"]["images"] = ["c4", 0]
    return collect(_json("/prompt", {"prompt": g})["prompt_id"], out_dir, timeout)


def collect(pid, out_dir, timeout=1800):
    """Waits for a run and saves its images as out_dir/f000.png ..."""
    t0 = time.time()
    while time.time() - t0 < timeout:
        h = _json(f"/history/{pid}")
        if pid in h:
            st = h[pid].get("status", {})
            if st.get("status_str") == "error":
                raise RuntimeError(json.dumps(st.get("messages", [])[-1])[:800])
            files = [i for o in h[pid]["outputs"].values() for i in o.get("images", [])]
            for n, i in enumerate(files):
                q = urllib.parse.urlencode({"filename": i["filename"], "subfolder": i["subfolder"], "type": i["type"]})
                open(os.path.join(out_dir, f"f{n:03d}.png"), "wb").write(urllib.request.urlopen(f"{URL}/view?{q}", timeout=60).read())
            return len(files)
        time.sleep(2)
    raise TimeoutError("ComfyUI run timed out")


if __name__ == "__main__":
    a = sys.argv
    print(run(a[1], a[2], a[3], int(a[4]) if len(a) > 4 else 1, int(a[5]) if len(a) > 5 else 512, int(a[6]) if len(a) > 6 else 33), "frames")
