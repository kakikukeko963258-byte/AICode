#!/usr/bin/env python3
"""AppIcon-1024.png を標準ライブラリだけで生成する（CI用）。
512pxで描画して2倍に拡大する。濃い紺の背景に、ゲームパッド
（本体＋十字キー＋2ボタン）を明るい色で描く。"""
import struct
import zlib

OUT = "PadRelay/PadRelay/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
N = 512


def pixel(x, y):
    # 背景: 上が少し明るい紺、下が深い紺
    t = y / N
    r = int(18 - 6 * t)
    g = int(26 - 8 * t)
    b = int(56 - 14 * t)

    # パッド本体（角丸気味の横長楕円）: 中心(256,270), rx=185, ry=110
    dx, dy = (x - 256) / 185.0, (y - 270) / 110.0
    if dx * dx + dy * dy <= 1.0:
        r, g, b = 42, 52, 84

    # 十字キー（左側）: 中心(168,270)
    if (abs(x - 168) < 17 and abs(y - 270) < 52) or (abs(y - 270) < 17 and abs(x - 168) < 52):
        r, g, b = 120, 220, 255

    # ボタン2つ（右側）: 中心(330,238) と (368,286)、半径24
    for cx, cy, col in ((330, 238, (255, 110, 120)), (368, 286, (255, 205, 90))):
        if (x - cx) ** 2 + (y - cy) ** 2 < 24 * 24:
            r, g, b = col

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
