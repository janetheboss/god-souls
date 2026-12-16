"""Generates tintable pixel-art combat effect sprites (art/fx/*). Drawn near-white so the game can modulate them per element.
Run: python tools/gen_fx.py"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
import pixel_engine as pe
from pixel_engine import Canvas, ramp, poly, ell, line, limb, curve, arcmask, W, H, G, CX, K
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "fx"); CY = 75
WH = ramp("#f4f4f4", 1.1); GR = ramp("#c8c8c8", 1.0)

def save(c, name, half=70):
    im = c.render().crop(((CX - half) * K, (CY - half) * K, (CX + half) * K, (CY + half) * K)); im.save(os.path.join(OUT, name))

def crescent(a, R, thick, n=22, rot=0.0):
    out = []; inn = []
    for i in range(n + 1):
        th = -a + 2 * a * i / n; t = math.cos(th / a * math.pi / 2)
        out.append((CX - R * 0.55 + math.cos(th + rot) * R, CY + math.sin(th + rot) * R))
        r2 = R - thick * R * t
        inn.append((CX - R * 0.55 + math.cos(th + rot) * r2, CY + math.sin(th + rot) * r2))
    return out + inn[::-1]

def slash(name, a, frames=4):
    for f in range(frames):
        c = Canvas(); th = [0.42, 0.34, 0.22, 0.11][f]; R = 54
        c.add(poly(crescent(a, R + 3, th + 0.1)), GR, tex="metal", noise=0.02)                    # outer glow band
        c.add(poly(crescent(a * 0.93, R, th)), WH, emit=True, ol=False)                          # hot core
        for k in range(6):   # speck trail
            ang = -a + 2 * a * (k + 0.5) / 6
            c.add(ell(CX - R * 0.55 + math.cos(ang) * (R + 10 + 5 * (k % 2)), CY + math.sin(ang) * (R + 10 + 5 * (k % 2)), 1.8, 1.8), WH, emit=True, ol=False)
        save(c, f"{name}_{f}.png")

def ring():
    for f in range(4):
        c = Canvas(); R = 54; w = [7, 6, 4.5, 3][f]
        for k in range(14):   # broken ring segments
            a0 = k * math.tau / 14 + 0.08; a1 = a0 + math.tau / 14 * (0.78 if k % 3 else 0.5)
            c.add(arcmask((CX, CY), R, a0, a1, w, 8), WH if k % 2 else GR, emit=(k % 2 == 0), ol=(k % 2 == 1), noise=0.02)
        for k in range(10): c.add(ell(CX + math.cos(k * 0.63) * (R + 7), CY + math.sin(k * 0.63) * (R + 7), 1.6, 1.6), WH, emit=True, ol=False)
        save(c, f"ring_{f}.png")

def beam():
    c = Canvas(); c.add(poly([(CX - 70, CY - 9), (CX + 70, CY - 7), (CX + 70, CY + 7), (CX - 70, CY + 9)]), GR, tex="metal")
    c.add(poly([(CX - 70, CY - 4), (CX + 70, CY - 3), (CX + 70, CY + 3), (CX - 70, CY + 4)]), WH, emit=True, ol=False)
    for k in range(12): c.add(ell(CX - 64 + k * 11, CY + (-12 if k % 2 else 12), 1.6, 1.6), WH, emit=True, ol=False)
    c.render().crop(((CX - 70) * K, (CY - 14) * K, (CX + 70) * K, (CY + 14) * K)).save(os.path.join(OUT, "beam.png"))

def shard():
    for f in range(2):
        c = Canvas(); L = 14 if f == 0 else 9
        c.add(poly([(CX - L, CY), (CX, CY - 4), (CX + L, CY), (CX, CY + 4)]), GR, tex="metal"); c.add(poly([(CX - L * 0.6, CY), (CX, CY - 2), (CX + L * 0.8, CY), (CX, CY + 2)]), WH, emit=True, ol=False)
        save(c, f"shard_{f}.png", 24)

def orb():
    for f in range(4):
        c = Canvas(); ph = f * math.pi / 2
        for k in range(6):   # flame tail to the left
            x = CX - 8 - k * 6; r = 7 - k * 1.0
            c.add(ell(x, CY + math.sin(ph + k) * 2.2, r, r * 0.9), GR if k % 2 else WH, emit=(k % 2 == 0), ol=(k % 2 == 1), noise=0.02)
        c.add(ell(CX + 2, CY, 9, 9), GR, tex="metal"); c.add(ell(CX + 2, CY, 6, 6), WH, emit=True, ol=False)
        for k in range(3): c.add(arcmask((CX + 2, CY), 11, ph + k * 2.1, ph + k * 2.1 + 1.0, 1.6, 6), WH, emit=True, ol=False)
        save(c, f"orb_{f}.png", 36)

def warn():
    c = Canvas(); R = 54
    c.add(arcmask((CX, CY), R, 0, math.tau, 2.4, 48), WH, emit=True, ol=False)
    c.add(arcmask((CX, CY), R - 8, 0, math.tau, 1.4, 48), GR, ol=False, noise=0)
    for k in range(12):
        a = k * math.tau / 12; c.add(line((CX + math.cos(a) * (R - 8), CY + math.sin(a) * (R - 8)), (CX + math.cos(a) * (R + 5), CY + math.sin(a) * (R + 5)), 2), WH, emit=True, ol=False)
    for k in range(6):
        a = k * math.tau / 6 + 0.3; c.add(line((CX + math.cos(a) * 20, CY + math.sin(a) * 20), (CX + math.cos(a + 2.1) * 20, CY + math.sin(a + 2.1) * 20), 1.4), WH, emit=True, ol=False)
    save(c, "warn.png")
    for f in range(4):   # blast
        c = Canvas(); r = [26, 38, 46, 50][f]
        c.add(ell(CX, CY, r, r), GR, noise=0.04, tex="rough"); c.add(ell(CX, CY, r * (0.78 - f * 0.12), r * (0.78 - f * 0.12)), WH, emit=True, ol=False)
        for k in range(14):
            a = k * math.tau / 14 + f * 0.2; c.add(poly([(CX + math.cos(a - 0.1) * r, CY + math.sin(a - 0.1) * r), (CX + math.cos(a) * (r + 10 + (k % 3) * 4), CY + math.sin(a) * (r + 10 + (k % 3) * 4)), (CX + math.cos(a + 0.1) * r, CY + math.sin(a + 0.1) * r)]), WH, emit=True, ol=False)
        save(c, f"blast_{f}.png")

def rune():
    c = Canvas(); R = 62
    for rr, w in ((R, 3.0), (R - 9, 1.6), (R - 26, 2.2)):
        c.add(arcmask((CX, CY), rr, 0, math.tau, w, 64), WH, emit=True, ol=False)
    for k in range(24):   # outer glyph ticks, alternating long/short
        a = k * math.tau / 24; r0 = R - 8; r1 = R + (4 if k % 2 else -2)
        c.add(line((CX + math.cos(a) * r0, CY + math.sin(a) * r0), (CX + math.cos(a) * r1, CY + math.sin(a) * r1), 1.6), WH, emit=True, ol=False)
    for k in range(12):   # inner rune blocks between the rings
        a = k * math.tau / 12 + 0.13
        c.add(arcmask((CX, CY), R - 17, a, a + 0.16, 4.0, 4), GR, ol=False, noise=0)
    for ph in (0.0, math.pi / 6):   # hexagram
        pts = [(CX + math.cos(ph - math.pi / 2 + j * 2.094) * (R - 26), CY + math.sin(ph - math.pi / 2 + j * 2.094) * (R - 26)) for j in range(3)]
        for j in range(3): c.add(line(pts[j], pts[(j + 1) % 3], 1.4), WH, emit=True, ol=False)
    c.add(ell(CX, CY, 6, 6), WH, emit=True, ol=False)
    save(c, "rune.png")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    slash("slash_n", 0.85); slash("slash_w", 1.15); ring(); beam(); shard(); orb(); warn(); rune()
    print(len(os.listdir(OUT)), "fx sprites")
