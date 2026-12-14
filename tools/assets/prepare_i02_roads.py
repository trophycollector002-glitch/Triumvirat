#!/usr/bin/env python3
"""Reproduce the I02 road alignment and composition from the three owner originals."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageDraw, ImageFilter

from normalize_tile import normalize_tile


SIZE = 128
START, STOP = 48, 80
FEATHER_DEPTH = 8

# Source coordinates measured on the 128x128 Lanczos reductions. The output
# breakpoints retain the authored path and turn the road cross-sections into
# the common 32-pixel span. Outer breakpoints preserve the tile registration.
OUTPUT_AXIS = (0, START, STOP, SIZE)
ROAD_GEOMETRY = {
    "straight_road": ((0, SIZE), (0, SIZE), (0, 53, 75, SIZE), (0, 53, 75, SIZE)),
    "road_curve": (OUTPUT_AXIS, (0, 44, 72, SIZE), (0, 51, 78, SIZE), (0, 51, 78, SIZE)),
    "road_end": ((0, 34, 52, SIZE), (0, 34, 52, SIZE), (0, 52, 78, SIZE), OUTPUT_AXIS),
}
CONTACTS = {"straight_road": "WE", "road_curve": "ES", "road_end": "W"}
SEEDS = {"straight_road": (0, 64), "road_curve": (127, 64), "road_end": (0, 64)}


def align_road(image, name):
    columns, source_columns, west_rows, east_rows = ROAD_GEOMETRY[name]
    rows = [east_rows if name == "road_end" and x >= 52 else west_rows for x in columns]
    mesh = []
    for i, (left, right) in enumerate(zip(columns, columns[1:])):
        x1, x2 = source_columns[i:i + 2]
        for j, (top, bottom) in enumerate(zip(OUTPUT_AXIS, OUTPUT_AXIS[1:])):
            a, b = rows[i], rows[i + 1]
            mesh.append(((left, top, right, bottom),
                         (x1, a[j], x1, a[j + 1], x2, b[j + 1], x2, b[j])))
    return image.transform(image.size, Image.Transform.MESH, mesh, Image.Resampling.BICUBIC)


def composite_road(image, ground, seed):
    # The contiguous warm gravel and camp pixels are distinct from the grass.
    # Close small holes to retain the authored stones, shadows and camp details.
    mask = Image.new("L", image.size)
    mask.putdata([255 if red - green > 8 else 0 for red, green, _, _ in image.get_flattened_data()])
    if mask.getpixel(seed) != 255:
        raise ValueError(f"No road material at reviewed entry {seed}")
    ImageDraw.floodfill(mask, seed, 128)
    mask = mask.point([255 if value == 128 else 0 for value in range(256)])
    mask = mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    mask = mask.filter(ImageFilter.GaussianBlur(radius=1))
    return Image.composite(image, ground, mask)


def apply_contact(image, ground, side, master_strip):
    def coordinate(depth, offset):
        if side == "W":
            return depth, offset
        if side == "E":
            return SIZE - 1 - depth, offset
        if side == "N":
            return offset, depth
        return offset, SIZE - 1 - depth

    for depth in range(FEATHER_DEPTH):
        weight = (FEATHER_DEPTH - depth) / FEATHER_DEPTH
        for offset in range(SIZE):
            point = coordinate(depth, offset)
            target = (master_strip.getpixel((depth, offset - START))
                      if master_strip is not None and START <= offset < STOP else ground.getpixel(point))
            rgb = image.getpixel(point)
            image.putpixel(point, tuple(round(a + weight * (b - a)) for a, b in zip(rgb, target)))


def prepare_roads(source_dir, ground_path, output_dir):
    for name in CONTACTS:
        if not (source_dir / f"{name}.png").is_file():
            raise FileNotFoundError(source_dir / f"{name}.png")

    with Image.open(ground_path) as source:
        ground = source.convert("RGBA")
    if ground.size != (SIZE, SIZE) or ground.getchannel("A").getextrema() != (255, 255):
        raise ValueError("Approved grassland must be 128x128 and fully opaque")

    aligned = {}
    with TemporaryDirectory() as work:
        for name in CONTACTS:
            source = source_dir / f"{name}.png"
            reduced = Path(work) / source.name
            normalize_tile(str(source), str(reduced), archive_dir=str(source_dir), resample_mode="lanczos")
            with Image.open(reduced) as image:
                aligned[name] = align_road(image, name)

    straight = aligned["straight_road"]
    # Straight Road gravel is the common seam. Use an interior cut of its
    # authored cross-section so every pair shares the same contact pixels.
    master_strip = straight.crop((6, START, 6 + FEATHER_DEPTH, STOP))
    output_dir.mkdir(parents=True, exist_ok=True)
    for name, image in aligned.items():
        tile = composite_road(image, ground, SEEDS[name])
        for side in CONTACTS[name]:
            apply_contact(tile, ground, side, master_strip)
        tile.save(output_dir / f"{name}.png", "PNG")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=Path("assets/raw"))
    parser.add_argument("--ground", type=Path, default=Path("assets/tiles/ground.png"))
    parser.add_argument("--output-dir", type=Path, default=Path("assets/tiles"))
    args = parser.parse_args()
    prepare_roads(args.source_dir, args.ground, args.output_dir)


if __name__ == "__main__":
    main()
