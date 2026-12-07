"""Author original, tileable color maps for import as Roblox SurfaceAppearance or materials."""
from math import cos, sin, tau
from pathlib import Path
from PIL import Image

DESTINATION = Path(__file__).resolve().parents[1] / "art" / "textures"
SIZE = 128


def color(base, light):
    return tuple(max(0, min(255, round(channel + light))) for channel in base)


def brick(x, y):
    row = y // 32
    shift = x + (32 if row % 2 else 0)
    x_in, y_in = shift % 64, y % 32
    grain = 5 * sin(tau * (11*x + 8*y)/SIZE) + 3 * cos(tau * (17*x - y)/SIZE)
    if x_in < 3 or y_in < 3:
        return color((180, 164, 147), grain)
    value = 6 * cos(tau * (shift//64 % 2 + row) / 4)
    if x_in < 6 or y_in < 6:
        value += 12
    if x_in > 60 or y_in > 28:
        value -= 10
    return color((145, 94, 81), value + grain)


def dock(x, y):
    plank, edge = y // 32, y % 32
    sway = sin(tau*x / SIZE) * 0.16 + cos(tau*3*x / SIZE) * 0.07
    grain = 8 * sin(tau*(8*y / SIZE + sway)) + 4 * sin(tau*(17*y / SIZE + 2*sway))
    if edge < 2:
        return color((78, 60, 53), grain)
    return color((140, 108, 83), grain + (plank%2)*7 - (8 if edge > 27 else 0))


def coat(x, y):
    stripes = sin(tau*(4*x / SIZE + 0.26*sin(tau*y / SIZE)))
    fibers = 2*sin(tau*(17*x + 5*y) / SIZE) + 1.5*cos(tau*(14*x - 7*y) / SIZE)
    return color((168, 123, 93), fibers - max(0, stripes)**3 * 54)


if __name__ == "__main__":
    DESTINATION.mkdir(parents=True, exist_ok=True)
    for name, paint in (("alley-brick", brick), ("pier-planks", dock), ("tabby-coat", coat)):
        image = Image.new("RGB", (SIZE, SIZE))
        image.putdata([paint(x, y) for y in range(SIZE) for x in range(SIZE)])
        image.save(DESTINATION / f"{name}.png", optimize=True)
