#!/usr/bin/env python3
"""Generate the local ESI recolors and Skewer fluid halo for the icon queue."""

from __future__ import annotations

import argparse
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageFilter


ESI_FILES = {
    "exotic-space-industries-graphics-1/graphics/items/small-simulator.png":
        "graphics/icons/distinct/resonance-synthesizer.png",
    "exotic-space-industries-graphics-1/graphics/entities/small-simulator.png":
        "graphics/entity/distinct/small-simulator.png",
    "exotic-space-industries-graphics-1/graphics/entities/small-simulator_animation.png":
        "graphics/entity/distinct/small-simulator_animation.png",
}
ESI_LICENSE = "exotic-space-industries-graphics-1/LICENSE.txt"
SKEWER_ICON = "skewer_shattered_planet_assets_1.0.7/graphics/icons/fluid_californium_251.png"


def shift_saturated_hues(image: Image.Image, offset: float = 0.75) -> Image.Image:
    """Shift hue by 0.75 only where HSV saturation is greater than 0.25."""
    rgba = image.convert("RGBA")
    hsv = rgba.convert("HSV")
    hue, saturation, value = hsv.split()
    shift = round(offset * 256)
    shifted_hue = hue.point([(channel + shift) % 256 for channel in range(256)])
    saturated = saturation.point([255 if channel / 255 > 0.25 else 0 for channel in range(256)])
    recolored = Image.merge("HSV", (Image.composite(shifted_hue, hue, saturated), saturation, value))
    result = recolored.convert("RGB").convert("RGBA")
    result.putalpha(rgba.getchannel("A"))
    return result


def write_esi_art(archive_path: Path, root: Path) -> None:
    with ZipFile(archive_path) as archive:
        for member, relative_output in ESI_FILES.items():
            source = Image.open(BytesIO(archive.read(member)))
            output = root / relative_output
            output.parent.mkdir(parents=True, exist_ok=True)
            shift_saturated_hues(source).save(output)

        license_text = archive.read(ESI_LICENSE).decode("utf-8")

    notice = (
        "Modified copies of Exotic Space Industries Graphics 1 artwork by Eliont.\n"
        "These files and their modifications are distributed under GNU GPL version 3.\n"
        "The upstream license follows.\n\n"
    )
    (root / "graphics/LICENSE-exotic-space-industries.txt").write_text(
        notice + license_text, encoding="utf-8"
    )


def write_californium_glow(archive_path: Path, root: Path) -> None:
    with ZipFile(archive_path) as archive:
        source = Image.open(BytesIO(archive.read(SKEWER_ICON))).convert("RGBA")

    alpha = source.getchannel("A").filter(ImageFilter.GaussianBlur(radius=5))
    alpha = alpha.point([min(255, round(value * 1.6)) for value in range(256)])
    layer = Image.new("RGBA", source.size, (255, 120, 200, 0))
    layer.putalpha(alpha)

    # The halo uses two copies of the blurred silhouette, composited into one asset.
    glow = Image.alpha_composite(layer, layer)
    output = root / "graphics/icons/distinct/glow-pink.png"
    output.parent.mkdir(parents=True, exist_ok=True)
    glow.save(output)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--esi-archive", type=Path, required=True)
    parser.add_argument("--skewer-archive", type=Path, required=True)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()

    write_esi_art(args.esi_archive, args.root)
    write_californium_glow(args.skewer_archive, args.root)


if __name__ == "__main__":
    main()
