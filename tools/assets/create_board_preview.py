#!/usr/bin/env python3
"""
Representative Board Preview Generator for Triumvirat.
Composes representative board grids from tile assets to evaluate visual
consistency, seamless repetition, and readability at 100% and 50% display scales.
"""

import argparse
import os
import sys
from PIL import Image

def generate_board_preview(
    ground_path: str,
    house_path: str,
    output_dir: str = "build/previews"
) -> None:
    if not os.path.exists(ground_path):
        raise FileNotFoundError(f"Ground tile not found: {ground_path}")
    if not os.path.exists(house_path):
        raise FileNotFoundError(f"House tile not found: {house_path}")

    os.makedirs(output_dir, exist_ok=True)

    ground_img = Image.open(ground_path).convert("RGBA")
    house_img = Image.open(house_path).convert("RGBA")

    tile_size = 128
    grid_w, grid_h = 12, 12

    # 1. Full 12x12 Representative Board
    board_img = Image.new("RGBA", (grid_w * tile_size, grid_h * tile_size), (0, 0, 0, 0))

    # Base ground across all cells
    for y in range(grid_h):
        for x in range(grid_w):
            board_img.paste(ground_img, (x * tile_size, y * tile_size))

    # Representative layout with:
    # - Initial player positions: (0, 5) and (11, 5)
    # - Isolated houses: (3, 2), (8, 9)
    # - Orthogonally adjacent pairs/triples: (1, 5), (0, 4), (10, 5), (11, 4)
    # - Compact clusters (2x2): (4, 4), (5, 4), (4, 5), (5, 5)
    # - Linear chains: (6, 8), (7, 8), (8, 8)
    house_coords = [
        # Player 1 initial & early expansion
        (0, 5), (1, 5), (0, 4), (0, 6),
        # Player 2 initial & early expansion
        (11, 5), (10, 5), (11, 4), (11, 6),
        # Isolated houses
        (3, 2), (8, 9),
        # Compact 2x2 cluster
        (4, 4), (5, 4), (4, 5), (5, 5),
        # Linear orthogonal chain
        (6, 8), (7, 8), (8, 8),
    ]

    for hx, hy in house_coords:
        if 0 <= hx < grid_w and 0 <= hy < grid_h:
            board_img.paste(house_img, (hx * tile_size, hy * tile_size), house_img)

    # Save Native 100% scale (1536x1536)
    native_path = os.path.join(output_dir, "board_preview_12x12_100.png")
    board_img.save(native_path, "PNG")
    print(f"Saved native 100% board preview: {native_path}")

    # Save 50% display scale (768x768) using Nearest filter to simulate gameplay pixel scaling
    half_path = os.path.join(output_dir, "board_preview_12x12_50.png")
    half_img = board_img.resize((grid_w * tile_size // 2, grid_h * tile_size // 2), Image.Resampling.NEAREST)
    half_img.save(half_path, "PNG")
    print(f"Saved 50% display scale board preview: {half_path}")

    # 2. Focused 4x4 Detail Composition
    detail_w, detail_h = 4, 4
    detail_img = Image.new("RGBA", (detail_w * tile_size, detail_h * tile_size), (0, 0, 0, 0))
    for y in range(detail_h):
        for x in range(detail_w):
            detail_img.paste(ground_img, (x * tile_size, y * tile_size))

    # Place isolated house at (0, 0), adjacent pair at (2, 0)-(3, 0), cluster at (1, 2)-(2, 2)-(1, 3)-(2, 3)
    detail_houses = [(0, 0), (2, 0), (3, 0), (1, 2), (2, 2), (1, 3), (2, 3)]
    for dx, dy in detail_houses:
        detail_img.paste(house_img, (dx * tile_size, dy * tile_size), house_img)

    detail_path = os.path.join(output_dir, "board_preview_detail_4x4.png")
    detail_img.save(detail_path, "PNG")
    print(f"Saved focused 4x4 detail composition: {detail_path}")

def main():
    parser = argparse.ArgumentParser(description="Triumvirat Board Preview Generator")
    parser.add_argument("--ground", default="assets/tiles/ground.png", help="Path to ground tile PNG")
    parser.add_argument("--house", default="assets/tiles/house.png", help="Path to house tile PNG")
    parser.add_argument("--output-dir", default="build/previews", help="Output directory for previews")
    args = parser.parse_args()

    try:
        generate_board_preview(args.ground, args.house, args.output_dir)
    except Exception as e:
        print(f"Error generating board previews: {e}", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
