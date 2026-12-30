#!/usr/bin/env python3
"""
BROCALYPSE NOW — 2K Modern Hi-Bit 32-Bit Pixel Art Sprite Baker (v2 Seamless Anatomy)
Style #8: Huntdown / Blazing Chrome / Metal Slug (matched directly to bro_style_08 reference)

Outputs crisp high-detail Hi-Bit pixel art atlases for 2K (2560x1440) Fullscreen:
  - assets/sprites/bros_2k.png        : 6 Bros x 22 anim frames @ 144x144 (3168x864)
  - assets/sprites/enemies_2k.png     : 6 Enemies x 12 anim frames @ 144x144 (1728x864)
  - assets/sprites/tilesets_2k.png    : 4 Biomes x 16 autotiles @ 64x64 (1024x256)
  - assets/sprites/props_2k.png       : 7 Props @ 96x96 (672x96)
  - assets/sprites/explosions_2k.png  : 10 Volumetric pixel explosion frames @ 160x160 (1600x160)
  - assets/sprites/bosses_2k.png      : Metal-Slug-scale 2K bosses & evac chopper (1024x1024)
  - assets/sprites/rambro_ref.png     : Clean transparent cutout of Style #8 reference (512x512)
"""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
REF_PATH = os.path.join(os.path.dirname(__file__), "..", "assets", "reference", "bro_style_08.jpg")
os.makedirs(OUT_DIR, exist_ok=True)

INK = (16, 17, 22, 255)
CLEAR = (0, 0, 0, 0)

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)

def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)

def lerp_rgb(a, b, t):
    return (
        int(a[0] + (b[0] - a[0]) * t),
        int(a[1] + (b[1] - a[1]) * t),
        int(a[2] + (b[2] - a[2]) * t),
    )

def make_ramp(dark, mid, lit, hi=None):
    if hi is None:
        hi = lerp_rgb(lit, (255, 250, 238), 0.36)
    deep = lerp_rgb(dark, (16, 15, 24), 0.45)
    return (deep, dark, mid, lit, hi)

# Exact Style #8 color ramps matched to bro_style_08_1798531995475.jpg
RAMP_SKIN     = make_ramp((144, 78, 52),  (212, 138, 92),  (242, 184, 134), (255, 220, 182))
RAMP_SKIN_TAN = make_ramp((122, 66, 46),  (192, 122, 82),  (226, 164, 118), (246, 204, 162))
RAMP_HAIR_BRN = make_ramp((32, 22, 22),   (64, 44, 38),    (98, 70, 56),    (132, 98, 76))
RAMP_HAIR_BLK = make_ramp((18, 20, 28),   (36, 40, 52),    (62, 68, 84),    (96, 106, 128))
RAMP_HAIR_BLD = make_ramp((124, 84, 24),  (198, 148, 42),  (242, 202, 74),  (255, 238, 148))
RAMP_RED      = make_ramp((96, 14, 16),   (174, 28, 26),   (228, 48, 38),   (255, 118, 82))
RAMP_CRIMSON  = make_ramp((78, 12, 18),   (142, 22, 28),   (196, 38, 38),   (242, 86, 68))
RAMP_OLIVE    = make_ramp((44, 46, 32),   (78, 80, 54),    (114, 114, 78),  (148, 146, 104))
RAMP_CAMO     = make_ramp((34, 48, 36),   (60, 82, 56),    (92, 118, 80),   (126, 152, 108))
RAMP_YELLOW   = make_ramp((132, 86, 14),  (204, 154, 22),  (246, 206, 38),  (255, 242, 132))
RAMP_BLUE     = make_ramp((32, 48, 84),   (58, 92, 148),   (94, 136, 196),  (148, 188, 236))
RAMP_DENIM    = make_ramp((38, 56, 82),   (68, 104, 144),  (108, 148, 186), (154, 192, 224))
RAMP_SLATE    = make_ramp((26, 32, 42),   (50, 62, 76),    (82, 98, 116),   (124, 142, 162))
RAMP_ORANGE   = make_ramp((138, 52, 14),  (212, 98, 26),   (248, 152, 44),  (255, 208, 112))
RAMP_CYAN     = make_ramp((24, 96, 128),  (48, 178, 218),  (112, 232, 255), (218, 252, 255))
RAMP_BOOT     = make_ramp((18, 19, 22),   (40, 42, 48),    (70, 72, 78),    (108, 110, 118))
RAMP_BRASS    = make_ramp((104, 64, 18),  (182, 126, 34),  (238, 192, 68),  (255, 240, 156))
RAMP_STEEL    = make_ramp((26, 28, 34),   (58, 64, 74),    (102, 112, 126), (168, 180, 198))
RAMP_STEEL_LT = make_ramp((64, 72, 84),   (118, 130, 148), (186, 200, 218), (242, 248, 255))
RAMP_WOOD     = make_ramp((64, 34, 18),   (118, 66, 34),   (166, 102, 54),  (208, 146, 86))
RAMP_GOLD_LT  = make_ramp((180, 72, 18),  (242, 142, 28),  (255, 214, 62),  (255, 252, 204))
RAMP_SMOKE    = make_ramp((24, 22, 30),   (52, 48, 60),    (88, 84, 98),    (138, 134, 148))
RAMP_STONE    = make_ramp((44, 46, 54),   (78, 82, 92),    (118, 124, 136), (164, 170, 184))
RAMP_BLOOD    = make_ramp((68, 6, 12),    (138, 12, 18),   (198, 22, 26),   (242, 62, 56))
RAMP_FUR      = make_ramp((42, 28, 20),   (82, 54, 38),    (124, 84, 58),   (162, 118, 86))


class HiBitCanvas:
    """2.5D Normal-Mapped Hi-Bit Pixel Canvas with seamless limb-layer compositing!"""

    def __init__(self, w, h):
        self.w = w
        self.h = h
        self.im = Image.new("RGBA", (w, h), CLEAR)
        self.px = self.im.load()

    def sample_ramp(self, ramp, shade, x, y):
        s = clamp(shade, 0.0, 0.999) * 4.0
        idx = int(s)
        frac = s - idx
        thresh = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
        if frac > thresh and idx < 4:
            idx += 1
        c = ramp[idx]
        return (c[0], c[1], c[2], 255)

    def set_px(self, x, y, col):
        xi, yi = int(x), int(y)
        if 0 <= xi < self.w and 0 <= yi < self.h:
            self.px[xi, yi] = col

    def draw_capsule(self, x0, y0, x1, y1, r0, r1, ramp, outline=True, light_bias=0.0):
        dx = x1 - x0
        dy = y1 - y0
        seg_len2 = dx * dx + dy * dy
        lx, ly = -0.58, -0.81

        rmax = max(r0, r1) + 2
        minx = max(0, int(min(x0, x1) - rmax))
        maxx = min(self.w - 1, int(max(x0, x1) + rmax))
        miny = max(0, int(min(y0, y1) - rmax))
        maxy = min(self.h - 1, int(max(y0, y1) + rmax))

        fill_pts = []
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                t = clamp(((x - x0) * dx + (y - y0) * dy) / seg_len2, 0.0, 1.0) if seg_len2 > 1e-6 else 0.0
                cx = x0 + dx * t
                cy = y0 + dy * t
                r = r0 + (r1 - r0) * t
                vx = x - cx
                vy = y - cy
                d2 = vx * vx + vy * vy
                if d2 <= r * r:
                    inv_r = 1.0 / max(r, 0.5)
                    snx = vx * inv_r
                    sny = vy * inv_r
                    snz = math.sqrt(max(0.0, 1.0 - min(1.0, d2 * inv_r * inv_r)))
                    ndotl = snx * lx + sny * ly + snz * 0.55
                    shade = clamp(0.32 + ndotl * 0.62 + light_bias, 0.04, 0.99)
                    fill_pts.append((x, y, self.sample_ramp(ramp, shade, x, y)))

        if outline and fill_pts:
            filled_set = {(x, y) for x, y, _ in fill_pts}
            for x, y, _ in fill_pts:
                for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < self.w and 0 <= ny < self.h and (nx, ny) not in filled_set:
                        self.px[nx, ny] = INK

        for x, y, col in fill_pts:
            self.px[x, y] = col

    def draw_shaded_poly(self, pts, ramp, outline=True, light_bias=0.0, vertical_grad=0.55):
        if len(pts) < 3:
            return
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        minx = max(0, int(min(xs)) - 1)
        maxx = min(self.w - 1, int(max(xs)) + 1)
        miny = max(0, int(min(ys)) - 1)
        maxy = min(self.h - 1, int(max(ys)) + 1)
        bw = max(1.0, max(xs) - min(xs))
        bh = max(1.0, max(ys) - min(ys))

        mask = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(mask).polygon(pts, fill=255)
        mpx = mask.load()

        filled = []
        for y in range(miny, maxy + 1):
            for x in range(minx, maxx + 1):
                if mpx[x, y] > 127:
                    u = (x - min(xs)) / bw
                    v = (y - min(ys)) / bh
                    shade = (1.0 - v) * vertical_grad + (1.0 - abs(u - 0.35)) * (1.0 - vertical_grad)
                    shade = clamp(shade * 0.88 + 0.08 + light_bias, 0.03, 0.99)
                    filled.append((x, y, self.sample_ramp(ramp, shade, x, y)))

        if outline:
            for x, y, _ in filled:
                for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < self.w and 0 <= ny < self.h and mpx[nx, ny] <= 127:
                        self.px[nx, ny] = INK

        for x, y, col in filled:
            self.px[x, y] = col

    def draw_shaded_rect(self, x0, y0, x1, y1, ramp, outline=True, light_bias=0.0):
        self.draw_shaded_poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], ramp, outline, light_bias)

    def draw_line_thick(self, x0, y0, x1, y1, col, thickness=1):
        ImageDraw.Draw(self.im).line([(x0, y0), (x1, y1)], fill=col, width=thickness)

    def add_silhouette_outline(self, col=INK):
        src = self.im.copy()
        spx = src.load()
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                if spx[x, y][3] == 0:
                    if (spx[x-1, y][3] > 200 or spx[x+1, y][3] > 200 or
                        spx[x, y-1][3] > 200 or spx[x, y+1][3] > 200):
                        self.px[x, y] = col

    def composite_layer(self, sub_canvas, outline=True):
        """Stroke a single unified 1px outline around a multi-segment limb/body part so there are ZERO sausage seams!"""
        if outline:
            sub_canvas.add_silhouette_outline(INK)
        self.im.alpha_composite(sub_canvas.im)
        self.px = self.im.load()


def draw_crescent_slash(c, cx, cy, r_outer, r_inner, a_start, a_end, core_col, glow_col):
    """Draw a razor-sharp curved Hi-Bit crescent energy slash wave (like Metal Slug / Zero / Huntdown!)."""
    steps = 18
    outer_pts = []
    inner_pts = []
    for i in range(steps + 1):
        t = i / steps
        ang = a_start + (a_end - a_start) * t
        # Taper thickness cleanly to sharp razor tips at start & end
        taper = math.sin(t * math.pi)
        ro = r_outer
        ri = r_outer - (r_outer - r_inner) * taper
        outer_pts.append((cx + math.cos(ang) * ro, cy + math.sin(ang) * ro))
        inner_pts.append((cx + math.cos(ang) * ri, cy + math.sin(ang) * ri))
    poly_glow = outer_pts + list(reversed(inner_pts))
    d = ImageDraw.Draw(c.im)
    d.polygon(poly_glow, fill=glow_col)

    # Inner white-hot cutting edge!
    core_in = []
    for i in range(steps + 1):
        t = i / steps
        ang = a_start + (a_end - a_start) * t
        taper = math.sin(t * math.pi)
        ri = r_outer - (r_outer - r_inner) * taper * 0.45
        core_in.append((cx + math.cos(ang) * ri, cy + math.sin(ang) * ri))
    d.polygon(outer_pts + list(reversed(core_in)), fill=core_col)
    c.px = c.im.load()


# ---------------------------------------------------------------------------
# Extract Clean Transparent Cutout of the User's Style #8 Reference Image!
# ---------------------------------------------------------------------------
def bake_reference_cutout():
    if not os.path.exists(REF_PATH):
        return
    im = Image.open(REF_PATH).convert("RGBA")
    w, h = im.size
    px = im.load()
    bg = px[8, 8][:3]
    visited = bytearray(w * h)
    stack = []
    for x in range(w):
        stack.append((x, 0)); stack.append((x, h - 1))
    for y in range(h):
        stack.append((0, y)); stack.append((w - 1, y))
    while stack:
        cx, cy = stack.pop()
        idx = cy * w + cx
        if visited[idx]: continue
        visited[idx] = 1
        r, g, b, _ = px[cx, cy]
        if abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2]) <= 34:
            px[cx, cy] = (0, 0, 0, 0)
            if cx > 0:     stack.append((cx - 1, cy))
            if cx < w - 1: stack.append((cx + 1, cy))
            if cy > 0:     stack.append((cx, cy - 1))
            if cy < h - 1: stack.append((cx, cy + 1))

    bbox = im.getbbox()
    if bbox:
        cropped = im.crop(bbox)
        cw, ch = cropped.size
        scale = min(490.0 / cw, 490.0 / ch)
        nw, nh = int(cw * scale), int(ch * scale)
        resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
        out = Image.new("RGBA", (512, 512), CLEAR)
        out.paste(resized, ((512 - nw) // 2, 512 - nh - 8), resized)
        out.save(os.path.join(OUT_DIR, "rambro_ref.png"))


# ---------------------------------------------------------------------------
# 6 BRO DEFINITIONS — 144x144 Seamless Anatomical Hi-Bit (22 Anim Frames!)
# ---------------------------------------------------------------------------
BRO_CONFIGS = [
    {"name": "rambro",    "skin": RAMP_SKIN,     "hair": RAMP_HAIR_BRN, "bandana": RAMP_RED,      "vest": RAMP_OLIVE, "pants": RAMP_OLIVE, "boots": RAMP_BOOT, "bare_arms": True,  "open_vest": True,  "ammo_belt": True,  "shades": True,  "weapon": "m60"},
    {"name": "commando",  "skin": RAMP_SKIN_TAN, "hair": RAMP_HAIR_BRN, "bandana": RAMP_YELLOW,   "vest": RAMP_CAMO,  "pants": RAMP_CAMO,  "boots": RAMP_BOOT, "bare_arms": True,  "open_vest": True,  "ammo_belt": False, "shades": True,  "weapon": "bazooka"},
    {"name": "brode",     "skin": RAMP_SKIN,     "hair": RAMP_HAIR_BLD, "bandana": RAMP_HAIR_BLK, "vest": RAMP_YELLOW,"pants": RAMP_YELLOW,"boots": RAMP_BOOT, "bare_arms": False, "open_vest": False, "ammo_belt": False, "shades": False, "weapon": "katana"},
    {"name": "macbrover", "skin": RAMP_SKIN,     "hair": RAMP_HAIR_BLD, "bandana": RAMP_ORANGE,   "vest": RAMP_BLUE,  "pants": RAMP_DENIM, "boots": RAMP_WOOD, "bare_arms": False, "open_vest": False, "ammo_belt": False, "shades": False, "weapon": "dynamite"},
    {"name": "ash",       "skin": RAMP_SKIN,     "hair": RAMP_HAIR_BRN, "bandana": RAMP_RED,      "vest": RAMP_DENIM, "pants": RAMP_SLATE, "boots": RAMP_BOOT, "bare_arms": True,  "open_vest": False, "ammo_belt": False, "shades": False, "weapon": "shotgun"},
    {"name": "snibro",    "skin": RAMP_SKIN_TAN, "hair": RAMP_HAIR_BLK, "bandana": RAMP_CYAN,     "vest": RAMP_SLATE, "pants": RAMP_SLATE, "boots": RAMP_BOOT, "bare_arms": False, "open_vest": False, "ammo_belt": False, "shades": True,  "visor_glow": True, "weapon": "sniper"},
]


def get_bro_pose_144(frame):
    """Heroic adult 7-head proportions inside 144x144 (feet at y=132, center hip_x=50 so guns never clip!)."""
    p = {
        "hip_x": 50.0, "hip_y": 84.0,
        "torso_lean": 3.0, "head_bob": 0.0,
        "bl_knee": (34.0, 108.0), "bl_foot": (25.0, 130.0),
        "fl_knee": (66.0, 107.0), "fl_foot": (64.0, 131.0),
        "ba_elbow": (34.0, 66.0), "ba_hand": (46.0, 72.0),
        "fa_elbow": (64.0, 64.0), "fa_hand": (75.0, 71.0),
        "weapon_dx": 0.0, "weapon_dy": 0.0, "weapon_ang": 0.0,
        "bandana_lift": 0.0, "bandana_wave": 0.0,
        "muzzle": 0, "melee": 0, "special": False, "taunt": False, "shades_glint": False,
    }
    if frame == 1:
        p["hip_y"] = 83.0; p["head_bob"] = -1.2; p["weapon_dy"] = -1.5; p["bandana_wave"] = 2.0
    elif frame == 2:
        p["hip_y"] = 82.4; p["head_bob"] = -1.8; p["weapon_dy"] = -2.0; p["bandana_wave"] = 3.5; p["shades_glint"] = True
    elif frame == 3:
        p["hip_y"] = 84.2; p["head_bob"] = 0.4; p["weapon_dy"] = 0.8; p["bandana_wave"] = 1.0
    # 6-Frame Metal Slug Combat Run (4..9)
    elif frame == 4:
        p["hip_y"] = 85.0; p["torso_lean"] = 9.0; p["weapon_dx"] = 3.0; p["weapon_dy"] = 1.0
        p["fl_knee"] = (70.0, 104.0); p["fl_foot"] = (84.0, 128.0)
        p["bl_knee"] = (36.0, 107.0); p["bl_foot"] = (17.0, 121.0)
        p["bandana_lift"] = -4.0; p["bandana_wave"] = 4.0
    elif frame == 5:
        p["hip_y"] = 88.5; p["torso_lean"] = 10.5; p["weapon_dx"] = 4.0; p["weapon_dy"] = 3.5
        p["fl_knee"] = (66.0, 109.0); p["fl_foot"] = (65.0, 131.0)
        p["bl_knee"] = (40.0, 110.0); p["bl_foot"] = (24.0, 115.0)
        p["bandana_lift"] = -2.0; p["bandana_wave"] = 2.0
    elif frame == 6:
        p["hip_y"] = 79.5; p["torso_lean"] = 8.0; p["weapon_dx"] = 2.0; p["weapon_dy"] = -2.0
        p["fl_knee"] = (54.0, 104.0); p["fl_foot"] = (48.0, 130.0)
        p["bl_knee"] = (63.0, 101.0); p["bl_foot"] = (50.0, 117.0)
        p["bandana_lift"] = -6.0; p["bandana_wave"] = -2.0
    elif frame == 7:
        p["hip_y"] = 84.5; p["torso_lean"] = 9.5; p["weapon_dx"] = 3.5; p["weapon_dy"] = 1.0
        p["bl_knee"] = (71.0, 104.0); p["bl_foot"] = (85.0, 128.0)
        p["fl_knee"] = (35.0, 107.0); p["fl_foot"] = (16.0, 120.0)
        p["bandana_lift"] = -5.0; p["bandana_wave"] = 3.0
    elif frame == 8:
        p["hip_y"] = 88.0; p["torso_lean"] = 10.0; p["weapon_dx"] = 4.0; p["weapon_dy"] = 3.0
        p["bl_knee"] = (63.0, 109.0); p["bl_foot"] = (63.0, 131.0)
        p["fl_knee"] = (41.0, 109.0); p["fl_foot"] = (25.0, 114.0)
        p["bandana_lift"] = -3.0; p["bandana_wave"] = 1.0
    elif frame == 9:
        p["hip_y"] = 79.0; p["torso_lean"] = 8.5; p["weapon_dx"] = 2.5; p["weapon_dy"] = -2.5
        p["bl_knee"] = (52.0, 103.0); p["bl_foot"] = (45.0, 130.0)
        p["fl_knee"] = (65.0, 100.0); p["fl_foot"] = (54.0, 115.0)
        p["bandana_lift"] = -7.0; p["bandana_wave"] = -3.0
    # Airborne Jump / Apex / Fall (10..12)
    elif frame == 10:
        p["hip_y"] = 76.0; p["torso_lean"] = 7.0; p["weapon_dy"] = -4.0; p["weapon_ang"] = -0.08
        p["fl_knee"] = (70.0, 92.0); p["fl_foot"] = (61.0, 110.0)
        p["bl_knee"] = (38.0, 99.0); p["bl_foot"] = (30.0, 120.0); p["bandana_lift"] = 6.0
    elif frame == 11:
        p["hip_y"] = 74.0; p["torso_lean"] = 4.0; p["weapon_dy"] = -3.0
        p["fl_knee"] = (72.0, 89.0); p["fl_foot"] = (62.0, 105.0)
        p["bl_knee"] = (36.0, 92.0); p["bl_foot"] = (26.0, 109.0); p["bandana_lift"] = 2.0
    elif frame == 12:
        p["hip_y"] = 77.0; p["torso_lean"] = -2.0; p["weapon_dy"] = -1.0; p["weapon_ang"] = 0.08
        p["fl_knee"] = (65.0, 103.0); p["fl_foot"] = (69.0, 125.0)
        p["bl_knee"] = (40.0, 105.0); p["bl_foot"] = (34.0, 127.0); p["bandana_lift"] = -15.0; p["bandana_wave"] = -6.0
    # Wall Slide / Ladder Climb (13..14)
    elif frame == 13:
        p["hip_x"] = 54.0; p["hip_y"] = 81.0; p["torso_lean"] = -2.0
        p["fl_knee"] = (69.0, 96.0); p["fl_foot"] = (65.0, 116.0)
        p["bl_knee"] = (42.0, 103.0); p["bl_foot"] = (40.0, 125.0)
        p["fa_elbow"] = (70.0, 46.0); p["fa_hand"] = (75.0, 32.0)
        p["ba_elbow"] = (38.0, 66.0); p["ba_hand"] = (50.0, 72.0)
        p["weapon_dx"] = -8.0; p["weapon_dy"] = 4.0; p["weapon_ang"] = 0.35; p["bandana_lift"] = -10.0
    elif frame == 14:
        p["hip_x"] = 54.0; p["hip_y"] = 79.0; p["torso_lean"] = 1.0
        p["fl_knee"] = (67.0, 103.0); p["fl_foot"] = (65.0, 126.0)
        p["bl_knee"] = (44.0, 94.0); p["bl_foot"] = (42.0, 112.0)
        p["ba_elbow"] = (36.0, 46.0); p["ba_hand"] = (42.0, 32.0)
        p["fa_elbow"] = (68.0, 66.0); p["fa_hand"] = (70.0, 76.0)
        p["weapon_dx"] = -8.0; p["weapon_dy"] = 6.0; p["weapon_ang"] = 0.35; p["bandana_lift"] = -8.0
    # Heavy Fire & Recoil (15..16)
    elif frame == 15:
        p["hip_x"] = 48.0; p["hip_y"] = 85.0; p["torso_lean"] = 5.0
        p["fl_knee"] = (69.0, 107.0); p["fl_foot"] = (71.0, 131.0)
        p["bl_knee"] = (32.0, 109.0); p["bl_foot"] = (20.0, 130.0)
        p["weapon_dx"] = 2.0; p["weapon_dy"] = -1.0; p["muzzle"] = 1; p["bandana_wave"] = 5.0
    elif frame == 16:
        p["hip_x"] = 45.0; p["hip_y"] = 84.0; p["torso_lean"] = -4.0
        p["fl_knee"] = (65.0, 107.0); p["fl_foot"] = (69.0, 131.0)
        p["bl_knee"] = (31.0, 108.0); p["bl_foot"] = (19.0, 130.0)
        p["weapon_dx"] = -4.0; p["weapon_dy"] = -3.0; p["weapon_ang"] = -0.10
        p["muzzle"] = 2; p["bandana_lift"] = -4.0; p["bandana_wave"] = 7.0
    # Brutal Melee Windup & Explosive Strike (17..18)
    elif frame == 17:
        p["hip_x"] = 44.0; p["hip_y"] = 86.0; p["torso_lean"] = -7.0
        p["fl_knee"] = (62.0, 108.0); p["fl_foot"] = (64.0, 131.0)
        p["bl_knee"] = (30.0, 109.0); p["bl_foot"] = (20.0, 130.0)
        p["ba_elbow"] = (24.0, 56.0); p["ba_hand"] = (18.0, 44.0)
        p["fa_elbow"] = (60.0, 66.0); p["fa_hand"] = (70.0, 62.0)
        p["melee"] = 1; p["bandana_wave"] = -4.0
    elif frame == 18:
        p["hip_x"] = 56.0; p["hip_y"] = 85.0; p["torso_lean"] = 14.0
        p["fl_knee"] = (76.0, 106.0); p["fl_foot"] = (82.0, 131.0)
        p["bl_knee"] = (36.0, 110.0); p["bl_foot"] = (20.0, 130.0)
        p["ba_elbow"] = (68.0, 56.0); p["ba_hand"] = (89.0, 58.0)
        p["fa_elbow"] = (44.0, 68.0); p["fa_hand"] = (38.0, 78.0)
        p["melee"] = 2; p["bandana_lift"] = -6.0; p["bandana_wave"] = 8.0
    # Special Attack / Throw / Dash (19)
    elif frame == 19:
        p["hip_x"] = 54.0; p["hip_y"] = 84.0; p["torso_lean"] = 11.0
        p["fl_knee"] = (72.0, 106.0); p["fl_foot"] = (78.0, 131.0)
        p["bl_knee"] = (34.0, 109.0); p["bl_foot"] = (19.0, 130.0)
        p["ba_elbow"] = (68.0, 48.0); p["ba_hand"] = (86.0, 40.0)
        p["special"] = True; p["bandana_lift"] = -5.0; p["bandana_wave"] = 7.0
    # Crouch / Tactical Kneel (20)
    elif frame == 20:
        p["hip_x"] = 48.0; p["hip_y"] = 100.0; p["torso_lean"] = 6.0
        p["fl_knee"] = (70.0, 109.0); p["fl_foot"] = (68.0, 131.0)
        p["bl_knee"] = (38.0, 123.0); p["bl_foot"] = (22.0, 131.0)
        p["weapon_dy"] = 15.0; p["weapon_dx"] = 4.0
    # Victory / 80s Action Taunt Flex (21)
    elif frame == 21:
        p["hip_x"] = 50.0; p["hip_y"] = 83.0; p["torso_lean"] = -2.0
        p["fl_knee"] = (68.0, 107.0); p["fl_foot"] = (72.0, 131.0)
        p["bl_knee"] = (32.0, 107.0); p["bl_foot"] = (24.0, 131.0)
        p["ba_elbow"] = (28.0, 52.0); p["ba_hand"] = (20.0, 32.0)
        p["fa_elbow"] = (72.0, 50.0); p["fa_hand"] = (78.0, 28.0)
        p["taunt"] = True; p["shades_glint"] = True; p["bandana_lift"] = -6.0; p["bandana_wave"] = 6.0
    return p


def draw_seamless_leg(c, hip, knee, foot, pants_ramp, boot_ramp, light_bias=0.0, cargo_pocket=False, stripe=False):
    """Draw a seamless anatomical leg (thigh + knee + shin + laced boot) with ZERO internal joint ring seams!"""
    sub = HiBitCanvas(c.w, c.h)
    hx, hy = hip; kx, ky = knee; fx, fy = foot
    # Thigh & shin drawn outline=False so they blend into one sculpted leg!
    sub.draw_capsule(hx, hy, kx, ky, 8.8, 7.2, pants_ramp, outline=False, light_bias=light_bias)
    sub.draw_capsule(kx, ky, fx, fy - 7, 7.0, 5.5, pants_ramp, outline=False, light_bias=light_bias)
    # Subtle knee crease & fabric fold
    sub.draw_line_thick(kx - 4, ky, kx + 4, ky - 2, (pants_ramp[0][0], pants_ramp[0][1], pants_ramp[0][2], 220), 1)
    if stripe:
        sub.draw_line_thick(hx - 2, hy, kx - 2, ky, (24, 26, 34, 255), 3)
        sub.draw_line_thick(kx - 2, ky, fx - 2, fy - 7, (24, 26, 34, 255), 3)
    if cargo_pocket:
        pkx, pky = (hx + kx) * 0.5 - 3, (hy + ky) * 0.5
        sub.draw_shaded_rect(pkx - 3, pky - 4, pkx + 4, pky + 4, pants_ramp, outline=True, light_bias=light_bias + 0.08)

    # Heavy laced combat boot merged smoothly over lower calf
    mx, my = kx * 0.35 + fx * 0.65, ky * 0.35 + fy * 0.65
    sub.draw_capsule(mx, my, fx, fy - 2, 5.4, 5.2, boot_ramp, outline=False, light_bias=light_bias)
    sub.draw_shaded_poly([
        (fx - 5, fy - 4), (fx + 5, fy - 3), (fx + 12, fy + 1), (fx + 12, fy + 4), (fx - 6, fy + 4)
    ], boot_ramp, outline=False, light_bias=light_bias + 0.06)
    # Boot cuff ridge & laces
    sub.draw_line_thick(mx - 4, my, mx + 4, my, INK, 1)
    for li in range(3):
        lx = int(mx + (fx - mx) * (0.28 + li * 0.24) + 3)
        ly = int(my + (fy - my) * (0.28 + li * 0.24))
        sub.set_px(lx, ly, (124, 128, 138, 255))
    for tx in range(int(fx - 5), int(fx + 11), 3):
        sub.set_px(tx, int(fy + 4), INK)

    c.composite_layer(sub, outline=True)


def draw_seamless_arm(c, shoulder, elbow, hand, upper_ramp, skin_ramp, light_bias=0.0, big_muscle=True):
    """Draw a seamless heroic muscular arm (deltoid + bicep + forearm + clenched fist) with ZERO sausage ring seams!"""
    sub = HiBitCanvas(c.w, c.h)
    sx, sy = shoulder; ex, ey = elbow; hx, hy = hand
    # Sculpted deltoid + bicep + forearm merged cleanly
    if big_muscle:
        sub.draw_capsule(sx, sy, sx - 1.5, sy + 6, 7.6, 7.0, upper_ramp, outline=False, light_bias=light_bias + 0.06)
        sub.draw_capsule(sx - 1, sy + 4, ex, ey, 6.8, 5.8, upper_ramp, outline=False, light_bias=light_bias + 0.04)
    else:
        sub.draw_capsule(sx, sy, ex, ey, 6.2, 5.2, upper_ramp, outline=False, light_bias=light_bias)
    sub.draw_capsule(ex, ey, hx, hy, 5.6, 4.4, skin_ramp, outline=False, light_bias=light_bias + 0.02)
    sub.draw_capsule(hx, hy, hx + 3, hy, 4.3, 3.8, skin_ramp, outline=False, light_bias=light_bias + 0.06)
    # Subtle anatomical bicep/elbow crease line (warm skin shadow, NOT harsh black circle!)
    if big_muscle:
        sub.draw_line_thick(ex - 2, ey - 2, ex + 2, ey + 2, (upper_ramp[1][0], upper_ramp[1][1], upper_ramp[1][2], 210), 1)
    c.composite_layer(sub, outline=True)


def draw_weapon_144(c, cfg, wx, wy, ang, muzzle, melee, special, taunt):
    wkind = cfg["weapon"]
    if taunt:
        ang = -0.58; wx += 14; wy -= 30
    ca, sa = math.cos(ang), math.sin(ang)

    def xform(lx, ly):
        return (wx + lx * ca - ly * sa, wy + lx * sa + ly * ca)

    def poly(pts, ramp, lb=0.0):
        c.draw_shaded_poly([xform(px, py) for px, py in pts], ramp, outline=True, light_bias=lb)

    if wkind == "m60":
        poly([(-24, -4), (-10, -5), (-10, 4), (-25, 6)], RAMP_STEEL, -0.06)
        poly([(-10, -7), (22, -7), (24, 5), (-10, 5)], RAMP_STEEL, 0.05)
        poly([(-6, -10), (18, -10), (20, -7), (-8, -7)], RAMP_STEEL_LT, 0.08)
        poly([(-4, 5), (2, 5), (-1, 14), (-7, 13)], RAMP_BOOT, -0.05)
        poly([(22, -6), (42, -6), (42, 3), (22, 3)], RAMP_STEEL, 0.03)
        for vx in range(25, 41, 3):
            p1, p2 = xform(vx, -5), xform(vx, 1)
            c.draw_line_thick(p1[0], p1[1], p2[0], p2[1], INK, 1)
        poly([(42, -4), (66, -4), (66, -1), (42, -1)], RAMP_STEEL_LT, 0.10)
        poly([(42, 0), (57, 0), (57, 2.5), (42, 2.5)], RAMP_STEEL, -0.05)
        poly([(54, -9), (57, -9), (58, -4), (53, -4)], RAMP_STEEL, 0.02)
        poly([(64, -5), (70, -5), (70, 0), (64, 0)], RAMP_STEEL_LT, 0.06)
        # Rich dangling brass ammo belt (matching bro_style_08!)
        for bi in range(11):
            t = bi / 10.0
            bx = -14 + t * 28
            by = 4 + math.sin(t * math.pi) * 16
            bp = xform(bx, by)
            c.draw_capsule(bp[0], bp[1] - 2.2, bp[0] + 1, bp[1] + 2.2, 1.9, 1.5, RAMP_BRASS, outline=True, light_bias=0.14)
        muzzle_pos = xform(72, -2)

    elif wkind == "bazooka":
        poly([(-34, -8), (48, -8), (48, 6), (-34, 6)], RAMP_CAMO, 0.06)
        poly([(-41, -10), (-33, -9), (-33, 7), (-41, 8)], RAMP_RED, 0.06)
        poly([(46, -10), (53, -10), (53, 8), (46, 8)], RAMP_STEEL, 0.05)
        poly([(6, -15), (20, -15), (20, -8), (6, -8)], RAMP_STEEL_LT, 0.06)
        poly([(-2, 6), (4, 6), (2, 14), (-4, 14)], RAMP_BOOT, 0.0)
        poly([(22, 6), (28, 6), (27, 14), (21, 14)], RAMP_BOOT, 0.0)
        for rx in (-14, 18):
            poly([(rx, -8.5), (rx + 4, -8.5), (rx + 4, 6.5), (rx, 6.5)], RAMP_STEEL_LT, 0.10)
        muzzle_pos = xform(56, -1)

    elif wkind == "katana":
        if melee == 2:
            poly([(4, -3), (62, -10), (68, -6), (6, 2)], RAMP_STEEL_LT, 0.25)
            # Sweeping curved Hi-Bit crescent energy slash!
            sc = xform(28, -4)
            draw_crescent_slash(c, sc[0], sc[1], 44, 24, -1.25, 1.05, (245, 253, 255, 255), (62, 218, 255, 225))
        else:
            poly([(-8, 6), (4, 0), (6, 4), (-6, 10)], RAMP_HAIR_BLK, 0.0)
            poly([(3, -3), (8, -1), (6, 6), (1, 4)], RAMP_BRASS, 0.14)
            poly([(7, -2), (58, -34), (62, -32), (9, 3)], RAMP_STEEL_LT, 0.24)
        muzzle_pos = xform(58, -28)

    elif wkind == "dynamite":
        for sy in (-4, 0, 4):
            poly([(4, sy - 2), (26, sy - 2), (26, sy + 2), (4, sy + 2)], RAMP_RED, 0.08)
        poly([(10, -6), (14, -6), (14, 6), (10, 6)], RAMP_BOOT, 0.0)
        poly([(19, -6), (22, -6), (22, 6), (19, 6)], RAMP_BOOT, 0.0)
        fp0, fp1 = xform(26, -1), xform(34, -9)
        c.draw_line_thick(fp0[0], fp0[1], fp1[0], fp1[1], (218, 188, 134, 255), 2)
        c.draw_capsule(fp1[0], fp1[1], fp1[0], fp1[1], 4.0, 4.0, RAMP_GOLD_LT, outline=False, light_bias=0.35)
        muzzle_pos = fp1

    elif wkind == "shotgun":
        if melee >= 1:
            poly([(0, -8), (24, -8), (26, 6), (0, 6)], RAMP_RED, 0.08)
            poly([(4, -13), (20, -13), (20, -8), (4, -8)], RAMP_BOOT, 0.0)
            poly([(24, -5), (62, -5), (66, -1), (62, 3), (24, 3)], RAMP_STEEL_LT, 0.15)
            for tx in range(27, 62, 5):
                tp1, tp2 = xform(tx, -7), xform(tx, 5)
                c.set_px(tp1[0], tp1[1], (248, 252, 255, 255))
                c.set_px(tp2[0], tp2[1], (248, 252, 255, 255))
            if melee == 2:
                sc = xform(52, -1)
                draw_crescent_slash(c, sc[0], sc[1], 24, 15, -1.1, 1.1, (255, 248, 200, 255), (255, 132, 36, 225))
            muzzle_pos = xform(66, -1)
        else:
            poly([(-20, -2), (-4, -5), (-2, 4), (-22, 8)], RAMP_WOOD, 0.06)
            poly([(-4, -6), (14, -6), (14, 3), (-4, 3)], RAMP_STEEL, 0.04)
            poly([(14, -6), (52, -6), (52, -1), (14, -1)], RAMP_STEEL_LT, 0.12)
            poly([(14, -1), (48, -1), (48, 3), (14, 3)], RAMP_STEEL, -0.04)
            poly([(16, 2), (34, 2), (33, 6), (16, 6)], RAMP_WOOD, 0.03)
            muzzle_pos = xform(54, -3)

    else:  # sniper
        poly([(-26, -3), (-8, -5), (-8, 5), (-26, 7)], RAMP_SLATE, -0.02)
        poly([(-8, -6), (24, -6), (24, 4), (-8, 4)], RAMP_STEEL, 0.05)
        poly([(4, 4), (14, 4), (12, 14), (3, 14)], RAMP_BOOT, 0.0)
        poly([(-4, -13), (20, -13), (20, -8), (-4, -8)], RAMP_STEEL_LT, 0.08)
        lp = xform(20, -10.5)
        c.draw_capsule(lp[0], lp[1], lp[0], lp[1], 2.6, 2.6, RAMP_CYAN, outline=True, light_bias=0.28)
        poly([(24, -4), (66, -4), (66, -1), (24, -1)], RAMP_STEEL_LT, 0.10)
        poly([(64, -6), (73, -6), (73, 1), (64, 1)], RAMP_STEEL, 0.06)
        muzzle_pos = xform(75, -2)

    # Big Volumetric Hi-Bit Muzzle Flash!
    if muzzle > 0 and wkind not in ("katana", "dynamite"):
        mx, my = muzzle_pos
        rad = 13.0 if muzzle == 1 else 8.5
        for a_deg in (-42, -18, 0, 18, 42):
            ar = math.radians(a_deg)
            ex = mx + math.cos(ar) * (rad * 2.1 if a_deg == 0 else rad * 1.45)
            ey = my + math.sin(ar) * rad * 1.45
            c.draw_capsule(mx, my, ex, ey, rad * 0.45, 1.5, RAMP_GOLD_LT, outline=False, light_bias=0.35)
        c.draw_capsule(mx + 2, my, mx + 6, my, rad * 0.55, rad * 0.35, RAMP_GOLD_LT, outline=False, light_bias=0.48)

    # Curved Hi-Bit Knife Slash Arc on Melee Strike!
    if melee == 2 and wkind not in ("katana", "shotgun"):
        kp = xform(24, -6)
        c.draw_shaded_poly([
            (kp[0], kp[1]), (kp[0] + 24, kp[1] - 6), (kp[0] + 28, kp[1] - 2), (kp[0] + 4, kp[1] + 5)
        ], RAMP_STEEL_LT, outline=True, light_bias=0.25)
        draw_crescent_slash(c, kp[0] + 10, kp[1], 30, 18, -1.15, 1.05, (250, 253, 255, 255), (175, 218, 255, 210))


def draw_bro_frame_144(cfg, frame):
    c = HiBitCanvas(144, 144)
    p = get_bro_pose_144(frame)

    hx, hy = p["hip_x"], p["hip_y"]
    lean = p["torso_lean"]
    sx, sy = hx + lean * 0.55, hy - 36.0
    head_x = sx + lean * 0.25 + 2.0
    head_y = sy - 14.0 + p["head_bob"]

    arm_ramp = cfg["skin"] if cfg["bare_arms"] else cfg["vest"]
    is_brode = (cfg["name"] == "brode")

    # 1. Flowing Bandana Tails (seamless ribbon layer)
    bsub = HiBitCanvas(144, 144)
    bx0, by0 = head_x - 7, head_y - 5
    bl, bw = p["bandana_lift"], p["bandana_wave"]
    bsub.draw_capsule(bx0, by0, bx0 - 15, by0 + 1 + bl * 0.5 + bw * 0.4, 3.0, 2.2, cfg["bandana"], outline=False)
    bsub.draw_capsule(bx0 - 14, by0 + 1 + bl * 0.5 + bw * 0.4, bx0 - 28, by0 + 4 + bl + bw, 2.2, 1.1, cfg["bandana"], outline=False)
    bsub.draw_capsule(bx0, by0 + 2, bx0 - 12, by0 + 10 + bl * 0.4 - bw * 0.3, 2.6, 1.8, cfg["bandana"], outline=False, light_bias=-0.08)
    bsub.draw_capsule(bx0 - 11, by0 + 10 + bl * 0.4 - bw * 0.3, bx0 - 22, by0 + 15 + bl * 0.8 - bw * 0.6, 1.8, 0.9, cfg["bandana"], outline=False, light_bias=-0.12)
    c.composite_layer(bsub, outline=True)

    # 2. Back Leg (seamless!)
    draw_seamless_leg(c, (hx - 6, hy + 2), p["bl_knee"], p["bl_foot"], cfg["pants"], cfg["boots"], light_bias=-0.08, stripe=is_brode)

    # 3. Far Arm (seamless!)
    fa_sh = (sx + 11, sy + 2)
    fa_el = (p["fa_elbow"][0] + lean * 0.4, p["fa_elbow"][1] + (hy - 84.0))
    fa_ha = (p["fa_hand"][0] + lean * 0.4, p["fa_hand"][1] + (hy - 84.0))
    draw_seamless_arm(c, fa_sh, fa_el, fa_ha, arm_ramp, cfg["skin"], light_bias=-0.04, big_muscle=cfg["bare_arms"])

    # 4. Front Leg (seamless + cargo pocket!)
    draw_seamless_leg(c, (hx + 6, hy + 2), p["fl_knee"], p["fl_foot"], cfg["pants"], cfg["boots"], light_bias=0.05, cargo_pocket=(not is_brode), stripe=is_brode)

    # 5. Pelvis / Belt / Buckle
    c.draw_shaded_poly([
        (hx - 14, hy - 5), (hx + 15, hy - 5), (hx + 13, hy + 6), (hx - 12, hy + 6)
    ], cfg["pants"], outline=True, light_bias=0.02)
    c.draw_shaded_rect(hx - 13, hy - 6, hx + 14, hy - 1, RAMP_BOOT, outline=True)
    c.draw_shaded_rect(hx - 2, hy - 6, hx + 5, hy - 1, RAMP_BRASS, outline=True, light_bias=0.16)

    # 6. Heroic Muscular Torso & Tattered Tactical Vest
    torso_poly = [(sx - 15, sy - 4), (sx + 16, sy - 4), (hx + 13, hy - 5), (hx - 12, hy - 5)]
    if cfg["open_vest"]:
        c.draw_shaded_poly(torso_poly, cfg["skin"], outline=True, light_bias=0.07)
        c.draw_line_thick(sx + 1, sy + 2, sx + 1, sy + 16, (140, 76, 48, 220), 1)
        c.draw_line_thick(sx - 5, sy + 11, sx + 7, sy + 11, (140, 76, 48, 200), 1)
        # Left & right tattered vest panels with jagged torn shoulder hem!
        c.draw_shaded_poly([
            (sx - 16, sy - 5), (sx - 11, sy - 6), (sx - 2, sy - 4),
            (hx - 3, hy - 5), (hx - 13, hy - 5), (sx - 15, sy + 6),
        ], cfg["vest"], outline=True, light_bias=0.04)
        c.draw_shaded_poly([
            (sx + 5, sy - 4), (sx + 16, sy - 5), (hx + 13, hy - 5), (hx + 4, hy - 5)
        ], cfg["vest"], outline=True, light_bias=0.0)
        c.draw_shaded_rect(sx - 13, sy + 3, sx - 6, sy + 12, cfg["vest"], outline=True, light_bias=0.10)
    else:
        c.draw_shaded_poly(torso_poly, cfg["vest"], outline=True, light_bias=0.05)
        if is_brode:
            c.draw_shaded_rect(sx - 12, sy - 2, sx - 8, hy - 6, RAMP_HAIR_BLK, outline=False)

    # Diagonal Golden Brass Bullet Bandolier (Rambro signature!)
    if cfg["ammo_belt"]:
        for bi in range(10):
            t = bi / 9.0
            ax = (sx + 12) + ((hx - 7) - (sx + 12)) * t
            ay = (sy - 2) + ((hy - 8) - (sy - 2)) * t
            c.draw_capsule(ax - 2, ay, ax + 3, ay + 1, 2.0, 1.4, RAMP_BRASS, outline=True, light_bias=0.15)

    # 7. Neck & Sculpted 7-Head Action Hero Face (sharp jaw, layered 80s spiky hair!)
    c.draw_capsule(sx + 1, sy - 3, head_x - 1, head_y + 7, 5.0, 4.4, cfg["skin"], light_bias=-0.04)
    # Mullet back locks
    c.draw_shaded_poly([
        (head_x - 11, head_y - 9), (head_x - 4, head_y - 10),
        (head_x - 5, head_y + 7), (head_x - 13, head_y + 6), (head_x - 11, head_y + 1),
    ], cfg["hair"], outline=True, light_bias=-0.05)
    # Sculpted masculine square-jaw face
    c.draw_shaded_poly([
        (head_x - 6, head_y - 8), (head_x + 7, head_y - 8),
        (head_x + 9, head_y - 2), (head_x + 10, head_y + 1),
        (head_x + 8, head_y + 4), (head_x + 7, head_y + 8),
        (head_x - 1, head_y + 9), (head_x - 6, head_y + 4),
    ], cfg["skin"], outline=True, light_bias=0.08)
    # Cheekbone shadow & grim / roaring mouth (proper dark mouth + white teeth, NO lipstick!)
    c.draw_line_thick(head_x + 2, head_y + 2, head_x + 5, head_y + 4, (158, 92, 62, 180), 1)
    if p["taunt"] or p["muzzle"] > 0 or p["melee"] == 2:
        c.draw_shaded_rect(head_x + 2, head_y + 4, head_x + 7, head_y + 7, make_ramp((44, 14, 16), (68, 22, 24), (92, 32, 32)), outline=True)
        c.set_px(head_x + 4, head_y + 5, (242, 242, 248, 255))
        c.set_px(head_x + 5, head_y + 5, (242, 242, 248, 255))
        c.set_px(head_x + 6, head_y + 5, (242, 242, 248, 255))
    else:
        c.draw_line_thick(head_x + 3, head_y + 5, head_x + 7, head_y + 5, (118, 60, 42, 255), 1)
    c.draw_capsule(head_x - 5, head_y - 1, head_x - 5, head_y + 2, 2.2, 1.8, cfg["skin"], outline=True)

    # Forehead Bandana
    c.draw_shaded_poly([
        (head_x - 9, head_y - 8), (head_x + 9, head_y - 8),
        (head_x + 9, head_y - 5), (head_x - 9, head_y - 5),
    ], cfg["bandana"], outline=True, light_bias=0.10)

    # Jagged spiky 80s action-hero hair crown (matching bro_style_08!)
    c.draw_shaded_poly([
        (head_x - 11, head_y - 8), (head_x - 12, head_y - 13), (head_x - 8, head_y - 14),
        (head_x - 6, head_y - 17), (head_x - 1, head_y - 15), (head_x + 3, head_y - 17),
        (head_x + 6, head_y - 14), (head_x + 11, head_y - 13), (head_x + 9, head_y - 8),
    ], cfg["hair"], outline=True, light_bias=0.06)

    # Aviator Sunglasses / Glowing Cyber-Visor / Eyes
    if cfg.get("visor_glow"):
        c.draw_shaded_rect(head_x + 1, head_y - 5, head_x + 10, head_y - 1, RAMP_CYAN, outline=True, light_bias=0.28)
    elif cfg["shades"]:
        c.draw_shaded_rect(head_x + 1, head_y - 5, head_x + 9, head_y - 1, RAMP_BOOT, outline=True, light_bias=-0.05)
        c.draw_line_thick(head_x - 5, head_y - 4, head_x + 1, head_y - 4, INK, 1)
        c.set_px(head_x + 3, head_y - 4, (230, 244, 255, 255) if p["shades_glint"] else (130, 148, 172, 255))
        c.set_px(head_x + 7, head_y - 4, (230, 244, 255, 255) if p["shades_glint"] else (120, 138, 162, 255))
    else:
        c.set_px(head_x + 5, head_y - 3, (245, 248, 255, 255))
        c.set_px(head_x + 6, head_y - 3, INK)
        c.draw_line_thick(head_x + 3, head_y - 5, head_x + 8, head_y - 4, INK, 1)

    # 8. Weapon
    wx = hx + 7.0 + lean * 0.4 + p["weapon_dx"]
    wy = sy + 20.0 + p["weapon_dy"]
    if p["special"] and cfg["weapon"] in ("m60", "shotgun", "sniper"):
        draw_weapon_144(c, cfg, wx - 4, wy + 5, 0.25, 0, 0, True, False)
    else:
        draw_weapon_144(c, cfg, wx, wy, p["weapon_ang"], p["muzzle"], p["melee"], p["special"], p["taunt"])

    # 9. Near Muscular Arm (SEAMLESS!)
    ba_sh = (sx - 10, sy + 2)
    ba_el = (p["ba_elbow"][0] + lean * 0.3, p["ba_elbow"][1] + (hy - 84.0))
    ba_ha = (p["ba_hand"][0] + lean * 0.3, p["ba_hand"][1] + (hy - 84.0))
    draw_seamless_arm(c, ba_sh, ba_el, ba_ha, arm_ramp, cfg["skin"], light_bias=0.08, big_muscle=cfg["bare_arms"])

    # Special thrown item in hand on frame 19
    if p["special"]:
        thx, thy = ba_ha[0] + 6, ba_ha[1] - 4
        if cfg["weapon"] == "m60":
            c.draw_capsule(thx, thy, thx, thy + 3, 4.5, 4.2, RAMP_CAMO, outline=True, light_bias=0.12)
            c.draw_shaded_rect(thx - 2, thy - 6, thx + 2, thy - 3, RAMP_BRASS, outline=True)
        elif cfg["weapon"] == "shotgun":
            c.draw_capsule(thx, thy, thx, thy + 5, 3.8, 4.5, RAMP_ORANGE, outline=True, light_bias=0.15)
            c.draw_capsule(thx, thy - 5, thx + 2, thy - 9, 3.2, 1.5, RAMP_GOLD_LT, outline=False, light_bias=0.35)
        elif cfg["weapon"] == "sniper":
            c.draw_capsule(thx - 3, thy, thx + 4, thy - 2, 2.5, 2.5, RAMP_RED, outline=True, light_bias=0.2)
            c.draw_capsule(thx + 6, thy - 3, thx + 8, thy - 5, 3.5, 1.5, RAMP_GOLD_LT, outline=False, light_bias=0.35)

    c.add_silhouette_outline(INK)
    return c.im


def bake_bros_2k():
    FRAMES = 22
    sheet = Image.new("RGBA", (144 * FRAMES, 144 * len(BRO_CONFIGS)), CLEAR)
    for row, cfg in enumerate(BRO_CONFIGS):
        for col in range(FRAMES):
            sheet.paste(draw_bro_frame_144(cfg, col), (col * 144, row * 144))
    sheet.save(os.path.join(OUT_DIR, "bros_2k.png"))
    print(f"Saved bros_2k.png ({sheet.size[0]}x{sheet.size[1]}, 6 Bros x {FRAMES} anims @ 144x144)")

    # Crisp preview comparing Style #8 reference next to all 6 Bros & key animations
    prev = Image.new("RGBA", (144 * 8, 144 * 4), (24, 28, 36, 255))
    ref_cut = os.path.join(OUT_DIR, "rambro_ref.png")
    if os.path.exists(ref_cut):
        rc = Image.open(ref_cut).resize((144, 144), Image.Resampling.NEAREST)
        prev.paste(rc, (0, 0), rc)
    for i in range(6):
        prev.paste(sheet.crop((0, i * 144, 144, (i + 1) * 144)), ((i + 1) * 144, 0))
    for idx, f in enumerate([4, 5, 6, 7, 8, 9, 10, 12]):
        prev.paste(sheet.crop((f * 144, 0, (f + 1) * 144, 144)), (idx * 144, 144))
    for idx, f in enumerate([15, 16, 17, 18, 19, 20, 13, 21]):
        prev.paste(sheet.crop((f * 144, 0, (f + 1) * 144, 144)), (idx * 144, 288))
    showcase = [(1, 15), (2, 18), (3, 19), (4, 18), (5, 15), (1, 21), (2, 21), (4, 15)]
    for idx, (r, f) in enumerate(showcase):
        prev.paste(sheet.crop((f * 144, r * 144, (f + 1) * 144, (r + 1) * 144)), (idx * 144, 432))
    prev.save(os.path.join(OUT_DIR, "..", "preview_bros_2k.png"))


# ---------------------------------------------------------------------------
# 2K ENEMIES (6 types x 12 animation frames @ 144x144)
# Frames: 0..1 Idle, 2..5 Run, 6..7 Fire/Attack, 8..9 Fire Panic, 10 Aim/Alert, 11 Hit
# ---------------------------------------------------------------------------
def draw_enemy_frame_144(kind, frame):
    c = HiBitCanvas(144, 144)
    if kind == 4:  # Attack Dog (quadruped 12-frame beast!)
        body_y = 98 + (int(math.sin(frame * 1.5) * 4) if frame in (2, 3, 4, 5, 8, 9) else 0)
        stride = math.sin(frame * 1.55) * 18 if frame in (2, 3, 4, 5, 8, 9) else (10 if frame in (6, 7) else 0)
        sub = HiBitCanvas(144, 144)
        # Back legs
        sub.draw_capsule(44, body_y + 4, 34 - stride, 130, 5.5, 4.0, RAMP_FUR, outline=False, light_bias=-0.1)
        sub.draw_capsule(84, body_y + 4, 92 + stride, 130, 5.5, 4.0, RAMP_FUR, outline=False, light_bias=-0.1)
        # Muscular canine torso & spiked collar
        sub.draw_capsule(42, body_y, 88, body_y - 3, 12.5, 11.5, RAMP_FUR, outline=False, light_bias=0.05)
        sub.draw_capsule(36, body_y - 4, 24, body_y - 16, 3.5, 1.8, RAMP_FUR, outline=False)
        # Front legs
        sub.draw_capsule(48, body_y + 6, 40 + stride, 131, 6.0, 4.2, RAMP_FUR, outline=False, light_bias=0.06)
        sub.draw_capsule(82, body_y + 6, 94 - stride, 131, 6.0, 4.2, RAMP_FUR, outline=False, light_bias=0.06)
        # Snarling head + jaws + glowing red eye!
        hx, hy = 98, body_y - 10
        sub.draw_capsule(86, body_y - 6, hx, hy, 9.5, 8.5, RAMP_FUR, outline=False, light_bias=0.08)
        sub.draw_shaded_poly([(hx - 2, hy - 14), (hx + 4, hy - 18), (hx + 6, hy - 6)], RAMP_FUR, outline=False)
        sub.draw_capsule(hx + 2, hy - 2, hx + 18, hy - 1, 5.0, 4.0, RAMP_FUR, outline=False, light_bias=0.08)
        if frame in (6, 7, 10):
            sub.draw_capsule(hx + 2, hy + 4, hx + 16, hy + 9, 4.0, 3.0, RAMP_RED, outline=False)
            sub.set_px(hx + 12, hy + 3, (255, 255, 255, 255))
            sub.set_px(hx + 15, hy + 3, (255, 255, 255, 255))
        sub.draw_shaded_rect(82, body_y - 14, 90, body_y + 6, RAMP_RED, outline=True)
        sub.set_px(hx + 4, hy - 4, (255, 48, 38, 255)); sub.set_px(hx + 5, hy - 4, (255, 180, 120, 255))
        c.composite_layer(sub, outline=True)
        if frame in (8, 9):
            c.draw_capsule(66, body_y - 18, 72, body_y - 36, 10, 4, RAMP_GOLD_LT, outline=False, light_bias=0.35)
        return c.im

    if kind == 5:  # Auto Turret (heavy armored rotating gun emplacement!)
        c.draw_shaded_poly([(38, 132), (106, 132), (96, 104), (48, 104)], RAMP_STEEL, outline=True)
        c.draw_shaded_poly([(54, 104), (90, 104), (84, 72), (60, 72)], RAMP_SLATE, outline=True)
        recoil = -6 if frame == 7 else 0
        # Armored gun housing & dual rotary barrels!
        c.draw_shaded_poly([(42 + recoil, 50), (96 + recoil, 50), (102 + recoil, 76), (40 + recoil, 76)], RAMP_STEEL, outline=True, light_bias=0.06)
        c.draw_shaded_rect(54 + recoil, 55, 76 + recoil, 64, RAMP_CRIMSON, outline=True)
        c.draw_capsule(92 + recoil, 57, 94 + recoil, 57, 4.5, 4.5, RAMP_RED, outline=True, light_bias=0.22)
        c.draw_shaded_rect(96 + recoil, 56, 130 + recoil, 62, RAMP_STEEL_LT, outline=True, light_bias=0.1)
        c.draw_shaded_rect(96 + recoil, 66, 128 + recoil, 72, RAMP_STEEL, outline=True)
        if frame in (6, 7):
            c.draw_capsule(130, 62, 141, 62, 10.0, 2.5, RAMP_GOLD_LT, outline=False, light_bias=0.4)
        c.add_silhouette_outline(INK)
        return c.im

    # Humanoid Enemies: 0=Mook, 1=Heavy Juggernaut, 2=Kamikaze Bomber, 3=Sniper
    pose_map = [0, 1, 4, 5, 7, 8, 15, 16, 21, 19, 0, 17]
    p = get_bro_pose_144(pose_map[frame])
    heavy = (kind == 1)
    scale_w = 1.22 if heavy else 1.0

    hx, hy = p["hip_x"], p["hip_y"]
    lean = p["torso_lean"]
    sx, sy = hx + lean * 0.5, hy - (39.0 if heavy else 35.0)
    head_x, head_y = sx + 2.0, sy - 14.0

    uniform = [RAMP_CRIMSON, RAMP_SLATE, RAMP_RED, RAMP_CAMO][kind]
    pants   = [RAMP_SLATE, RAMP_STEEL, RAMP_BOOT, RAMP_SLATE][kind]
    helmet  = [RAMP_STEEL, RAMP_STEEL, RAMP_RED, RAMP_CAMO][kind]

    draw_seamless_leg(c, (hx - 6, hy + 2), p["bl_knee"], p["bl_foot"], pants, RAMP_BOOT, light_bias=-0.08)
    fa_el = (p["fa_elbow"][0] + lean * 0.4, p["fa_elbow"][1] + (hy - 84.0))
    fa_ha = (p["fa_hand"][0] + lean * 0.4, p["fa_hand"][1] + (hy - 84.0))
    draw_seamless_arm(c, (sx + 10 * scale_w, sy + 2), fa_el, fa_ha, uniform, RAMP_BOOT, light_bias=-0.05, big_muscle=heavy)
    draw_seamless_leg(c, (hx + 6, hy + 2), p["fl_knee"], p["fl_foot"], pants, RAMP_BOOT, light_bias=0.04)

    # Armored Torso
    c.draw_shaded_poly([
        (sx - 15 * scale_w, sy - 4), (sx + 16 * scale_w, sy - 4),
        (hx + 13 * scale_w, hy + 5), (hx - 12 * scale_w, hy + 5),
    ], uniform, outline=True, light_bias=0.04)
    c.draw_shaded_rect(hx - 13 * scale_w, hy - 5, hx + 14 * scale_w, hy, RAMP_BOOT, outline=True)

    # Kamikaze C4 Bomb Vest!
    if kind == 2:
        for bx in (-8, -2, 4):
            c.draw_shaded_rect(sx + bx, sy + 6, sx + bx + 5, sy + 22, RAMP_RED, outline=True, light_bias=0.12)
        c.draw_capsule(sx + 2, sy + 14, sx + 2, sy + 14, 3.2, 3.2, RAMP_GOLD_LT, outline=True, light_bias=0.35)

    # Head & Menacing Villain Helmet / Balaclava / Gas Mask
    c.draw_shaded_poly([
        (head_x - 8, head_y - 10), (head_x + 9, head_y - 10),
        (head_x + 10, head_y + 7), (head_x - 8, head_y + 7),
    ], RAMP_SKIN_TAN if kind == 0 else RAMP_BOOT, outline=True)
    # Combat Helmet dome
    c.draw_shaded_poly([
        (head_x - 11, head_y - 4), (head_x - 10, head_y - 14),
        (head_x + 8, head_y - 14), (head_x + 12, head_y - 4),
    ], helmet, outline=True, light_bias=0.08)
    # Glowing menace visor / goggle eye!
    eye_ramp = RAMP_RED if kind != 3 else RAMP_GOLD_LT
    c.draw_shaded_rect(head_x + 2, head_y - 4, head_x + 10, head_y, eye_ramp, outline=True, light_bias=0.25)

    # Enemy Weapon
    wx, wy = hx + 8 + lean * 0.4 + p["weapon_dx"], sy + 19 + p["weapon_dy"]
    if kind == 0:  # AK-47 Rifle
        c.draw_shaded_rect(wx - 16, wy - 4, wx + 22, wy + 3, RAMP_STEEL, outline=True)
        c.draw_shaded_rect(wx - 22, wy - 3, wx - 12, wy + 5, RAMP_WOOD, outline=True)
        c.draw_shaded_rect(wx + 22, wy - 3, wx + 48, wy + 1, RAMP_STEEL_LT, outline=True)
        c.draw_shaded_poly([(wx + 4, wy + 3), (wx + 12, wy + 3), (wx + 15, wy + 15), (wx + 8, wy + 15)], RAMP_BOOT, outline=True)
        mpos = (wx + 50, wy - 1)
    elif kind == 1:  # Heavy Minigun!
        c.draw_shaded_rect(wx - 16, wy - 8, wx + 18, wy + 10, RAMP_STEEL, outline=True)
        for by in (-6, -1, 4):
            c.draw_shaded_rect(wx + 18, wy + by, wx + 58, wy + by + 3, RAMP_STEEL_LT, outline=True, light_bias=0.1)
        mpos = (wx + 60, wy + 1)
    elif kind == 2:  # Kamikaze waving lit dynamite overhead!
        c.draw_shaded_rect(wx + 14, wy - 36, wx + 22, wy - 12, RAMP_RED, outline=True)
        c.draw_capsule(wx + 18, wy - 40, wx + 22, wy - 44, 5.0, 2.5, RAMP_GOLD_LT, outline=False, light_bias=0.4)
        mpos = None
    else:  # Sniper Rifle
        c.draw_shaded_rect(wx - 18, wy - 4, wx + 18, wy + 3, RAMP_SLATE, outline=True)
        c.draw_shaded_rect(wx - 4, wy - 10, wx + 14, wy - 5, RAMP_STEEL_LT, outline=True)
        c.draw_shaded_rect(wx + 18, wy - 3, wx + 62, wy, RAMP_STEEL_LT, outline=True)
        mpos = (wx + 64, wy - 2)

    if frame in (6, 7) and mpos is not None:
        c.draw_capsule(mpos[0], mpos[1], mpos[0] + 16, mpos[1], 8.5, 2.0, RAMP_GOLD_LT, outline=False, light_bias=0.4)

    ba_el = (p["ba_elbow"][0] + lean * 0.3, p["ba_elbow"][1] + (hy - 84.0))
    ba_ha = (p["ba_hand"][0] + lean * 0.3, p["ba_hand"][1] + (hy - 84.0))
    draw_seamless_arm(c, (sx - 10 * scale_w, sy + 2), ba_el, ba_ha, uniform, RAMP_BOOT, light_bias=0.06, big_muscle=heavy)

    # Fire-Panic flames engulfing enemy on frames 8 & 9!
    if frame in (8, 9):
        off = 4 if frame == 9 else -4
        c.draw_capsule(head_x + off, head_y - 16, head_x - off, head_y - 34, 11, 4, RAMP_ORANGE, outline=False, light_bias=0.25)
        c.draw_capsule(head_x + off, head_y - 14, head_x, head_y - 26, 7, 2, RAMP_GOLD_LT, outline=False, light_bias=0.4)

    c.add_silhouette_outline(INK)
    return c.im


def bake_enemies_2k():
    FRAMES = 12
    sheet = Image.new("RGBA", (144 * FRAMES, 144 * 6), CLEAR)
    for row in range(6):
        for col in range(FRAMES):
            sheet.paste(draw_enemy_frame_144(row, col), (col * 144, row * 144))
    sheet.save(os.path.join(OUT_DIR, "enemies_2k.png"))
    print(f"Saved enemies_2k.png ({sheet.size[0]}x{sheet.size[1]}, 6 Enemies x {FRAMES} anims @ 144x144)")


# ---------------------------------------------------------------------------
# 2K BIOME TILESETS (4 Biomes x 16 Autotiles @ 64x64 = 1024x256)
# ---------------------------------------------------------------------------
def bake_tilesets_2k():
    T = 64
    sheet = Image.new("RGBA", (T * 16, T * 4), CLEAR)

    biomes = [
        # (soil_ramp, top_ramp, brick_ramp, steel_ramp)
        (make_ramp((54, 34, 24), (96, 62, 40), (138, 92, 58)),
         make_ramp((24, 68, 30), (52, 128, 48), (104, 186, 66)),
         make_ramp((82, 42, 34), (136, 68, 52), (182, 102, 74)),
         RAMP_STEEL),
        (make_ramp((44, 48, 60), (78, 86, 102), (118, 128, 148)),
         make_ramp((148, 174, 204), (206, 224, 242), (244, 250, 255)),
         make_ramp((58, 62, 74), (96, 104, 120), (138, 148, 166)),
         RAMP_SLATE),
        (make_ramp((32, 30, 44), (58, 54, 74), (92, 86, 114)),
         make_ramp((78, 56, 36), (134, 96, 54), (186, 138, 72)),
         make_ramp((52, 38, 48), (88, 62, 74), (128, 92, 104)),
         RAMP_STEEL),
        (make_ramp((46, 20, 26), (86, 34, 40), (134, 54, 56)),
         make_ramp((112, 26, 26), (188, 46, 38), (242, 104, 56)),
         make_ramp((54, 22, 28), (94, 38, 44), (144, 62, 66)),
         make_ramp((32, 24, 30), (62, 48, 56), (102, 84, 94))),
    ]

    for brow, (soil, top, brick, steel) in enumerate(biomes):
        rng = random.Random(1985 + brow * 77)

        def make_dirt_base():
            c = HiBitCanvas(T, T)
            # Layered geological strata with Bayer dithering + embedded rocks!
            for y in range(T):
                for x in range(T):
                    wave = math.sin(x * 0.14 + brow) * 4 + math.cos(y * 0.18) * 3
                    shade = 0.25 + 0.45 * (1.0 - y / T) + 0.12 * math.sin((x + y + wave) * 0.16)
                    c.px[x, y] = c.sample_ramp(soil, shade, x, y)
            # Sculpted pebbles & rock chunks
            for _ in range(9):
                rx, ry = rng.randint(6, T - 8), rng.randint(10, T - 8)
                rr = rng.uniform(4.5, 9.5)
                c.draw_capsule(rx - 3, ry, rx + 3, ry + 1, rr * 0.65, rr * 0.55, soil, outline=True, light_bias=rng.uniform(-0.12, 0.14))
            return c

        # 0: Interior Dirt
        sheet.paste(make_dirt_base().im, (0 * T, brow * T))

        # 1: Dirt with Lush Grass / Snow / Grate / Ash Overhang Top!
        c = make_dirt_base()
        # Rich overhanging lip with sculpted tufts
        pts = [(0, 0), (T - 1, 0), (T - 1, 16)]
        for x in range(T - 4, -1, -6):
            pts.append((x, 14 + rng.randint(2, 11)))
        pts.append((0, 16))
        c.draw_shaded_poly(pts, top, outline=True, light_bias=0.10, vertical_grad=0.75)
        sheet.paste(c.im, (1 * T, brow * T))

        # 2: Left exposed edge, 3: Right exposed edge, 4: Bottom overhang
        for col_idx in (2, 3, 4):
            c = make_dirt_base()
            if col_idx == 2:
                c.draw_shaded_rect(0, 0, 7, T - 1, soil, outline=True, light_bias=0.14)
            elif col_idx == 3:
                c.draw_shaded_rect(T - 8, 0, T - 1, T - 1, soil, outline=True, light_bias=-0.10)
            else:
                c.draw_shaded_rect(0, T - 9, T - 1, T - 1, soil, outline=True, light_bias=-0.16)
            sheet.paste(c.im, (col_idx * T, brow * T))

        # 5: Heavy Cross-Braced Wooden Crate Block
        c = HiBitCanvas(T, T)
        c.draw_shaded_rect(1, 1, T - 2, T - 2, RAMP_WOOD, outline=True, light_bias=0.02)
        for py in (16, 32, 48):
            c.draw_line_thick(3, py, T - 4, py, INK, 2)
        c.draw_shaded_poly([(6, 6), (14, 6), (T - 6, T - 14), (T - 6, T - 6), (T - 14, T - 6), (6, 14)], RAMP_WOOD, outline=True, light_bias=0.12)
        for bx, by in ((6, 6), (T - 7, 6), (6, T - 7), (T - 7, T - 7)):
            c.draw_capsule(bx, by, bx, by, 2.5, 2.5, RAMP_STEEL_LT, outline=True)
        sheet.paste(c.im, (5 * T, brow * T))

        # 6: Suspension Wooden Bridge Deck (one-way platform)
        c = HiBitCanvas(T, T)
        for px in range(2, T - 2, 16):
            c.draw_shaded_rect(px, 2, px + 14, 18, RAMP_WOOD, outline=True, light_bias=0.10)
        c.draw_shaded_rect(0, 18, T - 1, 24, RAMP_STEEL, outline=True, light_bias=-0.05)
        c.draw_line_thick(0, 8, T - 1, 14, (192, 164, 108, 255), 2)
        sheet.paste(c.im, (6 * T, brow * T))

        # 7: Weathered Fortress Brick Masonry
        c = HiBitCanvas(T, T)
        c.draw_shaded_rect(0, 0, T - 1, T - 1, RAMP_BOOT, outline=False)
        for row_i in range(4):
            y0, y1 = row_i * 16 + 1, row_i * 16 + 15
            off = 16 if (row_i % 2 == 1) else 0
            for x0 in range(-off, T, 32):
                bx0, bx1 = max(1, x0 + 1), min(T - 2, x0 + 30)
                if bx1 > bx0 + 2:
                    c.draw_shaded_rect(bx0, y0, bx1, y1, brick, outline=True, light_bias=rng.uniform(-0.08, 0.08))
        sheet.paste(c.im, (7 * T, brow * T))

        # 8: Indestructible Riveted Industrial Steel Plate
        c = HiBitCanvas(T, T)
        c.draw_shaded_rect(1, 1, T - 2, T - 2, steel, outline=True, light_bias=0.05)
        c.draw_shaded_rect(7, 7, T - 8, T - 8, steel, outline=True, light_bias=-0.04)
        for rx, ry in ((11, 11), (T - 12, 11), (11, T - 12), (T - 12, T - 12)):
            c.draw_capsule(rx, ry, rx, ry, 2.5, 2.5, RAMP_STEEL_LT, outline=True, light_bias=0.2)
        # Diagonal hazard chevron accent along bottom rim
        for hx in range(8, T - 10, 12):
            c.draw_line_thick(hx, T - 7, hx + 5, T - 2, (238, 186, 36, 255), 3)
        sheet.paste(c.im, (8 * T, brow * T))

        # 9: Steel/Wood Climbable Ladder
        c = HiBitCanvas(T, T)
        c.draw_shaded_rect(10, 0, 17, T - 1, RAMP_STEEL_LT, outline=True)
        c.draw_shaded_rect(T - 18, 0, T - 11, T - 1, RAMP_STEEL_LT, outline=True)
        for ry in (8, 24, 40, 56):
            c.draw_shaded_rect(16, ry - 3, T - 17, ry + 3, RAMP_WOOD, outline=True, light_bias=0.1)
        sheet.paste(c.im, (9 * T, brow * T))

        # 10: Razor Steel Spikes
        c = HiBitCanvas(T, T)
        c.draw_shaded_rect(2, T - 10, T - 3, T - 1, RAMP_STEEL, outline=True)
        for sx in range(4, T - 4, 14):
            c.draw_shaded_poly([(sx, T - 10), (sx + 6, 12), (sx + 12, T - 10)], RAMP_STEEL_LT, outline=True, light_bias=0.16)
            c.draw_shaded_poly([(sx + 4, 22), (sx + 6, 12), (sx + 8, 22)], RAMP_BLOOD, outline=False, light_bias=0.15)
        sheet.paste(c.im, (10 * T, brow * T))

        # 11 & 12: Structural Blast Crack Overlays (light & heavy)
        for ci, heavy in ((11, False), (12, True)):
            c = HiBitCanvas(T, T)
            segs = [((14, 6), (26, 22)), ((26, 22), (20, 38)), ((26, 22), (46, 30))]
            if heavy:
                segs += [((46, 30), (54, 52)), ((20, 38), (10, 56)), ((32, 10), (48, 16)), ((26, 22), (34, 48))]
            for a, b in segs:
                c.draw_line_thick(a[0], a[1], b[0], b[1], (14, 12, 18, 230), 4 if heavy else 2)
                c.draw_line_thick(a[0] + 1, a[1] + 1, b[0] + 1, b[1] + 1, (220, 210, 195, 110), 1)
            sheet.paste(c.im, (ci * T, brow * T))

        # 13, 14, 15: Glossy Dripping Hi-Bit Blood Overlays (top, left, right)
        for ci, side in ((13, "top"), (14, "left"), (15, "right")):
            c = HiBitCanvas(T, T)
            if side == "top":
                c.draw_shaded_rect(0, 0, T - 1, 9, RAMP_BLOOD, outline=False, light_bias=0.12)
                for dx in (8, 19, 32, 46, 56):
                    dl = rng.randint(10, 26)
                    c.draw_capsule(dx, 6, dx, dl, 3.2, 2.2, RAMP_BLOOD, outline=False, light_bias=0.18)
            elif side == "left":
                c.draw_shaded_rect(0, 0, 9, T - 1, RAMP_BLOOD, outline=False, light_bias=0.10)
            else:
                c.draw_shaded_rect(T - 10, 0, T - 1, T - 1, RAMP_BLOOD, outline=False, light_bias=-0.05)
            sheet.paste(c.im, (ci * T, brow * T))

    sheet.save(os.path.join(OUT_DIR, "tilesets_2k.png"))
    print(f"Saved tilesets_2k.png ({sheet.size[0]}x{sheet.size[1]}, 4 Biomes x 16 autotiles @ 64x64)")


# ---------------------------------------------------------------------------
# 2K PROPS (7 Props @ 96x96 = 672x96)
# ---------------------------------------------------------------------------
def bake_props_2k():
    P = 96
    sheet = Image.new("RGBA", (P * 7, P), CLEAR)

    # 0: Red Explosive Barrel (with glowing hazard stripe & metal ribs!)
    c = HiBitCanvas(P, P)
    c.draw_shaded_rect(22, 14, 74, 86, RAMP_RED, outline=True, light_bias=0.06)
    for ry in (22, 48, 76):
        c.draw_shaded_rect(19, ry, 77, ry + 6, RAMP_STEEL, outline=True, light_bias=0.08)
    c.draw_shaded_rect(28, 32, 68, 44, RAMP_YELLOW, outline=True, light_bias=0.15)
    c.draw_shaded_poly([(48, 33), (54, 43), (42, 43)], RAMP_RED, outline=True)
    sheet.paste(c.im, (0 * P, 0))

    # 1: Blue Rocket Propane Tank (cylindrical dome + brass valve!)
    c = HiBitCanvas(P, P)
    c.draw_capsule(48, 30, 48, 76, 22, 22, RAMP_BLUE, outline=True, light_bias=0.08)
    c.draw_shaded_rect(42, 10, 54, 22, RAMP_BRASS, outline=True, light_bias=0.15)
    c.draw_shaded_rect(36, 8, 60, 13, RAMP_STEEL_LT, outline=True)
    c.draw_shaded_rect(28, 46, 68, 56, RAMP_CYAN, outline=True, light_bias=0.15)
    sheet.paste(c.im, (1 * P, 0))

    # 2: Craggy Crushing Boulder
    c = HiBitCanvas(P, P)
    c.draw_shaded_poly([
        (22, 20), (54, 10), (80, 24), (86, 58), (72, 84), (30, 86), (12, 62), (14, 34)
    ], RAMP_STONE, outline=True, light_bias=0.04)
    c.draw_line_thick(28, 36, 52, 46, INK, 2)
    c.draw_line_thick(52, 46, 66, 30, INK, 2)
    c.draw_line_thick(52, 46, 46, 70, INK, 2)
    sheet.paste(c.im, (2 * P, 0))

    # 3: Iron Bro Cage (heavy forged bars + padlock!)
    c = HiBitCanvas(P, P)
    c.draw_shaded_rect(10, 10, 86, 20, RAMP_STEEL, outline=True, light_bias=0.08)
    c.draw_shaded_rect(10, 78, 86, 88, RAMP_STEEL, outline=True, light_bias=-0.04)
    for bx in (12, 28, 45, 62, 79):
        c.draw_shaded_rect(bx, 18, bx + 5, 80, RAMP_STEEL_LT, outline=True, light_bias=0.08)
    c.draw_shaded_rect(42, 44, 54, 58, RAMP_BRASS, outline=True, light_bias=0.18)
    sheet.paste(c.im, (3 * P, 0))

    # 4: Freedom Checkpoint Flagpole
    c = HiBitCanvas(P, P)
    c.draw_shaded_rect(43, 14, 51, 88, RAMP_STEEL_LT, outline=True, light_bias=0.10)
    c.draw_capsule(47, 11, 47, 11, 6, 6, RAMP_BRASS, outline=True, light_bias=0.22)
    c.draw_shaded_rect(30, 82, 64, 90, RAMP_STEEL, outline=True)
    sheet.paste(c.im, (4 * P, 0))

    # 5: Stenciled Military Ammo Crate
    c = HiBitCanvas(P, P)
    c.draw_shaded_rect(14, 24, 82, 84, RAMP_OLIVE, outline=True, light_bias=0.06)
    c.draw_shaded_rect(18, 28, 78, 80, RAMP_CAMO, outline=True, light_bias=0.0)
    c.draw_shaded_rect(12, 22, 84, 30, RAMP_STEEL, outline=True)
    c.draw_shaded_rect(34, 44, 62, 62, RAMP_YELLOW, outline=True, light_bias=0.15)
    sheet.paste(c.im, (5 * P, 0))

    # 6: Volatile Oil Drum
    c = HiBitCanvas(P, P)
    c.draw_shaded_rect(22, 16, 74, 86, RAMP_BOOT, outline=True, light_bias=0.04)
    c.draw_shaded_rect(22, 40, 74, 54, RAMP_ORANGE, outline=True, light_bias=0.12)
    for ry in (24, 72):
        c.draw_shaded_rect(19, ry, 77, ry + 5, RAMP_STEEL, outline=True)
    sheet.paste(c.im, (6 * P, 0))

    sheet.save(os.path.join(OUT_DIR, "props_2k.png"))
    print(f"Saved props_2k.png ({sheet.size[0]}x{sheet.size[1]}, 7 Props @ 96x96)")


# ---------------------------------------------------------------------------
# 2K EXPLOSIONS (10 Volumetric Metal-Slug Fireball Frames @ 160x160 = 1600x160)
# ---------------------------------------------------------------------------
def bake_explosions_2k():
    E = 160
    FRAMES = 10
    sheet = Image.new("RGBA", (E * FRAMES, E), CLEAR)
    rng = random.Random(8080)
    puffs = [(rng.uniform(0, math.tau), rng.uniform(0.35, 0.95), rng.uniform(0.45, 0.85)) for _ in range(12)]

    for f in range(FRAMES):
        t = f / (FRAMES - 1)
        c = HiBitCanvas(E, E)
        cx, cy = E // 2, E // 2
        expand = math.sin(min(1.0, t * 1.35) * math.pi * 0.5) * 58 + 14

        # Billowing outer dark smoke clouds
        if f >= 2:
            for ang, dist, sz in puffs:
                r = expand * sz * (0.55 + 0.45 * t) * (1.15 - t * 0.45)
                if r > 4:
                    px = cx + math.cos(ang) * expand * dist * (0.65 + 0.5 * t)
                    py = cy + math.sin(ang) * expand * dist * (0.65 + 0.5 * t) - t * 12
                    c.draw_capsule(px, py, px, py, r, r, RAMP_SMOKE, outline=(f < 7), light_bias=-0.05)

        # Roaring red/orange fireball lobes
        if f < 8:
            fire_s = 1.0 - max(0.0, (t - 0.35) / 0.55)
            for ang, dist, sz in puffs[:9]:
                r = expand * sz * 0.65 * fire_s
                if r > 3:
                    px = cx + math.cos(ang + 0.4) * expand * dist * 0.58
                    py = cy + math.sin(ang + 0.4) * expand * dist * 0.58 - t * 6
                    c.draw_capsule(px, py, px, py, r, r, RAMP_RED if f >= 4 else RAMP_ORANGE, outline=False, light_bias=0.18)

        # Blinding white-gold plasma core
        if f < 5:
            cr = (1.0 - f / 5.0) * 44 + 10
            c.draw_capsule(cx, cy, cx, cy, cr, cr, RAMP_GOLD_LT, outline=False, light_bias=0.45)

        # Flying pixel sparks
        if f < 7:
            for si in range(12):
                a = si * (math.tau / 12.0) + f * 0.15
                sd = expand * (0.9 + (si % 3) * 0.2)
                sx, sy = cx + math.cos(a) * sd, cy + math.sin(a) * sd
                c.draw_capsule(sx, sy, sx + math.cos(a) * 6, sy + math.sin(a) * 6, 2.5, 1.0, RAMP_GOLD_LT, outline=False, light_bias=0.4)

        sheet.paste(c.im, (f * E, 0))

    sheet.save(os.path.join(OUT_DIR, "explosions_2k.png"))
    print(f"Saved explosions_2k.png ({sheet.size[0]}x{sheet.size[1]}, {FRAMES} frames @ 160x160)")


# ---------------------------------------------------------------------------
# 2K METAL-SLUG-SCALE BOSSES & EVAC CHOPPER (1024x1024 Atlas)
# Exact 4x coordinate match of old 256x256 layout so Odin mapping is crystal clear!
# ---------------------------------------------------------------------------
def bake_bosses_2k():
    atlas = Image.new("RGBA", (1024, 1024), CLEAR)

    # 1. IRONCLAD TANK HULL @ (0, 0, 384, 224)
    c = HiBitCanvas(384, 224)
    # Armored Track Housing & 6 Heavy Steel Road Wheels!
    c.draw_shaded_poly([(24, 132), (360, 132), (344, 210), (40, 210)], RAMP_BOOT, outline=True)
    for wx in range(62, 330, 50):
        c.draw_capsule(wx, 174, wx, 174, 24, 24, RAMP_STEEL, outline=True, light_bias=0.05)
        c.draw_capsule(wx, 174, wx, 174, 11, 11, RAMP_STEEL_LT, outline=True, light_bias=0.14)
    # Sloped Armored Hull + Side Skirts + Glowing Exhaust Vents
    c.draw_shaded_poly([(18, 128), (58, 72), (318, 72), (368, 128), (356, 152), (24, 152)], RAMP_SLATE, outline=True, light_bias=0.06)
    c.draw_shaded_poly([(70, 32), (298, 32), (318, 74), (58, 74)], RAMP_CAMO, outline=True, light_bias=0.08)
    for rx in range(74, 300, 32):
        c.draw_capsule(rx, 96, rx, 96, 3.5, 3.5, RAMP_STEEL_LT, outline=True)
    c.draw_shaded_rect(152, 86, 228, 120, RAMP_CRIMSON, outline=True, light_bias=0.12)
    c.draw_shaded_rect(322, 82, 348, 112, RAMP_ORANGE, outline=True, light_bias=0.22)
    atlas.paste(c.im, (0, 0))

    # Tank Main Turret @ (384, 0, 192, 96)
    c = HiBitCanvas(192, 96)
    c.draw_shaded_rect(4, 36, 98, 56, RAMP_STEEL_LT, outline=True, light_bias=0.12)
    c.draw_shaded_rect(0, 30, 18, 62, RAMP_STEEL, outline=True)
    c.draw_shaded_poly([(86, 18), (176, 18), (186, 78), (82, 78)], RAMP_CAMO, outline=True, light_bias=0.08)
    c.draw_shaded_rect(112, 6, 156, 20, RAMP_STEEL, outline=True)
    atlas.paste(c.im, (384, 0))

    # Tank Roof MG Pod @ (384, 112, 96, 64)
    c = HiBitCanvas(96, 64)
    c.draw_shaded_rect(4, 24, 52, 36, RAMP_STEEL_LT, outline=True)
    c.draw_shaded_rect(42, 14, 90, 52, RAMP_STEEL, outline=True, light_bias=0.06)
    atlas.paste(c.im, (384, 112))

    # 2. APOCALYPSE GUNSHIP @ (0, 256, 512, 224)
    c = HiBitCanvas(512, 224)
    # Tail boom & vertical stabilizer
    c.draw_shaded_poly([(270, 88), (484, 62), (496, 96), (274, 132)], RAMP_SLATE, outline=True, light_bias=0.04)
    c.draw_shaded_poly([(456, 20), (498, 20), (506, 98), (464, 98)], RAMP_CRIMSON, outline=True, light_bias=0.08)
    # Armored Hind Fuselage
    c.draw_shaded_poly([(38, 126), (110, 56), (310, 52), (344, 118), (308, 168), (88, 174), (24, 150)], RAMP_SLATE, outline=True, light_bias=0.08)
    # Glowing Tinted Armored Canopy
    c.draw_shaded_poly([(52, 118), (118, 68), (188, 68), (178, 122)], RAMP_CYAN, outline=True, light_bias=0.18)
    # Crimson War Stripes & Twin Turbine Intakes
    c.draw_shaded_rect(198, 68, 304, 102, RAMP_CRIMSON, outline=True, light_bias=0.10)
    c.draw_shaded_rect(210, 118, 294, 152, RAMP_STEEL, outline=True)
    # Stub Weapon Wing
    c.draw_shaded_poly([(176, 134), (296, 142), (288, 178), (168, 168)], RAMP_STEEL, outline=True, light_bias=0.06)
    atlas.paste(c.im, (0, 256))

    # Gunship Rocket Pod @ (528, 256, 112, 80) & Minigun Pod @ (528, 352, 112, 80)
    for py, col_r in ((256, RAMP_RED), (352, RAMP_STEEL_LT)):
        c = HiBitCanvas(112, 80)
        c.draw_shaded_rect(14, 16, 102, 64, RAMP_STEEL, outline=True, light_bias=0.06)
        c.draw_shaded_rect(4, 24, 24, 56, col_r, outline=True, light_bias=0.15)
        atlas.paste(c.im, (528, py))

    # 3. OMEGA-MECH DREADNOUGHT @ (0, 512, 384, 448)
    c = HiBitCanvas(384, 448)
    # Colossal Armored Bipedal Legs & Hydraulic Pistons!
    for lx in (96, 232):
        c.draw_shaded_poly([(lx, 260), (lx + 64, 260), (lx + 72, 386), (lx - 10, 386)], RAMP_SLATE, outline=True, light_bias=0.05)
        c.draw_shaded_rect(lx - 22, 382, lx + 82, 434, RAMP_STEEL, outline=True, light_bias=0.08)
        c.draw_shaded_rect(lx + 16, 306, lx + 48, 344, RAMP_CRIMSON, outline=True)
    # Pelvis & Heavy Dreadnought Torso
    c.draw_shaded_poly([(76, 218), (308, 218), (288, 276), (96, 276)], RAMP_STEEL, outline=True)
    c.draw_shaded_poly([(38, 68), (346, 68), (318, 224), (66, 224)], RAMP_SLATE, outline=True, light_bias=0.08)
    # Massive Armored Shoulder Pauldrons
    c.draw_shaded_poly([(10, 52), (108, 44), (100, 154), (14, 148)], RAMP_CRIMSON, outline=True, light_bias=0.10)
    c.draw_shaded_poly([(276, 44), (374, 52), (370, 148), (284, 154)], RAMP_CRIMSON, outline=True, light_bias=0.04)
    # Glowing Blue-Cyan Reactor Core in Chest!
    c.draw_capsule(192, 156, 192, 156, 36, 36, RAMP_STEEL, outline=True)
    c.draw_capsule(192, 156, 192, 156, 24, 24, RAMP_CYAN, outline=True, light_bias=0.35)
    # Menacing Horned Mech Head + Red Visor
    c.draw_shaded_poly([(128, 12), (256, 12), (268, 76), (116, 76)], RAMP_STEEL, outline=True, light_bias=0.10)
    c.draw_shaded_rect(138, 34, 246, 56, RAMP_RED, outline=True, light_bias=0.30)
    atlas.paste(c.im, (0, 512))

    # Omega-Mech Destructible Weapon Arms @ (416, 512 / 640 / 768)
    for idx, (ay, aw, ah, acc) in enumerate([(512, 128, 112, RAMP_RED), (640, 128, 112, RAMP_ORANGE), (768, 112, 112, RAMP_CYAN)]):
        c = HiBitCanvas(aw, ah)
        c.draw_shaded_rect(12, 14, aw - 12, ah - 14, RAMP_STEEL, outline=True, light_bias=0.06)
        c.draw_shaded_rect(4, 34, 42, ah - 34, acc, outline=True, light_bias=0.22)
        atlas.paste(c.im, (416, ay))

    # 4. EVACUATION HUEY HELICOPTER @ (608, 512, 384, 192)
    c = HiBitCanvas(384, 192)
    # Landing Skids
    c.draw_shaded_rect(64, 168, 256, 180, RAMP_STEEL, outline=True)
    c.draw_shaded_rect(108, 134, 120, 170, RAMP_STEEL, outline=True)
    c.draw_shaded_rect(206, 134, 218, 170, RAMP_STEEL, outline=True)
    # Tail boom
    c.draw_shaded_poly([(240, 68), (372, 44), (378, 74), (242, 108)], RAMP_CAMO, outline=True, light_bias=0.04)
    c.draw_shaded_poly([(348, 16), (376, 16), (380, 74), (354, 74)], RAMP_CAMO, outline=True, light_bias=0.08)
    # Huey Hull
    c.draw_shaded_poly([(24, 114), (72, 46), (254, 46), (272, 124), (240, 146), (52, 146)], RAMP_CAMO, outline=True, light_bias=0.08)
    # Cockpit Glass
    c.draw_shaded_poly([(38, 108), (78, 56), (128, 56), (120, 112)], RAMP_CYAN, outline=True, light_bias=0.18)
    # Open Rescue Cargo Bay + Patriotic White Star
    c.draw_shaded_rect(134, 68, 212, 132, RAMP_BOOT, outline=True)
    c.draw_capsule(236, 94, 236, 94, 13, 13, RAMP_GOLD_LT, outline=True, light_bias=0.25)
    atlas.paste(c.im, (608, 512))

    # 5. MISSION RADAR / REACTOR CORE @ (608, 736, 160, 192)
    c = HiBitCanvas(160, 192)
    c.draw_shaded_rect(18, 152, 142, 186, RAMP_STEEL, outline=True)
    c.draw_shaded_rect(34, 34, 126, 154, RAMP_SLATE, outline=True, light_bias=0.06)
    c.draw_shaded_rect(48, 48, 112, 140, RAMP_RED, outline=True, light_bias=0.25)
    c.draw_capsule(80, 94, 80, 94, 22, 22, RAMP_GOLD_LT, outline=False, light_bias=0.45)
    c.draw_shaded_poly([(28, 34), (80, 4), (132, 34)], RAMP_STEEL_LT, outline=True)
    atlas.paste(c.im, (608, 736))

    atlas.save(os.path.join(OUT_DIR, "bosses_2k.png"))
    print(f"Saved bosses_2k.png ({atlas.size[0]}x{atlas.size[1]}, Metal-Slug-scale 2K Bosses)")


def save_world_preview():
    """Assemble a clean preview sheet of Enemies, Tilesets, Props, Explosions & Bosses."""
    prev = Image.new("RGBA", (1024, 640), (20, 22, 30, 255))
    en = Image.open(os.path.join(OUT_DIR, "enemies_2k.png"))
    for i in range(6):
        prev.paste(en.crop((0, i * 144, 144, (i + 1) * 144)), (i * 144, 0))
    ts = Image.open(os.path.join(OUT_DIR, "tilesets_2k.png"))
    prev.paste(ts.crop((0, 0, 1024, 128)), (0, 152))
    pr = Image.open(os.path.join(OUT_DIR, "props_2k.png"))
    prev.paste(pr, (0, 288))
    ex = Image.open(os.path.join(OUT_DIR, "explosions_2k.png"))
    for idx, f in enumerate([1, 3, 5, 7]):
        prev.paste(ex.crop((f * 160, 0, (f + 1) * 160, 160)).resize((128, 128), Image.Resampling.NEAREST), (680 + (idx % 2) * 140, 280 + (idx // 2) * 140))
    bs = Image.open(os.path.join(OUT_DIR, "bosses_2k.png"))
    prev.paste(bs.crop((0, 0, 384, 224)).resize((280, 164), Image.Resampling.NEAREST), (10, 420))
    prev.paste(bs.crop((0, 256, 512, 480)).resize((340, 150), Image.Resampling.NEAREST), (310, 425))
    prev.save(os.path.join(OUT_DIR, "..", "preview_world_2k.png"))


if __name__ == "__main__":
    bake_reference_cutout()
    bake_bros_2k()
    bake_enemies_2k()
    bake_tilesets_2k()
    bake_props_2k()
    bake_explosions_2k()
    bake_bosses_2k()
    save_world_preview()
    print("ALL 2K MODERN HI-BIT SPRITE ATLASES BAKED SUCCESSFULLY!")
