# Bereitet die gemalten FLUX-Bilder fuer das Gelaende der Karte auf.
# Aufruf im Projektordner: python tools/gelaende_bilder.py   (numpy, pillow, scipy)
# Ergebnis: assets/painted/gelaende/<textur>.png (nahtlos) und blatt.png
# (18 Teile in 6 x 3 Feldern, Reihenfolge wie in scripts/view/terrain_view.gd).
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

O, Z = '.runtime/flux/sdcpp/out/', 'assets/painted/gelaende/'
FELD = 192
# Name: (Bild, mittlere Farbe im Spiel, Kontrast)
TEXTUREN = {'rasen': ('Boden_rasen_2', (106, 150, 56), .46), 'moos': ('Boden_moos_2', (92, 138, 50), .42),
            'herbst': ('Boden_herbst_1', (156, 136, 66), .5), 'schnee': ('Boden_schnee_1', (232, 238, 247), .9),
            'wasser': ('Boden_wasser_2', (78, 136, 138), .8), 'ufer': ('Boden_ufer_1', (152, 128, 94), .85)}
# (Blatt, Feld, geschlossene Form) in der Reihenfolge des fertigen Blatts
TEILE = [('Blatt_ufer_2', 0, 0), ('Blatt_ufer_2', 1, 0), ('Blatt_ufer_2', 4, 1), ('Blatt_ufer_2', 3, 1), ('Blatt_ufer_2', 5, 1), ('Blatt_ufer_1', 5, 1),
         ('Blatt_ufer_2', 6, 0), ('Blatt_ufer_2', 7, 0), ('Blatt_ufer_2', 8, 1), ('Blatt_wiese_2', 0, 0), ('Blatt_wiese_2', 1, 0), ('Blatt_wiese_2', 2, 0),
         ('Blatt_wiese_2', 4, 1), ('Blatt_wiese_2', 5, 0), ('Blatt_wiese_2', 3, 0), ('Blatt_ufer_1', 2, 1), ('Blatt_wiese_2', 7, 0), ('Blatt_wiese_2', 8, 0)]

def textur(quelle, ziel, farbe, kontrast, rand=160):
    """Helligkeit ausgleichen, dann die Raender ineinander blenden (keine Spiegelung)."""
    im = Image.open(O + quelle + '.png').convert('RGB')
    a = np.asarray(im).astype(float)
    low = np.stack([ndimage.gaussian_filter(a[..., i], 70, mode='reflect') for i in range(3)], -1)
    a = a * (low.mean((0, 1)) / low) ** 0.85
    a = np.array(farbe) + (a - a.mean((0, 1))) * kontrast
    a = a[24:-24, 24:-24]
    for achse in (0, 1):
        a = np.moveaxis(a, achse, 0)
        n = a.shape[0] - rand
        t = np.linspace(0, 1, rand)[:, None, None]
        # Ueberblenden macht matt: den Kontrast an der Naht ausgleichen.
        mitte = a.mean((0, 1))
        naht = (a[:rand] - mitte) * np.sqrt(t) + (a[n:] - mitte) * np.sqrt(1 - t) + mitte
        a = np.concatenate([naht, a[rand:n]])
        a = np.moveaxis(a, 0, achse)
    Image.fromarray(np.clip(a, 0, 255).astype('uint8')).resize((1024, 1024), Image.LANCZOS).save(Z + ziel + '.png')

def teil(quelle, feld, zu):
    im = Image.open(O + quelle + '.png').convert('RGB')
    a = np.asarray(im).astype(float)
    rand = np.concatenate([a[:10].reshape(-1, 3), a[-10:].reshape(-1, 3), a[:, :10].reshape(-1, 3), a[:, -10:].reshape(-1, 3)])
    grund = np.median(rand, 0)
    abst = np.sqrt(((a - grund) ** 2).sum(2))
    fest = abst > 34
    # Was nah beieinander liegt, gehoert zum selben Teil.
    gruppe, n = ndimage.label(ndimage.binary_dilation(fest, iterations=9))
    groesse = ndimage.sum(fest, gruppe, range(1, n + 1))
    beste = sorted(range(n), key=lambda i: -groesse[i])[:9]
    mitte = {i: ndimage.center_of_mass(fest, gruppe, i + 1) for i in beste}
    reihen = sorted(beste, key=lambda i: mitte[i][0])
    ordnung = [i for r in range(0, 9, 3) for i in sorted(reihen[r:r + 3], key=lambda i: mitte[i][1])]
    i = ordnung[feld]
    maske = fest & (gruppe == i + 1)
    if zu: maske = ndimage.binary_fill_holes(maske)
    loch, m = ndimage.label(~maske)
    for j, g in enumerate(ndimage.sum(~maske, loch, range(1, m + 1)), 1):
        if g < 60: maske |= loch == j
    al = np.clip((abst - 22) / 40, 0, 1) * ndimage.binary_dilation(maske, iterations=1)
    al = np.where(ndimage.binary_erosion(maske, iterations=2), 1, al)
    # Grundfarbe aus den halbdurchsichtigen Raendern herausrechnen.
    farbe = np.where(al[..., None] > .05, (a - grund * (1 - al[..., None])) / np.maximum(al[..., None], .05), a)
    bild = Image.fromarray(np.dstack([np.clip(farbe, 0, 255), al * 255]).astype('uint8'), 'RGBA')
    bild = bild.crop(bild.getchannel('A').point(lambda v: 255 * (v > 20)).getbbox())
    f = (FELD - 20) / max(bild.size)
    # Etwas gedeckter, wie die Haeuser und Baeume ringsum.
    farbe = np.asarray(bild).astype(float)
    grau = farbe[..., :3].mean(2, keepdims=True)
    farbe[..., :3] = (grau + (farbe[..., :3] - grau) * .95) * 1.0
    bild = Image.fromarray(np.clip(farbe, 0, 255).astype('uint8'), 'RGBA')
    return bild.resize((max(1, round(bild.width * f)), max(1, round(bild.height * f))), Image.LANCZOS)

os.makedirs(Z, exist_ok=True)
for ziel, (quelle, farbe, kontrast) in TEXTUREN.items(): textur(quelle, ziel, farbe, kontrast)
blatt = Image.new('RGBA', (FELD * 6, FELD * 3))
for i, t in enumerate(teil(*z) for z in TEILE):
    blatt.paste(t, (i % 6 * FELD + (FELD - t.width) // 2, i // 6 * FELD + FELD - 11 - t.height))
blatt.save(Z + 'blatt.png')
