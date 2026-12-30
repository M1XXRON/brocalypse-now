#!/usr/bin/env python3
"""
BROCALYPSE NOW — 2K Hi-Bit Story Comic Page & Portrait Sheet Processor
- `comic-page`: Resizes a 16:9 2K Hi-Bit 3-panel comic page cleanly to 1344x756 PNG.
- `portraits-2x2`: Slices a 2x2 portrait sheet into four crisp 256x256 PNG portraits.
"""
import argparse
import os
from PIL import Image


def cmd_comic_page(args):
    im = Image.open(args.input).convert("RGB")
    im = im.resize((1344, 756), Image.Resampling.LANCZOS)
    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    im.save(args.output, optimize=True)
    print(f"Saved 2K comic page: {args.output} {im.size}")


def cmd_portraits_2x2(args):
    im = Image.open(args.input).convert("RGB")
    w, h = im.size
    cw, ch = w // 2, h // 2
    names = args.names.split(",")
    if len(names) != 4:
        raise ValueError("--names must provide exactly 4 comma-separated filenames")
    os.makedirs(args.out_dir, exist_ok=True)
    coords = [(0, 0), (1, 0), (0, 1), (1, 1)]
    for (cx, cy), name in zip(coords, names):
        # Trim 2% inner margin to strip any subtle divider frame edge
        mx = int(cw * 0.03)
        my = int(ch * 0.03)
        crop = im.crop((cx * cw + mx, cy * ch + my, (cx + 1) * cw - mx, (cy + 1) * ch - my))
        side = min(crop.width, crop.height)
        ox = (crop.width - side) // 2
        oy = (crop.height - side) // 2
        sq = crop.crop((ox, oy, ox + side, oy + side)).resize((256, 256), Image.Resampling.LANCZOS)
        out_path = os.path.join(args.out_dir, f"{name.strip()}.png")
        sq.save(out_path, optimize=True)
        print(f"Saved portrait: {out_path} {sq.size}")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)

    p1 = sub.add_parser("comic-page")
    p1.add_argument("--input", required=True)
    p1.add_argument("--output", required=True)
    p1.set_defaults(func=cmd_comic_page)

    p2 = sub.add_parser("portraits-2x2")
    p2.add_argument("--input", required=True)
    p2.add_argument("--out-dir", required=True)
    p2.add_argument("--names", required=True)
    p2.set_defaults(func=cmd_portraits_2x2)

    args = ap.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
