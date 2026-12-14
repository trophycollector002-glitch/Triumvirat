#!/usr/bin/env python3
"""Prepare the owner-supplied Bank and Trading Post over the approved I02 contacts."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from normalize_tile import normalize_tile
from prepare_i02_roads import FEATHER_DEPTH, SIZE, START, STOP, apply_contact


NAMES = ("bank", "trading_post")
GRASS_FEATHER = 12


def load_approved_tile(path):
    with Image.open(path) as source:
        image = source.convert("RGBA")
    if image.size != (SIZE, SIZE) or image.getchannel("A").getextrema() != (255, 255):
        raise ValueError(f"{path} must be 128x128 and fully opaque")
    return image


def align_trading_post_road(image):
    # The normalized path runs from x=50 to x=72. Widen it progressively
    # below the entrance, keeping the building and the rest of the tile fixed.
    left, top, right = 36, 92, 92
    output_axis = (left, START, STOP, right)
    source_axis = (left, 50, 73, right)
    mesh = []
    for x1, x2, source_x1, source_x2 in zip(
        output_axis, output_axis[1:], source_axis, source_axis[1:]
    ):
        mesh.append((
            (x1 - left, 0, x2 - left, SIZE - top),
            (x1, top, source_x1, SIZE, source_x2, SIZE, x2, top),
        ))
    approach = image.transform(
        (right - left, SIZE - top), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC
    )
    image.paste(approach, (left, top))


def blend_grass_edges(image, ground, include_south):
    weights = []
    for y in range(SIZE):
        for x in range(SIZE):
            depth = min(x, SIZE - 1 - x, y)
            if include_south:
                depth = min(depth, SIZE - 1 - y)
            weights.append(round(255 * min(depth, GRASS_FEATHER) / GRASS_FEATHER))
    mask = Image.new("L", image.size)
    mask.putdata(weights)
    return Image.composite(image, ground, mask)


def prepare_economic_tiles(source_dir, approved_dir, output_dir):
    for name in NAMES:
        if not (source_dir / f"{name}.png").is_file():
            raise FileNotFoundError(f"Missing owner source: {source_dir / (name + '.png')}")

    ground = load_approved_tile(approved_dir / "ground.png")
    straight = load_approved_tile(approved_dir / "straight_road.png")
    # Use the approved production West contact, including its exact first column.
    master_strip = straight.crop((0, START, FEATHER_DEPTH, STOP))

    prepared = {}
    with TemporaryDirectory() as work:
        for name in NAMES:
            filename = f"{name}.png"
            reduced = Path(work) / filename
            normalize_tile(
                str(source_dir / filename), str(reduced),
                archive_dir=str(source_dir), resample_mode="lanczos",
            )
            tile = load_approved_tile(reduced)
            is_bank = name == "bank"
            if not is_bank:
                align_trading_post_road(tile)
            tile = blend_grass_edges(tile, ground, include_south=is_bank)
            if not is_bank:
                apply_contact(tile, ground, "S", master_strip)
            prepared[filename] = tile

    output_dir.mkdir(parents=True, exist_ok=True)
    for filename, tile in prepared.items():
        tile.save(output_dir / filename, "PNG")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=Path("assets/raw"))
    parser.add_argument("--approved-dir", type=Path, default=Path("assets/tiles"))
    parser.add_argument("--output-dir", type=Path, default=Path("assets/tiles"))
    args = parser.parse_args()
    prepare_economic_tiles(args.source_dir, args.approved_dir, args.output_dir)


if __name__ == "__main__":
    main()
