#!/usr/bin/env python3
import math, struct, zlib
OUT = "Redox/Redox/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
N = 512
def pixel(x, y):
    t = y / N
    r, g, b = int(16+10*t), int(120-40*t), int(130-30*t)
    # circle for electron
    if math.hypot(x-256, y-230) < 110:
        r, g, b = 240, 250, 255
    if math.hypot(x-256, y-230) < 88:
        r, g, b = 20, 160, 175
    # minus sign
    if 200 <= x < 312 and 218 <= y < 242:
        r, g, b = 255, 255, 255
    # arrow-ish bottom
    if 150 <= x < 362 and 390 <= y < 410:
        r, g, b = 255, 200, 80
    if 330 <= x < 362 and 374 <= y < 426 and abs((y-400)) < (x-330):
        r, g, b = 255, 200, 80
    return (r, g, b)
def main():
    raw = bytearray()
    for y in range(N):
        row = bytearray(b"\x00")
        for x in range(N):
            row += bytes(pixel(x, y))
        wide = bytearray(b"\x00")
        for i in range(1, len(row), 3):
            wide += row[i:i+3]*2
        raw += wide + wide
    def chunk(k, d):
        c = struct.pack(">I", len(d)) + k + d
        return c + struct.pack(">I", zlib.crc32(k+d) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", 1024, 1024, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    open(OUT, "wb").write(png)
    print("wrote", OUT, len(png))
if __name__ == "__main__":
    main()
