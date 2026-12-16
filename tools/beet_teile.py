# Zerlegt das gemalte Beet in Teile, damit angrenzende Beete ein Feld bilden:
# Erde (kachelbar), vier Rahmenkanten, ein Eckpfosten. Keine KI, kein Netz.
# Aufruf: python tools/beet_teile.py   (braucht numpy, pillow, scipy)
# Quelle: assets/entwuerfe/feld/beet.png, Ergebnis: assets/painted/feld/beet_teile.png
# 6 Felder zu 72 x 60 Einheiten (4fach), Mitte der Raute bei (36, 34):
#   Erde | hinten links | hinten rechts | vorn links | vorn rechts | Pfosten
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
S = 4
W, H, CX, CY = 72 * S, 60 * S, 36 * S, 34 * S
src = np.asarray(Image.open(ROOT / 'assets/entwuerfe/feld/beet.png').convert('RGBA')).astype(np.float32) / 255
pre = src.copy(); pre[..., :3] *= pre[..., 3:]
pre = np.stack([ndimage.gaussian_filter(pre[..., c], .8) for c in range(4)], -1)  # gegen Flimmern beim Verkleinern

def take(x, y):
    return np.stack([ndimage.map_coordinates(pre[..., c], [y, x], order=1, cval=0) for c in range(4)], -1)

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) + .5

def soil():
    # Entzerrt ein Viereck aus der Erde zum Quadrat, gleicht das Licht aus,
    # macht die Raender nahtlos und legt es wieder als Raute hin.
    n = 160
    L, T, R, B = map(np.array, ((165., 345.), (430., 165.), (725., 300.), (455., 505.)))
    v, u = np.mgrid[0:n * 5 // 4, 0:n * 5 // 4] / n  # u: Raster-x (T nach R), v: Raster-y (T nach L)
    u, v = u * .8, v * .8
    p = (T[:, None, None] * (1 - u) * (1 - v) + R[:, None, None] * u * (1 - v) + L[:, None, None] * (1 - u) * v + B[:, None, None] * u * v)
    sq = take(p[0], p[1])[..., :3]
    light = np.stack([ndimage.gaussian_filter(sq[..., c], 34) for c in range(3)], -1)
    sq = sq / np.maximum(light, .02) * np.array([.235, .15, .095])
    m = n // 4
    for axis in (0, 1):
        sq = np.moveaxis(sq, axis, 0)
        k = np.linspace(0, 1, m)[:, None, None]
        out = sq[:n].copy()
        out[:m] = sq[:m] * k + sq[n:n + m] * (1 - k)
        sq = np.moveaxis(out, 0, axis)
    dx, dy = (xx - CX) / (72 * S), (yy - CY) / (36 * S)
    gu, gv = dx + dy + .5, dy - dx + .5
    rgb = np.stack([ndimage.map_coordinates(sq[..., c], [(gv % 1) * n, (gu % 1) * n], order=1, mode='grid-wrap') for c in range(3)], -1)
    # Einen Hauch groesser als die Raute, damit keine Naht durchscheint.
    edge = np.clip((.5 + .012 - np.maximum(abs(gu - .5), abs(gv - .5))) * 60, 0, 1)
    return np.concatenate([rgb * edge[..., None], edge[..., None]], -1)

def strip(x0, x1, tx0, tx1, upper, lower, off, height):
    """Spaltenweise: Quelle x0..x1 auf Ziel tx0..tx1 (Einheiten ab Mitte).
    upper/lower: Quell-y an beiden Enden; off: Ziel-y der Oberkante ueber der Rautenkante."""
    t = (xx - CX - tx0 * S) / ((tx1 - tx0) * S)
    edge_y = lambda x: (18 - abs(x) / 2) * (1 if off[1] else -1)
    top = CY + (edge_y((xx - CX) / S) + off[0]) * S
    q = (yy - top) / (height * S)
    up = upper[0] + (upper[1] - upper[0]) * t
    lo = lower[0] + (lower[1] - lower[0]) * t
    out = take(x0 + (x1 - x0) * t, up + (lo - up) * q)
    out[(t < -.004) | (t > 1.004) | (q < 0) | (q > 1)] = 0
    return out

def post():
    k = 852 / 72 / S * .92
    out = take(470 + (xx - CX) * k, 640 + (yy - CY) * k)
    sx, sy = 470 + (xx - CX) * k, 640 + (yy - CY) * k
    out[(sx < 443) | (sx > 499) | (sy < 572) | (sy > 668)] = 0
    return out

parts = [
    soil(),
    strip(112, 385, -36, 0, (219, 4), (326, 111), (-4, False), 10.0),
    strip(448, 815, 0, 36, (12, 222), (122, 332), (-4, False), 10.0),
    strip(52, 436, -36, 0, (284, 535), (412, 672), (-8, True), 10.5),
    strip(508, 815, 0, 36, (528, 240), (655, 385), (-8, True), 10.5),
    post(),
]
sheet = np.concatenate(parts, 1)
rgb = np.where(sheet[..., 3:] > 1e-4, sheet[..., :3] / np.maximum(sheet[..., 3:], 1e-4), 0)
# Der Boden-Shader malt Bilder dunkler als ihre Vorlage: hier ausgeglichen.
rgb = np.clip(rgb, 0, 1) ** .72
out = Image.fromarray((np.clip(np.concatenate([rgb, sheet[..., 3:]], -1), 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
out.save(ROOT / 'assets/painted/feld/beet_teile.png', optimize=True)
print('beet_teile.png', out.size)

# Beerenstrauch reif und unreif (Beeren gruen gefaerbt) und das Katalogbild.
bush = Image.open(ROOT / 'assets/entwuerfe/feld/beeren.png').convert('RGBA')
bush = bush.crop((0, 0, bush.width, round(bush.height * .92)))
bush = bush.resize((round(bush.width * 160 / bush.height), 160), Image.LANCZOS)
bush.save(ROOT / 'assets/painted/feld/beeren.png', optimize=True)
a = np.asarray(bush).astype(np.float32)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
berry = ((r > g * 1.5) & (r > b * 1.5) & (r > 70)) | (b > g * 1.02)
berry &= np.arange(a.shape[0])[:, None] < a.shape[0] * .74  # nicht die Erde
berry = ndimage.gaussian_filter(ndimage.binary_dilation(berry, iterations=1).astype(np.float32), .7)[..., None]
light = a[..., :3].max(-1, keepdims=True)
a[..., :3] = a[..., :3] * (1 - berry) + light * np.array([.5, .72, .25]) * berry
Image.fromarray(a.clip(0, 255).astype(np.uint8), 'RGBA').save(ROOT / 'assets/painted/feld/beeren_unreif.png', optimize=True)
bed = Image.open(ROOT / 'assets/painted/feld/beet.png').convert('RGBA')
card = Image.new('RGBA', (bed.width, bed.height + 60)); card.paste(bed, (0, 60))
small = bush.resize((round(bush.width * .7), round(bush.height * .7)), Image.LANCZOS)
for x, y in ((128, 122), (74, 152), (184, 152), (130, 186)): card.alpha_composite(small, (x - small.width // 2, y - small.height + 22))
card.save(ROOT / 'assets/painted/feld/beerengarten.png', optimize=True)
