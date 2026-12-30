#!/usr/bin/env python3
"""
BROCALYPSE NOW — 2K Modern Hi-Bit 4x2 (8-Frame) Enemy Animation Atlas Builder
Slices a raw 2:1 (4 cols x 2 rows) sprite sheet on flat #20262e background into a
clean, transparent, foot-aligned 640x320 (4x2 @ 160x160) pixel-art animation atlas
with consistent character scale across all 8 frames and a slate QA contact card.
"""
import argparse
import os
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_biome_2k import border_flood_cutout, load_rgb, save_slate_card


def clean_cell_cutout(cell_rgb: np.ndarray, seed_tol: float, fill_tol: float, defringe_tol: float,
                      clear_interior: bool = False, interior_tol: float = 10.5, interior_min_px: int = 180) -> Image.Image:
    return border_flood_cutout(
        cell_rgb,
        seed_tol=seed_tol,
        fill_tol=fill_tol,
        defringe_tol=defringe_tol,
        top_only=False,
        clear_interior=clear_interior,
        interior_tol=interior_tol,
        interior_min_px=interior_min_px,
    )


def remove_edge_bleed(img: Image.Image, max_area: int = 120) -> Image.Image:
    """Remove tiny stray edge islands (e.g. gun barrel tip bleeding from adjacent cell)."""
    from collections import deque
    arr = np.array(img)
    h, w, _ = arr.shape
    opaque = arr[:, :, 3] > 16
    vis = np.zeros((h, w), dtype=bool)
    for sy in range(h):
        for sx in (0, 1, w - 2, w - 1):
            if sx < 0 or sx >= w or not opaque[sy, sx] or vis[sy, sx]:
                continue
            comp = []
            q = deque([(sy, sx)])
            vis[sy, sx] = True
            while q:
                cy, cx = q.popleft()
                comp.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < h and 0 <= nx < w and opaque[ny, nx] and not vis[ny, nx]:
                        vis[ny, nx] = True
                        q.append((ny, nx))
            if len(comp) <= max_area:
                for cy, cx in comp:
                    arr[cy, cx, 3] = 0
    return Image.fromarray(arr, mode="RGBA")


def tight_bbox(img: Image.Image, min_run: int = 3):
    arr = np.array(img)
    alpha = arr[:, :, 3] > 16
    row_cnt = alpha.sum(axis=1)
    col_cnt = alpha.sum(axis=0)
    ys = np.where(row_cnt >= min_run)[0]
    xs = np.where(col_cnt >= min_run)[0]
    if len(xs) == 0 or len(ys) == 0:
        ys, xs = np.where(alpha)
    if len(xs) == 0 or len(ys) == 0:
        return None
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def build_enemy_anim_sheet(
    input_path: str,
    output_path: str,
    verify_path: str | None = None,
    align: str = "bottom",
    seed_tol: float = 17.0,
    fill_tol: float = 14.5,
    defringe_tol: float = 18.5,
    clear_interior: bool = False,
    cell_sz: int = 160,
    pad: int = 4,
    fill_ratio: float = 0.90,
):
    rgb = load_rgb(input_path)
    h, w, _ = rgb.shape

    # First cut the full image once to get clean global background color & border removal,
    # then also refine each of the 8 grid cells individually so internal cell borders are spotless.
    cols, rows = 4, 2
    cw = w / cols
    ch = h / rows

    cropped_cells: list[Image.Image | None] = []
    max_cw = 1
    max_ch = 1

    for r in range(rows):
        for c in range(cols):
            x0 = int(round(c * cw))
            x1 = int(round((c + 1) * cw))
            y0 = int(round(r * ch))
            y1 = int(round((r + 1) * ch))
            sub = rgb[y0:y1, x0:x1]
            cut = clean_cell_cutout(
                sub,
                seed_tol=seed_tol,
                fill_tol=fill_tol,
                defringe_tol=defringe_tol,
                clear_interior=clear_interior,
            )
            cut = remove_edge_bleed(cut, max_area=480)
            bb = tight_bbox(cut, min_run=3)
            if bb is None:
                cropped_cells.append(None)
                continue
            crop = cut.crop(bb)
            cropped_cells.append(crop)
            max_cw = max(max_cw, crop.width)
            max_ch = max(max_ch, crop.height)

    # Use a unified scale across all 8 frames so character height never jitters frame-to-frame!
    avail = int(round((cell_sz - pad * 2) * fill_ratio))
    unified_scale = min(avail / float(max_cw), avail / float(max_ch))

    atlas = Image.new("RGBA", (cell_sz * cols, cell_sz * rows), (0, 0, 0, 0))
    for idx, crop in enumerate(cropped_cells):
        if crop is None:
            continue
        r = idx // cols
        c = idx % cols
        # Clamp per-cell if an extreme pose (e.g. wide fire panic) exceeds cell bounds
        cell_avail = cell_sz - pad * 2
        s = min(unified_scale, cell_avail / float(crop.width), cell_avail / float(crop.height))
        nw = max(1, int(round(crop.width * s)))
        nh = max(1, int(round(crop.height * s)))
        resized = crop.resize((nw, nh), Image.Resampling.NEAREST)
        ox = c * cell_sz + (cell_sz - nw) // 2
        if align == "bottom":
            oy = r * cell_sz + (cell_sz - pad - nh)
        else:
            oy = r * cell_sz + (cell_sz - nh) // 2
        atlas.paste(resized, (ox, oy), resized)

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    atlas.save(output_path)
    print(f"Saved 8-frame enemy atlas: {output_path} {atlas.size} (scale={unified_scale:.3f})")

    if verify_path:
        save_slate_card(atlas, verify_path)
        print(f"Saved QA slate card: {verify_path}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True)
    ap.add_argument("--output", required=True)
    ap.add_argument("--verify", default=None)
    ap.add_argument("--align", choices=["bottom", "center"], default="bottom")
    ap.add_argument("--seed-tol", type=float, default=17.0)
    ap.add_argument("--fill-tol", type=float, default=14.5)
    ap.add_argument("--defringe-tol", type=float, default=18.5)
    ap.add_argument("--clear-interior", action="store_true")
    ap.add_argument("--fill-ratio", type=float, default=0.92)
    args = ap.parse_args()
    build_enemy_anim_sheet(
        input_path=args.input,
        output_path=args.output,
        verify_path=args.verify,
        align=args.align,
        seed_tol=args.seed_tol,
        fill_tol=args.fill_tol,
        defringe_tol=args.defringe_tol,
        clear_interior=args.clear_interior,
        fill_ratio=args.fill_ratio,
    )


if __name__ == "__main__":
    main()
