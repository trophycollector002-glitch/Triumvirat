#!/usr/bin/env python3
"""Prepare the owner-supplied merchant tile illustrations over approved canonical contacts.

Processes:
- general_market.png: South road, North/East/West grass
- materials_merchant.png: North/South road, East/West grass
- merchants_guild.png: East/South/West road, North grass
"""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image

from normalize_tile import normalize_tile
from prepare_i02_roads import FEATHER_DEPTH, SIZE, START, STOP, apply_contact


MERCHANT_CONFIGS = {
    "general_market": {
        "roads": ("S",),
        "grass": ("N", "E", "W"),
        "south_span": (50, 73),
    },
    "materials_merchant": {
        "roads": ("N", "S"),
        "grass": ("E", "W"),
        "north_span": (50, 73),
        "south_span": (50, 73),
    },
    "merchants_guild": {
        "roads": ("E", "S", "W"),
        "grass": ("N",),
        "south_span": (51, 74),
        "west_span": (64, 82),
        "east_span": (64, 82),
    },
}

GRASS_FEATHER = 12


def load_approved_tile(path: Path) -> Image.Image:
    with Image.open(path) as source:
        image = source.convert("RGBA")
    if image.size != (SIZE, SIZE) or image.getchannel("A").getextrema() != (255, 255):
        raise ValueError(f"{path} must be 128x128 and fully opaque")
    return image


def align_south_road(image: Image.Image, source_start: int = 50, source_stop: int = 73) -> None:
    left, top, right = 36, 92, 92
    output_axis = (left, START, STOP, right)
    source_axis = (left, source_start, source_stop, right)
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


def align_north_road(image: Image.Image, source_start: int = 50, source_stop: int = 73) -> None:
    left, bottom, right = 36, 36, 92
    output_axis = (left, START, STOP, right)
    source_axis = (left, source_start, source_stop, right)
    mesh = []
    for x1, x2, source_x1, source_x2 in zip(
        output_axis, output_axis[1:], source_axis, source_axis[1:]
    ):
        mesh.append((
            (x1 - left, 0, x2 - left, bottom),
            (source_x1, 0, x1, bottom, x2, bottom, source_x2, 0),
        ))
    approach = image.transform(
        (right - left, bottom), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC
    )
    image.paste(approach, (left, 0))


def align_west_road(image: Image.Image, source_start: int = 64, source_stop: int = 82) -> None:
    top, x_inner, bottom = 36, 28, 92
    output_axis = (top, START, STOP, bottom)
    source_axis = (top, source_start, source_stop, bottom)
    mesh = []
    for y1, y2, source_y1, source_y2 in zip(
        output_axis, output_axis[1:], source_axis, source_axis[1:]
    ):
        mesh.append((
            (0, y1 - top, x_inner, y2 - top),
            (0, source_y1, 0, source_y2, x_inner, y2, x_inner, y1),
        ))
    approach = image.transform(
        (x_inner, bottom - top), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC
    )
    image.paste(approach, (0, top))


def align_east_road(image: Image.Image, source_start: int = 64, source_stop: int = 82) -> None:
    top, x_inner, bottom = 36, 100, 92
    width = SIZE - x_inner
    output_axis = (top, START, STOP, bottom)
    source_axis = (top, source_start, source_stop, bottom)
    mesh = []
    for y1, y2, source_y1, source_y2 in zip(
        output_axis, output_axis[1:], source_axis, source_axis[1:]
    ):
        mesh.append((
            (0, y1 - top, width, y2 - top),
            (x_inner, y1, x_inner, y2, SIZE, source_y2, SIZE, source_y1),
        ))
    approach = image.transform(
        (width, bottom - top), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC
    )
    image.paste(approach, (x_inner, top))


def blend_grass_edges(image: Image.Image, ground: Image.Image, grass_sides: tuple) -> Image.Image:
    weights = []
    for y in range(SIZE):
        for x in range(SIZE):
            depths = []
            if "W" in grass_sides:
                depths.append(x)
            if "E" in grass_sides:
                depths.append(SIZE - 1 - x)
            if "N" in grass_sides:
                depths.append(y)
            if "S" in grass_sides:
                depths.append(SIZE - 1 - y)
            depth = min(depths) if depths else SIZE
            weights.append(round(255 * min(depth, GRASS_FEATHER) / GRASS_FEATHER))
    mask = Image.new("L", image.size)
    mask.putdata(weights)
    return Image.composite(image, ground, mask)


def prepare_merchant_tiles(source_dir: Path, approved_dir: Path, output_dir: Path) -> None:
    for name in MERCHANT_CONFIGS:
        source_path = source_dir / f"{name}.png"
        if not source_path.is_file():
            raise FileNotFoundError(f"Missing merchant source illustration: {source_path}")

    ground = load_approved_tile(approved_dir / "ground.png")
    straight = load_approved_tile(approved_dir / "straight_road.png")
    master_strip = straight.crop((0, START, FEATHER_DEPTH, STOP))

    prepared = {}
    with TemporaryDirectory() as work:
        for name, config in MERCHANT_CONFIGS.items():
            filename = f"{name}.png"
            reduced = Path(work) / filename
            normalize_tile(
                str(source_dir / filename),
                str(reduced),
                archive_dir=str(source_dir),
                resample_mode="lanczos",
            )
            tile = load_approved_tile(reduced)

            # Apply targeted road approach alignments
            if "south_span" in config:
                align_south_road(tile, config["south_span"][0], config["south_span"][1])
            if "north_span" in config:
                align_north_road(tile, config["north_span"][0], config["north_span"][1])
            if "west_span" in config:
                align_west_road(tile, config["west_span"][0], config["west_span"][1])
            if "east_span" in config:
                align_east_road(tile, config["east_span"][0], config["east_span"][1])

            # Blend designated grass borders smoothly into canonical ground
            tile = blend_grass_edges(tile, ground, config["grass"])

            # Apply exact cardinal contact feathering
            for side in config["roads"]:
                apply_contact(tile, ground, side, master_strip)
            for side in config["grass"]:
                apply_contact(tile, ground, side, None)

            prepared[filename] = tile

    output_dir.mkdir(parents=True, exist_ok=True)
    for filename, tile in prepared.items():
        dest = output_dir / filename
        tile.save(dest, "PNG")
        print(f"Saved production merchant tile: {dest}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=Path("assets/raw"))
    parser.add_argument("--approved-dir", type=Path, default=Path("assets/tiles"))
    parser.add_argument("--output-dir", type=Path, default=Path("assets/tiles"))
    args = parser.parse_args()
    prepare_merchant_tiles(args.source_dir, args.approved_dir, args.output_dir)


if __name__ == "__main__":
    main()
