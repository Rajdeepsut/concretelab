"""Generate ConcreteLab launcher icons and splash marks.

Run from the project root:  python tool/generate_brand_assets.py
Requires Pillow.
"""

from __future__ import annotations

import os
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BRANDING = ROOT / "assets" / "branding"

INK = (0x15, 0x1A, 0x18, 255)
LIME = (0xD9, 0xF2, 0x7A, 255)
MINT = (0x8B, 0xD6, 0xC4, 255)
ORANGE = (0xD9, 0x77, 0x2A, 255)

SUPERSAMPLE = 4


def draw_mark(
    draw: ImageDraw.ImageDraw,
    canvas: float,
    size: float,
    *,
    offset_x: float = 0.0,
    offset_y: float = 0.0,
    dots: tuple[int, int, int, int] = INK,
) -> None:
    """Draw the three-plane concrete cube used by the in-app mark."""
    s = size
    w = s * 0.72
    h = s * 0.78
    cx = canvas / 2 + offset_x
    top_y = s * 0.16 + offset_y
    mid_y = top_y + h * 0.26
    bottom_y = top_y + h * 0.62

    top = [
        (cx, top_y),
        (cx + w / 2, mid_y),
        (cx, mid_y + h * 0.26),
        (cx - w / 2, mid_y),
    ]
    left = [
        (cx - w / 2, mid_y),
        (cx, mid_y + h * 0.26),
        (cx, bottom_y + h * 0.12),
        (cx - w / 2, bottom_y - h * 0.05),
    ]
    right = [
        (cx + w / 2, mid_y),
        (cx, mid_y + h * 0.26),
        (cx, bottom_y + h * 0.12),
        (cx + w / 2, bottom_y - h * 0.05),
    ]
    draw.polygon(top, fill=LIME)
    draw.polygon(left, fill=MINT)
    draw.polygon(right, fill=ORANGE)

    dot_color = (*dots[:3], 110)
    dot_points = [
        (cx - w * 0.18, mid_y + h * 0.04),
        (cx + w * 0.14, mid_y + h * 0.10),
        (cx - w * 0.22, bottom_y - h * 0.03),
        (cx + w * 0.18, bottom_y - h * 0.08),
        (cx - w * 0.05, bottom_y + h * 0.05),
    ]
    for index, (px, py) in enumerate(dot_points):
        radius = s * (0.021 if index % 2 == 0 else 0.014)
        draw.ellipse(
            [px - radius, py - radius, px + radius, py + radius],
            fill=dot_color,
        )


def legacy_icon(size: int) -> Image.Image:
    scale = SUPERSAMPLE
    canvas = size * scale
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    radius = int(canvas * 0.22)
    draw.rounded_rectangle([0, 0, canvas, canvas], radius=radius, fill=INK)
    draw_mark(
        draw,
        canvas,
        canvas * 0.92,
        offset_y=canvas * 0.047,
    )
    return image.resize((size, size), Image.LANCZOS)


def adaptive_foreground(size: int) -> Image.Image:
    scale = SUPERSAMPLE
    canvas = size * scale
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # Keep the cube inside the 66 dp adaptive-icon safe zone so circular
    # launcher masks do not clip its corners. The mark's visual centre sits at
    # 0.4486 of its own size, so offset it to the canvas centre.
    mark_size = canvas * 0.83
    offset_y = canvas * 0.5 - 0.4486 * mark_size
    draw_mark(draw, canvas, mark_size, offset_y=offset_y)
    return image.resize((size, size), Image.LANCZOS)


def splash_mark(size: int) -> Image.Image:
    scale = SUPERSAMPLE
    canvas = size * scale
    image = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    radius = int(canvas * 0.24)
    draw.rounded_rectangle([0, 0, canvas, canvas], radius=radius, fill=INK)
    draw_mark(draw, canvas, canvas * 0.94, offset_y=canvas * 0.048)
    return image.resize((size, size), Image.LANCZOS)


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print(f"wrote {path.relative_to(ROOT)}")


def main() -> None:
    densities = {
        "mdpi": 1,
        "hdpi": 1.5,
        "xhdpi": 2,
        "xxhdpi": 3,
        "xxxhdpi": 4,
    }
    for density, factor in densities.items():
        icon_size = int(48 * factor)
        save(
            legacy_icon(icon_size),
            RES / f"mipmap-{density}" / "ic_launcher.png",
        )
        save(
            adaptive_foreground(int(108 * factor)),
            RES / f"mipmap-{density}" / "ic_launcher_foreground.png",
        )
        save(
            splash_mark(int(96 * factor)),
            RES / f"drawable-{density}" / "launch_logo.png",
        )

    save(legacy_icon(1024), BRANDING / "app_icon.png")
    save(splash_mark(512), BRANDING / "splash_mark.png")


if __name__ == "__main__":
    os.chdir(ROOT)
    main()
