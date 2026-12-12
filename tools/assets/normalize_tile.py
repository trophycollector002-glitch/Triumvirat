#!/usr/bin/env python3
"""
Asset Normalization Tool for Triumvirat.
Processes candidate raw images into engine-ready 128x128 RGBA tiles:
- Validates or resamples to 128x128 using appropriate filtering.
- Ensures strict RGBA color mode.
- Archives raw source images in an uncommitted / preserved folder.
- Optionally composites transparent sprites onto a base terrain tile.
"""

import argparse
import os
import shutil
import sys
from PIL import Image

def normalize_tile(
    input_path: str,
    output_path: str,
    base_ground_path: str = None,
    archive_dir: str = "assets/raw",
    resample_mode: str = "nearest"
) -> None:
    if not os.path.exists(input_path):
        raise FileNotFoundError(f"Input image not found: {input_path}")

    # 1. Archive raw input
    os.makedirs(archive_dir, exist_ok=True)
    raw_archive_target = os.path.join(archive_dir, os.path.basename(input_path))
    if not os.path.exists(raw_archive_target) and os.path.abspath(input_path) != os.path.abspath(raw_archive_target):
        shutil.copy2(input_path, raw_archive_target)
        print(f"Archived raw input to: {raw_archive_target}")

    # 2. Open and inspect
    img = Image.open(input_path).convert("RGBA")
    w, h = img.size

    # Choose resampling filter
    filter_map = {
        "nearest": Image.Resampling.NEAREST,
        "bilinear": Image.Resampling.BILINEAR,
        "bicubic": Image.Resampling.BICUBIC,
        "lanczos": Image.Resampling.LANCZOS,
    }
    resample_filter = filter_map.get(resample_mode.lower(), Image.Resampling.NEAREST)

    # If larger than 128x128, resize appropriately
    if (w, h) != (128, 128):
        print(f"Resizing from {w}x{h} to 128x128 using {resample_mode} filter...")
        # If square, direct resize
        if w == h:
            img = img.resize((128, 128), resample_filter)
        else:
            # Crop center square first
            min_dim = min(w, h)
            left = (w - min_dim) // 2
            top = (h - min_dim) // 2
            img = img.crop((left, top, left + min_dim, top + min_dim))
            img = img.resize((128, 128), resample_filter)

    # 3. Optional composition onto base ground
    if base_ground_path:
        if not os.path.exists(base_ground_path):
            raise FileNotFoundError(f"Base ground tile not found: {base_ground_path}")
        ground_img = Image.open(base_ground_path).convert("RGBA")
        if ground_img.size != (128, 128):
            ground_img = ground_img.resize((128, 128), Image.Resampling.NEAREST)

        # Composite building over ground
        composite = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        composite.paste(ground_img, (0, 0))
        composite.paste(img, (0, 0), img)
        img = composite
        print(f"Composited building over base terrain: {base_ground_path}")

    # 4. Save normalized PNG RGBA
    os.makedirs(os.path.dirname(os.path.abspath(output_path)), exist_ok=True)
    img.save(output_path, "PNG")
    print(f"Successfully saved normalized tile (128x128 RGBA): {output_path}")

def main():
    parser = argparse.ArgumentParser(description="Triumvirat Asset Normalizer")
    parser.add_argument("input", help="Path to input raw image")
    parser.add_argument("output", help="Path to destination tile PNG")
    parser.add_argument("--base-ground", help="Optional ground tile PNG to composite onto")
    parser.add_argument("--archive-dir", default="assets/raw", help="Folder to preserve raw source")
    parser.add_argument("--filter", default="nearest", choices=["nearest", "bilinear", "bicubic", "lanczos"], help="Resampling filter")
    args = parser.parse_args()

    try:
        normalize_tile(args.input, args.output, args.base_ground, args.archive_dir, args.filter)
    except Exception as e:
        print(f"Normalization failed: {e}", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
