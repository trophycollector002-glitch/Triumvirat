#!/usr/bin/env python3
"""
Automated Unit Tests for Technical Asset Validator (validate_assets.py).
Tests various synthetic PNG fixtures generated with Pillow.
"""

import os
import shutil
import tempfile
import unittest

from PIL import Image

# Import validator functions directly
import sys
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "tools", "assets")))
from validate_assets import validate_image_file, validate_path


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


if __name__ == "__main__":
    unittest.main()
