# Baut aus je einem gemalten Tierbild die Laufbilder: die Beine werden als
# eigene Ebenen geschwungen, der Kopf beim Grasen gesenkt. Keine KI, kein Netz.
# Aufruf: python tools/tier_laufbilder.py [tier ...]   (braucht numpy, pillow, scipy)
# Ergebnis: assets/painted/tiere/<tier>.png, 12 x 2 Felder
#   Zeile 1: ein Schrittzyklus, Zeile 2: Kopf senken (0-3), fressen (4-7).
# Liegt neben <tier>.png ein <tier>_gras.png (Kopf am Boden), zeigt Zeile 2
# ab Bild 4 dieses; sonst wird der Kopf des stehenden Tiers ganz gesenkt.
# Koordinaten unten in Zehnteln von Bildbreite und -hoehe, Blick nach links.
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/entwuerfe/tiere'
DST = ROOT / 'assets/painted/tiere'
FRAMES = 12
HEIGHT = 150           # Tierhoehe im Feld
PAD_X, PAD_TOP = 0.22, 0.12  # Rand fuer schwingende Beine und gesenkten Kopf

# legs: (Phase, Huefthoehe, Umriss). Ferne Beine zuerst, sie liegen hinten.
# swing: halbe Schrittlaenge, lift: Hub (Anteil der Tierhoehe)
# neck: Drehpunkt, Winkel in Grad, Beginn und Ende des Uebergangs (Abstand vom Drehpunkt in Tierhoehen)
TIERE = {
    'esel': dict(gras=(0.70, -0.09), swing=.085, lift=.05, neck=((4.3, 5.4), 62, .04, .26), legs=[
        (.75, 6.6, [(1.2, 6.6), (3.05, 6.6), (3.1, 7.5), (2.85, 9.2), (2.8, 9.85), (1, 9.85), (1, 9)]),
        (.5, 7.0, [(5.4, 7), (7.1, 7), (7.6, 7.7), (6.8, 9.25), (4.8, 9.25), (4.8, 8.3)]),
        (.25, 6.6, [(3.05, 6.6), (5, 6.6), (5, 10), (2.8, 10), (2.85, 9.2), (3.1, 7.5)]),
        (.0, 6.4, [(7.0, 6.4), (9.6, 6.4), (9.8, 9.6), (7.2, 9.6), (7.3, 8.9), (7.8, 8)])]),
    'reh': dict(gras=(0.67, -0.06), swing=.1, lift=.06, neck=((4.4, 4.9), 70, .04, .28), legs=[
        (.75, 6.5, [(2, 6.5), (3.95, 6.5), (3.9, 7.2), (3.5, 8.6), (3.3, 9.85), (1.8, 9.85), (2, 9)]),
        (.5, 6.5, [(5.9, 6.5), (7.4, 6.5), (7.9, 7.2), (7, 9.4), (5.5, 9.4), (5.6, 8.6)]),
        (.25, 6.5, [(3.95, 6.5), (5.3, 6.5), (5, 10), (3.1, 10), (3.3, 9.6), (3.5, 8.6), (3.9, 7.2)]),
        (.0, 6.0, [(7.3, 6.0), (9.5, 6.0), (9.9, 9.6), (8.2, 9.6), (8.4, 8.2), (7.8, 7.0)])]),
    'schaf': dict(gras=(0.80, -0.04), swing=.06, lift=.04, neck=((4.6, 4.4), 48, .05, .3), legs=[
        (.75, 7.2, [(2.6, 7.2), (3.95, 7.2), (3.95, 9.75), (2.3, 9.75), (2.4, 9)]),
        (.5, 7.0, [(6.2, 7), (7.7, 7), (7.5, 8.9), (5.9, 8.9), (6, 8)]),
        (.25, 7.4, [(4.05, 7.4), (5.8, 7.4), (5.7, 10), (3.95, 10), (4, 9)]),
        (.0, 6.9, [(8.2, 6.9), (9.8, 6.9), (9.8, 9.3), (8.3, 9.3)])]),
    'ziege': dict(gras=(0.78, -0.05), swing=.07, lift=.05, neck=((4.4, 4.8), 62, .04, .28), legs=[
        (.75, 6.9, [(2.3, 6.9), (3.9, 6.9), (3.75, 8.6), (3.55, 9.8), (2.1, 9.8), (2.2, 9)]),
        (.5, 6.9, [(6.5, 6.9), (8.0, 6.9), (7.5, 8.9), (5.9, 8.9), (5.9, 8.2)]),
        (.25, 6.9, [(3.9, 6.9), (5.5, 6.9), (5.2, 10), (3.3, 10), (3.6, 9.4), (3.75, 8.6)]),
        (.0, 6.4, [(8.0, 6.4), (10, 6.4), (10, 9.4), (8.3, 9.4), (8.4, 8.2)])]),
    'huhn': dict(gras=(0.88, -0.06), swing=.07, lift=.05, neck=((6, 7.6), 34, .0, .25), legs=[
        (.5, 7.9, [(3.4, 7.9), (5.4, 7.9), (5.4, 9.2), (4.6, 9.35), (4.0, 9.75), (1.5, 9.75), (1.5, 8.7)]),
        (.0, 7.9, [(5.4, 7.9), (7.2, 7.9), (7.6, 10), (3.8, 10), (3.9, 9.65), (4.7, 9.35), (5.4, 9.2)])]),
    'ente': dict(swing=.06, lift=.04, neck=((6, 7.4), 26, .0, .25), legs=[
        (.5, 7.8, [(3.0, 7.8), (4.6, 7.8), (4.4, 9.2), (3.4, 9.62), (1.2, 9.62), (1.2, 8.7)]),
        (.0, 7.8, [(4.6, 7.8), (6.6, 7.8), (6.6, 10), (3.2, 10), (3.4, 9.6), (4.4, 9.2)])]),
    'igel': dict(swing=.1, lift=.06, neck=((5.2, 6.6), 12, .02, .3), legs=[
        (.75, 7.8, [(2.9, 7.8), (4.4, 7.8), (4.1, 8.6), (3.85, 9.1), (3.5, 9.4), (2.3, 9.4), (2.3, 8.7)]),
        (.5, 8.0, [(6.2, 8), (7.7, 8), (7.4, 8.8), (5.7, 8.8), (5.8, 8.3)]),
        (.25, 7.8, [(4.4, 7.8), (6, 7.8), (5, 10), (3.2, 10), (3.5, 9.4), (3.85, 9.1), (4.1, 8.6)]),
        (.0, 7.8, [(8.0, 7.8), (9.5, 7.8), (9.2, 9.6), (7.6, 9.6), (7.7, 9)])]),
}

def premul(im):
    a = np.asarray(im).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    return a

def over(dst, src):
    return src + dst * (1 - src[..., 3:])

def sample(img, yy, xx):
    return np.stack([ndimage.map_coordinates(img[..., c], [yy, xx], order=1, cval=0) for c in range(4)], -1)

def to_image(a):
    a = np.clip(a, 0, 1)
    out = a.copy()
    out[..., :3] = np.where(a[..., 3:] > 1e-4, a[..., :3] / np.maximum(a[..., 3:], 1e-4), 0)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')

def foot(u):
    """Fuss relativ zur Huefte: 60 % Standphase nach hinten, dann angehoben nach vorn."""
    u %= 1
    if u < .6: return -1 + 2 * u / .6, 0.0
    w = (u - .6) / .4
    e = w * w * (3 - 2 * w)
    return 1 - 2 * e, np.sin(np.pi * w)

def warp_mesh(img, mapping, step=5):
    """Zeichnet das Bild ueber ein verformtes Dreiecksnetz (vorwaerts)."""
    h, w = img.shape[:2]
    ys, xs = np.arange(0, h + step, step, float), np.arange(0, w + step, step, float)
    gx, gy = np.meshgrid(xs, ys)
    tx, ty = mapping(gx, gy)
    out = np.zeros_like(img)
    alpha = img[..., 3]
    for i in range(len(ys) - 1):
        for j in range(len(xs) - 1):
            if alpha[int(ys[i]):int(ys[i]) + step + 1, int(xs[j]):int(xs[j]) + step + 1].max(initial=0) <= 0: continue
            for tri in (((i, j), (i, j + 1), (i + 1, j)), ((i + 1, j + 1), (i + 1, j), (i, j + 1))):
                d = np.array([[tx[t], ty[t], 1] for t in tri]); s = np.array([[gx[t], gy[t]] for t in tri])
                if abs(np.linalg.det(d)) < 1e-3: continue
                m = np.linalg.solve(d, s)
                x0, y0 = np.floor(d[:, :2].min(0)).astype(int); x1, y1 = np.ceil(d[:, :2].max(0)).astype(int) + 1
                x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h)
                if x0 >= x1 or y0 >= y1: continue
                X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
                b = np.stack([X, Y, np.ones_like(X)], -1) @ np.linalg.inv(d)
                inside = (b > -.02).all(-1)
                if not inside.any(): continue
                src = np.stack([X, Y, np.ones_like(X)], -1) @ m
                px = sample(img, src[..., 1], src[..., 0])
                part = out[y0:y1, x0:x1]
                part[inside] = np.where(px[..., 3:] > part[..., 3:], px, over(part, px))[inside]
    return out

# Hase und Eichhoernchen laufen nicht, sie springen: gemalte Posen aus FLUX-Bildern
# (tools/bildplan.tsv, Abschnitt 20). posen: (Bild, Mitte der Figur in Zehnteln, gespiegelt,
# Groesse). sprung: zwoelf Bilder ducken, abstossen, fliegen, landen, sammeln;
# in der Luft sind die Bilder 3 bis 8 (animals_view.gd). neck wie oben, fuer Pose 's'.
FLUX = ROOT / '.runtime/flux/sdcpp/out'
HUEPFER = {
    'eichhoernchen': dict(posen={
        's': ('Szene_sprung_eichhoernchen_1', (1.5, 4.1), 0, .64), 'r': ('Szene_sprung_eichhoernchen_1', (5.8, 4.1), 0, .64),
        'a': ('Szene_sprung_eichhoernchen_2', (1.8, 3.1), 0, .64), 'b': ('Szene_sprung_eichhoernchen_2', (4.8, 2.9), 0, .64),
        'c': ('Szene_sprung_eichhoernchen_2', (8.2, 2.9), 0, .64), 'e': ('Szene_sprung_eichhoernchen_2', (5.9, 6.6), 0, .64)},
        sprung='aarrbbbbccee'),  # ohne neck: gefressen wird in Pose 'a'
    'hase': dict(posen={
        's': ('Szene_sprung_hase_2', (1.5, 6.1), 0, .74), 'p': ('Szene_sprung_hase_2', (6.0, 6.3), 1, .79),
        'b': ('Szene_sprung_hase_2', (5.0, 3.0), 0, .74), 'd': ('Szene_sprung_hase_2', (2.1, 4.1), 1, .8),
        'e': ('Szene_sprung_hase_2', (8.5, 6.2), 0, .74)},
        sprung='ssppbbbddees', neck=((3.9, 6.4), 40, .0, .3)),
}

def pose(quelle, mitte, gespiegelt, groesse):
    im = Image.open(FLUX / f'{quelle}.png').convert('RGB')
    a = np.asarray(im).astype(float)
    abst = np.sqrt(((a - np.median(a, (0, 1))) ** 2).sum(2))
    fest = ndimage.binary_fill_holes(abst > 42)
    teile, n = ndimage.label(fest)
    orte = ndimage.center_of_mass(fest, teile, range(1, n + 1)); gross = ndimage.sum(fest, teile, range(1, n + 1))
    k = min((i for i in range(n) if gross[i] > 4000), key=lambda i: np.hypot(orte[i][1] - mitte[0] / 10 * im.width, orte[i][0] - mitte[1] / 10 * im.height))
    al = ndimage.gaussian_filter(ndimage.binary_erosion(teile == k + 1, iterations=1).astype(float), .8)
    im = Image.fromarray(np.dstack([a, al * 255]).astype('uint8'), 'RGBA')
    im = im.crop(im.getchannel('A').point(lambda v: 255 * (v > 20)).getbbox())
    if gespiegelt: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((round(im.width * groesse), round(im.height * groesse)), Image.LANCZOS)

def build_huepfer(name):
    t = HUEPFER[name]
    posen = {k: pose(*v) for k, v in t['posen'].items()}
    w, h = 320, HEIGHT + round(HEIGHT * PAD_TOP)
    sheet = Image.new('RGBA', (w * FRAMES, h * 2))
    def zelle(im):
        z = Image.new('RGBA', (w, h)); z.paste(im, ((w - im.width) // 2, h - im.height)); return z
    for f, k in enumerate(t['sprung']): sheet.paste(zelle(posen[k]), (f * w, 0))
    s = posen['s']
    at = lambda p: ((w - s.width) / 2 + p[0] / 10 * s.width, h - s.height + p[1] / 10 * s.height)
    sitzend = premul(zelle(s))
    for f in range(8):
        share = f / 4 if f < 4 else .9 + .05 * (f - 4)
        if 'neck' not in t:
            im = posen['a' if f > 1 else 's']
            sheet.paste(zelle(im.resize((im.width, round(im.height * (1 - .015 * max(0, f - 4)))), Image.LANCZOS)), (f * w, h))
            continue
        sheet.paste(to_image(lowered(sitzend, t['neck'], share, at, s.height) if f else sitzend), (f * w, h))
    sheet.save(DST / f'{name}.png', optimize=True)
    print(name, 'Feld', (w, h), 'Blatt', sheet.size, {k: v.size for k, v in posen.items()})

def lowered(img, neck, share, at, H):
    (nx, ny), angle, r0, r1 = neck
    nx, ny = at((nx, ny))
    turn = np.radians(angle) * share
    def bend(x, y):
        # Gewicht waechst in Blick- und Kopfrichtung (links oben)
        d = ((nx - x) * .75 + (ny - y) * .66) / H
        w = np.clip((d - r0) / (r1 - r0), 0, 1); w = w * w * (3 - 2 * w)
        a = -turn * w
        return nx + (x - nx) * np.cos(a) - (y - ny) * np.sin(a), ny + (x - nx) * np.sin(a) + (y - ny) * np.cos(a)
    return warp_mesh(img, bend)

def build(name):
    t = TIERE[name]
    im = Image.open(SRC / f'{name}.png').convert('RGBA')
    im = im.crop(im.getbbox())
    H = HEIGHT * 2  # doppelt rechnen, am Ende verkleinern
    W = round(im.width * H / im.height)
    im = im.resize((W, H), Image.LANCZOS)
    px, pt = round(H * PAD_X), round(H * PAD_TOP)
    cw, ch = W + 2 * px, H + pt
    cell = Image.new('RGBA', (cw, ch)); cell.paste(im, (px, pt))
    base = premul(cell)
    at = lambda p: (px + p[0] / 10 * W, pt + p[1] / 10 * H)
    yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
    body, legs = base.copy(), []
    for phase, hip, poly in t['legs']:
        m = Image.new('L', (cw, ch)); ImageDraw.Draw(m).polygon([at(p) for p in poly], fill=255)
        mask = np.asarray(m) > 127
        hip_y = pt + hip / 10 * H
        legs.append((phase, hip_y, base * mask[..., None]))
        body[mask & (yy > hip_y + .03 * H)] = 0  # kurze Ueberlappung verdeckt die Naht
    sheet = Image.new('RGBA', (round(cw / 2) * FRAMES, round(ch / 2) * 2))
    small = (round(cw / 2), round(ch / 2))
    def put(a, col, row): sheet.paste(to_image(a).resize(small, Image.LANCZOS), (col * small[0], row * small[1]))
    for f in range(FRAMES):
        u = f / FRAMES
        out = np.zeros_like(base)
        for k, (phase, hip_y, layer) in enumerate(legs):
            if k == len(legs) // 2: out = over(out, body)  # nahe Beine liegen vor dem Rumpf
            sx, up = foot(u + phase)
            rows = np.nonzero(layer[..., 3].max(1) > .2)[0]
            L = rows.max() - hip_y
            def src(y):
                q = np.clip((y - hip_y) / L, 0, 1.2)
                return q, y + up * t['lift'] * H * q
            q, sy = src(yy)
            dx = sx * t['swing'] * H * q ** 1.4 + up * .03 * H * np.sin(np.pi * np.clip(q, 0, 1))
            out = over(out, sample(layer, np.where(yy > hip_y, sy, yy), xx - dx))
        put(out, f, 0)
    gras = SRC / f'{name}_gras.png'
    for f in range(4):
        share = f / 4
        if gras.exists(): share = f * 5.5 / t['neck'][1]  # nur nicken, dann uebernimmt das Bild
        put(lowered(base, t['neck'], share, at, H) if f else base, f, 1)
    if gras.exists():
        scale, dx = t['gras']
        g = Image.open(gras).convert('RGBA'); g = g.crop(g.getbbox())
        g = g.resize((round(g.width * H * scale / g.height), round(H * scale)), Image.LANCZOS)
        for f in range(4):
            # Fressen: der Koerper wippt kaum sichtbar ueber den Fuessen
            k = 1 - .012 * f
            small_g = g.resize((g.width, round(g.height * k)), Image.LANCZOS)
            pose = Image.new('RGBA', (cw, ch)); pose.paste(small_g, (round((cw - g.width) / 2 + dx * H), ch - small_g.height))
            put(premul(pose), 4 + f, 1)
    else:
        for f in range(4): put(lowered(base, t['neck'], .85 + .05 * f, at, H), 4 + f, 1)
    DST.mkdir(exist_ok=True)
    sheet.save(DST / f'{name}.png', optimize=True)
    print(name, 'Feld', small, 'Blatt', sheet.size)

if __name__ == '__main__':
    for n in sys.argv[1:] or [*TIERE, *HUEPFER]: (build_huepfer if n in HUEPFER else build)(n)
