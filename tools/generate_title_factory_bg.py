import struct
import zlib
from pathlib import Path

WIDTH = 1280
HEIGHT = 720
OUT_PATH = Path("assets/ui/title_factory_bg.png")

BG_TOP = (16, 21, 34, 255)
BG_BOTTOM = (28, 40, 58, 255)
SMOKE = (53, 69, 86, 255)
BUILDING = (48, 56, 74, 255)
BUILDING_LIT = (74, 86, 109, 255)
FLOOR = (34, 42, 58, 255)
PIPE = (198, 150, 45, 255)
PIPE_DARK = (120, 86, 24, 255)
REACTOR = (74, 199, 126, 255)
REACTOR_GLOW = (110, 234, 163, 255)
WINDOW = (83, 220, 234, 255)
WARNING = (235, 71, 71, 255)
SHADOW = (11, 14, 22, 255)


def lerp(a: int, b: int, t: float) -> int:
    return int(a + (b - a) * t)


def blank():
    pixels = []
    for y in range(HEIGHT):
        t = y / max(HEIGHT - 1, 1)
        row_color = tuple(lerp(BG_TOP[i], BG_BOTTOM[i], t) for i in range(4))
        pixels.append([row_color for _ in range(WIDTH)])
    return pixels


def set_px(pixels, x, y, color):
    if 0 <= x < WIDTH and 0 <= y < HEIGHT:
        pixels[y][x] = color


def rect(pixels, x0, y0, x1, y1, color):
    x0 = max(0, x0)
    y0 = max(0, y0)
    x1 = min(WIDTH - 1, x1)
    y1 = min(HEIGHT - 1, y1)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            pixels[y][x] = color


def add_building(pixels, x, y, w, h):
    rect(pixels, x, y, x + w, y + h, BUILDING)
    rect(pixels, x, y, x + w, y + 16, BUILDING_LIT)
    rect(pixels, x + 14, y + 28, x + w - 14, y + 34, SHADOW)
    for wy in range(y + 42, y + h - 30, 42):
        for wx in range(x + 18, x + w - 18, 38):
            rect(pixels, wx, wy, wx + 16, wy + 10, WINDOW)


def add_smokestack(pixels, x, base_y, h):
    rect(pixels, x, base_y - h, x + 28, base_y, BUILDING)
    rect(pixels, x + 4, base_y - h + 12, x + 24, base_y - h + 22, BUILDING_LIT)
    for i in range(4):
        rect(pixels, x - 16 + i * 18, base_y - h - 22 - i * 12, x + 10 + i * 18, base_y - h - 10 - i * 12, SMOKE)


def add_pipe(pixels, x, y, w):
    rect(pixels, x, y, x + w, y + 18, PIPE)
    rect(pixels, x, y + 12, x + w, y + 18, PIPE_DARK)
    for k in range(x + 20, x + w, 80):
        rect(pixels, k, y - 6, k + 10, y + 24, PIPE_DARK)


def add_reactor(pixels, cx, cy):
    rect(pixels, cx - 46, cy - 56, cx + 46, cy + 56, SHADOW)
    rect(pixels, cx - 34, cy - 88, cx + 34, cy + 88, REACTOR)
    rect(pixels, cx - 20, cy - 70, cx + 20, cy + 70, REACTOR_GLOW)
    rect(pixels, cx - 48, cy - 96, cx + 48, cy - 80, PIPE)
    rect(pixels, cx - 48, cy + 80, cx + 48, cy + 96, PIPE_DARK)


def add_warning(pixels, x, y):
    rect(pixels, x, y, x + 38, y + 18, WARNING)
    rect(pixels, x + 8, y + 6, x + 12, y + 12, BG_TOP)
    rect(pixels, x + 18, y + 4, x + 22, y + 12, BG_TOP)
    rect(pixels, x + 28, y + 8, x + 32, y + 12, BG_TOP)


def write_png(path: Path, pixels):
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for r, g, b, a in row:
            raw.extend((r, g, b, a))

    def chunk(tag, data):
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack("!IIBBBBB", WIDTH, HEIGHT, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


if __name__ == "__main__":
    pixels = blank()
    rect(pixels, 0, 560, WIDTH - 1, HEIGHT - 1, FLOOR)
    add_building(pixels, 60, 250, 210, 310)
    add_building(pixels, 290, 180, 260, 380)
    add_building(pixels, 590, 230, 180, 330)
    add_building(pixels, 800, 150, 240, 410)
    add_building(pixels, 1060, 270, 160, 290)
    add_smokestack(pixels, 186, 250, 140)
    add_smokestack(pixels, 890, 150, 170)
    add_smokestack(pixels, 960, 150, 130)
    add_pipe(pixels, 0, 515, 1280)
    add_pipe(pixels, 120, 470, 980)
    add_reactor(pixels, 640, 434)
    add_warning(pixels, 118, 438)
    add_warning(pixels, 1092, 402)
    add_warning(pixels, 986, 300)
    write_png(OUT_PATH, pixels)
