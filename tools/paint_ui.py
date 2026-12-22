"""Paints the game's UI textures: dark leather panels in bevelled bronze frames with gem-studded corners, lacquered
buttons, sunken item slots, the health / power orb frames and liquids, the action bar and the boss bar frame.
Written to art/ui/frame/. The panel, button and slot images are 9-patches (see MARGIN). Run: python tools/paint_ui.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "ui", "frame")
MARGIN = {"panel": 40, "button": 14, "slot": 12}   # 9-patch margins, read by ui_theme.gd
rng = np.random.default_rng(7)


def noise(h, w, scale=4.0, octaves=5):
    """Fractal value noise in 0..1 (tileable enough for stretched edges)."""
    out = np.zeros((h, w))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = max(1, int(scale * 2 ** o))
        g = rng.random((s + 1, s + 1))
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += np.asarray(im, float) / 255.0 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def save(name, a):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"))


def bevel_dist(h, w):
    """Distance in px from the nearest edge, and which side light falls on (+1 top/left, -1 bottom/right)."""
    y, x = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)).astype(float)
    lit = np.where(np.minimum(x, y) <= np.minimum(w - 1 - x, h - 1 - y), 1.0, -1.0)
    return d, lit


BRONZE = np.array([78, 68, 60.0])   # blackened iron with a breath of bronze: dark, so the gold lines and gems read
GOLD = np.array([176, 138, 78.0])


def frame_rgba(h, w, border, interior, metal=BRONZE, grain=1.0):
    """A bevelled metal border `border` px wide around `interior` (an h x w x 3 array)."""
    d, lit = bevel_dist(h, w)
    n = noise(h, w, 6) * grain
    rgb = interior.copy()
    m = d < border
    t = d / border                                   # 0 outside edge .. 1 inner edge
    shade = 0.75 + 0.45 * lit * (1.0 - np.abs(t - 0.45) * 1.6) + (n - 0.5) * 0.35
    met = metal[None, None, :] * shade[..., None]
    groove = (np.abs(d - border * 0.62) < 1.0)       # an engraved line inside the border
    met[groove] *= 0.45
    rgb[m] = met[m]
    rgb[d < 1.0] = (12, 8, 6)                        # outer dark line
    inner = (d >= border) & (d < border + 1.5)
    rgb[inner] = GOLD * 0.75                         # thin gold inner line
    shadow = (d >= border + 1.5) & (d < border + 7)
    rgb[shadow] *= (0.45 + 0.55 * (d[shadow] - border - 1.5) / 5.5)[..., None]
    return rgb


def leather(h, w, base=(26, 19, 16)):
    n = noise(h, w, 10, 6)
    fine = rng.random((h, w))
    v = np.array(base, float)[None, None, :] * (0.75 + 0.55 * n[..., None] + (fine[..., None] - 0.5) * 0.12)
    y, x = np.mgrid[0:h, 0:w]
    vig = 1.0 - 0.35 * (((x / w - 0.5) * 2) ** 2 + ((y / h - 0.5) * 2) ** 2) / 2
    return v * vig[..., None]


def corner_stud(a, cx, cy, r, gem=(170, 24, 20)):
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    dx, dy = x - cx, y - cy
    diamond = np.abs(dx) + np.abs(dy) <= r * 1.35
    lit = np.clip(1.0 - (dx + dy) / (r * 2.6), 0.35, 1.4)
    a[diamond, :3] = (BRONZE[None, :] * lit[diamond][:, None] * 1.05)
    a[diamond & (np.abs(dx) + np.abs(dy) > r * 1.2), :3] = (14, 9, 6)
    disc = dx ** 2 + dy ** 2 <= (r * 0.55) ** 2
    gl = np.clip(1.25 - np.hypot(dx + r * 0.2, dy + r * 0.2) / (r * 0.55), 0.3, 1.5)
    a[disc, :3] = np.array(gem, float)[None, :] * gl[disc][:, None]
    spec = (dx + r * 0.18) ** 2 + (dy + r * 0.18) ** 2 <= (r * 0.14) ** 2
    a[spec, :3] = (255, 230, 220)
    a[diamond | disc, 3] = 255


def panel():
    S, B = 192, 22
    a = np.zeros((S, S, 4))
    a[..., :3] = frame_rgba(S, S, B, leather(S, S))
    a[..., 3] = 248
    for cx, cy in ((B // 2 + 1, B // 2 + 1), (S - B // 2 - 2, B // 2 + 1), (B // 2 + 1, S - B // 2 - 2), (S - B // 2 - 2, S - B // 2 - 2)):
        corner_stud(a, cx, cy, 15)
    save("panel", a)


def button(name, top, bottom, metal, glow=0.0):
    H, W, B = 44, 128, 4
    y = np.linspace(0, 1, H)[:, None, None]
    grad = np.array(top, float) * (1 - y) + np.array(bottom, float) * y
    inter = np.broadcast_to(grad, (H, W, 3)).copy() * (0.9 + 0.2 * noise(H, W, 8)[..., None])
    inter[2:H // 2 - 4] += 14                        # lacquer sheen on the top half
    a = np.zeros((H, W, 4))
    a[..., :3] = frame_rgba(H, W, B, inter, metal, 0.6)
    if glow:
        d, _ = bevel_dist(H, W)
        a[..., :3] += (np.clip(1 - np.abs(d - B - 2) / 4, 0, 1) * glow)[..., None] * np.array([255, 170, 80.0])
    a[..., 3] = 255
    save(name, a)


def slot():
    S, B = 64, 3
    inter = np.full((S, S, 3), 9.0) * (0.8 + 0.4 * noise(S, S, 6)[..., None])
    y, x = np.mgrid[0:S, 0:S]
    inter *= (0.55 + 0.45 * np.clip((np.minimum(x, y) - B) / 12, 0, 1))[..., None]   # sunk: shadow under the top-left lip
    a = np.zeros((S, S, 4))
    a[..., :3] = frame_rgba(S, S, B, inter, BRONZE * 0.8, 0.5)
    a[..., 3] = 240
    save("slot", a)


def orb_frame():
    S = 220
    c = S / 2
    y, x = np.mgrid[0:S, 0:S]
    dx, dy = x - c + 0.5, y - c + 0.5
    r = np.hypot(dx, dy)
    a = np.zeros((S, S, 4))
    ring = (r >= 86) & (r <= 104)
    t = (r - 86) / 18
    ang_lit = -(dx + dy) / np.maximum(r, 1) / 1.41
    n = noise(S, S, 8)
    shade = 0.7 + 0.5 * ang_lit * np.cos((t - 0.5) * np.pi) * 0.9 + (n - 0.5) * 0.4
    a[ring, :3] = BRONZE[None, :] * shade[ring][:, None]
    a[ring & (np.abs(r - 95) < 0.9), :3] *= 0.4
    a[ring & ((r < 87) | (r > 103)), :3] = (14, 9, 6)
    a[ring, 3] = 255
    inner_shadow = (r < 86) & (r > 74)
    a[inner_shadow, 3] = (1 - (r[inner_shadow] - 74) / 12) * 0 + (r[inner_shadow] - 74) / 12 * 200
    for k in range(8):   # studs round the ring
        ang = k * np.pi / 4 + np.pi / 8
        corner_stud(a, c + np.cos(ang) * 95, c + np.sin(ang) * 95, 7, (40, 30, 24))
    save("orb_frame", a)


def orb_glass():
    S = 172
    c = S / 2
    y, x = np.mgrid[0:S, 0:S]
    dx, dy = (x - c + 0.5) / c, (y - c + 0.5) / c
    r = np.hypot(dx, dy)
    a = np.zeros((S, S, 4))
    inside = r <= 1.0
    edge = np.clip((r - 0.62) / 0.38, 0, 1) ** 2          # spherical darkening toward the rim
    a[inside, 3] = edge[inside] * 210
    hl = np.exp(-(((dx + 0.32) / 0.34) ** 2 + ((dy + 0.42) / 0.2) ** 2))   # a window highlight, upper left
    a[..., :3] = np.where(hl[..., None] > 0.02, 255, 0)
    a[inside, 3] = np.maximum(a[inside, 3], hl[inside] * 170)
    rim = inside & (r > 0.93)
    a[rim, :3] = 255
    a[rim, 3] = np.maximum(a[rim, 3], (np.clip(-dy[rim] - dx[rim], 0, 1.4)) * 60)
    save("orb_glass", a)


def orb_liquid(name, deep, bright):
    S = 172
    c = S / 2
    y, x = np.mgrid[0:S, 0:S]
    r = np.hypot(x - c + 0.5, y - c + 0.5) / c
    n1, n2 = noise(S, S, 3, 5), noise(S, S, 7, 4)
    swirl = np.clip(0.5 + (n1 - 0.5) * 1.6 + (n2 - 0.5) * 0.8, 0, 1)
    col = np.array(deep, float)[None, None, :] * (1 - swirl[..., None]) + np.array(bright, float)[None, None, :] * swirl[..., None]
    col *= (1.15 - 0.55 * r)[..., None]
    a = np.zeros((S, S, 4))
    a[..., :3] = col
    a[..., 3] = np.where(r <= 1.0, 255, 0)
    save(name, a)


def long_frame(name, W, H, B, cap):
    """A long bar (action bar, boss bar): bronze bevel round a dark well, with pointed end caps."""
    inter = leather(H, W, (18, 13, 11))
    a = np.zeros((H, W + 2 * cap, 4))
    a[:, cap:cap + W, :3] = frame_rgba(H, W, B, inter)
    a[:, cap:cap + W, 3] = 255
    y, x = np.mgrid[0:H, 0:cap]
    for side in (0, 1):
        xx = x if side == 0 else cap - 1 - x
        tri = np.abs(y - H / 2) <= (xx / cap) * (H / 2) + 0.5
        lit = 0.8 + 0.4 * (1 - y / H)
        sl = slice(0, cap) if side == 0 else slice(W + cap, W + 2 * cap)
        part = a[:, sl]
        part[tri, :3] = BRONZE[None, :] * lit[tri][:, None]
        part[tri, 3] = 255
        edge = tri & (np.abs(np.abs(y - H / 2) - (xx / cap) * (H / 2)) < 1.2)
        part[edge, :3] = (14, 9, 6)
    save(name, a)


if __name__ == "__main__":
    panel()
    button("button", (84, 22, 16), (34, 10, 8), BRONZE)
    button("button_hover", (128, 34, 20), (56, 14, 10), GOLD, 0.6)
    button("button_pressed", (40, 10, 8), (78, 22, 14), GOLD)
    button("button_disabled", (34, 30, 30), (20, 18, 18), BRONZE * 0.55)
    slot()
    orb_frame()
    orb_glass()
    orb_liquid("orb_health", (70, 4, 6), (220, 30, 24))
    orb_liquid("orb_power", (14, 20, 80), (90, 140, 255))
    long_frame("action_bar", 560, 76, 7, 30)
    long_frame("boss_bar", 640, 30, 5, 22)
    print("ok", len(os.listdir(OUT)), "textures")
