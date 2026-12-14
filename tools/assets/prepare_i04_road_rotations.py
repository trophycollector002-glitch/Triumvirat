#!/usr/bin/env python3
"""Reproduce the seven I04 orientations from the approved production layers."""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

from prepare_i02_roads import CONTACTS, FEATHER_DEPTH, SIZE, START, STOP, apply_contact
from prepare_i04_economic_tiles import load_approved_tile

ORIENTATIONS = {"straight_road": (1,), "road_curve": (1, 2, 3), "road_end": (1, 2, 3)}
SIDES = "NESW"
ROTATE_CW = {1: Image.Transpose.ROTATE_270, 2: Image.Transpose.ROTATE_180, 3: Image.Transpose.ROTATE_90}


def foreground_mask(tile, ground):
    # I02 tiles already include the approved grass beneath their feathered artwork.
    # The RGB difference recovers the footprint and excludes the stationary grass.
    delta = ImageChops.difference(tile.convert("RGB"), ground.convert("RGB"))
    red, green, blue = delta.split()
    return ImageChops.lighter(ImageChops.lighter(red, green), blue).point(
        [min(255, difference * 24) for difference in range(256)]
    )


def split_camp(tile, mask):
    # Extract the original tents, fire, crates and clearing as a stationary layer.
    camp_shape = Image.new("L", tile.size)
    ImageDraw.Draw(camp_shape).polygon(
        [(52, 48), (62, 40), (79, 41), (90, 50), (93, 65), (90, 77),
         (78, 84), (60, 83), (52, 76), (50, 60)], fill=255,
    )
    camp_mask = ImageChops.multiply(mask, camp_shape.filter(ImageFilter.GaussianBlur(2)))

    # Continue the authored gravel behind the camp with a reflected inner segment.
    # This reconstructs the occluded end without reorienting any props or shadows.
    road = tile.copy()
    road_mask = mask.copy()
    for source, target in ((tile, road), (mask, road_mask)):
        gravel = source.crop((24, 42, 48, 86)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        target.paste(gravel, (48, 42))
    end = Image.new("L", tile.size)
    ImageDraw.Draw(end).polygon([(0, 40), (48, 40), (69, 53), (70, 71), (56, 87), (0, 88)], fill=255)
    road_mask = ImageChops.multiply(road_mask, end.filter(ImageFilter.GaussianBlur(3)))
    return road, road_mask, camp_mask


def prepare_rotations(approved_dir, output_dir):
    ground = load_approved_tile(approved_dir / "ground.png")
    tiles = {name: load_approved_tile(approved_dir / f"{name}.png") for name in ORIENTATIONS}
    master_strip = tiles["straight_road"].crop((0, START, FEATHER_DEPTH, STOP))
    variants = {(name, 0): tile for name, tile in tiles.items()}
    output_dir.mkdir(parents=True, exist_ok=True)
    for name, turns in ORIENTATIONS.items():
        tile = tiles[name]
        mask = foreground_mask(tile, ground)
        road, road_mask, camp_mask = split_camp(tile, mask) if name == "road_end" else (tile, mask, None)
        for orientation in turns:
            rotate = ROTATE_CW[orientation]
            variant = Image.composite(road.transpose(rotate), ground, road_mask.transpose(rotate))
            if camp_mask is not None:
                variant = Image.composite(tile, variant, camp_mask)
            contacts = {SIDES[(SIDES.index(side) + orientation) % 4] for side in CONTACTS[name]}
            for side in SIDES:
                apply_contact(variant, ground, side, master_strip if side in contacts else None)
            variant.save(output_dir / f"{name}_{orientation * 90}.png")
            variants[name, orientation] = variant
    return variants


def write_contact_sheet(variants, approved_dir, output):
    sheet = Image.new("RGB", (580, 738), "#252c24")
    draw = ImageDraw.Draw(sheet)
    for row, (name, turns) in enumerate(ORIENTATIONS.items()):
        y = 12 + row * 159
        draw.text((12, y), name.replace("_", " ").title(), fill="white")
        for column, orientation in enumerate((0, *turns)):
            x = 12 + column * 140
            draw.text((x, y + 15), f"{orientation * 90}°", fill="white")
            sheet.paste(variants[name, orientation], (x, y + 28))
    draw.text((12, 493), "Trading Post / vertical road / curve / camp", fill="white")
    post = load_approved_tile(approved_dir / "trading_post.png")
    network = [
        (0, 0, post),
        (0, 1, variants["straight_road", 1]),
        (0, 2, variants["road_curve", 3]),
        (1, 2, variants["straight_road", 0]),
        (2, 2, variants["road_end", 0]),
    ]
    for x, y, tile in network:
        sheet.paste(tile.resize((72, 72), Image.Resampling.NEAREST), (12 + x * 72, 510 + y * 72))
    output.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--approved-dir", type=Path, default=Path("assets/tiles"))
    parser.add_argument("--output-dir", type=Path, default=Path("assets/tiles"))
    parser.add_argument("--preview", type=Path, default=Path("build/previews/i04-p04b/road-orientations.png"))
    args = parser.parse_args()
    variants = prepare_rotations(args.approved_dir, args.output_dir)
    write_contact_sheet(variants, args.approved_dir, args.preview)


if __name__ == "__main__":
    main()
