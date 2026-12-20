#!/usr/bin/env python3
"""
Technical Asset Validation Tool for Triumvirat.
Validates PNG image assets against technical specifications (dimensions, geometry,
alpha channels, corrupt files) without modifying source files.
"""

import argparse
import json
import os
import sys
from typing import Any, Dict, List, Optional, Tuple

try:
    from PIL import Image
except ImportError:
    print("ERROR: Pillow library is not installed. Run: pip install Pillow", file=sys.stderr)
    sys.exit(2)


PROFILES = {
    "tile": {"size": 128, "opacity": "opaque"},
    "resource-icon": {"size": 32, "opacity": "transparent_background"},
}


class AssetValidationResult:
    def __init__(self, file_path: str):
        self.file_path: str = file_path
        self.valid: bool = True
        self.errors: List[str] = []
        self.warnings: List[str] = []
        self.details: Dict[str, Any] = {}

    def add_error(self, message: str) -> None:
        self.valid = False
        self.errors.append(message)

    def add_warning(self, message: str) -> None:
        self.warnings.append(message)

    def to_dict(self) -> Dict[str, Any]:
        return {
            "file": self.file_path,
            "valid": self.valid,
            "errors": self.errors,
            "warnings": self.warnings,
            "details": self.details,
        }


def validate_image_file(
    file_path: str,
    expected_width: Optional[int] = None,
    expected_height: Optional[int] = None,
    require_square: bool = False,
    require_alpha: bool = False,
    strict_rgba: bool = False,
    opacity: Optional[str] = None,
) -> AssetValidationResult:
    result = AssetValidationResult(file_path)

    if not os.path.exists(file_path):
        result.add_error(f"File does not exist: {file_path}")
        return result

    if not os.path.isfile(file_path):
        result.add_error(f"Path is not a regular file: {file_path}")
        return result

    # Check extension
    _, ext = os.path.splitext(file_path)
    if ext.lower() != ".png":
        result.add_error(f"Unsupported file extension '{ext}'. Only PNG assets are supported.")
        return result

    # Attempt to open and verify image with Pillow
    try:
        # Step 1: Verify file integrity
        with Image.open(file_path) as img:
            format_name = img.format
            img.verify()

        # Step 2: Open and inspect image details with full decode
        with Image.open(file_path) as img:
            img.load()
            width, height = img.size
            mode = img.mode

            result.details = {
                "format": format_name,
                "width": width,
                "height": height,
                "mode": mode,
            }

            # Check format integrity
            if format_name != "PNG":
                result.add_error(f"Image format is '{format_name}', expected 'PNG'.")

            # Check dimensions
            if expected_width is not None and width != expected_width:
                result.add_error(f"Width mismatch: got {width}px, expected {expected_width}px.")

            if expected_height is not None and height != expected_height:
                result.add_error(f"Height mismatch: got {height}px, expected {expected_height}px.")

            if require_square and width != height:
                result.add_error(f"Non-square geometry: {width}x{height}px (width != height).")

            # Strict 32-bit RGBA check (required for tile profile)
            if strict_rgba and mode != "RGBA":
                result.add_error(
                    f"Image mode is '{mode}', expected strict 32-bit 'RGBA' (rejects indexed, grayscale, or non-RGBA modes)."
                )

            # Check alpha channel presence
            has_alpha = mode in ("RGBA", "LA", "PA") or ("transparency" in img.info)
            result.details["has_alpha"] = has_alpha

            if require_alpha and not has_alpha:
                result.add_error(f"Missing alpha channel: image mode is '{mode}', expected RGBA.")

            # Check if image is completely transparent
            if has_alpha:
                try:
                    alpha_channel = img.getchannel("A") if "A" in img.getbands() else None
                    if alpha_channel:
                        extrema = alpha_channel.getextrema()
                        result.details["alpha_range"] = list(extrema)
                        if extrema == (0, 0):
                            result.add_error("Image is completely transparent (all alpha values are 0).")
                        if opacity == "opaque" and extrema != (255, 255):
                            result.add_error("Tile must be fully opaque (all alpha values must be 255).")
                        if opacity == "transparent_background" and extrema[0] != 0:
                            result.add_error("Resource icon must have fully transparent background pixels.")
                except Exception as e:
                    result.add_warning(f"Could not inspect alpha extrema: {e}")

    except Exception as err:
        result.add_error(f"Image read/decode failure: {err}")

    return result


def validate_path(
    target_path: str,
    expected_width: Optional[int] = None,
    expected_height: Optional[int] = None,
    require_square: bool = False,
    require_alpha: bool = False,
    strict_rgba: bool = False,
    allow_empty: bool = True,
    recursive: bool = True,
    opacity: Optional[str] = None,
) -> Tuple[List[AssetValidationResult], Dict[str, Any]]:
    results: List[AssetValidationResult] = []
    summary: Dict[str, Any] = {
        "target": target_path,
        "total_files": 0,
        "passed": 0,
        "failed": 0,
        "empty_directory": False,
    }

    if not os.path.exists(target_path):
        res = AssetValidationResult(target_path)
        res.add_error(f"Target path does not exist: {target_path}")
        results.append(res)
        summary["total_files"] = 1
        summary["failed"] = 1
        return results, summary

    if os.path.isfile(target_path):
        res = validate_image_file(
            target_path,
            expected_width=expected_width,
            expected_height=expected_height,
            require_square=require_square,
            require_alpha=require_alpha,
            strict_rgba=strict_rgba,
            opacity=opacity,
        )
        results.append(res)
        summary["total_files"] = 1
        if res.valid:
            summary["passed"] = 1
        else:
            summary["failed"] = 1
        return results, summary

    # Target is a directory
    files_to_check: List[str] = []
    if recursive:
        for root, _, files in os.walk(target_path):
            for f in sorted(files):
                if f.lower().endswith(".png"):
                    files_to_check.append(os.path.join(root, f))
    else:
        for f in sorted(os.listdir(target_path)):
            full_p = os.path.join(target_path, f)
            if os.path.isfile(full_p) and f.lower().endswith(".png"):
                files_to_check.append(full_p)

    summary["total_files"] = len(files_to_check)

    if not files_to_check:
        summary["empty_directory"] = True
        if not allow_empty:
            res = AssetValidationResult(target_path)
            res.add_error(f"No PNG asset files found in directory: {target_path}")
            results.append(res)
            summary["failed"] = 1
        return results, summary

    for fp in files_to_check:
        res = validate_image_file(
            fp,
            expected_width=expected_width,
            expected_height=expected_height,
            require_square=require_square,
            require_alpha=require_alpha,
            strict_rgba=strict_rgba,
            opacity=opacity,
        )
        results.append(res)
        if res.valid:
            summary["passed"] += 1
        else:
            summary["failed"] += 1

    return results, summary


def main() -> int:
    parser = argparse.ArgumentParser(description="Triumvirat Asset Validation Tool")
    parser.add_argument("path", help="Path to an image file or asset directory to validate")
    parser.add_argument(
        "--profile",
        choices=[*PROFILES, "ui", "any"],
        default="any",
        help="Validation profile (tile: opaque 128x128 RGBA; resource-icon: transparent 32x32 RGBA)",
    )
    parser.add_argument("--width", type=int, default=None, help="Expected image width in pixels")
    parser.add_argument("--height", type=int, default=None, help="Expected image height in pixels")
    parser.add_argument("--square", action="store_true", help="Require image width == height")
    parser.add_argument("--require-alpha", action="store_true", help="Require RGBA alpha channel")
    parser.add_argument(
        "--fail-on-empty",
        action="store_true",
        help="Fail validation if the directory contains no PNG files",
    )
    parser.add_argument("--no-recursive", action="store_true", help="Do not scan subdirectories")
    parser.add_argument("--json", action="store_true", help="Output machine-readable JSON format")

    args = parser.parse_args()

    width = args.width
    height = args.height
    square = args.square
    require_alpha = args.require_alpha
    strict_rgba = False
    profile = PROFILES.get(args.profile)

    if profile:
        if width is None:
            width = profile["size"]
        if height is None:
            height = profile["size"]
        square = True
        require_alpha = True
        strict_rgba = True

    results, summary = validate_path(
        target_path=args.path,
        expected_width=width,
        expected_height=height,
        require_square=square,
        require_alpha=require_alpha,
        strict_rgba=strict_rgba,
        allow_empty=not args.fail_on_empty,
        recursive=not args.no_recursive,
        opacity=profile["opacity"] if profile else None,
    )

    if args.json:
        payload = {
            "summary": summary,
            "results": [r.to_dict() for r in results],
        }
        print(json.dumps(payload, indent=2))
    else:
        print("============================================================")
        print("  Triumvirat — Graphical Asset Validator")
        print("============================================================\n")
        print(f"Target: {args.path}")
        if summary["empty_directory"]:
            print("Status: Directory contains no PNG asset files (clean empty state).")
        else:
            print(f"Files Scanned: {summary['total_files']} | Passed: {summary['passed']} | Failed: {summary['failed']}\n")

        for r in results:
            if not r.valid:
                print(f"  FAIL: {r.file_path}")
                for err in r.errors:
                    print(f"        - {err}")
            elif not args.json and summary["total_files"] < 20:
                det = r.details
                print(f"  OK:   {r.file_path} ({det.get('width')}x{det.get('height')} {det.get('mode')})")

        print("")
        if summary["failed"] > 0:
            print("RESULT: FAILED — Asset validation errors detected.")
        else:
            print("RESULT: PASSED — All scanned assets meet technical requirements.")

    return 1 if summary["failed"] > 0 else 0


if __name__ == "__main__":
    sys.exit(main())
