#!/usr/bin/env python3
"""
Visual Evidence and Preview Generator for Iteration I05-P03 (Merchant Tile Assets).
Generates standalone preview images under build/previews/i05-p03/:
- Individual merchant tiles at 100%, 200%, and 400% (nearest-neighbor).
- Individual and overview connected road layouts for each merchant.
- A representative board composition containing both existing and new buildings.
- Technical pixel-level road seam comparisons.
"""

import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


REPO_ROOT = Path(__file__).resolve().parents[2]
TILES_DIR = REPO_ROOT / "assets" / "tiles"
OUTPUT_DIR = REPO_ROOT / "build" / "previews" / "i05-p03"

TILE_SIZE = 128


def load_tiles() -> dict:
    tiles = {}
    for path in TILES_DIR.glob("*.png"):
        tiles[path.stem] = Image.open(path).convert("RGBA")
    return tiles


def save_scales(image: Image.Image, name_stem: str, out_dir: Path, scales: tuple = (1, 2)) -> None:
    for s in scales:
        pct = int(s * 100)
        target_size = (image.width * s, image.height * s)
        scaled = image.resize(target_size, Image.Resampling.NEAREST)
        path = out_dir / f"{name_stem}_{pct}.png"
        scaled.save(path, "PNG")
        print(f"Saved: {path}")


def generate_individual_previews(tiles: dict, out_dir: Path) -> None:
    merchants = ["general_market", "materials_merchant", "merchants_guild"]
    for name in merchants:
        img = tiles[name]
        save_scales(img, name, out_dir, scales=(1, 2, 4))

    # Overview comparison strip of the three merchant tiles side by side
    strip = Image.new("RGBA", (TILE_SIZE * 3, TILE_SIZE), (0, 0, 0, 0))
    for i, name in enumerate(merchants):
        strip.paste(tiles[name], (i * TILE_SIZE, 0))
    save_scales(strip, "merchant_tiles_overview", out_dir, scales=(1, 2, 4))


def compose_grid(tiles: dict, layout: dict, width: int, height: int, default_tile: str = "ground") -> Image.Image:
    canvas = Image.new("RGBA", (width * TILE_SIZE, height * TILE_SIZE), (0, 0, 0, 255))
    default_img = tiles.get(default_tile, tiles["ground"])
    for y in range(height):
        for x in range(width):
            canvas.paste(default_img, (x * TILE_SIZE, y * TILE_SIZE))
    for (x, y), tile_name in layout.items():
        if tile_name in tiles:
            canvas.paste(tiles[tile_name], (x * TILE_SIZE, y * TILE_SIZE))
    return canvas


def generate_connection_previews(tiles: dict, out_dir: Path) -> None:
    # 1. General Market (South road connected to straight_road_90)
    gm_layout = {
        (1, 0): "general_market",
        (1, 1): "straight_road_90",
        (1, 2): "straight_road_90",
    }
    gm_img = compose_grid(tiles, gm_layout, width=3, height=3)
    save_scales(gm_img, "connection_general_market", out_dir, scales=(1, 2))

    # 2. Materials Merchant (North and South roads connected to straight_road_90)
    mm_layout = {
        (1, 0): "straight_road_90",
        (1, 1): "materials_merchant",
        (1, 2): "straight_road_90",
    }
    mm_img = compose_grid(tiles, mm_layout, width=3, height=3)
    save_scales(mm_img, "connection_materials_merchant", out_dir, scales=(1, 2))

    # 3. Merchants Guild (West and East roads connected to straight_road, South connected to straight_road_90)
    mg_layout = {
        (0, 1): "straight_road",
        (1, 1): "merchants_guild",
        (2, 1): "straight_road",
        (1, 2): "straight_road_90",
    }
    mg_img = compose_grid(tiles, mg_layout, width=3, height=3)
    save_scales(mg_img, "connection_merchants_guild", out_dir, scales=(1, 2))

    # Combined 3-merchant street layout
    street_layout = {
        # East-West road corridor passing through Merchants Guild
        (0, 1): "straight_road",
        (1, 1): "merchants_guild",
        (2, 1): "straight_road",
        (3, 1): "road_curve_90",
        # North-South road corridor passing through Materials Merchant
        (3, 0): "straight_road_90",
        (3, 2): "materials_merchant",
        (3, 3): "straight_road_90",
        (3, 4): "road_curve_180",
        # West corridor leading to General Market
        (2, 4): "straight_road",
        (1, 4): "road_curve_270",
        (1, 3): "general_market",
        # Decorative surrounding buildings
        (0, 0): "house",
        (2, 0): "bank",
        (0, 2): "trading_post",
    }
    street_img = compose_grid(tiles, street_layout, width=5, height=5)
    save_scales(street_img, "merchants_street_composition", out_dir, scales=(1, 2))


def generate_representative_board(tiles: dict, out_dir: Path) -> None:
    # 12x12 representative production board incorporating all 9 building/road definitions
    board_w, board_h = 12, 12
    board_layout = {
        # Player 1 Territory (West)
        (0, 5): "house",
        (0, 4): "house",
        (0, 6): "house",
        (1, 5): "straight_road",
        (2, 5): "trading_post",
        (2, 6): "straight_road_90",
        (2, 7): "road_curve_180",
        (1, 7): "straight_road",
        (0, 7): "bank",
        # Commercial Quarter (Center-North)
        (4, 3): "straight_road_90",
        (4, 4): "materials_merchant",
        (4, 5): "straight_road_90",
        (4, 6): "road_curve_270",
        (5, 6): "straight_road",
        (6, 6): "merchants_guild",
        (7, 6): "straight_road",
        (8, 6): "road_curve_90",
        (8, 7): "straight_road_90",
        (8, 8): "road_curve_180",
        (7, 8): "straight_road",
        (6, 8): "road_curve_270",
        (6, 7): "straight_road_90",
        # Market Square (Center-South)
        (5, 2): "general_market",
        (5, 3): "straight_road_90",
        (5, 4): "road_curve_180",
        (4, 2): "house",
        (6, 2): "bank",
        # Player 2 Territory (East)
        (11, 5): "house",
        (11, 4): "house",
        (11, 6): "house",
        (10, 5): "straight_road",
        (9, 5): "trading_post",
        (9, 4): "house",
        (10, 3): "bank",
    }

    board = compose_grid(tiles, board_layout, width=board_w, height=board_h)
    save_scales(board, "representative_board_12x12", out_dir, scales=(1, 2))

    # 50% scale representation (gameplay zoom)
    half = board.resize((board.width // 2, board.height // 2), Image.Resampling.NEAREST)
    half_path = out_dir / "representative_board_12x12_50.png"
    half.save(half_path, "PNG")
    print(f"Saved: {half_path}")


def generate_technical_seam_comparisons(tiles: dict, out_dir: Path) -> None:
    """Extract and display 2-pixel wide boundary seams at 1x and 4x magnification."""
    # We examine 4 primary seams:
    # 1. General Market (S) <-> Straight Road 90 (N)
    # 2. Materials Merchant (N) <-> Straight Road 90 (S)
    # 3. Merchants Guild (W) <-> Straight Road (E)
    # 4. Merchants Guild (E) <-> Straight Road (W)

    gm = tiles["general_market"]
    mm = tiles["materials_merchant"]
    mg = tiles["merchants_guild"]
    sr = tiles["straight_road"]
    sr90 = tiles["straight_road_90"]

    seam_w = 32
    # Each seam crop will be 32 px wide (the contact) x 16 px tall (8 px of each tile)
    seams = [
        ("GM_S_to_SR90_N", gm.crop((48, 120, 80, 128)), sr90.crop((48, 0, 80, 8))),
        ("MM_N_to_SR90_S", sr90.crop((48, 120, 80, 128)), mm.crop((48, 0, 80, 8))),
        ("MG_S_to_SR90_N", mg.crop((48, 120, 80, 128)), sr90.crop((48, 0, 80, 8))),
    ]

    panel_w = 32 * len(seams) + 8 * (len(seams) + 1)
    panel_h = 16 + 16
    panel = Image.new("RGBA", (panel_w, panel_h), (25, 28, 36, 255))

    for idx, (label, top_crop, bottom_crop) in enumerate(seams):
        x = 8 + idx * (32 + 8)
        panel.paste(top_crop, (x, 8))
        panel.paste(bottom_crop, (x, 24))

    save_scales(panel, "technical_road_seams", out_dir, scales=(1, 4))


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    tiles = load_tiles()
    print(f"Loaded {len(tiles)} tiles from {TILES_DIR}")

    generate_individual_previews(tiles, OUTPUT_DIR)
    generate_connection_previews(tiles, OUTPUT_DIR)
    generate_representative_board(tiles, OUTPUT_DIR)
    generate_technical_seam_comparisons(tiles, OUTPUT_DIR)
    print("\nAll review images generated successfully in build/previews/i05-p03/")


if __name__ == "__main__":
    main()
