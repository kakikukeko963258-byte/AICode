#!/usr/bin/env python3
import math, struct, zlib
OUT = "VerbPatterns/VerbPatterns/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
N = 512
def pixel(x, y):
    t = y / N
    r, g, b = int(55+20*t), int(60+10*t), int(170-30*t)
    # white rounded band for text area
    if 90 <= x < 422 and 190 <= y < 322:
        r, g, b = 245, 246, 255
    # blue dot (to)
    if math.hypot(x-170, y-256) < 42:
        r, g, b = 40, 110, 230
    # orange dot (-ing)
    if math.hypot(x-342, y-256) < 42:
        r, g, b = 245, 140, 30
    # arrow between
    if 230 <= x < 282 and 248 <= y < 264:
        r, g, b = 80, 80, 90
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
