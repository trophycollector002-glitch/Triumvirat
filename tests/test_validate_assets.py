#!/usr/bin/env python3
"""
Automated Unit Tests for Technical Asset Validator (validate_assets.py).
Tests various synthetic PNG fixtures generated with Pillow.
"""

import hashlib
import os
from pathlib import Path
import shutil
import tempfile
import unittest

from PIL import Image

# Import validator functions directly
import sys
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "tools", "assets")))
from validate_assets import validate_image_file, validate_path
from prepare_i04_road_rotations import prepare_rotations


class TestAssetValidator(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.mkdtemp(prefix="triumvirat_asset_test_")

    def tearDown(self) -> None:
        shutil.rmtree(self.temp_dir, ignore_errors=True)

    def _create_image(self, filename: str, size=(128, 128), mode="RGBA", color=(100, 150, 200, 255)) -> str:
        path = os.path.join(self.temp_dir, filename)
        img = Image.new(mode, size, color=color)
        img.save(path)
        return path

    def test_01_valid_rgba_png(self) -> None:
        """Valid 128x128 RGBA image should pass tile profile validation."""
        path = self._create_image("tile_valid.png", size=(128, 128), mode="RGBA", color=(50, 100, 150, 200))
        result = validate_image_file(path, expected_width=128, expected_height=128, require_square=True, require_alpha=True)
        self.assertTrue(result.valid, f"Expected valid, got errors: {result.errors}")
        self.assertEqual(len(result.errors), 0)

    def test_02_incorrect_dimensions(self) -> None:
        """64x64 image should fail when 128x128 is expected."""
        path = self._create_image("tile_small.png", size=(64, 64), mode="RGBA")
        result = validate_image_file(path, expected_width=128, expected_height=128, require_square=True, require_alpha=True)
        self.assertFalse(result.valid)
        self.assertTrue(any("Width mismatch" in e for e in result.errors))
        self.assertTrue(any("Height mismatch" in e for e in result.errors))

    def test_03_non_square_geometry(self) -> None:
        """Rectangular image (128x64) should fail square requirement."""
        path = self._create_image("rect.png", size=(128, 64), mode="RGBA")
        result = validate_image_file(path, require_square=True)
        self.assertFalse(result.valid)
        self.assertTrue(any("Non-square" in e for e in result.errors))

    def test_04_missing_required_alpha_channel(self) -> None:
        """RGB image should fail when alpha is required."""
        path = self._create_image("no_alpha.png", size=(128, 128), mode="RGB", color=(100, 150, 200))
        result = validate_image_file(path, require_alpha=True)
        self.assertFalse(result.valid)
        self.assertTrue(any("Missing alpha channel" in e for e in result.errors))

    def test_05_fully_transparent_image(self) -> None:
        """Completely transparent image (all alpha=0) should fail."""
        path = self._create_image("transparent.png", size=(128, 128), mode="RGBA", color=(0, 0, 0, 0))
        result = validate_image_file(path, require_alpha=True)
        self.assertFalse(result.valid)
        self.assertTrue(any("completely transparent" in e for e in result.errors))

    def test_06_valid_fully_opaque_rgba_image(self) -> None:
        """Fully illustrated opaque tile in RGBA format (all alpha=255) must be valid."""
        path = self._create_image("opaque_tile.png", size=(128, 128), mode="RGBA", color=(120, 80, 40, 255))
        result = validate_image_file(path, expected_width=128, expected_height=128, require_square=True, require_alpha=True)
        self.assertTrue(result.valid, f"Fully opaque RGBA tile must not be rejected: {result.errors}")

    def test_07_corrupted_png(self) -> None:
        """Corrupted PNG file should fail with decode failure."""
        path = os.path.join(self.temp_dir, "corrupt.png")
        with open(path, "wb") as f:
            f.write(b"NOT A REAL PNG FILE DATA CORRUPT")
        result = validate_image_file(path)
        self.assertFalse(result.valid)
        self.assertTrue(any("decode failure" in e for e in result.errors))

    def test_08_unsupported_format(self) -> None:
        """Non-PNG extension should fail."""
        path = os.path.join(self.temp_dir, "test.jpg")
        img = Image.new("RGB", (128, 128), color=(100, 100, 100))
        img.save(path)
        result = validate_image_file(path)
        self.assertFalse(result.valid)
        self.assertTrue(any("Unsupported file extension" in e for e in result.errors))

    def test_09_missing_file(self) -> None:
        """Non-existent file path should report missing file error."""
        non_existent = os.path.join(self.temp_dir, "does_not_exist.png")
        result = validate_image_file(non_existent)
        self.assertFalse(result.valid)
        self.assertTrue(any("does not exist" in e for e in result.errors))

    def test_10_empty_directory_handling(self) -> None:
        """Empty directory should be handled cleanly without crashing."""
        empty_sub = os.path.join(self.temp_dir, "empty_assets")
        os.makedirs(empty_sub, exist_ok=True)
        results, summary = validate_path(empty_sub, allow_empty=True)
        self.assertTrue(summary["empty_directory"])
        self.assertEqual(summary["total_files"], 0)
        self.assertEqual(summary["failed"], 0)

    def test_11_tile_profile_rejects_grayscale_alpha(self) -> None:
        """Grayscale with alpha (LA) must be rejected for tile profile (requires 32-bit RGBA)."""
        path = self._create_image("gray_alpha.png", size=(128, 128), mode="LA", color=(128, 255))
        result = validate_image_file(
            path,
            expected_width=128,
            expected_height=128,
            require_square=True,
            require_alpha=True,
            strict_rgba=True,
        )
        self.assertFalse(result.valid)
        self.assertTrue(any("strict 32-bit 'RGBA'" in e for e in result.errors))

    def test_12_tile_profile_rejects_indexed_transparency(self) -> None:
        """Palette/indexed mode (P) must be rejected for tile profile (requires 32-bit RGBA)."""
        path = os.path.join(self.temp_dir, "indexed.png")
        rgba = Image.new("RGBA", (128, 128), color=(100, 150, 200, 255))
        p_img = rgba.convert("P", palette=Image.ADAPTIVE)
        p_img.save(path)
        result = validate_image_file(
            path,
            expected_width=128,
            expected_height=128,
            require_square=True,
            require_alpha=True,
            strict_rgba=True,
        )
        self.assertFalse(result.valid)
        self.assertTrue(any("strict 32-bit 'RGBA'" in e for e in result.errors))


class TestProductionTileAssets(unittest.TestCase):
    ASSET_ROOT = Path(__file__).resolve().parents[1] / "assets"

    def test_economic_pngs_are_opaque_rgba(self):
        for name in ("bank", "trading_post"):
            with self.subTest(tile=name), Image.open(self.ASSET_ROOT / "tiles" / f"{name}.png") as image:
                self.assertEqual(image.format, "PNG")
                self.assertEqual(image.size, (128, 128))
                self.assertEqual(image.mode, "RGBA")
                self.assertEqual(image.getchannel("A").getextrema(), (255, 255))

    def test_rotation_pngs_match_contacts_and_preserve_ground_orientation(self):
        tile_dir = self.ASSET_ROOT / "tiles"
        ground = Image.open(tile_dir / "ground.png")
        straight = Image.open(tile_dir / "straight_road.png")
        gravel = [straight.getpixel((0, offset)) for offset in range(48, 80)]
        edges = {
            "N": [(offset, 0) for offset in range(128)],
            "E": [(127, offset) for offset in range(128)],
            "S": [(offset, 127) for offset in range(128)],
            "W": [(0, offset) for offset in range(128)],
        }
        contacts = {
            "straight_road_90": "NS",
            "road_curve_90": "SW",
            "road_curve_180": "NW",
            "road_curve_270": "NE",
            "road_end_90": "N",
            "road_end_180": "E",
            "road_end_270": "S",
        }
        with tempfile.TemporaryDirectory() as output:
            prepare_rotations(tile_dir, Path(output))
            self.assertEqual({path.stem for path in Path(output).glob("*.png")}, set(contacts))
            for name, road_sides in contacts.items():
                with self.subTest(tile=name), Image.open(tile_dir / f"{name}.png") as image:
                    self.assertEqual((image.format, image.size, image.mode), ("PNG", (128, 128), "RGBA"))
                    self.assertEqual(image.getchannel("A").getextrema(), (255, 255))
                    with Image.open(Path(output) / f"{name}.png") as generated:
                        self.assertEqual(image.tobytes(), generated.tobytes())
                    for side, points in edges.items():
                        expected = [ground.getpixel(point) for point in points]
                        if side in road_sides:
                            expected[48:80] = gravel
                        self.assertEqual([image.getpixel(point) for point in points], expected, side)
                    for point in ((20, 20), (107, 20), (20, 107), (107, 107)):
                        self.assertEqual(image.getpixel(point), ground.getpixel(point))

    def test_approved_pngs_match_i04_p04_bytes(self):
        approved = {
            "ground": "46b6a6caae594bceb2b0b25df86e59f698e48676795221d4c28253e8b80e0e49",
            "house": "4fd1b45f94af3cf3554603e14d2600ef7eae0e538508c26c116d75d0d03a4ae8",
            "road_curve": "bd903640e7ffca6fee259ae010f3f9acc71f5172856bfcfd840fd10cfdceb0a9",
            "road_end": "f91ec55aa28e0118b53d8c28dc7553a56c35c540e8d1050257f57b4965803cbf",
            "straight_road": "38590921f8dfa72ee04472b43f1fc083362b44b6e628c99fb71f5006f84a16a3",
            "bank": "e58cc64116ab4130874042463de5415208e992010c0285708bbe2c320cf4131f",
            "trading_post": "49a703098475b5b6d089cef1b923af10b1e8a31ac67b7ef1cbbb82bd524a9234",
        }
        for name, digest in approved.items():
            with self.subTest(tile=name):
                data = (self.ASSET_ROOT / "tiles" / f"{name}.png").read_bytes()
                self.assertEqual(hashlib.sha256(data).hexdigest(), digest)


if __name__ == "__main__":
    unittest.main()
