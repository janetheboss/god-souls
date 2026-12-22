"""Exposure for figures seen small on dark floors: their midtones raised to one level, colours kept alive, a thin light on the
upper edges. Used by the figure installers (install_foes.py, install_hero_*.py)."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def gamma_of(im, target=0.40):
    """The gamma that brings this figure's upper midtones to `target`: measure one frame, use it for every frame."""
    a = np.asarray(im.convert("RGBA")).astype(float) / 255
    lum = (a[..., :3] @ [0.299, 0.587, 0.114])[a[..., 3] > 0.6]
    p = float(np.clip(np.percentile(lum, 62), 0.02, 0.95))
    return float(np.clip(np.log(target) / np.log(p), 0.42, 1.0))


def lift(im, g, rim=0.5, px=None, sat=1.12):
    a = np.asarray(im.convert("RGBA")).astype(float) / 255
    rgb, al = a[..., :3], a[..., 3]
    lum = np.maximum(rgb @ [0.299, 0.587, 0.114], 1e-4)[..., None]
    top = np.maximum(rgb.max(-1, keepdims=True), 1e-4)
    out = rgb * np.minimum(lum ** g / lum, 1.12 * top ** g / top)   # brighter with the hue kept; capped by the strongest channel, or deep reds go neon
    grey = out @ [0.299, 0.587, 0.114]
    out = grey[..., None] + (out - grey[..., None]) * sat
    px = px or max(1.0, im.height / 170)
    s = ndi.gaussian_filter(al, px * 0.5)
    edge = np.clip(s - ndi.shift(s, (px * 1.6, px * 0.8), order=1), 0, 1) * al   # faces up and to the left
    out = out + edge[..., None] * np.array([0.80, 0.84, 0.95]) * rim
    return Image.fromarray((np.dstack([np.clip(out, 0, 1), al]) * 255).round().astype(np.uint8))


if __name__ == "__main__":   # self-check: dark gets lighter, alpha and size stay
    t = Image.new("RGBA", (40, 60)); t.paste((30, 20, 20, 255), (10, 10, 30, 50))
    o = lift(t, gamma_of(t))
    assert o.size == t.size and np.array_equal(np.asarray(o)[..., 3], np.asarray(t)[..., 3]) and np.asarray(o)[30, 20, 0] > 60
    print("ok")
