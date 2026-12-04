"""Generate one synthetic PNG for the ENG-06 trash test; never reads photos."""
import argparse
from pathlib import Path
import struct
import zlib

def png():
    size = 256
    pixels = bytearray()
    for y in range(size):
        pixels.append(0)
        for x in range(size):
            pixels.extend((20, 140, 210) if (x // 32 + y // 32) % 2 else (245, 245, 245))
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    return (b"\x89PNG\r\n\x1a\n" +
        chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) +
        chunk(b"IDAT", zlib.compress(bytes(pixels))) + chunk(b"IEND", b""))

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    (args.output / "eng06_fixture.png").write_bytes(png())
    print("Generated one synthetic ENG-06 PNG.")
