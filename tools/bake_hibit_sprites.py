#!/usr/bin/env python3
"""
BROCALYPSE NOW — Modern Hi-Bit 32-bit Pixel Art Asset Baker (v2 Huntdown / Metal Slug Polish)
Generates crisp, hue-shifted, selectively-outlined, weathered Hi-Bit pixel art sprite sheets
in assets/sprites/.
"""
import math
import os
import random
from PIL import Image

OUT_DIR = "assets/sprites"
os.makedirs(OUT_DIR, exist_ok=True)


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def rgba(r, g, b, a=255):
    return (int(clamp(r, 0, 255)), int(clamp(g, 0, 255)), int(clamp(b, 0, 255)), int(clamp(a, 0, 255)))


def mix(c1, c2, t):
    return rgba(
        c1[0] + (c2[0] - c1[0]) * t,
        c1[1] + (c2[1] - c1[1]) * t,
        c1[2] + (c2[2] - c1[2]) * t,
        c1[3] + (c2[3] - c1[3]) * t,
    )


def darken_cool(c, amt=0.45):
    return rgba(
        c[0] * (1 - amt) + 18 * amt,
        c[1] * (1 - amt) + 12 * amt,
        c[2] * (1 - amt) + 34 * amt,
        c[3],
    )


def lighten_warm(c, amt=0.35):
    return rgba(
        c[0] + (255 - c[0]) * amt,
        c[1] + (242 - c[1]) * amt,
        c[2] + (195 - c[2]) * amt * 0.72,
        c[3],
    )


BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


class PixelCanvas:
    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.img.load()

    def set(self, x, y, col):
        xi, yi = int(round(x)), int(round(y))
        if 0 <= xi < self.w and 0 <= yi < self.h:
            if col[3] == 255:
                self.px[xi, yi] = col
            elif col[3] > 0:
                dst = self.px[xi, yi]
                a = col[3] / 255.0
                da = dst[3] / 255.0
                oa = a + da * (1 - a)
                if oa > 0:
                    self.px[xi, yi] = rgba(
                        (col[0] * a + dst[0] * da * (1 - a)) / oa,
                        (col[1] * a + dst[1] * da * (1 - a)) / oa,
                        (col[2] * a + dst[2] * da * (1 - a)) / oa,
                        oa * 255,
                    )

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[x, y]
        return (0, 0, 0, 0)

    def rect(self, x, y, w, h, col):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.set(xx, yy, col)

    def dither_rect(self, x, y, w, h, c_top, c_bot):
        for yy in range(int(y), int(y + h)):
            t = (yy - y) / max(h - 1, 1)
            for xx in range(int(x), int(x + w)):
                b = (BAYER4[yy & 3][xx & 3] + 0.5) / 16.0
                self.set(xx, yy, c_bot if t > b else c_top)

    def shaded_rect(self, x, y, w, h, base, hi=None, sh=None):
        hi = hi or lighten_warm(base, 0.28)
        sh = sh or darken_cool(base, 0.36)
        self.rect(x, y, w, h, base)
        if w >= 2 and h >= 2:
            self.rect(x, y, w, 1, hi)
            self.rect(x, y, 1, h - 1, hi)
            self.rect(x, y + h - 1, w, 1, sh)
            self.rect(x + w - 1, y + 1, 1, h - 1, sh)

    def polygon(self, pts, base, hi=None, sh=None, bevel=True):
        """Fill arbitrary polygon with top-left specular bevel & bottom-right shadow!"""
        hi = hi or lighten_warm(base, 0.30)
        sh = sh or darken_cool(base, 0.38)
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        min_x, max_x = int(math.floor(min(xs))), int(math.ceil(max(xs)))
        min_y, max_y = int(math.floor(min(ys))), int(math.ceil(max(ys)))
        n = len(pts)
        inside = set()
        for y in range(min_y, max_y + 1):
            for x in range(min_x, max_x + 1):
                # Point-in-polygon
                odd = False
                j = n - 1
                for i in range(n):
                    xi, yi = pts[i]
                    xj, yj = pts[j]
                    if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / ((yj - yi) or 1e-6) + xi):
                        odd = not odd
                    j = i
                if odd:
                    inside.add((x, y))
        for (x, y) in inside:
            if bevel:
                top_open = (x, y - 1) not in inside
                bot_open = (x, y + 1) not in inside
                left_open = (x - 1, y) not in inside
                right_open = (x + 1, y) not in inside
                if top_open or left_open:
                    c = hi
                elif bot_open or right_open:
                    c = sh
                else:
                    # Subtle vertical dither gradient
                    t = (y - min_y) / max(max_y - min_y, 1)
                    b = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
                    c = darken_cool(base, 0.16) if t > 0.55 + b * 0.35 else (lighten_warm(base, 0.12) if t < 0.25 * b else base)
            else:
                c = base
            self.set(x, y, c)

    def circle(self, cx, cy, r, col):
        r2 = r * r
        for yy in range(int(cy - r - 1), int(cy + r + 2)):
            for xx in range(int(cx - r - 1), int(cx + r + 2)):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r2:
                    self.set(xx, yy, col)

    def shaded_sphere(self, cx, cy, r, base, hi=None, sh=None):
        hi = hi or lighten_warm(base, 0.36)
        sh = sh or darken_cool(base, 0.40)
        for yy in range(int(cy - r - 1), int(cy + r + 2)):
            for xx in range(int(cx - r - 1), int(cx + r + 2)):
                dx, dy = xx - cx, yy - cy
                if dx * dx + dy * dy <= r * r:
                    dot = (-dx * 0.65 - dy * 0.75) / max(r, 1.0)
                    c = hi if dot > 0.32 else (sh if dot < -0.25 else base)
                    self.set(xx, yy, c)

    def line(self, x0, y0, x1, y1, col):
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx - dy
        while True:
            self.set(x0, y0, col)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x0 += sx
            if e2 < dx:
                err += dx
                y0 += sy

    def thick_limb(self, x0, y0, x1, y1, r, base):
        steps = max(2, int(math.hypot(x1 - x0, y1 - y0) * 1.6))
        for i in range(steps + 1):
            t = i / steps
            self.shaded_sphere(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, base)

    def apply_selout(self, x0=0, y0=0, w=None, h=None, dark=(16, 12, 22, 255)):
        w = w or self.w
        h = h or self.h
        out_pixels = []
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                if self.get(x, y)[3] > 20:
                    continue
                n_cols = []
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if x0 <= nx < x0 + w and y0 <= ny < y0 + h:
                        nc = self.get(nx, ny)
                        if nc[3] > 180:
                            n_cols.append((nc, nx - x, ny - y))
                if n_cols:
                    avg = n_cols[0][0]
                    is_top = any(dy == 1 for _, _, dy in n_cols)
                    oc = mix(darken_cool(avg, 0.66), dark, 0.45) if is_top else mix(darken_cool(avg, 0.80), dark, 0.78)
                    out_pixels.append((x, y, rgba(oc[0], oc[1], oc[2], 255)))
        for x, y, c in out_pixels:
            self.set(x, y, c)


# ============================================================================
# 1. ALL 6 BROS (32x32 x 6 frames x 6 rows — organic sculpted Hi-Bit!)
# ============================================================================
def draw_bro_frame(cv: PixelCanvas, ox: int, oy: int, bro_idx: int, frame: int):
    palettes = [
        dict(skin=(230, 166, 124, 255), hair=(86, 50, 32, 255), vest=(88, 110, 62, 255),
             pants=(74, 86, 62, 255), bandana=(226, 36, 34, 255), boots=(46, 42, 40, 255),
             shirtless=True, shades=True),
        dict(skin=(220, 156, 116, 255), hair=(50, 38, 30, 255), vest=(60, 84, 56, 255),
             pants=(56, 70, 52, 255), bandana=(248, 194, 42, 255), boots=(42, 40, 38, 255),
             shirtless=False, shades=True),
        dict(skin=(238, 186, 152, 255), hair=(224, 182, 66, 255), vest=(238, 194, 34, 255),
             pants=(224, 176, 28, 255), bandana=(32, 30, 40, 255), boots=(36, 34, 42, 255),
             shirtless=False, shades=False),
        dict(skin=(234, 176, 138, 255), hair=(156, 102, 52, 255), vest=(68, 112, 172, 255),
             pants=(58, 76, 112, 255), bandana=(242, 128, 36, 255), boots=(92, 58, 38, 255),
             shirtless=False, shades=False),
        dict(skin=(230, 172, 136, 255), hair=(66, 46, 36, 255), vest=(86, 138, 186, 255),
             pants=(62, 56, 52, 255), bandana=(198, 38, 38, 255), boots=(54, 42, 36, 255),
             shirtless=False, shades=False),
        dict(skin=(216, 160, 126, 255), hair=(40, 44, 54, 255), vest=(56, 68, 84, 255),
             pants=(44, 52, 66, 255), bandana=(54, 218, 248, 255), boots=(34, 38, 48, 255),
             shirtless=False, shades=True),
    ]
    p = palettes[bro_idx]
    skin, skin_hi, skin_sh = p["skin"], lighten_warm(p["skin"], 0.28), darken_cool(p["skin"], 0.34)
    vest, vest_hi, vest_sh = p["vest"], lighten_warm(p["vest"], 0.26), darken_cool(p["vest"], 0.36)
    pants, pants_sh = p["pants"], darken_cool(p["pants"], 0.36)
    band, band_hi, band_sh = p["bandana"], lighten_warm(p["bandana"], 0.30), darken_cool(p["bandana"], 0.38)
    boots, boots_hi = p["boots"], lighten_warm(p["boots"], 0.22)
    hair, hair_sh = p["hair"], darken_cool(p["hair"], 0.36)

    # Dynamic combat stride poses
    bob = 0
    lf = (-4, 12)
    rf = (5, 12)
    recoil = 0
    if frame == 1:
        lf, rf = (-6, 11), (6, 12)
    elif frame == 2:
        bob = -1
        lf, rf = (-1, 10), (2, 12)
    elif frame == 3:
        lf, rf = (6, 11), (-6, 12)
    elif frame == 4:
        bob = -2
        lf, rf = (-5, 9), (5, 8)
    elif frame == 5:
        recoil = -1

    cx = ox + 12 + recoil
    cy = oy + 16 + bob

    # Angled Muscular Combat Legs (wider heroic stance!)
    cv.thick_limb(cx - 1, cy + 4, cx + lf[0], cy + lf[1] - 2, 2.0, pants_sh)
    cv.shaded_rect(cx + lf[0] - 2, cy + lf[1] - 1, 5, 3, boots, boots_hi, (18, 16, 22, 255))

    cv.thick_limb(cx + 2, cy + 4, cx + rf[0], cy + rf[1] - 2, 2.1, pants)
    cv.shaded_rect(cx + rf[0] - 2, cy + rf[1] - 1, 6, 3, boots, boots_hi, (18, 16, 22, 255))
    cv.set(cx + rf[0], cy + rf[1] - 4, darken_cool(pants, 0.5))  # tactical knee pad

    # Flowing 2-ribbon Bandana behind neck!
    tw = -1 if frame in (1, 4) else (1 if frame == 3 else 0)
    cv.line(cx - 3, cy - 10, cx - 9, cy - 11 + tw, band)
    cv.line(cx - 4, cy - 9, cx - 10, cy - 10 + tw, band_sh)
    cv.line(cx - 3, cy - 9, cx - 8, cy - 7 - tw, band_hi)

    # Tapered V-shape Muscular Torso!
    torso_pts = [(cx - 5, cy - 4), (cx + 5, cy - 4), (cx + 4, cy + 5), (cx - 3, cy + 5)]
    if p["shirtless"]:
        cv.polygon(torso_pts, skin, skin_hi, skin_sh)
        # Open ripped vest flaps!
        cv.polygon([(cx - 5, cy - 4), (cx - 1, cy - 4), (cx - 2, cy + 4), (cx - 4, cy + 4)], vest, vest_hi, vest_sh)
        cv.polygon([(cx + 2, cy - 4), (cx + 5, cy - 4), (cx + 4, cy + 4), (cx + 2, cy + 4)], vest, vest_hi, vest_sh)
        cv.set(cx + 1, cy - 1, skin_sh)  # pec line
        cv.set(cx + 1, cy + 1, skin_sh)  # abs
    else:
        cv.polygon(torso_pts, vest, vest_hi, vest_sh)
        if bro_idx == 2:
            cv.rect(cx - 4, cy - 3, 2, 7, (26, 26, 32, 255))
        elif bro_idx == 4:
            cv.line(cx - 4, cy - 4, cx + 3, cy + 4, (98, 62, 36, 255))

    # Belt + brass buckle
    cv.rect(cx - 3, cy + 4, 8, 2, (46, 36, 28, 255))
    cv.rect(cx + 1, cy + 4, 2, 2, (238, 198, 68, 255))

    # Rambro diagonal brass ammo bandolier
    if bro_idx == 0:
        for k in range(6):
            cv.set(cx + 4 - k, cy - 4 + k, (245, 206, 74, 255))
            cv.set(cx + 4 - k, cy - 3 + k, (168, 118, 32, 255))

    # Sculpted Head + Spiky 80s Hair + Strong Jaw!
    cv.polygon([(cx - 3, cy - 12), (cx + 4, cy - 12), (cx + 5, cy - 6), (cx + 2, cy - 4), (cx - 3, cy - 5)], skin, skin_hi, skin_sh)
    # Mullet / spiky hair
    cv.polygon([(cx - 5, cy - 13), (cx + 4, cy - 13), (cx + 5, cy - 11), (cx - 4, cy - 11)], hair, lighten_warm(hair, 0.25), hair_sh)
    cv.rect(cx - 5, cy - 11, 2, 6 if bro_idx in (0, 3) else 4, hair_sh)
    cv.set(cx - 1, cy - 14, hair)
    cv.set(cx + 2, cy - 14, lighten_warm(hair, 0.2))

    # Headband
    cv.rect(cx - 4, cy - 11, 9, 2, band)
    cv.rect(cx - 2, cy - 11, 5, 1, band_hi)

    # Aviator sunglasses / fierce brow
    if p["shades"]:
        scol = (48, 236, 255, 255) if bro_idx == 5 else (18, 20, 28, 255)
        cv.rect(cx + 1, cy - 9, 4, 2, scol)
        cv.set(cx + 2, cy - 9, (250, 252, 255, 255))
    else:
        cv.set(cx + 3, cy - 9, (24, 20, 28, 255))
        cv.rect(cx + 1, cy - 10, 3, 1, hair_sh)

    # Sculpted Deltoid & Muscular Forearm!
    arm_col = skin if bro_idx in (0, 1, 4) else vest
    cv.shaded_sphere(cx - 4, cy - 2, 2.7, arm_col)
    cv.thick_limb(cx - 4, cy - 1, cx + 2, cy + 2, 1.8, arm_col)
    cv.circle(cx + 3, cy + 2, 1.5, skin)

    # Detailed Signature Hi-Bit Weapon!
    gx, gy = cx + 1, cy + 1
    gd, gm, gh = (38, 42, 52, 255), (76, 84, 98, 255), (154, 168, 186, 255)
    if bro_idx == 0:  # M60 + draped curved brass belt!
        cv.shaded_rect(gx - 2, gy - 2, 12, 4, gm, gh, gd)
        cv.rect(gx + 10, gy - 1, 6, 2, gd)
        cv.rect(gx + 10, gy - 1, 5, 1, gh)
        cv.rect(gx + 14, gy - 3, 1, 2, gh)
        for k in range(6):
            sag = 2 if k in (2, 3) else (1 if k in (1, 4) else 0)
            cv.set(gx + 1 + k, gy + 2 + sag, (245, 204, 72, 255))
        if frame == 5:
            cv.circle(gx + 17, gy - 1, 2.4, (255, 232, 95, 255))
            cv.set(gx + 17, gy - 1, (255, 255, 255, 255))
    elif bro_idx == 1:  # M202 Olive Quad Bazooka!
        baz = (74, 98, 56, 255)
        cv.shaded_rect(gx - 7, gy - 5, 20, 5, baz, lighten_warm(baz, 0.25), darken_cool(baz, 0.42))
        cv.rect(gx + 12, gy - 6, 2, 7, gd)
        cv.rect(gx - 8, gy - 5, 2, 5, (192, 66, 40, 255))
    elif bro_idx == 2:  # Katana + cyan kinetic slash!
        if frame == 5:
            cv.line(gx + 2, gy - 1, gx + 16, gy + 5, (238, 252, 255, 255))
            cv.line(gx + 3, gy - 5, gx + 16, gy + 1, (110, 236, 255, 225))
            cv.line(gx + 5, gy - 9, gx + 15, gy - 3, (175, 245, 255, 190))
        else:
            cv.line(gx + 2, gy + 1, gx + 15, gy - 10, (230, 246, 255, 255))
            cv.line(gx + 2, gy + 2, gx + 14, gy - 8, (132, 165, 196, 255))
            cv.rect(gx + 1, gy, 2, 3, (238, 198, 56, 255))
    elif bro_idx == 3:  # Sticky Dynamite
        cv.shaded_rect(gx + 2, gy - 2, 7, 4, (224, 38, 38, 255), (255, 118, 95, 255), (124, 18, 24, 255))
        cv.rect(gx + 4, gy - 2, 2, 4, (44, 44, 52, 255))
        cv.set(gx + 9, gy - 3, (255, 238, 98, 255))
        cv.set(gx + 10, gy - 4, (255, 145, 36, 255))
    elif bro_idx == 4:  # Boomstick / Chainsaw!
        if frame == 5:
            cv.shaded_rect(gx + 1, gy - 2, 6, 5, (222, 52, 32, 255))
            cv.shaded_rect(gx + 7, gy - 1, 10, 3, gh, (255, 255, 255, 255), gd)
            for t in range(0, 10, 2):
                cv.set(gx + 7 + t, gy - 2, (242, 246, 255, 255))
                cv.set(gx + 8 + t, gy + 2, (242, 246, 255, 255))
        else:
            cv.shaded_rect(gx - 2, gy, 5, 3, (132, 78, 44, 255))
            cv.shaded_rect(gx + 3, gy - 1, 12, 3, gm, gh, gd)
    elif bro_idx == 5:  # Anti-Materiel Sniper Rifle!
        cv.shaded_rect(gx - 3, gy - 1, 10, 3, gd, gm, (20, 22, 28, 255))
        cv.rect(gx + 7, gy - 1, 11, 2, gm)
        cv.rect(gx + 7, gy - 1, 10, 1, gh)
        cv.rect(gx + 2, gy - 3, 5, 2, gh)
        cv.set(gx + 7, gy - 3, (255, 52, 52, 255))

    cv.apply_selout(ox, oy, 32, 32)


def bake_bros():
    cv = PixelCanvas(32 * 6, 32 * 6)
    for bro in range(6):
        for frame in range(6):
            draw_bro_frame(cv, frame * 32, bro * 32, bro, frame)
    cv.img.save(os.path.join(OUT_DIR, "bros.png"))


# ============================================================================
# 2. ALL 6 ENEMIES (32x32 x 4 frames x 6 rows — angled combat stances!)
# ============================================================================
def draw_enemy_frame(cv: PixelCanvas, ox: int, oy: int, kind: int, frame: int):
    cx = ox + 14
    cy = oy + 16
    lf = (-4, 12) if frame != 1 else (-6, 11)
    rf = (4, 12) if frame != 2 else (6, 11)
    bob = -1 if frame == 2 else 0

    if kind == 4:  # Armored Attack Dog
        body = (104, 66, 40, 255)
        armor = (74, 82, 94, 255)
        cv.polygon([(cx - 8, cy + 2 + bob), (cx + 6, cy + 1 + bob), (cx + 5, cy + 8 + bob), (cx - 7, cy + 8 + bob)], body)
        cv.shaded_rect(cx - 4, cy + 1 + bob, 7, 5, armor)
        cv.thick_limb(cx - 6, cy + 7, cx - 7 + (2 if frame == 1 else -1), cy + 12, 1.3, darken_cool(body, 0.3))
        cv.thick_limb(cx + 3, cy + 7, cx + 5 + (-2 if frame == 2 else 1), cy + 12, 1.3, body)
        cv.polygon([(cx + 4, cy - 2 + bob), (cx + 11, cy - 1 + bob), (cx + 12, cy + 4 + bob), (cx + 5, cy + 5 + bob)], body)
        cv.set(cx + 8, cy + bob, (255, 42, 42, 255))
        if frame == 3:
            cv.rect(cx + 9, cy + 3 + bob, 3, 2, (245, 240, 235, 255))
        cv.apply_selout(ox, oy, 32, 32)
        return

    if kind == 5:  # Armored Bunker Turret
        steel = (86, 96, 112, 255)
        cv.polygon([(cx - 11, cy + 12), (cx - 8, cy + 4), (cx + 8, cy + 4), (cx + 11, cy + 12)], darken_cool(steel, 0.25))
        cv.shaded_sphere(cx, cy + 2, 7.2, steel)
        cv.rect(cx - 4, cy + 1, 8, 2, (255, 58, 48, 255))
        cv.shaded_rect(cx + 4, cy, 12, 4, (56, 62, 72, 255), (150, 162, 180, 255), (26, 28, 34, 255))
        if frame == 3:
            cv.circle(cx + 16, cy + 2, 2.4, (255, 228, 95, 255))
        cv.apply_selout(ox, oy, 32, 32)
        return

    if kind == 1:  # Heavy Armored Juggernaut
        armor = (76, 84, 98, 255)
        cv.thick_limb(cx - 3, cy + 5, cx + lf[0], cy + 12, 2.4, darken_cool(armor, 0.3))
        cv.thick_limb(cx + 3, cy + 5, cx + rf[0], cy + 12, 2.4, armor)
        cv.polygon([(cx - 8, cy - 7 + bob), (cx + 8, cy - 7 + bob), (cx + 7, cy + 6 + bob), (cx - 7, cy + 6 + bob)], armor)
        cv.shaded_sphere(cx - 7, cy - 4 + bob, 3.2, (162, 44, 40, 255))  # red pauldron!
        cv.polygon([(cx - 4, cy - 13 + bob), (cx + 4, cy - 13 + bob), (cx + 5, cy - 6 + bob), (cx - 4, cy - 6 + bob)], darken_cool(armor, 0.14))
        cv.rect(cx, cy - 10 + bob, 5, 2, (255, 62, 46, 255))
        cv.shaded_rect(cx + 1, cy - 1 + bob, 14, 5, (50, 54, 64, 255), (144, 156, 172, 255), (22, 24, 30, 255))
        if frame == 3:
            cv.circle(cx + 15, cy + 1 + bob, 2.5, (255, 225, 95, 255))
        cv.apply_selout(ox, oy, 32, 32)
        return

    # Mook, Kamikaze, Sniper
    outfit = (132, 46, 46, 255) if kind == 0 else ((188, 56, 36, 255) if kind == 2 else (56, 80, 62, 255))
    pants = (58, 56, 64, 255)
    skin = (222, 174, 140, 255)
    helm = (68, 78, 58, 255) if kind == 0 else ((202, 36, 36, 255) if kind == 2 else (46, 66, 52, 255))

    cv.thick_limb(cx - 1, cy + 4, cx + lf[0], cy + lf[1] - 1, 1.8, darken_cool(pants, 0.25))
    cv.thick_limb(cx + 2, cy + 4, cx + rf[0], cy + rf[1] - 1, 1.9, pants)
    cv.polygon([(cx - 5, cy - 4 + bob), (cx + 5, cy - 4 + bob), (cx + 4, cy + 5 + bob), (cx - 4, cy + 5 + bob)], outfit)
    cv.polygon([(cx - 3, cy - 11 + bob), (cx + 4, cy - 11 + bob), (cx + 4, cy - 4 + bob), (cx - 3, cy - 5 + bob)], skin)
    cv.polygon([(cx - 5, cy - 11 + bob), (cx - 3, cy - 14 + bob), (cx + 4, cy - 14 + bob), (cx + 6, cy - 10 + bob)], helm)

    if kind == 2:
        cv.thick_limb(cx - 3, cy - 3 + bob, cx - 3, cy - 11 + bob, 1.3, skin)
        cv.thick_limb(cx + 3, cy - 3 + bob, cx + 3, cy - 11 + bob, 1.3, skin)
        bcol = (248, 48, 42, 255) if frame % 2 == 1 else (58, 54, 64, 255)
        cv.shaded_sphere(cx, cy - 14 + bob, 4.0, bcol)
        cv.set(cx + 1, cy - 18 + bob, (255, 236, 95, 255))
    elif kind == 3:
        cv.shaded_rect(cx + 1, cy - 2 + bob, 15, 2, (48, 52, 60, 255))
        cv.set(cx + 7, cy - 3 + bob, (255, 45, 45, 255))
    else:
        cv.shaded_rect(cx + 1, cy - 1 + bob, 12, 3, (56, 60, 68, 255))
        cv.rect(cx + 4, cy + 2 + bob, 2, 3, (128, 76, 42, 255))
        if frame == 3:
            cv.circle(cx + 14, cy + bob, 2.2, (255, 228, 100, 255))

    cv.apply_selout(ox, oy, 32, 32)


def bake_enemies():
    cv = PixelCanvas(32 * 4, 32 * 6)
    for kind in range(6):
        for frame in range(4):
            draw_enemy_frame(cv, frame * 32, kind * 32, kind, frame)
    cv.img.save(os.path.join(OUT_DIR, "enemies.png"))


# ============================================================================
# 3. ORGANIC HI-BIT AUTOTILED BIOME TILESETS (16x16 x 16 cols x 4 biomes)
# ============================================================================
def bake_tilesets():
    cv = PixelCanvas(16 * 16, 16 * 4)

    biome_pals = [
        dict(dirt=(118, 76, 48, 255), top=(70, 162, 58, 255), brick=(154, 92, 72, 255), steel=(92, 104, 118, 255)),
        dict(dirt=(110, 108, 110, 255), top=(222, 236, 248, 255), brick=(132, 118, 108, 255), steel=(98, 114, 130, 255)),
        dict(dirt=(80, 68, 74, 255), top=(114, 122, 138, 255), brick=(124, 78, 66, 255), steel=(82, 92, 108, 255)),
        dict(dirt=(92, 68, 74, 255), top=(180, 56, 48, 255), brick=(144, 62, 58, 255), steel=(88, 86, 98, 255)),
    ]

    for b in range(4):
        pal = biome_pals[b]
        by = b * 16
        dirt = pal["dirt"]
        dirt_hi = lighten_warm(dirt, 0.24)
        dirt_sh = darken_cool(dirt, 0.32)
        dirt_dk = darken_cool(dirt, 0.56)

        def fill_dirt(tx):
            ox = tx * 16
            rng = random.Random(1000 + b * 97 + tx * 31)
            cv.rect(ox, by, 16, 16, dirt)
            # Horizontal organic sedimentary soil bands + pebbles (NO diagonal stripes!)
            for y in range(16):
                band_col = dirt_sh if y in (4, 5, 11, 12) else dirt
                for x in range(16):
                    if rng.random() < 0.18:
                        cv.set(ox + x, by + y, dirt_sh if y % 2 == 0 else band_col)
            # Chunky shaded rocks & soil clods
            clods = [(2, 2, 4, 3), (9, 3, 4, 2), (5, 7, 5, 3), (1, 11, 4, 3), (10, 10, 4, 3)]
            for cx0, cy0, cw, ch in clods:
                cv.rect(ox + cx0, by + cy0, cw, ch, dirt_sh)
                cv.rect(ox + cx0, by + cy0, cw - 1, 1, dirt_hi)
                cv.rect(ox + cx0 + 1, by + cy0 + ch - 1, cw - 1, 1, dirt_dk)

        fill_dirt(0)

        # Col 1: Dirt Top-Exposed with hanging lush grass blades / snowdrifts / ash!
        fill_dirt(1)
        top = pal["top"]
        top_hi = lighten_warm(top, 0.32)
        top_sh = darken_cool(top, 0.36)
        hangs = [4, 5, 3, 4, 6, 4, 3, 5, 4, 3, 5, 6, 4, 3, 5, 4]
        for x in range(16):
            d = hangs[(x + b * 3) % 16]
            cv.set(16 + x, by, top_hi)
            cv.set(16 + x, by + 1, top_hi if x % 2 == 0 else top)
            for k in range(2, d):
                cv.set(16 + x, by + k, top if k < d - 1 else top_sh)
            cv.set(16 + x, by + d, dirt_dk)

        # Col 2, 3, 4: Exposed edges & overhang
        fill_dirt(2)
        cv.rect(2 * 16, by, 2, 16, dirt_hi)
        cv.rect(2 * 16, by, 1, 16, dirt_dk)
        fill_dirt(3)
        cv.rect(3 * 16 + 14, by, 2, 16, dirt_sh)
        cv.rect(3 * 16 + 15, by, 1, 16, dirt_dk)
        fill_dirt(4)
        cv.rect(4 * 16, by + 14, 16, 2, dirt_dk)
        for x in range(1, 16, 4):
            cv.rect(4 * 16 + x, by + 13, 2, 2, dirt_sh)

        # Col 5: Wood Planks
        ox = 5 * 16
        wood = (146, 96, 52, 255)
        cv.rect(ox, by, 16, 16, wood)
        for py in (0, 5, 11):
            cv.rect(ox, by + py, 16, 1, lighten_warm(wood, 0.25))
            cv.rect(ox, by + py + 4, 16, 1, darken_cool(wood, 0.45))
            cv.set(ox + 2, by + py + 2, (48, 36, 30, 255))
            cv.set(ox + 13, by + py + 2, (48, 36, 30, 255))

        # Col 6: Bridge Deck
        ox = 6 * 16
        br = (164, 112, 58, 255)
        cv.shaded_rect(ox, by, 16, 6, br)
        for x in (4, 8, 12):
            cv.rect(ox + x, by, 1, 6, darken_cool(br, 0.5))
        cv.rect(ox, by + 6, 16, 2, darken_cool(br, 0.65))
        cv.set(ox + 2, by + 2, (215, 220, 230, 255))
        cv.set(ox + 14, by + 2, (215, 220, 230, 255))

        # Col 7: Brick Masonry
        ox = 7 * 16
        brk = pal["brick"]
        mortar = darken_cool(brk, 0.62)
        cv.rect(ox, by, 16, 16, mortar)
        for ry, shift in ((0, 0), (5, 4), (10, 0)):
            for k in range(3):
                bx0 = k * 8 - shift
                for xx in range(max(0, bx0), min(16, bx0 + 7)):
                    for yy in range(ry, min(16, ry + 4)):
                        c = lighten_warm(brk, 0.22) if yy == ry else (darken_cool(brk, 0.28) if yy == ry + 3 else brk)
                        cv.set(ox + xx, by + yy, c)

        # Col 8: Riveted Steel
        ox = 8 * 16
        st = pal["steel"]
        cv.shaded_rect(ox, by, 16, 16, st, lighten_warm(st, 0.30), darken_cool(st, 0.45))
        cv.rect(ox + 1, by + 1, 14, 14, st)
        cv.line(ox + 2, by + 13, ox + 13, by + 2, lighten_warm(st, 0.16))
        for rx, ry in ((3, 3), (12, 3), (3, 12), (12, 12)):
            cv.set(ox + rx, by + ry, lighten_warm(st, 0.42))
            cv.set(ox + rx, by + ry + 1, darken_cool(st, 0.55))

        # Col 9: Ladder
        ox = 9 * 16
        rail = (176, 132, 72, 255)
        cv.shaded_rect(ox + 2, by, 3, 16, rail)
        cv.shaded_rect(ox + 11, by, 3, 16, rail)
        for ry in (2, 6, 10, 14):
            cv.rect(ox + 4, by + ry, 8, 2, lighten_warm(rail, 0.25))
            cv.rect(ox + 4, by + ry + 1, 8, 1, darken_cool(rail, 0.4))

        # Col 10: Hazard Spikes
        ox = 10 * 16
        for s in range(3):
            sx = ox + 1 + s * 5
            cv.line(sx + 2, by + 4, sx, by + 15, (140, 148, 162, 255))
            cv.line(sx + 2, by + 4, sx + 4, by + 15, (72, 78, 90, 255))
            cv.rect(sx + 1, by + 8, 3, 8, (112, 120, 134, 255))
            cv.set(sx + 2, by + 4, (245, 58, 52, 255))
            cv.set(sx + 2, by + 5, (235, 240, 250, 255))

        # Col 11 & 12: Cracks
        ox = 11 * 16
        cv.line(ox + 3, by + 2, ox + 8, by + 8, (22, 18, 24, 230))
        cv.line(ox + 8, by + 8, ox + 13, by + 6, (22, 18, 24, 230))
        ox = 12 * 16
        cv.line(ox + 2, by + 2, ox + 8, by + 8, (16, 12, 18, 245))
        cv.line(ox + 8, by + 8, ox + 14, by + 4, (16, 12, 18, 245))
        cv.line(ox + 8, by + 8, ox + 5, by + 14, (16, 12, 18, 245))
        cv.line(ox + 8, by + 8, ox + 13, by + 14, (16, 12, 18, 245))

        # Col 13..15: Blood drips
        b_hi, b_dk = (224, 34, 42, 235), (142, 14, 24, 240)
        ox = 13 * 16
        for x in range(16):
            drip = 2 + ((x * 5 + 3) % 4)
            cv.set(ox + x, by, b_hi)
            for d in range(1, drip):
                cv.set(ox + x, by + d, b_dk if d == drip - 1 else b_hi)
        ox = 14 * 16
        for y in range(2, 14):
            cv.set(ox, by + y, b_hi)
            if y % 3 == 0:
                cv.set(ox + 1, by + y, b_dk)
        ox = 15 * 16
        for y in range(2, 14):
            cv.set(ox + 15, by + y, b_hi)
            if y % 3 == 1:
                cv.set(ox + 14, by + y, b_dk)

    cv.img.save(os.path.join(OUT_DIR, "tilesets.png"))


# ============================================================================
# 4. PROPS & EXPLOSIONS (unchanged crisp quality)
# ============================================================================
def bake_props():
    cv = PixelCanvas(32 * 7, 32)
    ox = 0
    for x in range(10, 22):
        u = (x - 10) / 11.0
        col = (242, 72, 62, 255) if 0.15 < u < 0.4 else ((196, 36, 36, 255) if u < 0.75 else (118, 20, 28, 255))
        cv.rect(ox + x, 8, 1, 16, col)
    cv.rect(ox + 10, 13, 12, 5, (242, 198, 46, 255))
    cv.rect(ox + 18, 13, 4, 5, (182, 134, 24, 255))
    cv.rect(ox + 10, 9, 12, 1, (255, 165, 150, 255))
    cv.rect(ox + 10, 22, 12, 2, (88, 16, 22, 255))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 32
    for x in range(12, 20):
        u = (x - 12) / 7.0
        col = (108, 198, 255, 255) if u < 0.35 else ((48, 134, 224, 255) if u < 0.75 else (28, 72, 146, 255))
        cv.rect(ox + x, 9, 1, 15, col)
    cv.rect(ox + 13, 7, 6, 2, (232, 242, 252, 255))
    cv.rect(ox + 15, 5, 2, 2, (232, 192, 68, 255))
    cv.rect(ox + 12, 14, 8, 3, (235, 244, 255, 255))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 64
    cv.shaded_sphere(ox + 16, 16, 8.5, (124, 120, 116, 255))
    cv.line(ox + 13, 12, ox + 17, 16, (48, 46, 52, 255))
    cv.line(ox + 17, 16, ox + 21, 14, (48, 46, 52, 255))
    cv.line(ox + 17, 16, ox + 15, 21, (48, 46, 52, 255))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 96
    st = (146, 158, 174, 255)
    cv.shaded_rect(ox + 6, 5, 20, 3, st)
    cv.shaded_rect(ox + 6, 24, 20, 3, st)
    for bx in (7, 11, 15, 19, 23):
        cv.rect(ox + bx, 8, 2, 16, st)
        cv.rect(ox + bx + 1, 8, 1, 16, darken_cool(st, 0.45))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 128
    cv.shaded_rect(ox + 14, 3, 3, 27, (172, 182, 196, 255))
    cv.shaded_sphere(ox + 15, 3, 2.2, (246, 208, 68, 255))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 160
    cr = (162, 114, 62, 255)
    cv.shaded_rect(ox + 8, 8, 16, 16, cr)
    cv.rect(ox + 10, 10, 12, 12, darken_cool(cr, 0.18))
    cv.line(ox + 10, 10, ox + 21, 21, lighten_warm(cr, 0.22))
    cv.rect(ox + 14, 14, 4, 4, (246, 212, 74, 255))
    cv.apply_selout(ox, 0, 32, 32)

    ox = 192
    for x in range(10, 22):
        u = (x - 10) / 11.0
        col = (84, 92, 106, 255) if 0.15 < u < 0.4 else ((52, 56, 68, 255) if u < 0.75 else (30, 32, 42, 255))
        cv.rect(ox + x, 8, 1, 16, col)
    cv.rect(ox + 10, 14, 12, 4, (238, 134, 32, 255))
    cv.apply_selout(ox, 0, 32, 32)

    cv.img.save(os.path.join(OUT_DIR, "props.png"))


def bake_explosions():
    cv = PixelCanvas(48 * 6, 48)
    rng = random.Random(777)
    puffs = [
        (0, 0, 1.0), (-7, -5, 0.72), (8, -4, 0.68), (-5, 7, 0.66),
        (7, 6, 0.70), (0, -9, 0.62), (-10, 2, 0.56), (10, 1, 0.56),
    ]
    for f in range(6):
        ox = f * 48
        cx, cy = ox + 24, 24
        t = f / 5.0
        if f >= 2:
            for px, py, sc in puffs:
                dm = 0.65 + t * 0.95
                r = (11.5 * sc) * (1.15 - t * 0.35)
                col = (58, 52, 62, 255) if f < 5 else (68, 64, 74, 190)
                cv.shaded_sphere(cx + px * dm, cy + py * dm - t * 4, r, col, (98, 92, 102, col[3]), (32, 28, 38, col[3]))
        if f <= 4:
            for px, py, sc in puffs:
                dm = 0.25 + t * 0.85
                r = (10.5 * sc) * (1.2 - t * 0.55)
                if r < 2:
                    continue
                if f <= 1:
                    c, hi, sh = (255, 165, 38, 255), (255, 245, 150, 255), (220, 68, 28, 255)
                elif f == 2:
                    c, hi, sh = (248, 124, 28, 255), (255, 224, 92, 255), (178, 34, 26, 255)
                else:
                    c, hi, sh = (205, 58, 26, 255), (248, 148, 42, 255), (110, 22, 28, 255)
                cv.shaded_sphere(cx + px * dm, cy + py * dm, r, c, hi, sh)
        if f <= 2:
            r = 11.0 - f * 2.8
            cv.circle(cx, cy, r, (255, 242, 148, 255))
            cv.circle(cx - 1, cy - 1, r * 0.65, (255, 255, 242, 255))
        for _ in range(10):
            ang = rng.uniform(0, math.tau)
            dist = rng.uniform(6, 14 + f * 2.2)
            cv.set(cx + math.cos(ang) * dist, cy + math.sin(ang) * dist, (255, 225, 95, 255) if f < 4 else (210, 82, 32, 220))
        cv.apply_selout(ox, 0, 48, 48)
    cv.img.save(os.path.join(OUT_DIR, "explosions.png"))


# ============================================================================
# 5. METAL-SLUG-GRADE SCULPTED HI-BIT BOSSES, CHOPPER & CORE (256x256)
# ============================================================================
def bake_bosses():
    cv = PixelCanvas(256, 256)

    # --- 1) IRONCLAD TANK MK-IV (0,0 -> 96x56) ---
    hull = (82, 98, 66, 255)
    hull_dk = darken_cool(hull, 0.35)
    # Armored sloped track skirt & treads
    cv.polygon([(6, 36), (14, 30), (82, 30), (90, 36), (86, 51), (10, 51)], (42, 45, 52, 255))
    for wx in range(15, 83, 11):
        cv.shaded_sphere(wx, 42, 5.2, (82, 88, 98, 255))
        cv.circle(wx, 42, 2.1, (38, 42, 48, 255))
        cv.set(wx - 1, 40, (165, 175, 188, 255))
    # Sloped Armored Glacis Hull + Side Reactive Armor Plates
    cv.polygon([(6, 32), (20, 14), (78, 14), (88, 24), (88, 34), (8, 34)], hull)
    # Panel seams & armored skirts
    for px in (24, 42, 60, 74):
        cv.line(px, 16, px, 32, hull_dk)
        cv.set(px + 2, 17, lighten_warm(hull, 0.42))
        cv.set(px + 2, 30, hull_dk)
    # Exhaust pipes & grill at rear
    cv.shaded_rect(76, 17, 9, 10, (52, 56, 62, 255))
    for gy in (19, 21, 23, 25):
        cv.rect(78, gy, 5, 1, (26, 28, 32, 255))
    # Red star insignia + weathered scratches
    cv.shaded_rect(45, 20, 10, 9, (188, 38, 38, 255))
    cv.rect(48, 23, 4, 3, (246, 206, 68, 255))
    cv.apply_selout(0, 0, 96, 56)

    # Sloped Heavy Tank Turret (96,0 -> 48x24)
    cv.polygon([(114, 19), (118, 4), (138, 4), (142, 19)], lighten_warm(hull, 0.08))
    cv.shaded_rect(122, 1, 10, 3, darken_cool(hull, 0.2))  # cupola hatch
    cv.shaded_rect(98, 9, 20, 5, (62, 70, 58, 255), (140, 154, 134, 255), (28, 32, 28, 255))
    cv.shaded_rect(97, 8, 4, 7, (44, 48, 46, 255))  # heavy muzzle brake
    cv.apply_selout(96, 0, 48, 24)

    # Coax MG Turret (96,28 -> 24x16)
    cv.polygon([(105, 41), (108, 30), (117, 30), (118, 41)], (68, 76, 70, 255))
    cv.shaded_rect(97, 34, 10, 3, (46, 50, 58, 255))
    cv.apply_selout(96, 28, 24, 16)

    # --- 2) APOCALYPSE HIND GUNSHIP (0,64 -> 128x56) ---
    gun = (66, 74, 88, 255)
    # Swept Tail Boom + Stabilizer Fin + Red Star
    cv.polygon([(74, 80), (116, 78), (116, 86), (74, 92)], gun)
    cv.polygon([(110, 82), (116, 66), (124, 66), (120, 84)], darken_cool(gun, 0.12))
    cv.rect(116, 70, 4, 5, (224, 42, 42, 255))
    # Sculpted Hind Fuselage + Dual Turbine Intakes!
    cv.polygon([(10, 96), (22, 76), (44, 72), (78, 74), (84, 92), (70, 102), (24, 102)], gun)
    cv.polygon([(36, 72), (42, 66), (68, 66), (72, 74)], darken_cool(gun, 0.20))  # turbine housing
    cv.rect(38, 68, 4, 5, (24, 26, 34, 255))  # intake vent
    # Stub Weapon Wing
    cv.polygon([(40, 88), (68, 86), (66, 94), (42, 95)], darken_cool(gun, 0.28))
    # Menacing Multi-Pane Crimson Canopy Glass!
    cv.polygon([(9, 95), (22, 78), (36, 78), (36, 93)], (218, 42, 42, 255), (255, 138, 120, 255), (128, 18, 24, 255))
    cv.line(22, 78, 22, 94, (36, 34, 44, 255))  # canopy mullion bar
    cv.line(13, 91, 20, 82, (255, 225, 210, 255))  # glass glare!
    # Hazard stripe & side vents
    cv.rect(42, 82, 26, 3, (242, 192, 44, 255))
    for vx in range(44, 68, 4):
        cv.rect(vx, 77, 2, 3, (32, 36, 44, 255))
    cv.apply_selout(0, 64, 128, 56)

    # Minigun Pod (132,64 -> 28x20)
    cv.polygon([(139, 68), (156, 68), (158, 80), (141, 80)], (168, 48, 42, 255))
    cv.shaded_rect(133, 72, 9, 4, (54, 58, 68, 255))
    cv.apply_selout(132, 64, 28, 20)

    # Rocket Pod (132,88 -> 28x20)
    cv.polygon([(136, 91), (156, 91), (158, 104), (136, 104)], (152, 46, 42, 255))
    for rx in (139, 144, 149):
        cv.rect(rx, 94, 3, 3, (255, 215, 76, 255))
        cv.rect(rx, 99, 3, 3, (255, 215, 76, 255))
    cv.apply_selout(132, 88, 28, 20)

    # --- 3) OMEGA-MECH DREADNOUGHT RAID BOSS (0,128 -> 96x112) ---
    mech = (60, 70, 88, 255)
    mech_dk = darken_cool(mech, 0.34)
    # Articulated Hydraulic Reverse-Jointed Legs + Knee Guards!
    cv.polygon([(16, 186), (34, 186), (38, 210), (20, 210)], mech_dk)
    cv.polygon([(62, 186), (80, 186), (76, 210), (58, 210)], mech_dk)
    cv.polygon([(14, 206), (36, 206), (38, 228), (14, 228)], mech)
    cv.polygon([(60, 206), (82, 206), (82, 228), (58, 228)], mech)
    # Silver hydraulic piston rods
    cv.rect(24, 192, 3, 14, (175, 188, 205, 255))
    cv.rect(69, 192, 3, 14, (175, 188, 205, 255))
    # Armored Clawed Feet
    cv.polygon([(8, 236), (14, 226), (38, 226), (42, 236)], (44, 48, 58, 255))
    cv.polygon([(54, 236), (58, 226), (82, 226), (88, 236)], (44, 48, 58, 255))
    # Pelvis & Sculpted V-Shaped Armored Chest Chassis!
    cv.polygon([(24, 180), (72, 180), (66, 194), (30, 194)], (48, 54, 68, 255))
    cv.polygon([(10, 146), (22, 140), (74, 140), (86, 146), (76, 184), (20, 184)], mech)
    # Diagonal shoulder armor bevels & vents
    cv.polygon([(12, 146), (26, 142), (24, 162), (14, 160)], (142, 46, 44, 255))
    cv.polygon([(70, 142), (84, 146), (82, 160), (72, 162)], (142, 46, 44, 255))
    for sx in range(22, 74, 8):
        cv.rect(sx, 176, 4, 5, (242, 198, 44, 255))
    # Armored Head Dome + Glowing Crimson Cyclops Scanner!
    cv.polygon([(28, 142), (34, 130), (62, 130), (68, 142)], lighten_warm(mech, 0.10))
    cv.rect(34, 134, 28, 5, (255, 42, 52, 255))
    cv.rect(40, 135, 14, 2, (255, 225, 200, 255))
    cv.apply_selout(0, 128, 96, 112)

    # Omega-Mech Destructible Modules
    cv.polygon([(106, 130), (134, 130), (134, 154), (106, 152)], (178, 52, 44, 255))
    for rx in (110, 118, 126):
        cv.rect(rx, 135, 4, 4, (255, 218, 76, 255))
        cv.rect(rx, 143, 4, 4, (255, 218, 76, 255))
    cv.apply_selout(104, 128, 32, 28)

    cv.polygon([(106, 162), (134, 162), (134, 184), (106, 182)], (74, 84, 102, 255))
    cv.shaded_rect(105, 170, 16, 7, (44, 48, 58, 255))
    cv.apply_selout(104, 160, 32, 28)

    cv.shaded_sphere(118, 206, 11.5, (48, 208, 250, 255), (225, 252, 255, 255), (22, 94, 164, 255))
    cv.circle(118, 206, 5.5, (245, 255, 255, 255))
    cv.apply_selout(104, 192, 28, 28)

    # --- 4) EVACUATION FREEDOM HUEY CHOPPER (152,128 -> 96x48) ---
    ch = (70, 110, 74, 255)
    cv.polygon([(204, 143), (242, 141), (242, 147), (204, 151)], ch)
    cv.polygon([(236, 144), (240, 132), (246, 132), (244, 146)], darken_cool(ch, 0.14))
    cv.polygon([(156, 152), (166, 138), (206, 138), (212, 152), (204, 160), (162, 160)], ch)
    cv.polygon([(158, 152), (168, 140), (180, 140), (180, 152)], (110, 220, 250, 255), (235, 252, 255, 255), (42, 116, 168, 255))
    # Freedom Stripe!
    cv.rect(182, 146, 26, 3, (234, 46, 46, 255))
    cv.rect(182, 149, 26, 3, (248, 248, 252, 255))
    cv.rect(182, 152, 26, 3, (46, 108, 226, 255))
    # Landing Skids
    cv.rect(164, 164, 42, 3, (52, 58, 66, 255))
    cv.rect(172, 160, 3, 5, (52, 58, 66, 255))
    cv.rect(196, 160, 3, 5, (52, 58, 66, 255))
    cv.apply_selout(152, 128, 96, 48)

    # --- 5) MISSION REACTOR CORE (152,184 -> 40x48) ---
    cv.polygon([(156, 228), (160, 188), (184, 188), (188, 228)], (64, 74, 90, 255))
    cv.shaded_sphere(172, 208, 9.5, (250, 68, 44, 255), (255, 236, 138, 255), (146, 24, 28, 255))
    cv.circle(172, 208, 4.2, (255, 252, 215, 255))
    cv.apply_selout(152, 184, 40, 48)

    cv.img.save(os.path.join(OUT_DIR, "bosses.png"))


if __name__ == "__main__":
    bake_bros()
    bake_enemies()
    bake_tilesets()
    bake_props()
    bake_explosions()
    bake_bosses()
    print("[HIBIT v2] Baked polished Metal-Slug/Huntdown Hi-Bit sheets into", OUT_DIR)
