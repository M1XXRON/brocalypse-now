#!/usr/bin/env python3
"""
BROCALYPSE NOW — 2K Modern Hi-Bit Biome & Boss Asset Pipeline (macOS PIL/NumPy)
Follows .agents/skills/hibit-2k-sprite-pipeline/SKILL.md guardrails strictly.
"""
import argparse
import os
import sys
from collections import deque
import numpy as np
from PIL import Image


def load_rgb(path: str) -> np.ndarray:
    return np.array(Image.open(path).convert("RGB"), dtype=np.int16)


def border_flood_cutout(
    rgb: np.ndarray,
    seed_tol: float = 16.0,
    fill_tol: float = 14.0,
    defringe_tol: float = 18.0,
    top_only: bool = False,
    clear_interior: bool = False,
    interior_tol: float = 10.5,
    interior_min_px: int = 250,
    sample_coord: tuple[int, int] | None = None,
) -> Image.Image:
    h, w, _ = rgb.shape
    if sample_coord is None:
        # Median of 4 corners (or top 2 corners if top_only)
        if top_only:
            pts = [rgb[2, 2], rgb[2, w - 3], rgb[2, w // 2]]
        else:
            pts = [rgb[2, 2], rgb[2, w - 3], rgb[h - 3, 2], rgb[h - 3, w - 3]]
        bg = np.median(np.stack(pts, axis=0), axis=0)
    else:
        bg = rgb[sample_coord[1], sample_coord[0]].astype(np.float64)

    diff = rgb.astype(np.float64) - bg[None, None, :]
    dist = np.sqrt(np.sum(diff * diff, axis=2))

    bg_mask = np.zeros((h, w), dtype=bool)
    visited = np.zeros((h, w), dtype=bool)
    q = deque()

    def try_seed(y: int, x: int):
        if not visited[y, x] and dist[y, x] <= seed_tol:
            visited[y, x] = True
            bg_mask[y, x] = True
            q.append((y, x))

    for x in range(w):
        try_seed(0, x)
        if not top_only:
            try_seed(h - 1, x)
    if not top_only:
        for y in range(h):
            try_seed(y, 0)
            try_seed(y, w - 1)
    else:
        # Also seed top 20% of left/right edges so sky corners clear cleanly
        for y in range(min(h, int(h * 0.45))):
            try_seed(y, 0)
            try_seed(y, w - 1)

    while q:
        y, x = q.popleft()
        if y > 0 and not visited[y - 1, x] and dist[y - 1, x] <= fill_tol:
            visited[y - 1, x] = True
            bg_mask[y - 1, x] = True
            q.append((y - 1, x))
        if y + 1 < h and not visited[y + 1, x] and dist[y + 1, x] <= fill_tol:
            visited[y + 1, x] = True
            bg_mask[y + 1, x] = True
            q.append((y + 1, x))
        if x > 0 and not visited[y, x - 1] and dist[y, x - 1] <= fill_tol:
            visited[y, x - 1] = True
            bg_mask[y, x - 1] = True
            q.append((y, x - 1))
        if x + 1 < w and not visited[y, x + 1] and dist[y, x + 1] <= fill_tol:
            visited[y, x + 1] = True
            bg_mask[y, x + 1] = True
            q.append((y, x + 1))

    if clear_interior:
        cand = (~bg_mask) & (dist <= interior_tol)
        c_vis = np.zeros((h, w), dtype=bool)
        ys, xs = np.where(cand)
        for sy, sx in zip(ys.tolist(), xs.tolist()):
            if c_vis[sy, sx]:
                continue
            comp = []
            cq = deque([(sy, sx)])
            c_vis[sy, sx] = True
            while cq:
                cy, cx = cq.popleft()
                comp.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < h and 0 <= nx < w and not c_vis[ny, nx] and cand[ny, nx]:
                        c_vis[ny, nx] = True
                        cq.append((ny, nx))
            if len(comp) >= interior_min_px:
                for cy, cx in comp:
                    bg_mask[cy, cx] = True

    # 1px anti-fringe pass adjacent to background
    if defringe_tol > 0:
        adj = np.zeros((h, w), dtype=bool)
        adj[1:, :] |= bg_mask[:-1, :]
        adj[:-1, :] |= bg_mask[1:, :]
        adj[:, 1:] |= bg_mask[:, :-1]
        adj[:, :-1] |= bg_mask[:, 1:]
        fringe = (~bg_mask) & adj & (dist <= defringe_tol)
        bg_mask |= fringe

    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    rgba[:, :, 3] = np.where(bg_mask, 0, 255).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def crop_and_fit(
    img: Image.Image,
    target_w: int,
    target_h: int,
    pad: int = 4,
    align: str = "bottom",
) -> Image.Image:
    arr = np.array(img)
    alpha = arr[:, :, 3] > 16
    row_cnt = alpha.sum(axis=1)
    col_cnt = alpha.sum(axis=0)
    ys = np.where(row_cnt >= 4)[0]
    xs = np.where(col_cnt >= 4)[0]
    if len(xs) == 0 or len(ys) == 0:
        ys, xs = np.where(alpha)
    if len(xs) == 0 or len(ys) == 0:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    cropped = img.crop((x0, y0, x1, y1))
    cw, ch = cropped.size
    avail_w = max(1, target_w - pad * 2)
    avail_h = max(1, target_h - pad * 2)
    scale = min(avail_w / cw, avail_h / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.NEAREST)
    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    if align == "bottom":
        oy = target_h - pad - nh
    elif align == "top":
        oy = pad
    else:
        oy = (target_h - nh) // 2
    out.paste(resized, (ox, oy), resized)
    return out


def make_horiz_seamless(img: Image.Image, blend_w: int = 16, dither: bool = True) -> Image.Image:
    """Pixel-dithered horizontal wrap so tile/parallax left & right edges match seamlessly."""
    arr = np.array(img.convert("RGBA"))
    h, w, _ = arr.shape
    bw = min(blend_w, w // 4)
    if bw <= 1:
        return img
    # Shift by half width, blend the center seam, then shift back!
    half = w // 2
    rolled = np.roll(arr, half, axis=1).copy()
    # In rolled image, original left edge is at x=half, original right edge is at x=half-1
    # Blend across [half - bw, half + bw) using pixel-art Bayer/ordered dither or smooth mix
    bayer4 = np.array([
        [0, 8, 2, 10],
        [12, 4, 14, 6],
        [3, 11, 1, 9],
        [15, 7, 13, 5],
    ], dtype=np.float32) / 16.0

    # Sample mirrored patch from opposite side of seam
    for dx in range(-bw, bw):
        x = half + dx
        t = (dx + bw) / float(2 * bw)  # 0 at left -> 1 at right
        # Smoothstep weight of the seam replacement
        w_seam = 1.0 - abs(2.0 * t - 1.0)  # 0 at ends, 1 at center
        src_x = (half + bw + (dx + bw)) % w if dx < 0 else (half - bw - (bw - dx)) % w
        if dither:
            for y in range(h):
                thresh = bayer4[y & 3, x & 3]
                if w_seam * 0.85 > thresh:
                    rolled[y, x] = rolled[y, src_x]
        else:
            alpha = w_seam * 0.5
            rolled[:, x, :] = np.clip(
                rolled[:, x, :].astype(np.float32) * (1.0 - alpha)
                + rolled[:, src_x, :].astype(np.float32) * alpha,
                0,
                255,
            ).astype(np.uint8)

    out = np.roll(rolled, -half, axis=1)
    return Image.fromarray(out, mode="RGBA")


def save_slate_card(img: Image.Image, out_path: str, bg=(42, 50, 66)):
    rgba = img.convert("RGBA")
    card = Image.new("RGBA", rgba.size, (*bg, 255))
    card.alpha_composite(rgba)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    card.convert("RGB").save(out_path)


def cmd_parallax_sky(args):
    im = Image.open(args.input).convert("RGBA")
    im = im.resize((1344, 756), Image.Resampling.NEAREST)
    im = make_horiz_seamless(im, blend_w=48, dither=False)
    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    im.save(args.output)
    print(f"Saved sky parallax: {args.output} {im.size}")


def cmd_parallax_layer(args):
    rgb = load_rgb(args.input)
    cut = border_flood_cutout(
        rgb,
        seed_tol=args.seed_tol,
        fill_tol=args.fill_tol,
        defringe_tol=args.defringe_tol,
        top_only=True,
    )
    cut = cut.resize((1344, 756), Image.Resampling.NEAREST)
    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    cut.save(args.output)
    if args.verify:
        save_slate_card(cut, args.verify)
    print(f"Saved transparent parallax layer: {args.output} {cut.size}")


def cmd_earth_3x2(args):
    rgb = load_rgb(args.input)
    h, w, _ = rgb.shape
    # Auto-trim any thin dark solid strip at top if generated with tiny sky margin
    bg = rgb[1, 1].astype(np.float64)
    top_trim = 0
    for y in range(min(h // 4, 160)):
        row = rgb[y].astype(np.float64)
        d = np.sqrt(np.sum((row - bg) ** 2, axis=1))
        if np.mean(d < 20.0) > 0.72:
            top_trim = y + 1
        else:
            break
    im = Image.fromarray(rgb[top_trim:].astype(np.uint8), mode="RGB").convert("RGBA")
    im = im.resize((192, 128), Image.Resampling.NEAREST)
    im = make_horiz_seamless(im, blend_w=12, dither=True)
    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    im.save(args.output)
    print(f"Saved seamless 3x2 earth: {args.output} (top_trim={top_trim}px)")


def build_steel_transition(earth_path: str, steel_tile: Image.Image, out_path: str):
    """Creates jagged pixel-art Earth-to-Steel transition bevel tile (64x64)."""
    earth = Image.open(earth_path).convert("RGBA").crop((0, 0, 64, 64))
    earr = np.array(earth)
    sarr = np.array(steel_tile.convert("RGBA"))
    out = sarr.copy()
    # Left ~24px transitions jaggedly from earth crust into steel with 2px dark outline seam
    rng = np.random.default_rng(1985)
    edge = np.zeros(64, dtype=int)
    cur = 22
    for y in range(64):
        if y < 12:
            cur = 28 + int(rng.integers(-3, 4))
        else:
            cur = int(np.clip(cur + int(rng.integers(-3, 4)), 14, 28))
        edge[y] = cur
    for y in range(64):
        ex = edge[y]
        out[y, :ex] = earr[y, :ex]
        # 2px dark crisp pixel-art outline lip
        for ox in range(ex, min(64, ex + 2)):
            out[y, ox, :3] = (out[y, ox, :3].astype(np.int32) * 35 // 100).astype(np.uint8)
        # 1px highlight on steel side
        if ex + 2 < 64:
            out[y, ex + 2, :3] = np.clip(out[y, ex + 2, :3].astype(np.int32) + 22, 0, 255).astype(np.uint8)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    Image.fromarray(out, mode="RGBA").save(out_path)
    print(f"Saved steel transition tile: {out_path}")


def cmd_struct_tiles(args):
    """
    Slices a 3x2 sheet of 6 architectural tiles:
      (0,0)=Wood, (1,0)=Bridge, (2,0)=Brick,
      (0,1)=Steel, (1,1)=Ladder, (2,1)=Spikes
    Assembles 1024x64 tileset row + 64x64 steel transition tile.
    """
    im = Image.open(args.input).convert("RGB")
    w, h = im.size
    cw, ch = w // 3, h // 2
    earth = Image.open(args.earth).convert("RGBA")

    def get_cell(col: int, row: int, trim_frac: float = 0.03) -> np.ndarray:
        x0 = col * cw + int(cw * trim_frac)
        x1 = (col + 1) * cw - int(cw * trim_frac)
        y0 = row * ch + int(ch * trim_frac)
        y1 = (row + 1) * ch - int(ch * trim_frac)
        return np.array(im.crop((x0, y0, x1, y1)), dtype=np.int16)

    # Full opaque tiles: Wood(5), Brick(7), Steel(8)
    def opaque_64(col: int, row: int) -> Image.Image:
        arr = get_cell(col, row, trim_frac=0.05)
        # Trim dark `#20262e` frame if the generator left a border around each tile
        bg = np.array([32, 38, 46], dtype=np.float64)
        dist = np.sqrt(np.sum((arr.astype(np.float64) - bg) ** 2, axis=2))
        fg = dist > 22.0
        ys, xs = np.where(fg)
        if len(xs) > 100:
            x0, x1 = int(xs.min()), int(xs.max()) + 1
            y0, y1 = int(ys.min()), int(ys.max()) + 1
            sub = arr[y0:y1, x0:x1]
        else:
            sub = arr
        return Image.fromarray(sub.astype(np.uint8), mode="RGB").convert("RGBA").resize((64, 64), Image.Resampling.NEAREST)

    # Transparent cutout tiles: Bridge(6, top-aligned), Ladder(9, full-height), Spikes(10, bottom-aligned)
    def trans_64(col: int, row: int, align: str, clear_int: bool = True) -> Image.Image:
        arr = get_cell(col, row, trim_frac=0.02)
        cut = border_flood_cutout(
            arr,
            seed_tol=20.0,
            fill_tol=16.0,
            defringe_tol=22.0,
            clear_interior=clear_int,
            interior_tol=12.0,
            interior_min_px=80,
        )
        if align == "bridge":
            # Full width (64px) top-anchored platform beam!
            a = np.array(cut)[:, :, 3]
            ys, xs = np.where(a > 16)
            if len(xs) > 0:
                cr = cut.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
                # Scale width to 64, keep proportional height (clamped 16..34)
                nh = int(np.clip(round(cr.height * (64.0 / max(cr.width, 1))), 16, 36))
                rs = cr.resize((64, nh), Image.Resampling.NEAREST)
                out = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
                out.paste(rs, (0, 0), rs)
                return out
        elif align == "ladder":
            # Full height (64px), centered horizontally!
            a = np.array(cut)[:, :, 3]
            ys, xs = np.where(a > 16)
            if len(xs) > 0:
                cr = cut.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
                nw = int(np.clip(round(cr.width * (64.0 / max(cr.height, 1))), 22, 46))
                rs = cr.resize((nw, 64), Image.Resampling.NEAREST)
                out = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
                out.paste(rs, ((64 - nw) // 2, 0), rs)
                return out
        elif align == "spikes":
            # Full width (64px), anchored flush at bottom!
            a = np.array(cut)[:, :, 3]
            ys, xs = np.where(a > 16)
            if len(xs) > 0:
                cr = cut.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
                nh = int(np.clip(round(cr.height * (64.0 / max(cr.width, 1))), 24, 52))
                rs = cr.resize((64, nh), Image.Resampling.NEAREST)
                out = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
                out.paste(rs, (0, 64 - nh), rs)
                return out
        return crop_and_fit(cut, 64, 64, pad=0, align="bottom")

    t_wood   = opaque_64(0, 0)
    t_bridge = trans_64(1, 0, "bridge", clear_int=True)
    t_brick  = opaque_64(2, 0)
    t_steel  = opaque_64(0, 1)
    t_ladder = trans_64(1, 1, "ladder", clear_int=True)
    t_spikes = trans_64(2, 1, "spikes", clear_int=False)

    # Assemble 1024x64 row (16 cols @ 64x64)
    row = Image.new("RGBA", (1024, 64), (0, 0, 0, 0))
    # Cols 0..4: Dirt deep / top / sides from earth_3x2
    row.paste(earth.crop((0, 64, 64, 128)), (0 * 64, 0))
    row.paste(earth.crop((0, 0, 64, 64)),   (1 * 64, 0))
    row.paste(earth.crop((64, 64, 128, 128)), (2 * 64, 0))
    row.paste(earth.crop((128, 64, 192, 128)), (3 * 64, 0))
    row.paste(earth.crop((64, 64, 128, 128)), (4 * 64, 0))
    # Cols 5..10: Architectural tiles
    row.paste(t_wood,   (5 * 64, 0), t_wood)
    row.paste(t_bridge, (6 * 64, 0), t_bridge)
    row.paste(t_brick,  (7 * 64, 0), t_brick)
    row.paste(t_steel,  (8 * 64, 0), t_steel)
    row.paste(t_ladder, (9 * 64, 0), t_ladder)
    row.paste(t_spikes, (10 * 64, 0), t_spikes)

    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    row.save(args.output)
    if args.steel_trans:
        build_steel_transition(args.earth, t_steel, args.steel_trans)
    if args.verify:
        # 2x scaled tile showcase card on slate
        card = Image.new("RGBA", (11 * 128, 128), (42, 50, 66, 255))
        for c in range(11):
            t = row.crop((c * 64, 0, (c + 1) * 64, 64)).resize((128, 128), Image.Resampling.NEAREST)
            card.alpha_composite(t, (c * 128, 0))
        card.convert("RGB").save(args.verify)
    print(f"Saved tileset row: {args.output}")


def cmd_buildings_4x2(args):
    """
    4x2 grid @ 256x256 -> 1024x512 RGBA atlas:
      Cells 0..4: transparent exterior buildings (foot-aligned, pad=4)
      Cells 5..7: full-bleed opaque interior backwalls (256x256)
    """
    im = Image.open(args.input).convert("RGB")
    w, h = im.size
    cw, ch = w // 4, h // 2
    atlas = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))

    for idx in range(8):
        col, row = idx % 4, idx // 4
        cell = im.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
        arr = np.array(cell, dtype=np.int16)
        if idx < 5:
            cut = border_flood_cutout(
                arr,
                seed_tol=18.0,
                fill_tol=15.0,
                defringe_tol=20.0,
                clear_interior=(idx in (1, 2)),  # stilt gaps / booth barrier gap
                interior_tol=11.0,
                interior_min_px=120,
            )
            fitted = crop_and_fit(cut, 256, 256, pad=4, align="bottom")
        else:
            # Trim outer solid `#20262e` frame if present so backwall is 100% full-bleed!
            bg = np.array([32, 38, 46], dtype=np.float64)
            dist = np.sqrt(np.sum((arr.astype(np.float64) - bg) ** 2, axis=2))
            fg = dist > 20.0
            ys, xs = np.where(fg)
            if len(xs) > 400:
                x0, x1 = int(xs.min()) + 2, int(xs.max()) - 1
                y0, y1 = int(ys.min()) + 2, int(ys.max()) - 1
                if x1 > x0 + 32 and y1 > y0 + 32:
                    cell = Image.fromarray(arr[y0:y1, x0:x1].astype(np.uint8), mode="RGB")
            fitted = cell.convert("RGBA").resize((256, 256), Image.Resampling.NEAREST)
        atlas.paste(fitted, (col * 256, row * 256), fitted)

    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    atlas.save(args.output)
    if args.verify:
        save_slate_card(atlas, args.verify)
    print(f"Saved buildings atlas: {args.output}")


def cmd_flora_4x2(args):
    """
    4x2 grid @ 192x192 -> 768x384 RGBA atlas:
      Cells 0..4, 7: bottom-aligned flora/props
      Cells 5, 6: top-aligned hanging vines / icicles / chains!
    """
    im = Image.open(args.input).convert("RGB")
    w, h = im.size
    cw, ch = w // 4, h // 2
    atlas = Image.new("RGBA", (768, 384), (0, 0, 0, 0))

    for idx in range(8):
        col, row = idx % 4, idx // 4
        cell = im.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
        arr = np.array(cell, dtype=np.int16)
        cut = border_flood_cutout(
            arr,
            seed_tol=18.0,
            fill_tol=15.0,
            defringe_tol=20.0,
            clear_interior=True,
            interior_tol=11.0,
            interior_min_px=80,
        )
        align = "top" if idx in (5, 6) else "bottom"
        fitted = crop_and_fit(cut, 192, 192, pad=4, align=align)
        atlas.paste(fitted, (col * 192, row * 192), fitted)

    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    atlas.save(args.output)
    if args.verify:
        save_slate_card(atlas, args.verify)
    print(f"Saved flora/props atlas: {args.output}")


def cmd_boss_256(args):
    """Border flood-fill ONLY (preserves dark treads/armor), saves 1024 master + 256 game PNG."""
    rgb = load_rgb(args.input)
    cut = border_flood_cutout(
        rgb,
        seed_tol=args.seed_tol,
        fill_tol=args.fill_tol,
        defringe_tol=args.defringe_tol,
        clear_interior=args.clear_interior,
        interior_tol=10.5,
        interior_min_px=350,
    )
    os.makedirs(os.path.dirname(args.out_256), exist_ok=True)
    if args.out_1024:
        master = crop_and_fit(cut, 1024, 1024, pad=16, align=args.align)
        master.save(args.out_1024)
    game = crop_and_fit(cut, 256, 256, pad=4, align=args.align)
    game.save(args.out_256)
    if args.verify:
        save_slate_card(game.resize((512, 512), Image.Resampling.NEAREST), args.verify)
    print(f"Saved 2K Boss: {args.out_256}")


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("parallax-sky")
    s.add_argument("--input", required=True)
    s.add_argument("--output", required=True)
    s.set_defaults(func=cmd_parallax_sky)

    s = sub.add_parser("parallax-layer")
    s.add_argument("--input", required=True)
    s.add_argument("--output", required=True)
    s.add_argument("--verify")
    s.add_argument("--seed-tol", type=float, default=18.0)
    s.add_argument("--fill-tol", type=float, default=15.0)
    s.add_argument("--defringe-tol", type=float, default=22.0)
    s.set_defaults(func=cmd_parallax_layer)

    s = sub.add_parser("earth-3x2")
    s.add_argument("--input", required=True)
    s.add_argument("--output", required=True)
    s.set_defaults(func=cmd_earth_3x2)

    s = sub.add_parser("struct-tiles")
    s.add_argument("--input", required=True)
    s.add_argument("--earth", required=True)
    s.add_argument("--output", required=True)
    s.add_argument("--steel-trans")
    s.add_argument("--verify")
    s.set_defaults(func=cmd_struct_tiles)

    s = sub.add_parser("buildings-4x2")
    s.add_argument("--input", required=True)
    s.add_argument("--output", required=True)
    s.add_argument("--verify")
    s.set_defaults(func=cmd_buildings_4x2)

    s = sub.add_parser("flora-4x2")
    s.add_argument("--input", required=True)
    s.add_argument("--output", required=True)
    s.add_argument("--verify")
    s.set_defaults(func=cmd_flora_4x2)

    s = sub.add_parser("boss-256")
    s.add_argument("--input", required=True)
    s.add_argument("--out-256", required=True)
    s.add_argument("--out-1024")
    s.add_argument("--verify")
    s.add_argument("--align", default="bottom")
    s.add_argument("--seed-tol", type=float, default=16.0)
    s.add_argument("--fill-tol", type=float, default=14.0)
    s.add_argument("--defringe-tol", type=float, default=18.0)
    s.add_argument("--clear-interior", action="store_true")
    s.set_defaults(func=cmd_boss_256)

    args = p.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
