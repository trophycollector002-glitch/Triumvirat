#!/usr/bin/env python3
"""
Representative Board Preview Generator for Triumvirat.
Composes representative board grids from tile assets to evaluate visual
consistency, seamless repetition, and readability at 100% and 50% display scales.
"""

import argparse
import os
import sys
from PIL import Image, ImageDraw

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

def load_preview_tiles(paths):
    tiles = {}
    for name, path in paths.items():
        with Image.open(path) as source:
            if source.size != (128, 128):
                raise ValueError(f"{path} must be 128x128")
            tiles[name] = source.convert("RGBA")
    return tiles


def compose_tile_grid(tiles, width, height, layout):
    image = Image.new("RGBA", (width * 128, height * 128), (20, 23, 31, 255))
    for y in range(height):
        for x in range(width):
            name = layout.get((x, y), "ground")
            if name is not None:
                image.paste(tiles[name], (x * 128, y * 128))
    return image


def generate_road_previews(ground_path, house_path, roads_dir, output_dir):
    tiles = load_preview_tiles({
        "ground": ground_path, "house": house_path,
        **{name: os.path.join(roads_dir, f"{name}.png")
           for name in ("straight_road", "road_curve", "road_end")},
    })

    def save_scales(image, stem):
        image.save(os.path.join(output_dir, f"{stem}_100.png"))
        half = image.resize((image.width // 2, image.height // 2), Image.Resampling.NEAREST)
        half.save(os.path.join(output_dir, f"{stem}_50.png"))

    os.makedirs(output_dir, exist_ok=True)
    detail_layout = {
        **{(x, 0): "straight_road" for x in range(1, 5)},
        (1, 2): "house", (2, 2): "road_curve", (3, 2): "straight_road",
        (4, 2): "road_end", (5, 2): "house",
        (0, 3): "house", (5, 4): "house", (6, 4): "house",
    }
    detail = compose_tile_grid(tiles, 7, 5, detail_layout)
    save_scales(detail, "road_detail")
    seam = detail.crop((3 * 128 - 32, 2 * 128 + 36, 4 * 128 + 32, 2 * 128 + 92))
    seam.resize((seam.width * 3, seam.height * 3), Image.Resampling.NEAREST).save(
        os.path.join(output_dir, "road_contacts_300.png"))

    board_layout = {
        **{(x, y + 3): name for (x, y), name in detail_layout.items()},
        **{(x, 9): "straight_road" for x in range(5, 10)},
        (4, 9): "road_curve", (10, 9): "road_end",
        (0, 5): "house", (11, 5): "house", (8, 2): "house", (9, 2): "house",
        (7, 7): "house", (3, 10): "house", (9, 10): "house", (10, 10): "house",
    }
    save_scales(compose_tile_grid(tiles, 12, 12, board_layout), "road_board_12x12")
    print(f"Saved road composition previews: {output_dir}")


def generate_economic_previews(tiles_dir, output_dir):
    tiles = load_preview_tiles({
        name: os.path.join(tiles_dir, f"{name}.png")
        for name in ("ground", "house", "straight_road", "road_curve", "road_end", "bank", "trading_post")
    })
    os.makedirs(output_dir, exist_ok=True)

    def save_scales(image, stem):
        image.save(os.path.join(output_dir, f"{stem}_100.png"))
        detail = image.resize((image.width * 2, image.height * 2), Image.Resampling.NEAREST)
        detail.save(os.path.join(output_dir, f"{stem}_200.png"))

    board = compose_tile_grid(tiles, 5, 4, {
        (0, 0): "house", (1, 0): "road_curve", (2, 0): "straight_road",
        (3, 0): "road_end", (4, 0): "house", (1, 1): None,
        (0, 2): "house", (1, 2): "bank", (2, 2): "bank", (3, 2): "trading_post",
        (1, 3): "bank", (2, 3): "house", (3, 3): None,
    })
    save_scales(board, "economic_board")

    # All production North edges are Grass. Rotate the East contact onto North
    # without reversing its profile. This reference is used only in the preview.
    tiles["technical_north"] = tiles["straight_road"].transpose(Image.Transpose.ROTATE_90)
    pair = compose_tile_grid(tiles, 1, 2, {(0, 0): "trading_post", (0, 1): "technical_north"})
    for composition, stem in (
        (pair, "technical_road_connection"),
        (pair.crop((16, 104, 112, 152)), "technical_road_seam"),
    ):
        labeled = Image.new("RGBA", (composition.width, composition.height + 32), (20, 23, 31, 255))
        labeled.paste(composition, (0, 32))
        ImageDraw.Draw(labeled).multiline_text(
            (4, 3), "TECHNICAL ONLY\nRotated road", fill="white", spacing=1
        )
        save_scales(labeled, stem)


def main():
    parser = argparse.ArgumentParser(description="Triumvirat Board Preview Generator")
    parser.add_argument("--ground", default="assets/tiles/ground.png", help="Path to ground tile PNG")
    parser.add_argument("--house", default="assets/tiles/house.png", help="Path to house tile PNG")
    parser.add_argument("--output-dir", default="build/previews", help="Output directory for previews")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--roads-dir", help="Generate the I02 compositions from the road tiles in this directory")
    modes.add_argument("--economic-dir", help="Generate the I04 compositions from the production tiles in this directory")
    args = parser.parse_args()

    try:
        if args.economic_dir:
            generate_economic_previews(args.economic_dir, args.output_dir)
        elif args.roads_dir:
            generate_road_previews(args.ground, args.house, args.roads_dir, args.output_dir)
        else:
            generate_board_preview(args.ground, args.house, args.output_dir)
    except Exception as e:
        print(f"Error generating board previews: {e}", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
