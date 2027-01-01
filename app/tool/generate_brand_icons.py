#!/usr/bin/env python3
"""Render the approved Little Genius SVG into Android and Web launcher assets."""
from pathlib import Path
import cairosvg
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets/images/brand"
# This approved blue PNG is the single source of truth for launcher icons.
SOURCE_PNG = BRAND / "app_icon.png"
FEATURE_SOURCE = BRAND / "feature_graphic_1024x500.svg"
ANDROID = BRAND / "android"
WEB = BRAND / "web"
FEATURE_SOURCE = BRAND / "feature_graphic_1024x500.svg"

if not SOURCE_PNG.is_file():
    raise SystemExit(f"Missing approved blue icon: {SOURCE_PNG}")

def render(target: Path, size: int) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(SOURCE_PNG) as source:
        icon = source.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
        icon.save(target, format="PNG", optimize=True)

# Keep app_icon.png unchanged; every generated size derives from this exact file.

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
render(BRAND / "app_store_icon_512.png", 512)
if FEATURE_SOURCE.is_file():
    cairosvg.svg2png(
        url=str(FEATURE_SOURCE),
        write_to=str(BRAND / "feature_graphic_1024x500.png"),
        output_width=1024,
        output_height=500,
    )
for filename, size in {
    "Icon-192.png": 192,
    "Icon-512.png": 512,
    "Icon-maskable-192.png": 192,
    "Icon-maskable-512.png": 512,
}.items():
    render(WEB / filename, size)

print("Little Genius icon assets generated: Android mipmaps, Flutter brand, Play Store, and Web PWA.")
