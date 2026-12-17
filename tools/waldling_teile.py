# Zerlegt die gemalten Ansichten des Waldlings in Koerperteile fuer das bewegliche
# Geruest (scripts/anim/woodling_rig.gd) und faerbt sie je Kleidung um.
# Aufruf im Projektordner: python tools/waldling_teile.py   (numpy, pillow, scipy)
# Ergebnis: assets/painted/waldling/<nr>.png, 960 x 480: Reihe 1 Koepfe, Reihe 2
# Rumpf (je 192 x 192, Blick: vorn, schraeg, Seite, schraeg hinten, hinten, alle
# nach links), Reihe 3 (96 x 96): fuenf Stiefel, Unterarm, Aermel, Hosenbein.
# Blatt 0 bis 4: umgefaerbte Kleidung, ab 5: gemalte Kostueme der besonderen Bewohner.
# Mit "vorlage" entstehen stattdessen die Vorbilder fuer deren Bilder (bildplan.tsv, 23).
import os, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage

O, Z = '.runtime/flux/sdcpp/out/', 'assets/painted/waldling/'
MASS = 8 * 0.0935 / 2.048   # Bildpunkte des Blatts je Bildpunkt der Vorlage (8 je Geruesteinheit)
E = 1.024 * 2               # die Angaben unten stehen in Fuenfhundertsteln des Bildes
# Bild, Mitte des Halses, Kinn, Saum, Stiefel (Ausschnitt, Mitte des Schafts), Mitte des
# Kittels, unterer Rand der Kappe (Punkte x, y)
ANSICHTEN = [
    ('Wald_ganz_vorn_1', 246, 221, 383, (264, 408, 318, 484, 290), 247, [(165, 138), (200, 131), (246, 121), (290, 130), (330, 140)]),
    ('Waldling_d_2', 244, 222, 386, (172, 404, 250, 472, 221), 247, [(165, 126), (200, 126), (245, 124), (290, 140), (338, 152)]),
    ('Wald_ganz_seite_1', 244, 220, 383, (222, 410, 307, 486, 280), 248, [(165, 120), (215, 120), (260, 141), (300, 166), (342, 176)]),
    ('Wald_ganz_hinten_schraeg_2', 251, 221, 383, (172, 406, 252, 476, 221), 254, [(165, 136), (190, 151), (250, 168), (320, 168), (340, 160)]),
    ('Wald_ganz_hinten_1', 250, 221, 383, (182, 408, 236, 478, 208), 251, [(165, 154), (200, 161), (250, 168), (300, 161), (338, 150)]),
]

def laden(name):
    a = np.asarray(Image.open(O + name + '.png').convert('RGB')).astype(float)
    f = (a[..., 2] - a[..., 0]) < 4
    f = ndimage.binary_opening(f, iterations=2)
    lab, n = ndimage.label(f)
    f = lab == np.argmax(ndimage.sum(f, lab, range(1, n + 1))) + 1
    f = ndimage.binary_closing(f, iterations=2)
    loch, m = ndimage.label(~f)
    for j, g in enumerate(ndimage.sum(~f, loch, range(1, m + 1)), 1):
        if g < 500: f |= loch == j
    return a, ndimage.binary_erosion(f, iterations=2)

def hsv(a):
    mx, mn = a.max(-1), a.min(-1); d = np.maximum(mx - mn, 1e-6)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    return h, (mx - mn) / np.maximum(mx, 1), mx / 255

def feld(a, maske, kasten, anker, groesse, mass=MASS):
    """Schneidet aus und legt den Ankerpunkt auf (Mitte, unterer Rand - 8)."""
    al = ndimage.gaussian_filter(maske.astype(float), 1.0)
    rgba = np.dstack([a * al[..., None], al * 255])
    x0, y0, x1, y1 = [round(v * E) for v in kasten]
    im = rgba[max(0, y0):y1, max(0, x0):x1]
    w, h = round(im.shape[1] * mass), round(im.shape[0] * mass)
    im = np.dstack([np.asarray(Image.fromarray(im[..., c].astype('float32')).resize((w, h), Image.LANCZOS)) for c in range(4)])
    out = np.zeros((groesse, groesse, 4))
    ox = round(groesse / 2 - (anker[0] * E - max(0, x0)) * mass); oy = round(groesse - 8 - (anker[1] * E - max(0, y0)) * mass)
    for y in range(h):
        for x in range(w):
            if 0 <= oy + y < groesse and 0 <= ox + x < groesse: out[oy + y, ox + x] = im[y, x]
    al = np.clip(out[..., 3:], 0, 255)
    return np.dstack([np.clip(out[..., :3] / np.maximum(al / 255, 1e-3), 0, 255) * (al > 0), al])

def zerlegen():
    koepfe, ruempfe, stiefel = [], [], []
    for i, (name, hals, kinn, saum, st, kittel, _) in enumerate(ANSICHTEN):
        a, f = laden(name)
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / E
        h, s, v = hsv(a)
        gruen = (h > .17) & (h < .45) & (s > .25)
        kopf = f & (yy < kinn + 6) & ~(gruen & (yy > 190))
        kopf &= ~((yy > kinn - 4) & (abs(xx - hals) > 60))
        lab, n = ndimage.label(kopf); kopf = lab == np.argmax(ndimage.sum(kopf, lab, range(1, n + 1))) + 1
        koepfe.append(feld(a, kopf, (hals - 118, 0, hals + 118, 230), (hals, kinn), 192))
        # Rumpf: alles Gruene und Braune, ohne Arme; am Halsausschnitt bleibt die Haut.
        schnitt = abs(xx - kittel) < np.interp(yy, [240, 290, 383], [38, 47, 67])
        b = a.copy()
        if i == 2: schnitt &= xx < np.interp(yy, [292, 383], [284, 299])
        else: schnitt &= ~((v > .64) & (s < .5) & (abs(xx - kittel) > 45))
        if i == 2:  # der Arm liegt vor dem Kittel: Stoff der freien Stelle davor breiter ziehen
            zu = schnitt & ~(gruen & (yy < 330)) & (xx > 233) & (yy > 292) & (yy < saum)
            quelle = np.clip((206 + (xx - 233) * .42) * E, 0, a.shape[1] - 1).astype(int)
            b[zu] = a[np.nonzero(zu)[0], quelle[zu]]
            f = f | zu
        rumpf = f & (yy < saum) & (((yy > kinn - 24) & (yy < 330) & gruen) | ((yy > kinn + 4) & schnitt) | ((yy > kinn - 8) & (abs(xx - hals + 6) < 26) & (yy < kinn + 40)))
        rumpf = ndimage.binary_opening(rumpf, iterations=5)
        lab, n = ndimage.label(rumpf); rumpf = lab == np.argmax(ndimage.sum(rumpf, lab, range(1, n + 1))) + 1
        ruempfe.append(feld(b, rumpf, (hals - 118, kinn - 30, hals + 118, saum + 2), (hals, saum), 192))
        x0, y0, x1, y1, mitte = st
        bein = f & ((a[..., 2] - a[..., 0]) < -5) & (xx > x0) & (xx < x1) & (yy > y0) & (yy < y1)
        bein = ndimage.binary_fill_holes(ndimage.binary_closing(bein, iterations=4))
        bein = ndimage.binary_opening(bein, iterations=4)
        stiefel.append(feld(a, bein, (x0, y0, x1, y1), (mitte, y1 - 3), 96))
    stiefel[2] = stiefel[3]  # von der Seite verdecken sich die Stiefel gegenseitig
    # Unterarm mit Faust (Wald_teile_2); der Aermel ist ein Stueck des Rocks daneben.
    a, _ = laden('Wald_teile_2')
    f = ndimage.binary_erosion(ndimage.binary_opening((a[..., 2] - a[..., 0]) < 4, iterations=2), iterations=2)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / E
    h, s, v = hsv(a)
    arm = f & (xx > 85) & (xx < 142) & (yy > 268) & (yy < 410)
    a[arm] = np.clip(a[arm] * np.array([1.02, .93, .86]), 0, 255)  # Ton des Gesichts
    unterarm = feld(a, arm, (85, 268, 142, 410), (112, 406), 96, MASS * .62)
    stoff = a[round(295 * E):round(375 * E), round(215 * E):round(295 * E)]
    q = np.asarray(Image.fromarray(stoff.astype('uint8')).resize((96, 96), Image.LANCZOS)).astype(float)
    return koepfe, ruempfe, stiefel, [unterarm, rolle(q, 17), rolle(q * np.array([.5, .4, .34]), 12)]

def rolle(stoff, halb):
    """Ein Stueck Aermel oder Hosenbein: an beiden Enden rund, rechts im Schatten."""
    y, x = np.mgrid[0:96, 0:96]
    quer = (x - 48) / halb
    form = np.hypot(x - 48, np.maximum(0, abs(y - 56) - (32 - halb))) < halb
    licht = 1.15 - .22 * quer - .35 * quer ** 2
    return np.dstack([np.clip(stoff * licht[..., None], 0, 255), ndimage.gaussian_filter(form * 255.0, 1)])

# Werkzeug: Bild, Ausschnitt (Fuenfhundertstel), Breite des Schafts in der Mitte (x) oder None
WERKZEUG = [('Wald_werkzeug_2', (50, 32, 182, 232), 113), ('Wald_werkzeug_2', (45, 262, 192, 465), 113), ('Wald_werkzeug_2', (345, 58, 445, 232), 391),
            ('Wald_werkzeug_1', (70, 262, 190, 475), 106), ('Wald_werkzeug_2', (210, 262, 288, 465), 251), ('Wald_werkzeug_2', (352, 250, 428, 465), 392),
            ('Wald_geraet_2', (66, 80, 262, 216), None), ('Wald_geraet_1', (285, 76, 465, 206), None), ('Wald_geraet_2', (44, 264, 260, 382), None),
            ('Trage_stiel_1', (86, 18, 169, 484), 127), ('Trage_stiel_1', (222, 31, 268, 479), 250), ('Trage_stiel_1', (353, 35, 397, 479), 375)]

def werkzeug():
    """Felder von 128 x 192: Stiel nach unten, Griffende 8 ueber dem Rand; Kanne, Raeucherer, Saege liegend.
    Danach Schaufel, Angelrute, Zeigestock."""
    g = np.zeros((192, 128 * len(WERKZEUG), 4))
    for i, (bild, (x0, y0, x1, y1), mitte) in enumerate(WERKZEUG):
        a = np.asarray(Image.open(O + bild + '.png').convert('RGB')).astype(float)[round(y0 * E):round(y1 * E), round(x0 * E):round(x1 * E)]
        grund = np.median(np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3)]), 0)
        h, s, v = hsv(a); hg, sg, vg = hsv(grund[None])
        blau = (abs(h - hg) < .09) & (s > sg * .55) & (v > vg * .62)   # auch der weiche Schatten auf dem Grund
        f = ndimage.binary_opening(~blau, iterations=2); lab, n = ndimage.label(f)
        f = lab == np.argmax(ndimage.sum(f, lab, range(1, n + 1))) + 1
        al = ndimage.gaussian_filter(ndimage.binary_erosion(f, iterations=2).astype(float), 1)
        im = Image.fromarray(np.dstack([a, al * 255]).astype('uint8'), 'RGBA'); kasten = im.getchannel('A').point(lambda q: 255 * (q > 30)).getbbox()
        griff = (mitte - x0) * E - kasten[0] if mitte else (kasten[2] - kasten[0]) / 2
        im = im.crop(kasten); k = min(176 / im.height, 124 / (2 * max(griff, im.width - griff)))
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        x, y = round(i * 128 + 64 - griff * k), 184 - im.height
        g[y:y + im.height, x:x + im.width] = np.asarray(im)
        print(i, im.size, end=' ')
    Image.fromarray(g.astype('uint8'), 'RGBA').save(Z + 'werkzeug.png')

def farbe(hexe): return np.array([int(hexe[i:i + 2], 16) for i in (0, 2, 4)], float)

def toenen(a, maske, ziel):
    """Neuer Farbton, Licht und Schatten der Vorlage bleiben."""
    if maske.sum() < 20: return
    hell = a[..., :3] @ np.array([.3, .55, .15])
    mitte = np.median(hell[maske])
    a[..., :3][maske] = np.clip(ziel * np.clip((hell / mitte) ** .85, 0, 1.45)[..., None] * (.9 if ziel.mean() < 190 else .78), 0, 252)[maske]

def faerben(teile, p):
    koepfe, ruempfe, stiefel, glieder = [[x.copy() for x in t] for t in teile]
    yy, xx = np.mgrid[0:192, 0:192]
    for k, (_, hals, kinn, *_, rand) in zip(koepfe, ANSICHTEN):
        h, s, v = hsv(k[..., :3])
        da = k[..., 3] > 0
        # Zurueck in Fuenfhundertstel des Bildes.
        x, y = (xx - 96) / MASS / E + hals, (yy - 184) / MASS / E + kinn
        kappe = da & (y < np.interp(x, *zip(*rand))) & ~((h > .16) & (h < .45) & (y < 56)) & ~((v > .6) & (s < .6) & (y > 100))
        haar = da & ~kappe & (y > 100) & (s > .68) & (h < .1)
        toenen(k, haar, farbe(p['hair'])); toenen(k, kappe, farbe(p['cap']))
    for r in ruempfe:
        h, s, v = hsv(r[..., :3]); da = r[..., 3] > 0
        laub = da & (h > .18) & (h < .45) & (s > .3)
        stoff = da & ~laub & (h < .18) & ~((v > .62) & (s < .62))
        guertel = stoff & (h < .05) & (yy > 116) & (yy < 137)
        toenen(r, laub, farbe(p['cloak'])); toenen(r, stoff & ~guertel, farbe(p['tunic']) * .8)
    toenen(glieder[1], glieder[1][..., 3] > 0, farbe(p['tunic']) * .8)
    return koepfe, ruempfe, stiefel, glieder

def blatt(teile, ziel):
    g = np.zeros((480, 960, 4))
    for i, (k, r) in enumerate(zip(teile[0], teile[1])): g[0:192, i * 192:i * 192 + 192] = k; g[192:384, i * 192:i * 192 + 192] = r
    for i, t in enumerate([*teile[2], *teile[3]]): g[384:480, i * 96:i * 96 + 96] = t
    Image.fromarray(np.clip(g, 0, 255).astype('uint8'), 'RGBA').save(Z + ziel + '.png')

# Kostueme in der Reihenfolge der Blaetter ab 5 ("palette" in SPECIALISTS): Name,
# Bildnummer je Ansicht fuer Koepfe und Ruempfe (= wie die naechste Ansicht), Seitenansicht
# des Rumpfs spiegeln, Farbe der Aermel (None = Stoff aus dem Bild), Versatz
# der Koepfe im Bild (waagerecht nur vorn), damit die Augen ueberall gleich hoch sitzen
KOSTUEME = [('holz', '44444', '22222', 0, None, (3, -2.5)), ('garten', '22222', '44444', 0, 'f2eee6', (3, -9)), ('stein', '22222', '22222', 1, None, (0, 0)), ('bau', '22222', '44444', 0, 'f2eee6', (-1, -9)), ('brot', '33333', '44444', 0, None, (8, -9)),
            ('honig', '22222', '222=1', 0, None, (0, -9)), ('kraeuter', '11111', '22222', 0, None, (5, -9)), ('handel', '22222', '22222', 0, None, (0, -8)), ('angel', '11111', '22222', 1, None, (7, -9)), ('hirte', '22222', '22222', 0, '587a30', (-2, -9)),
            ('wissen', '22122', '22222', 0, None, (-1, -9)), ('kasse', '44444', '22222', 1, None, (4, -4)), ('schmied', '22222', '44444', 0, None, (-1, -6)), ('berg', '11111', '11111', 0, None, (6, -9))]
REIHE, OBEN = 1344 / 5, {'kopf': 80, 'rumpf': 0}   # Breite einer Ansicht, Oberkante der Zelle im Bild

def vorlage():
    """Fuenf Koepfe und fuenf Ruempfe des ersten Waldlings als Vorbilder."""
    blatt = Image.open(Z + '0.png')
    for j, (art, oben) in enumerate(OBEN.items()):
        bild = Image.new('RGB', (1344, 384), (168, 200, 226))
        for i in range(5):
            t = blatt.crop((i * 192, j * 192, i * 192 + 192, j * 192 + 192)).convert('RGBa').resize((269, 269), Image.LANCZOS).convert('RGBA')
            bild.paste(t, (round(i * REIHE), oben), t)
        bild.save(f'.runtime/flux/sdcpp/refs/waldling_{art}.png')

def ansichten(art, name, nummern, versatz=(0, 0)):
    je = {nr: reihe(art, name, nr, versatz) for nr in set(nummern) - {'='}}
    return [je[nummern[i + 1]][i + 1] if nr == '=' else je[nr][i] for i, nr in enumerate(nummern)]

def reihe(art, name, nr, versatz):
    """Die fuenf Ansichten eines gemalten Bildes, frei gestellt in Zellen von 192."""
    a = np.asarray(Image.open(f'{O}Reihe_{art}_{name}_{nr}.png').convert('RGB')).astype(float)
    # Der Grund ist ein weicher Verlauf: zwischen oberem und unterem Rand mischen.
    rand = [ndimage.gaussian_filter1d(np.median(z, 0), 40, axis=0) for z in (a[:12], a[-12:])]
    t = np.linspace(0, 1, len(a))[:, None, None]
    weg = np.abs(a - rand[0] * (1 - t) - rand[1] * t).max(-1)
    f = ndimage.binary_fill_holes(weg > 26) & ~ndimage.binary_opening(weg < 18, iterations=3)
    f = ndimage.binary_opening(f, iterations=2)
    lab, n = ndimage.label(f)
    gross = ndimage.sum(f, lab, range(1, n + 1)); mitte = ndimage.center_of_mass(f, lab, range(1, n + 1))
    zellen = []
    for i in range(5):
        k = max(range(n), key=lambda q: gross[q] * (abs(mitte[q][1] - (i + .5) * REIHE) < REIHE * .35))
        al = ndimage.gaussian_filter(ndimage.binary_erosion(lab == k + 1, iterations=1).astype(float), .8)
        im = Image.fromarray(np.dstack([a, al * 255]).astype('uint8'), 'RGBA').convert('RGBa')
        x, y = round((i * REIHE + (versatz[0] if i == 0 else 0) * 1.4)), round(OBEN[art] + versatz[1] * 1.4)
        c = np.asarray(im.crop((x, y, x + 269, y + 269)).resize((192, 192), Image.LANCZOS).convert('RGBA')).astype(float)
        # Breite Krempen laufen am Rand der Zelle weich aus.
        q = np.clip(np.arange(192) / 5, 0, 1); q = np.minimum(q, q[::-1])
        c[..., 3] *= q[None] * (np.clip(np.arange(192) / 5, 0, 1)[:, None])
        zellen.append(c)
    return zellen

def kostuem(teile, name, kopf, rumpf, spiegeln, aermel, versatz):
    koepfe, ruempfe = ansichten('kopf', name, kopf, versatz), ansichten('rumpf', name, rumpf)
    if spiegeln: ruempfe[2] = ruempfe[2][:, ::-1]
    glieder = list(teile[3])
    # Aermel aus dem Stoff des gemalten Aermels; am Rumpf faellt er weg, weil sich die Arme bewegen.
    links = np.nonzero(ruempfe[4][76:90, :, 3].min(0) > 250)[0][0] + 1
    stoff = np.pad(ruempfe[4][76:90, links:links + 14, :3], ((41, 41), (41, 41), (0, 0)), 'symmetric')
    glieder[1] = rolle(np.full((96, 96, 3), farbe(aermel)) if aermel else stoff, 17)
    for i in (0, 1, 3, 4):   # Saum mittig unter den Hals
        saum = np.nonzero(ruempfe[i][150:175, :, 3].max(0) > 128)[0]
        ruempfe[i] = np.roll(ruempfe[i], 97 - round((saum[0] + saum[-1]) / 2), axis=1)
    yy, xx = np.mgrid[0:192, 0:192]
    for i in (0, 1, 3, 4):
        weit = np.interp(yy, [56, 77, 114, 184], [30, 36, 42, 64])
        ruempfe[i][..., 3] *= np.clip(weit - abs(xx - 97), 0, 1)
    return koepfe, ruempfe, teile[2], glieder

if __name__ == '__main__':
    if 'vorlage' in sys.argv: vorlage(); sys.exit()
    os.makedirs(Z, exist_ok=True)
    werkzeug()
    teile = zerlegen()
    paletten = re.findall(r'^\t\{("cloak".*)\},$', open('scripts/anim/woodling_rig.gd', encoding='utf8').read(), re.M)
    for i, z in enumerate(paletten):
        p = dict(re.findall(r'"(\w+)": Color\("(\w+)"\)', z))
        # Die erste Kleidung ist der Waldling, wie er gemalt wurde.
        blatt(teile if i == 0 else faerben(teile, p), str(i))
    for i, k in enumerate(KOSTUEME): blatt(kostuem(teile, *k), str(len(paletten) + i))
    print(len(paletten), 'Farben,', len(KOSTUEME), 'Kostueme')
