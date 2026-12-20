#!/usr/bin/env python3
"""Generate native and enlarged I06 reviews in the existing preview directory."""

from PIL import Image, ImageDraw, ImageOps

from create_i05_previews import REPO_ROOT, compose_grid, load_tiles, save_scales
from prepare_i06_assets import BUILDINGS, RESOURCES


OUTPUT_DIR = REPO_ROOT / "build/previews/i06-p03"


def review_buildings() -> None:
    tiles = load_tiles()
    for name in BUILDINGS:
        save_scales(tiles[name], name, OUTPUT_DIR, scales=(1, 4))
        grass = compose_grid(tiles, {(1, 1): name}, width=3, height=3)
        save_scales(grass, f"{name}_grass", OUTPUT_DIR)
    mixed = compose_grid(tiles, {
        (1, 1): "house", (2, 1): "barracks", (3, 1): "bank",
        (1, 2): "bank", (2, 2): "house", (3, 2): "church", (4, 2): "house",
    }, width=6, height=4)
    save_scales(mixed, "mixed_board", OUTPUT_DIR)


def review_icons() -> None:
    icons = {}
    for name in RESOURCES:
        with Image.open(REPO_ROOT / "assets/icons/resources" / f"{name}.png") as source:
            icons[name] = source.convert("RGBA")

    panel_width, panel_height = 310, 208
    sheet = Image.new("RGBA", (panel_width * 2, panel_height))
    for column, (background, foreground) in enumerate((("#24252b", "#f0eee6"), ("#ede9df", "#222327"))):
        panel = Image.new("RGBA", (panel_width, panel_height), background)
        draw = ImageDraw.Draw(panel)
        for index, name in enumerate(RESOURCES):
            draw.text((64 + 78 * index, 12), name.title(), fill=foreground)
        for row, size in enumerate((16, 24, 32, 32)):
            y = 31 + 42 * row
            draw.text((8, y + 10), f"{size}px" if row < 3 else "Gray", fill=foreground)
            for index, (name, count) in enumerate(zip(RESOURCES, (36, 12, 8))):
                icon = icons[name].resize((size, size), Image.Resampling.NEAREST)
                if row == 3:
                    grayscale = ImageOps.grayscale(icon).convert("RGBA")
                    grayscale.putalpha(icon.getchannel("A"))
                    icon = grayscale
                x = 56 + 78 * index
                panel.alpha_composite(icon, (x + (32 - size) // 2, y + (32 - size) // 2))
                draw.text((x + 38, y + 10), str(count), fill=foreground)
        sheet.paste(panel, (column * panel_width, 0))
    save_scales(sheet, "resource_icons", OUTPUT_DIR, scales=(1, 4))


if __name__ == "__main__":
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    review_buildings()
    review_icons()
