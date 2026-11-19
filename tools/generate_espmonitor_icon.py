#!/usr/bin/env python3
"""AppIcon-1024.png を標準ライブラリだけで生成する（CI用）。
512pxで描画して2倍に拡大する。濃い紺の背景に、アンテナの棒と
上向きに広がる電波アーク（シアン）を描く。"""
import math
import struct
import zlib

OUT = "ESPMonitor/ESPMonitor/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
N = 512

CX, CY = 256.0, 300.0  # 電波の発信点


def pixel(x, y):
    # 濃色背景（上に少し明るい紺、下に深い紺）
    t = y / N
    r = int(20 - 8 * t)
    g = int(30 - 10 * t)
    b = int(58 - 16 * t)

    dx, dy = x - CX, y - CY
    dist = math.hypot(dx, dy)
    ang = math.degrees(math.atan2(dy, dx))  # 上方向は -90 度

    # 電波アーク（上向き -160〜-20 度の範囲だけ、3本の弧）
    for radius, col in ((78, (110, 235, 255)), (128, (70, 200, 250)), (178, (45, 165, 235))):
        if abs(dist - radius) < 13 and -162 <= ang <= -18:
            r, g, b = col

    # 発信点の丸
    if dist < 27:
        r, g, b = 140, 240, 255

    # アンテナの棒（発信点から下へ）
    if abs(x - CX) < 11 and CY + 10 <= y < 428:
        r, g, b = 200, 225, 245
    # 台座
    if 208 <= x < 304 and 428 <= y < 446:
        r, g, b = 200, 225, 245

    return (r, g, b)


def main():
    raw = bytearray()
    for y in range(N):
        row = bytearray(b"\x00")
        for x in range(N):
            row += bytes(pixel(x, y))
        wide = bytearray(b"\x00")
        for i in range(1, len(row), 3):
            wide += row[i:i + 3] * 2
        raw += wide + wide

    def chunk(kind, data):
        c = struct.pack(">I", len(data)) + kind + data
        return c + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", 1024, 1024, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    with open(OUT, "wb") as f:
        f.write(png)
    print("wrote", OUT, len(png), "bytes")


if __name__ == "__main__":
    main()
