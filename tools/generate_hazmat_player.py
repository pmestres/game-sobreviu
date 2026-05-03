import struct
import zlib
from pathlib import Path

SIZE = 32
OUT_DIR = Path("assets")

TRANSPARENT = (0, 0, 0, 0)
OUTLINE = (66, 69, 72, 255)
YELLOW_DARK = (161, 124, 0, 255)
YELLOW = (255, 191, 19, 255)
YELLOW_LIGHT = (255, 238, 87, 255)
VISOR = (210, 210, 210, 255)
VISOR_SHADOW = (160, 160, 160, 255)
SUIT_STRIPE = (240, 232, 205, 255)
EMBLEM = (135, 114, 0, 255)
BOOT = (59, 59, 59, 255)
SHADOW = (0, 0, 0, 90)
STRAP = (61, 61, 61, 255)
METAL = (156, 156, 156, 255)
MASK = (10, 10, 10, 255)
FILTER = (58, 58, 58, 255)
ORANGE = (255, 157, 16, 255)


def blank_canvas():
    return [[TRANSPARENT for _ in range(SIZE)] for _ in range(SIZE)]


def set_px(canvas, x, y, color):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        canvas[y][x] = color


def rect(canvas, x0, y0, x1, y1, color):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            set_px(canvas, x, y, color)


def ellipse(canvas, cx, cy, rx, ry, color):
    for y in range(cy - ry - 1, cy + ry + 2):
        for x in range(cx - rx - 1, cx + rx + 2):
            dx = (x - cx) / max(rx, 1)
            dy = (y - cy) / max(ry, 1)
            if dx * dx + dy * dy <= 1.0:
                set_px(canvas, x, y, color)


def outline_pass(canvas):
    original = [row[:] for row in canvas]
    for y in range(SIZE):
        for x in range(SIZE):
            if original[y][x][3] != 0:
                continue
            near = False
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    if ox == 0 and oy == 0:
                        continue
                    nx = x + ox
                    ny = y + oy
                    if 0 <= nx < SIZE and 0 <= ny < SIZE and original[ny][nx][3] != 0:
                        near = True
                        break
                if near:
                    break
            if near:
                canvas[y][x] = OUTLINE


def draw_front(frame_name, arm_offset=0, leg_offset=0, bob=0):
    canvas = blank_canvas()

    ellipse(canvas, 16, 29, 10, 2, SHADOW)

    rect(canvas, 12, 2 + bob, 20, 4 + bob, YELLOW)
    rect(canvas, 10, 4 + bob, 22, 6 + bob, YELLOW)
    rect(canvas, 9, 6 + bob, 23, 10 + bob, YELLOW)
    rect(canvas, 10, 4 + bob, 13, 6 + bob, YELLOW_LIGHT)
    rect(canvas, 19, 4 + bob, 21, 6 + bob, YELLOW_LIGHT)
    rect(canvas, 11, 6 + bob, 21, 12 + bob, VISOR)
    rect(canvas, 11, 6 + bob, 21, 7 + bob, VISOR_SHADOW)
    rect(canvas, 11, 12 + bob, 13, 13 + bob, VISOR_SHADOW)
    rect(canvas, 10, 10 + bob, 22, 14 + bob, YELLOW)
    rect(canvas, 9, 8 + bob, 10, 12 + bob, YELLOW)
    rect(canvas, 22, 8 + bob, 23, 12 + bob, YELLOW)

    rect(canvas, 13, 11 + bob, 19, 16 + bob, MASK)
    rect(canvas, 14, 12 + bob, 18, 14 + bob, FILTER)
    rect(canvas, 15, 10 + bob, 17, 11 + bob, MASK)

    rect(canvas, 10, 15 + bob, 22, 26 + bob, YELLOW)
    rect(canvas, 11, 16 + bob, 13, 24 + bob, YELLOW_LIGHT)
    rect(canvas, 19, 16 + bob, 21, 24 + bob, YELLOW_LIGHT)
    rect(canvas, 14, 17 + bob, 18, 23 + bob, YELLOW)
    rect(canvas, 15, 15 + bob, 17, 24 + bob, EMBLEM)
    rect(canvas, 12, 18 + bob, 20, 19 + bob, ORANGE)

    rect(canvas, 12, 14 + bob, 13, 25 + bob, STRAP)
    rect(canvas, 19, 14 + bob, 20, 25 + bob, STRAP)
    rect(canvas, 12, 25 + bob, 20, 26 + bob, STRAP)
    rect(canvas, 14, 20 + bob, 17, 21 + bob, METAL)
    rect(canvas, 17, 18 + bob, 18, 19 + bob, METAL)

    rect(canvas, 8 + arm_offset, 17 + bob, 11 + arm_offset, 25 + bob, YELLOW)
    rect(canvas, 7 + arm_offset, 17 + bob, 8 + arm_offset, 24 + bob, YELLOW)
    rect(canvas, 8 + arm_offset, 23 + bob, 11 + arm_offset, 26 + bob, BOOT)
    rect(canvas, 21 - arm_offset, 17 + bob, 24 - arm_offset, 25 + bob, YELLOW)
    rect(canvas, 24 - arm_offset, 17 + bob, 25 - arm_offset, 24 + bob, YELLOW)
    rect(canvas, 21 - arm_offset, 23 + bob, 24 - arm_offset, 26 + bob, BOOT)

    rect(canvas, 12, 26 + bob, 20, 28 + bob, YELLOW_DARK)
    rect(canvas, 12, 28 + leg_offset + bob, 15, 31, YELLOW)
    rect(canvas, 17, 28 - leg_offset + bob, 20, 31, YELLOW)
    rect(canvas, 12, 30 + leg_offset + bob, 15, 31, BOOT)
    rect(canvas, 17, 30 - leg_offset + bob, 20, 31, BOOT)
    rect(canvas, 11, 29 + leg_offset + bob, 12, 31, METAL)
    rect(canvas, 20, 29 - leg_offset + bob, 21, 31, METAL)

    outline_pass(canvas)
    write_png(OUT_DIR / frame_name, canvas)


def draw_back(frame_name, arm_offset=0, leg_offset=0, bob=0):
    canvas = blank_canvas()

    ellipse(canvas, 16, 29, 10, 2, SHADOW)

    rect(canvas, 12, 2 + bob, 20, 4 + bob, YELLOW)
    rect(canvas, 10, 4 + bob, 22, 6 + bob, YELLOW)
    rect(canvas, 9, 6 + bob, 23, 13 + bob, YELLOW)
    rect(canvas, 10, 4 + bob, 13, 6 + bob, YELLOW_LIGHT)
    rect(canvas, 19, 4 + bob, 21, 6 + bob, YELLOW_LIGHT)
    rect(canvas, 12, 8 + bob, 20, 12 + bob, STRAP)

    rect(canvas, 10, 15 + bob, 22, 26 + bob, YELLOW)
    rect(canvas, 11, 16 + bob, 13, 24 + bob, YELLOW_LIGHT)
    rect(canvas, 19, 16 + bob, 21, 24 + bob, YELLOW_LIGHT)

    rect(canvas, 13, 15 + bob, 19, 25 + bob, MASK)
    rect(canvas, 14, 16 + bob, 18, 24 + bob, FILTER)
    rect(canvas, 11, 14 + bob, 13, 25 + bob, STRAP)
    rect(canvas, 19, 14 + bob, 21, 25 + bob, STRAP)
    rect(canvas, 11, 25 + bob, 21, 26 + bob, STRAP)
    rect(canvas, 13, 18 + bob, 19, 19 + bob, METAL)
    rect(canvas, 13, 21 + bob, 19, 22 + bob, METAL)
    rect(canvas, 15, 19 + bob, 17, 21 + bob, FILTER)

    rect(canvas, 8 + arm_offset, 17 + bob, 11 + arm_offset, 25 + bob, YELLOW)
    rect(canvas, 7 + arm_offset, 17 + bob, 8 + arm_offset, 24 + bob, YELLOW)
    rect(canvas, 8 + arm_offset, 23 + bob, 11 + arm_offset, 26 + bob, BOOT)
    rect(canvas, 21 - arm_offset, 17 + bob, 24 - arm_offset, 25 + bob, YELLOW)
    rect(canvas, 24 - arm_offset, 17 + bob, 25 - arm_offset, 24 + bob, YELLOW)
    rect(canvas, 21 - arm_offset, 23 + bob, 24 - arm_offset, 26 + bob, BOOT)

    rect(canvas, 12, 26 + bob, 20, 28 + bob, YELLOW_DARK)
    rect(canvas, 12, 28 + leg_offset + bob, 15, 31, YELLOW)
    rect(canvas, 17, 28 - leg_offset + bob, 20, 31, YELLOW)
    rect(canvas, 12, 30 + leg_offset + bob, 15, 31, BOOT)
    rect(canvas, 17, 30 - leg_offset + bob, 20, 31, BOOT)
    rect(canvas, 11, 29 + leg_offset + bob, 12, 31, METAL)
    rect(canvas, 20, 29 - leg_offset + bob, 21, 31, METAL)

    outline_pass(canvas)
    write_png(OUT_DIR / frame_name, canvas)


def png_chunk(tag, data):
    return (
        struct.pack("!I", len(data))
        + tag
        + data
        + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    )


def write_png(path, canvas):
    raw = bytearray()
    for row in canvas:
        raw.append(0)
        for r, g, b, a in row:
            raw.extend((r, g, b, a))

    ihdr = struct.pack("!IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    png = b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr) + png_chunk(b"IDAT", idat) + png_chunk(b"IEND", b"")
    path.write_bytes(png)


if __name__ == "__main__":
    draw_front("player_idle_0.png", arm_offset=0, leg_offset=0, bob=0)
    draw_front("player_idle_1.png", arm_offset=0, leg_offset=0, bob=1)
    draw_front("player_walk_0.png", arm_offset=-1, leg_offset=1, bob=0)
    draw_front("player_walk_1.png", arm_offset=1, leg_offset=-1, bob=0)
    draw_back("player_back_idle_0.png", arm_offset=0, leg_offset=0, bob=0)
    draw_back("player_back_idle_1.png", arm_offset=0, leg_offset=0, bob=1)
    draw_back("player_back_walk_0.png", arm_offset=-1, leg_offset=1, bob=0)
    draw_back("player_back_walk_1.png", arm_offset=1, leg_offset=-1, bob=0)
