#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Regenerate Oak & Iron's Luanti icon and transparent menu/credits wordmark."""
from __future__ import annotations

import shutil
import struct
import subprocess
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SIZE = 64
SCALE = 2
PALETTE = {
    "bg": (12, 21, 18, 255), "rim": (72, 83, 75, 255), "edge": (31, 40, 35, 255),
    "gold": (202, 166, 94, 255), "gold_hi": (238, 207, 132, 255),
    "shield": (29, 66, 47, 255), "leaf": (79, 137, 72, 255),
    "leaf_hi": (139, 179, 91, 255), "leaf_dark": (43, 98, 55, 255),
    "bark": (112, 72, 42, 255), "bark_hi": (159, 112, 60, 255),
    "steel": (184, 197, 190, 255), "steel_hi": (240, 237, 216, 255),
    "steel_dark": (83, 105, 107, 255),
}


def make_icon() -> bytes:
    pixels = [[PALETTE["bg"] for _ in range(SIZE)] for _ in range(SIZE)]

    def rect(x1: int, y1: int, x2: int, y2: int, color: str) -> None:
        for y in range(max(0, y1), min(SIZE, y2 + 1)):
            for x in range(max(0, x1), min(SIZE, x2 + 1)):
                pixels[y][x] = PALETTE[color]

    def poly(points: list[tuple[int, int]], color: str) -> None:
        for y in range(max(0, min(py for _, py in points)), min(SIZE - 1, max(py for _, py in points)) + 1):
            intersections = []
            for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
                if (y1 <= y < y2) or (y2 <= y < y1):
                    intersections.append(round(x1 + (y - y1) * (x2 - x1) / (y2 - y1)))
            intersections.sort()
            for left, right in zip(intersections[::2], intersections[1::2]):
                for x in range(max(0, left), min(SIZE, right + 1)):
                    pixels[y][x] = PALETTE[color]

    def line(x1: int, y1: int, x2: int, y2: int, color: str, thickness: int = 1) -> None:
        dx, dy = abs(x2 - x1), -abs(y2 - y1)
        step_x, step_y = (1 if x1 < x2 else -1), (1 if y1 < y2 else -1)
        error = dx + dy
        while True:
            rect(x1 - thickness // 2, y1 - thickness // 2,
                 x1 + (thickness - 1) // 2, y1 + (thickness - 1) // 2, color)
            if (x1, y1) == (x2, y2):
                break
            doubled = 2 * error
            if doubled >= dy:
                error += dy
                x1 += step_x
            if doubled <= dx:
                error += dx
                y1 += step_y

    # Octagonal iron plaque with a gold-edged green shield.
    poly([(9, 2), (54, 2), (62, 10), (62, 54), (54, 62), (9, 62), (2, 55), (2, 9)], "rim")
    poly([(10, 5), (53, 5), (59, 11), (59, 53), (53, 59), (10, 59), (5, 54), (5, 10)], "edge")
    poly([(12, 7), (51, 7), (57, 13), (57, 51), (51, 57), (12, 57), (7, 52), (7, 12)], "gold")
    poly([(14, 10), (50, 10), (53, 13), (52, 41), (48, 49), (32, 57), (16, 49), (12, 41), (11, 13)], "edge")
    poly([(15, 12), (49, 12), (51, 14), (50, 40), (46, 47), (32, 54), (18, 47), (14, 40), (13, 14)], "shield")
    line(16, 14, 47, 14, "gold_hi")

    # Oak trunk, branches, and five blocky leaf clusters.
    line(29, 35, 29, 48, "bark", 5)
    line(29, 38, 23, 30, "bark", 3)
    line(29, 34, 34, 27, "bark", 3)
    line(28, 42, 21, 37, "bark", 2)
    line(29, 39, 30, 48, "bark_hi")
    clusters = [
        [(20, 20), (23, 17), (26, 18), (28, 15), (32, 16), (34, 19), (33, 23), (29, 25), (25, 24), (21, 25), (18, 23)],
        [(32, 18), (35, 15), (39, 16), (41, 19), (44, 19), (46, 23), (44, 27), (40, 28), (36, 26), (33, 23)],
        [(16, 25), (19, 22), (23, 23), (25, 26), (24, 30), (21, 33), (17, 32), (15, 29)],
        [(27, 25), (30, 22), (34, 23), (36, 27), (35, 31), (32, 33), (28, 31), (26, 28)],
        [(36, 28), (39, 25), (43, 27), (44, 31), (41, 34), (37, 33), (35, 31)],
    ]
    for shape in clusters:
        poly(shape, "leaf_dark")
    highlights = [
        [(21, 20), (24, 18), (27, 19), (27, 22), (24, 24), (20, 23)],
        [(33, 19), (36, 17), (39, 18), (40, 21), (37, 23), (34, 22)],
        [(17, 26), (20, 24), (22, 26), (22, 29), (19, 30)],
        [(29, 25), (32, 23), (34, 25), (34, 28), (31, 30)],
        [(38, 28), (40, 27), (42, 29), (41, 32), (38, 32)],
    ]
    for shape in highlights:
        poly(shape, "leaf_hi")
    for x, y in [(23, 23), (36, 21), (19, 28), (31, 27)]:
        rect(x, y, x + 1, y + 1, "leaf")

    # Iron sword and small rim rivets.
    poly([(43, 16), (46, 12), (47, 17), (41, 36), (39, 35)], "steel_dark")
    poly([(43, 17), (45, 15), (46, 17), (40, 35), (39, 34)], "steel_hi")
    line(38, 35, 44, 38, "gold", 2)
    line(37, 39, 42, 42, "steel_dark", 2)
    line(36, 40, 41, 44, "bark", 2)
    rect(34, 43, 38, 45, "gold")
    rect(35, 46, 37, 48, "steel_dark")
    rect(34, 49, 38, 51, "steel")
    rect(35, 52, 37, 53, "gold")
    for x, y in [(9, 10), (54, 10), (9, 53), (54, 53)]:
        rect(x, y, x, y, "gold_hi")

    scanlines = []
    for row in pixels:
        encoded = b"".join(bytes(pixel) * SCALE for pixel in row)
        scanlines.extend([b"\x00" + encoded] * SCALE)
    raw = b"".join(scanlines)

    def chunk(kind: bytes, data: bytes) -> bytes:
        return (struct.pack(">I", len(data)) + kind + data +
                struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF))

    return (b"\x89PNG\r\n\x1a\n" +
            chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE * SCALE, SIZE * SCALE, 8, 6, 0, 0, 0)) +
            chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def make_logo() -> Path:
    ffmpeg = shutil.which("ffmpeg")
    fc_match = shutil.which("fc-match")
    if not ffmpeg or not fc_match:
        raise RuntimeError("Regenerating the wordmark requires ffmpeg and fontconfig (fc-match).")
    match = subprocess.check_output(
        [fc_match, "-f", "%{family}\n%{file}", "DejaVu Serif:style=Condensed Bold"], text=True
    ).splitlines()
    if len(match) != 2 or "DejaVu Serif" not in match[0].split(",") or not Path(match[1]).is_file():
        raise RuntimeError("Install the freely licensed DejaVu Serif font; no substitute is accepted.")
    font = match[1]
    output = ROOT / "textures" / "oak_and_iron_logo.png"
    subprocess.run([
        ffmpeg, "-hide_banner", "-loglevel", "error", "-y", "-f", "lavfi", "-i",
        "color=c=black@0.0:s=960x286:d=1,format=rgba", "-vf",
        f"drawtext=fontfile={font}:text='OAK & IRON':fontcolor=0xd7bd82:fontsize=132:"
        "borderw=8:bordercolor=0x17221d:shadowcolor=black@0.75:shadowx=4:shadowy=5:"
        "x=(w-text_w)/2:y=(h-text_h)/2", "-frames:v", "1", "-update", "1", str(output),
    ], check=True)
    return output


def main() -> None:
    icon = make_icon()
    (ROOT / "menu" / "icon.png").write_bytes(icon)
    (ROOT / "textures" / "oak_and_iron_icon.png").write_bytes(icon)
    logo = make_logo()
    for name in ["header.png", "header.1.png", "header.2.png", "header.3.png", "HeaderTemplate.png"]:
        shutil.copyfile(logo, ROOT / "menu" / name)
    print("Regenerated Oak & Iron menu icon, title banners, and credits artwork.")


if __name__ == "__main__":
    main()
