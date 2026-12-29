#!/usr/bin/env python3
"""Render the approved Little Genius SVG into Android and Web launcher assets."""
from pathlib import Path
import cairosvg

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/images/brand/little_genius_icon.svg"
BRAND = ROOT / "assets/images/brand"
ANDROID = BRAND / "android"
WEB = BRAND / "web"

if not SOURCE.is_file():
    raise SystemExit(f"Missing icon source: {SOURCE}")

def render(target: Path, size: int) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    cairosvg.svg2png(url=str(SOURCE), write_to=str(target), output_width=size, output_height=size)

# Flutter's shared brand asset.
render(BRAND / "app_icon.png", 1024)

# Android launcher raster sizes for the existing bootstrap copy step.
for density, size in {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}.items():
    render(ANDROID / f"mipmap-{density}/ic_launcher.png", size)

# Google Play listing icon and installable Web PWA icons.
render(BRAND / "play_store_icon_512.png", 512)
for filename, size in {
    "Icon-192.png": 192,
    "Icon-512.png": 512,
    "Icon-maskable-192.png": 192,
    "Icon-maskable-512.png": 512,
}.items():
    render(WEB / filename, size)

print("Little Genius icon assets generated: Android mipmaps, Flutter brand, Play Store, and Web PWA.")
