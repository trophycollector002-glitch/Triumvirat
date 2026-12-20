#!/usr/bin/env python3
"""Normalize the owner-supplied I06 buildings and resource icons."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image, ImageDraw, ImageFilter

from prepare_i05_merchant_tiles import SIZE, blend_grass_edges, load_approved_tile
from validate_assets import PROFILES, validate_image_file


ROOT = Path(__file__).resolve().parents[2]
BUILDINGS = {
    # Keep the architecture and clearing inside each feathered artwork footprint.
    "barracks": (120, ((17, 18), (63, 8), (92, 9), (111, 21), (111, 88),
                       (94, 103), (64, 109), (24, 100), (16, 85))),
    "church": (104, ((24, 47), (37, 35), (62, 24), (74, 25), (83, 8),
                     (99, 18), (102, 79), (84, 99), (64, 108), (35, 91), (22, 79))),
}
RESOURCES = ("gold", "military", "faith")
CARDINAL_EDGES = ((0, 0, SIZE, 1), (SIZE - 1, 0, SIZE, SIZE),
                  (0, SIZE - 1, SIZE, SIZE), (0, 0, 1, SIZE))
ICON_SIZE = PROFILES["resource-icon"]["size"]
ICON_PADDING = 2
ALPHA_NOISE_FLOOR = 16


def load_source(path: Path) -> Image.Image:
    if not path.is_file():
        raise FileNotFoundError(f"Missing I06 source artwork: {path}")
    with Image.open(path) as source:
        if source.format != "PNG" or source.mode not in ("RGB", "RGBA"):
            raise ValueError(f"{path}: expected an RGB or RGBA PNG")
        if source.width != source.height or source.width < SIZE:
            raise ValueError(f"{path}: expected a square source at least {SIZE}px wide")
        image = source.convert("RGBA")
        print(f"{path.name}: {source.width}x{source.height} {source.mode}, "
              f"alpha {image.getchannel('A').getextrema()}")
    return image


def prepare_building(source: Image.Image, ground: Image.Image, name: str) -> Image.Image:
    if source.getchannel("A").getextrema() != (255, 255):
        raise ValueError(f"{name}: building source must be fully opaque")

    side, footprint = BUILDINGS[name]
    offset = (SIZE - side) // 2
    artwork = ground.copy()
    artwork.paste(source.resize((side, side), Image.Resampling.LANCZOS), (offset, offset))
    mask = Image.new("L", ground.size)
    ImageDraw.Draw(mask).polygon(footprint, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=3))
    tile = Image.composite(artwork, ground, mask)
    tile = blend_grass_edges(tile, ground, ("N", "E", "S", "W"))
    for edge in CARDINAL_EDGES:
        if tile.crop(edge).tobytes() != ground.crop(edge).tobytes():
            raise ValueError(f"{name}: canonical grass mismatch at {edge}")
    print(f"{name}: Lanczos {side}px, centered and feathered into canonical grass")
    return tile


def prepare_icon(source: Image.Image, name: str) -> Image.Image:
    alpha = source.getchannel("A")
    if alpha.getextrema() != (0, 255):
        raise ValueError(f"{name}: expected real transparency and an opaque foreground")
    alpha = alpha.point(lambda value: value if value >= ALPHA_NOISE_FLOOR else 0)
    bounds = alpha.getbbox()
    if bounds is None or any(bounds[i] in (0, source.size[i % 2]) for i in range(4)):
        raise ValueError(f"{name}: foreground meets the source boundary or has no usable silhouette")

    source.putalpha(alpha)
    icon = source.crop(bounds)
    icon.thumbnail((ICON_SIZE - 2 * ICON_PADDING,) * 2, Image.Resampling.BOX)
    canvas = Image.new("RGBA", (ICON_SIZE, ICON_SIZE))
    canvas.paste(icon, ((ICON_SIZE - icon.width) // 2, (ICON_SIZE - icon.height) // 2))
    left, top, right, bottom = canvas.getchannel("A").getbbox()
    if min(left, top, ICON_SIZE - right, ICON_SIZE - bottom) != ICON_PADDING:
        raise ValueError(f"{name}: expected at least {ICON_PADDING}px of padding and a full-size silhouette")
    print(f"{name}: removed alpha below {ALPHA_NOISE_FLOOR}, cropped {bounds}, "
          f"reduced to {icon.width}x{icon.height} and centered")
    return canvas


def prepare_assets(source_dir: Path, tile_dir: Path, icon_dir: Path) -> None:
    sources = {name: load_source(source_dir / f"{name}.png") for name in (*BUILDINGS, *RESOURCES)}
    ground = load_approved_tile(tile_dir / "ground.png")
    outputs = [
        (tile_dir / f"{name}.png", prepare_building(sources[name], ground, name), "tile")
        for name in BUILDINGS
    ] + [
        (icon_dir / f"{name}.png", prepare_icon(sources[name], name), "resource-icon")
        for name in RESOURCES
    ]

    # Validate the entire batch before replacing any production texture.
    with TemporaryDirectory() as work:
        for path, image, profile_name in outputs:
            staged = Path(work) / path.name
            image.save(staged, "PNG")
            profile = PROFILES[profile_name]
            result = validate_image_file(str(staged), profile["size"], profile["size"],
                                         require_alpha=True, strict_rgba=True, opacity=profile["opacity"])
            if not result.valid:
                raise ValueError(f"{path}: {', '.join(result.errors)}")
        for path, _, profile_name in outputs:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes((Path(work) / path.name).read_bytes())
            print(f"Validated {profile_name}: {path}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=ROOT / "assets/raw")
    parser.add_argument("--tile-dir", type=Path, default=ROOT / "assets/tiles")
    parser.add_argument("--icon-dir", type=Path, default=ROOT / "assets/icons/resources")
    args = parser.parse_args()
    try:
        prepare_assets(args.source_dir, args.tile_dir, args.icon_dir)
    except (OSError, ValueError) as error:
        parser.exit(1, f"I06 asset preparation failed: {error}\n")


if __name__ == "__main__":
    main()
