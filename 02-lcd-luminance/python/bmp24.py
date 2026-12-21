"""Minimal 24-bit BMP reader/writer (numpy only)."""

import struct

import numpy as np


def read_bmp(path):
    """Read an uncompressed 24-bit BMP. Returns HxWx3 uint8 RGB, top row first."""
    with open(path, "rb") as f:
        data = f.read()

    if data[0:2] != b"BM":
        raise ValueError(f"{path}: not a BMP file")

    pixel_offset = struct.unpack_from("<I", data, 10)[0]
    width = struct.unpack_from("<i", data, 18)[0]
    height = struct.unpack_from("<i", data, 22)[0]
    bpp = struct.unpack_from("<H", data, 28)[0]
    if bpp != 24:
        raise ValueError(f"{path}: only 24-bit BMP supported, got {bpp} bpp")

    top_down = height < 0
    height = abs(height)
    stride = (3 * width + 3) & ~3                    # rows are padded to 4 bytes
    raw = np.frombuffer(data, dtype=np.uint8,
                        count=stride * height, offset=pixel_offset)
    rows = raw.reshape(height, stride)[:, :3 * width]
    rgb = rows.reshape(height, width, 3)[:, :, ::-1]  # BGR -> RGB
    if not top_down:
        rgb = rgb[::-1]                              # bottom-up rows -> top first
    return np.ascontiguousarray(rgb)


def write_bmp(path, rgb):
    """Write an HxWx3 uint8 RGB array as an uncompressed 24-bit BMP."""
    rgb = np.ascontiguousarray(rgb, dtype=np.uint8)
    height, width, _ = rgb.shape
    stride = (3 * width + 3) & ~3

    pixels = np.zeros((height, stride), dtype=np.uint8)
    pixels[:, :3 * width] = rgb[::-1, :, ::-1].reshape(height, 3 * width)

    image_size = stride * height
    header = struct.pack("<2sIHHI", b"BM", 54 + image_size, 0, 0, 54)
    header += struct.pack("<IiiHHIIiiII", 40, width, height, 1, 24, 0,
                          image_size, 2835, 2835, 0, 0)
    with open(path, "wb") as f:
        f.write(header)
        f.write(pixels.tobytes())
