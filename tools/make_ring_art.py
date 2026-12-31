"""Draw Stiloria Ring's pictures: its three wallpapers and its boot screen.

usage: uv run --no-project --with pillow --with numpy python tools/make_ring_art.py   (from the repo root)

Everything is worked out from distances to a circle, so edges are smooth at
any size, and the stars come from a fixed seed: running it again draws the
same pictures.

  Stiloria-Void     the desktop: near-black with a few faint stars. The ring
                    itself is a widget (com.stiloria.ring) drawn over it.
  Stiloria-Ring     the login screen: a thin ring, bright at the top and gone
                    at the bottom, wide enough to hold Plasma's login form.
  Stiloria-Eclipse  the lock screen: a dark disc with a corona and one bright
                    point, holding the clock and the password field.
  plymouth/themes/stiloria-ring
                    the boot screen: the faint ring (watermark), the light
                    going round it (throbber) and the password field.
"""
import json, pathlib, random
import numpy as np
from PIL import Image

SHARE = pathlib.Path("system_files/usr/share")
GROUND = (5, 5, 6)
W, H, U = 3840, 2160, 2  # wallpapers, and how many of their pixels make one at 1080p
# The login and lock screens' circle, at 1080p: just above the middle and wide
# enough to hold Plasma's clock, picture and password field.
MIDDLE, RADIUS = (960, 500), 440


def distances(w, h, cx, cy):
    """Every pixel's offset from a point, and its distance."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x += 0.5 - cx
    y += 0.5 - cy
    return x, y, np.hypot(x, y)


def stroke(d, radius, width):
    """How much of each pixel a circle's line covers, 0 to 1."""
    return np.clip(width / 2 + 0.5 - np.abs(d - radius), 0, 1)


def over(canvas, color, alpha):
    canvas += (np.array(color, np.float32) - canvas) * alpha[..., None]


def ground():
    return np.full((H, W, 3), GROUND, np.float32)


def stars(canvas, seed, count, keep_out):
    """Faint stars, none where keep_out(x, y), in 1080p pixels, says so."""
    rng = random.Random(seed)
    while count:
        x, y = rng.uniform(20, 1900), rng.uniform(20, 1060)
        r, a = rng.choice((0.8, 1.0, 1.0, 1.4)), rng.uniform(0.20, 0.58)
        if keep_out(x, y):
            continue
        count -= 1
        px, py, n = int(x * U), int(y * U), 6
        _, _, d = distances(2 * n, 2 * n, n, n)
        over(canvas[py - n:py + n, px - n:px + n], (255, 255, 255), a * np.clip(r * U + 0.5 - d, 0, 1))


def save_wallpaper(canvas, name, title, suffix):
    folder = SHARE / "wallpapers" / name
    (folder / "contents/images").mkdir(parents=True, exist_ok=True)
    path = folder / f"contents/images/{W}x{H}.{suffix}"
    image = Image.fromarray(np.clip(canvas + 0.5, 0, 255).astype(np.uint8))
    image.save(path, **({"optimize": True} if suffix == "png" else {"quality": 94, "subsampling": 0, "optimize": True}))
    (folder / "metadata.json").write_text(json.dumps({"KPlugin": {
        "Id": name, "Name": title, "License": "CC-BY-SA-4.0", "Authors": [{"Name": "Stiloria"}]}}, indent=4) + "\n")
    print("wrote", path, f"{path.stat().st_size // 1024} KB")


# The desktop. No star where the widget puts its ring and words.
canvas = ground()
stars(canvas, 7, 26, lambda x, y: 290 < x < 930 and 160 < y < 800 or 980 < x < 1620 and 380 < y < 600)
save_wallpaper(canvas, "Stiloria-Void", "Stiloria Void", "png")

x, y, d = distances(W, H, MIDDLE[0] * U, MIDDLE[1] * U)
clear = lambda x, y: np.hypot(x - MIDDLE[0], y - MIDDLE[1]) < RADIUS + 50

# The login screen: 95% white at the top of the ring, 39% just above the
# middle, 7% at the bottom.
canvas = ground()
stars(canvas, 11, 24, clear)
down = (y / (RADIUS * U) + 1) / 2
over(canvas, (255, 255, 255), stroke(d, RADIUS * U, 2.5 * U) * np.interp(down, (0, 0.45, 1), (0.95, 0.39, 0.07)))
save_wallpaper(canvas, "Stiloria-Ring", "Stiloria Ring", "png")

# The lock screen: corona, disc, rim, then the point of light on the rim at
# the upper right. A little noise keeps the dark gradients from banding.
canvas = ground()
stars(canvas, 23, 30, clear)
r = d / (RADIUS * U)
far = np.maximum(r - 1, 0)
over(canvas, (207, 216, 228), (0.24 * np.exp(-far / 0.13) + 0.08 * np.exp(-far / 0.4)) * np.clip(2.2 - r, 0, 1) ** 2 / 1.44)
over(canvas, (2, 2, 3), np.clip(RADIUS * U + 0.5 - d, 0, 1))
over(canvas, (238, 241, 245), 0.75 * stroke(d, RADIUS * U, 2 * U))
angle = np.radians(-47)
_, _, p = distances(W, H, (MIDDLE[0] + RADIUS * np.cos(angle)) * U, (MIDDLE[1] + RADIUS * np.sin(angle)) * U)
p /= U
over(canvas, (244, 247, 251), np.minimum(1, 1.3 * np.exp(-(p / 13) ** 2) + 0.3 * np.exp(-p / 26)) * np.clip(1.6 - p / 125, 0, 1))
canvas += np.random.default_rng(5).uniform(-0.7, 0.7, (H, W, 1)) * (r > 1)[..., None]
save_wallpaper(canvas, "Stiloria-Eclipse", "Stiloria Eclipse", "jpg")

# The boot screen, at 1x: Plymouth scales it up on dense displays itself.
boot = SHARE / "plymouth/themes/stiloria-ring"
boot.mkdir(parents=True, exist_ok=True)
for old in boot.glob("throbber-*.png"):
    old.unlink()


def save_boot(name, color, alpha):
    h, w = alpha.shape
    pixels = np.zeros((h, w, 4), np.uint8)
    pixels[..., :3] = color
    pixels[..., 3] = np.clip(alpha * 255 + 0.5, 0, 255)
    pixels[pixels[..., 3] == 0] = 0
    Image.fromarray(pixels, "RGBA").save(boot / name, optimize=True)


SIZE, FRAMES = 360, 90  # Plymouth plays 30 frames a second: one turn in 3 seconds
x, y, d = distances(SIZE, SIZE, SIZE / 2, SIZE / 2)
line = stroke(d, SIZE / 2 - 4, 2.5)
save_boot("watermark.png", (255, 255, 255), line * 0.18)
clockwise = np.arctan2(x, -y)  # 0 at the top
for frame in range(FRAMES):
    behind = (2 * np.pi * frame / FRAMES - clockwise) % (2 * np.pi)  # how far behind the light's head
    ahead = 2 * np.pi - behind
    light = np.maximum(np.exp(-behind / 1.1) * (behind < 5.5), np.clip(1 - ahead / 0.05, 0, 1))
    save_boot(f"throbber-{frame + 1:04d}.png", (243, 244, 246), line * light)

# The password field: dark, with rounded corners and a hairline edge, and its
# dots. The theme shows no padlock, but Plymouth won't start without its picture.
w, h, corner = 320, 38, 10
x, y, _ = distances(w, h, w / 2, h / 2)
outside = np.hypot(np.maximum(np.abs(x) - w / 2 + corner, 0), np.maximum(np.abs(y) - h / 2 + corner, 0)) - corner
fill = np.clip(-outside, 0, 1)
edge = fill - np.clip(-1 - outside, 0, 1)
shade = np.array((18, 19, 22)) + (np.array((92, 95, 103)) - (18, 19, 22)) * edge[..., None]
save_boot("entry.png", (shade + 0.5).astype(np.uint8), fill)
_, _, d = distances(10, 10, 5, 5)
save_boot("bullet.png", (233, 234, 236), np.clip(4 - d, 0, 1))
save_boot("lock.png", (0, 0, 0), np.zeros((1, 1)))
print("wrote", boot, f"{sum(f.stat().st_size for f in boot.glob('*.png')) // 1024} KB")
