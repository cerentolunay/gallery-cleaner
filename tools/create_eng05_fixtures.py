"""Generate five synthetic PNG fixtures without reading personal media."""
import argparse
from pathlib import Path
import struct
import zlib

def png(index):
    width = height = 256
    colors = [(220, 50, 50), (50, 170, 80), (50, 100, 220), (220, 170, 50), (150, 70, 200)]
    color = colors[index - 1]
    pixels = bytearray()
    for y in range(height):
        pixels.append(0)
        for x in range(width):
            # Geometric stripes give each image a visible, distinct pattern.
            pixels.extend(color if (x // (index * 12) + y // 32) % 2 else (245, 245, 245))
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(pixels)))
            + chunk(b"IEND", b""))

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="New output directory; existing files are never overwritten")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    for index in range(1, 6):
        (args.output / f"eng05_fixture_{index}.png").write_bytes(png(index))
    print("Generated 5 synthetic fixtures.")
