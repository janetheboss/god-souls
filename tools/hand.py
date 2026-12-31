"""One painter's hand for all the pictures of the game: broad strokes that follow the form, few colours, a drawn contour, no plastic shine, no crumbs of ornament.
paint(rgb, a, size): what was cut free, as that hand would have painted it. ground(rgb, ...): stone, wood and earth the same way (tools/scans.py).
"""
import numpy as np
from scipy import ndimage as ndi

G = lambda x, s, m="nearest": ndi.gaussian_filter(x, s, mode=m)
LUM = np.array([.299, .587, .114])


def flow(lum, soft=3.0, mode="nearest"):
    """the way strokes run at each place (along the form), and how sure that is"""
    gx, gy = ndi.sobel(lum, 1, mode=mode), ndi.sobel(lum, 0, mode=mode); e, f, g = (G(v, soft, mode) for v in (gx * gx, gx * gy, gy * gy))
    d = np.sqrt((e - g) ** 2 + 4 * f * f); a = .5 * np.arctan2(2 * f, e - g) + np.pi / 2; return a, d / (e + g + 1e-6)


try:      # on the graphics card a stroke of the whole picture takes a moment, without it half a minute (tools/comfyui/venv has what it needs)
    import torch, torch.nn.functional as TF
    CARD = torch.cuda.is_available()
except ImportError: CARD = False


def _strokes_card(im, r, q, soft, mode, ways):
    P = 4 * r; wrap = "wrap" if mode == "wrap" else "edge"; big = np.pad(im.astype(np.float32), ((P, P), (P, P), (0, 0)), wrap); ang, sure = flow(big @ LUM.astype(np.float32), soft, mode); H, W = ang.shape
    T = lambda v: torch.from_numpy(np.ascontiguousarray(v).astype(np.float32)).cuda(); src = T(big.transpose(2, 0, 1))[None]; ang, sure = T(ang), T(sure); long, thin = r * (1 + sure), r / (1 + sure); c, s = torch.cos(ang), torch.sin(ang)
    yy, xx = torch.meshgrid(torch.arange(H, device="cuda").float(), torch.arange(W, device="cuda").float(), indexing="ij"); m = torch.zeros((ways, 3, H, W), device="cuda"); v = torch.zeros_like(m); ws = np.zeros(ways)
    for rad, t in RING:
        dx, dy = rad * np.cos(t) * long, rad * np.sin(t) * thin; g = torch.stack([(xx + dx * c - dy * s) / (W - 1) * 2 - 1, (yy + dx * s + dy * c) / (H - 1) * 2 - 1], -1)[None]; smp = TF.grid_sample(src, g, mode="bilinear", padding_mode="border", align_corners=True)[0]
        for k in range(ways):
            d = abs((t - k * 2 * np.pi / ways + np.pi) % (2 * np.pi) - np.pi); wt = float(np.exp(-(d / .55) ** 2)) if rad > 0 else 1.0
            if wt >= .02: m[k] += smp * wt; v[k] += smp * smp * wt; ws[k] += wt
    w = T(ws)[:, None, None, None]; mean = m / w; wt = 1 / (1 + ((v / w - mean ** 2).clamp(min=0).sum(1, keepdim=True) / 90.0) ** (q / 2)); o = (mean * wt).sum(0) / wt.sum(0); return o.permute(1, 2, 0).cpu().numpy()[P:-P, P:-P]


RING = [(0.0, 0.0)] + [(rad, t) for rad, n in ((.33, 6), (.66, 10), (1.0, 14)) for t in np.arange(n) * 2 * np.pi / n]


def strokes(im, r=6, q=8.0, soft=3.0, mode="nearest", ways=8):
    """anisotropic Kuwahara: each place takes the calmest of the strokes that could cover it"""
    if CARD: return _strokes_card(im, r, q, soft, mode, ways)
    im = im.astype(np.float32); lum = im @ LUM.astype(np.float32); ang, sure = flow(lum, soft, mode); h, w = lum.shape; yy, xx = np.mgrid[:h, :w].astype(np.float32)
    long, thin = r * (1 + sure), r / (1 + sure); c, s = np.cos(ang), np.sin(ang); num = np.zeros_like(im); den = np.zeros((h, w), np.float32)
    m = np.zeros((ways, h, w, 3), np.float32); v = np.zeros((ways, h, w, 3), np.float32); ws = np.zeros(ways, np.float32)
    for rad, t in RING:
        dx, dy = rad * np.cos(t) * long, rad * np.sin(t) * thin; px, py = xx + dx * c - dy * s, yy + dx * s + dy * c
        smp = np.stack([ndi.map_coordinates(im[..., k], [py, px], order=1, mode=mode) for k in range(3)], -1)
        for k in range(ways):
            d = abs((t - k * 2 * np.pi / ways + np.pi) % (2 * np.pi) - np.pi); wt = np.exp(-(d / .55) ** 2) if rad > 0 else 1.0
            if wt < .02: continue
            m[k] += smp * wt; v[k] += smp * smp * wt; ws[k] += wt
    for k in range(ways):
        mean = m[k] / ws[k]; var = np.maximum(v[k] / ws[k] - mean ** 2, 0).sum(-1); wt = 1 / (1 + (var / 90.0) ** (q / 2)); num += mean * wt[..., None]; den += wt
    return num / den[..., None]


def bristle(shape, ang, seed, long=9, amp=1.0, mode="nearest"):
    """the hairs of the brush: noise drawn out along the strokes, -1..1"""
    n = np.random.default_rng(seed).normal(0, 1, shape); n = G(n, .7, mode); h, w = shape; yy, xx = np.mgrid[:h, :w].astype(np.float32); o = np.zeros(shape)
    for t in np.linspace(-long, long, 9): o += ndi.map_coordinates(n, [yy + t * np.sin(ang), xx + t * np.cos(ang)], order=1, mode=mode)
    return np.clip(o / (o.std() + 1e-6) / 2.2, -1, 1) * amp


def few(rgb, a, k, pull, seed=1):
    """its colours drawn to the few that make it up"""
    from scipy.cluster.vq import kmeans2
    p = rgb[a > .6]; p = p[np.random.default_rng(seed).choice(len(p), min(len(p), 6000), replace=False)]; mid, _ = kmeans2(p, k, minit="++", seed=seed); d = np.stack([((rgb - c) ** 2).sum(-1) for c in mid], -1)
    w = np.exp(-(d - d.min(-1, keepdims=True)) / 900.0); w /= w.sum(-1, keepdims=True); return rgb * (1 - pull) + (w @ mid) * pull


def tone(rgb, low, high, colour, top=.86):
    """light and dark set as one would mix them: the shadows cool and quiet, the lights warm, nothing white, nothing neon"""
    l = (rgb @ LUM)[..., None] / 255; g = rgb / 255; c = (g - l) * colour; far = np.abs(c).max(-1, keepdims=True); c = c * np.minimum(1, .34 / np.maximum(far, 1e-4)) ** .7
    k = np.clip((l - low) / (high - low), 0, 1); k = k * .7 + (k * k * (3 - 2 * k)) * .3; k = k ** .8 * (top - .05) + .05
    o = k + c * (.75 + .75 * k); o = o + (1 - k) ** 2 * np.array([-.012, -.004, .02]) + k ** 2 * np.array([.035, .012, -.04]); return np.clip(o, 0, 1) * 255


def paint(rgb, a, seed=1, r=5, own=False):
    """a thing cut free (a: 0-1), side of the picture about 400: painted anew. own: it keeps its own light and colour, for the place it stands in lights it"""
    rgb = rgb.astype(float); solid = a > .5; idx = ndi.distance_transform_edt(~solid, return_distances=False, return_indices=True); full = rgb[tuple(idx)]      # what lies beyond its edge does not bleed in
    lum = full @ LUM; spot = np.clip((lum - G(lum, 7)) - 26, 0, None); full = full - (spot * .8)[..., None]                                                     # the sparkle goes
    p = strokes(full, r); p = strokes(p, max(r - 2, 2), soft=2.0); p = few(p, a, 6, .45, seed)
    lo, hi = np.percentile((p @ LUM)[solid], (3, 98)) / 255
    if own: g = (p @ LUM)[..., None]; mid = np.median(g[solid]); p = (g + (p - g) * .88) * np.clip(1 + (g - mid) / max(mid, 20) * .16, .7, 1.3)
    else: p = tone(p, lo * .9, max(hi, lo + .25), .95, .93)
    l = p @ LUM; ang, _ = flow(l, 4.0); fine = G(l, .8) - G(l, 2.6); line = np.clip(-fine / 13.0 - .12, 0, 1)                                                      # drawn lines in the folds and joints
    p = p * (1 - .5 * line[..., None]); p = p * (1 + .055 * bristle(l.shape, ang, seed)[..., None])
    deep = ndi.distance_transform_edt(solid); edge = np.clip(1 - deep / 3.2, 0, 1); p = p * (1 - .62 * edge[..., None])
    h, w = l.shape; y, x = np.mgrid[:h, :w]; b = G(solid.astype(float), 5); gy, gx = np.gradient(b); lit = np.clip((gx + gy) * 9, 0, 1) * np.clip(deep / 3 - .6, 0, 1)      # the light comes from the upper left: a stroke of it along that side
    p = p * (1 if own else (1.16 - .3 * (x / w + y / h) / 2)[..., None]) * (1 + (.2 if own else .34) * lit[..., None]) + (0 if own else lit[..., None] * np.array([16, 13, 8])); return np.clip(p, 0, 255), G(a, .6)


BACK = {"legendary": (112, 54, 20), "set": (38, 72, 34), "common": (62, 58, 58)}      # leather, moss, ash: its worth, without a glow


def backdrop(side, worth, seed):
    """a patch of painted ground, lighter behind the thing, its strokes running one way"""
    y, x = np.mgrid[:side, :side] / (side - 1.0); rng = np.random.default_rng(seed); n = sum(G(rng.normal(0, 1, (side, side)), s) * s for s in (side / 28, side / 12)); n /= n.std()
    lit = np.clip(.92 - np.hypot(x - .5, y - .5) * 1.5, .07, 1) ** 1.25 * (1 + .1 * n); ang = np.full((side, side), -.95) + G(rng.normal(0, 1, (side, side)), side / 14) * side / 14 * .5
    g = np.array(BACK[worth], float) * lit[..., None] + np.array([10, 9, 9]); g = g * (1 + .11 * bristle((side, side), ang, seed + 1, 16)[..., None]); return few(g, np.ones((side, side)), 6, .5, seed % 1000)


def icon(rgb, a, worth, seed, out=192):
    p, al = paint(rgb, a, seed); g = backdrop(a.shape[0], worth, seed); k = a.shape[0] / 400
    fall = ndi.shift(G(al, 7 * k), (9 * k, 7 * k)); g = g * (1 - .72 * fall[..., None]); o = g * (1 - al[..., None]) + p * al[..., None]
    from PIL import Image, ImageFilter
    return Image.fromarray(o.clip(0, 255).astype("uint8")).resize((out, out), Image.LANCZOS).filter(ImageFilter.UnsharpMask(.8, 45, 2))


def ground(rgb, seed=1, k=9, r=5):
    """stone, wood, earth that repeats: broad planes, the joints drawn dark, a stroke of light along the edges that meet it"""
    rgb = rgb.astype(float); p = strokes(rgb, r, soft=4.0, mode="wrap"); p = strokes(p, max(r - 2, 2), soft=2.5, mode="wrap"); p = p * .8 + strokes(rgb, 2, soft=1.5, mode="wrap") * .2; p = few(p, np.ones(p.shape[:2]), k, .4, seed)
    l = p @ LUM; ang, _ = flow(l, 5.0, "wrap"); m = max(l.mean(), 1.0); wide = G(l, 9, "wrap")
    joint = np.clip((G(l, 5, "wrap") - G(l, 1.2, "wrap")) / m * 4.2 - .22, 0, 1); b = G(l, 1.6, "wrap"); gx, gy = np.roll(b, -1, 1) - np.roll(b, 1, 1), np.roll(b, -1, 0) - np.roll(b, 1, 0); lit = np.clip((gx + gy) / m * 3.4 - .12, 0, 1)
    p = p * (1 + .34 * np.clip((l - wide) / m, -1, 1))[..., None]; p = p * (1 - .55 * joint[..., None]) * (1 + .5 * lit[..., None]); p = p * (1 + .075 * bristle(l.shape, ang, seed, 11, mode="wrap")[..., None])
    l = p @ LUM; top = np.percentile(l, 94) * 1.15; p = p * (np.where(l > top, top + (l - top) * .3, l) / np.maximum(l, 1))[..., None]      # no leaf and no pebble burns out
    return np.clip(p * (m / max((p @ LUM).mean(), 1.0)), 0, 255)
