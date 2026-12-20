"""Turns cut-out pictures into building versions and tree sorts for the game.
Run: python tools/varianten.py <folder with cut-outs>
House: 384 x 384, same margins as the other houses, plus a calculated night
picture. Tree: 384 x 448, the other seasons are recoloured from the summer one."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as N

src = sys.argv[1]
# Every cut-out Hell_<building>_1.png becomes <building>.png; two came from the test round.
HOUSES = {f[5:-6]: f[:-4] for f in sorted(os.listdir(src)) if f.startswith("Hell_") and "probe" not in f}
HOUSES.update({"Haus": "Hell_probe_d_1", "Haus_2": "Hell_probe_f_1"})
# Landmarks of the large projects and their building site (bildplan.tsv, section 27).
HOUSES.update({"Dorfbrunnen": "Projekt_brunnen_1", "Markthalle": "Projekt_markthalle_1", "Handelstor": "Projekt_torbogen_1",
               "Uhrturm": "Projekt_uhrturm_1", "Denkmal": "Projekt_denkmal_1", "Baustelle": "Projekt_baustelle_3"})
# Village centres (section 28). The linden changes its leaves with the seasons.
HOUSES.update({"Dorflinde": "Mitte_linde_2", "Dorflinde_fruehling": "Mitte_linde_2", "Dorflinde_herbst": "Mitte_linde_2",
               "MitteHafen": "Mitte_hafen_1", "MitteBerg": "Mitte_berg_1", "MitteObst": "Mitte_obst_1",
               "MitteMarkt": "Mitte_markt_1", "MitteMoor": "Mitte_moor_1", "MitteAlm": "Mitte_alm_1"})
LEAVES = {"Dorflinde_fruehling": [.95, 1.3, .55], "Dorflinde_herbst": [1.6, .95, .22]}
LANTERNS = [(90, 187, 8, 10, 1), (98, 163, 8, 9, 1), (116, 175, 10, 12, 1), (139, 183, 7, 9, 1), (136, 201, 5, 7, 1), (156, 146, 9, 11, 1), (215, 139, 5, 6, 1), (237, 183, 9, 10, 1),
            (261, 186, 8, 10, 1), (270, 170, 8, 9, 1), (283, 148, 7, 8, 1), (175, 220, 7, 12, 1), (209, 226, 8, 12, 1)]
# What shines at night, in pixels of the finished picture: centre x, y, half sizes;
# a fifth number marks fires and open shops, which keep their own colours.
WINDOWS = {
    "Akademie": [(158, 119, 6, 10), (192, 117, 7, 10), (225, 120, 6, 10), (164, 185, 7, 18), (194, 195, 6, 21), (214, 190, 8, 24)],
    "Angler": [(190, 125, 10, 13), (255, 130, 9, 12), (182, 182, 7, 10), (209, 187, 10, 16)],
    "Angler_2": [(192, 125, 10, 13), (254, 135, 9, 13), (183, 187, 7, 10), (210, 187, 10, 16)],
    "Angler_3": [(191, 128, 10, 12), (258, 131, 8, 13), (182, 192, 7, 11), (208, 192, 10, 16)],
    "Baeckerei": [(196, 133, 10, 13), (258, 130, 8, 12), (257, 210, 38, 16, 1), (140, 220, 16, 14, 1)],
    "Baeckerei_2": [(194, 140, 10, 14), (257, 137, 8, 13), (240, 212, 41, 17, 1), (134, 223, 18, 16, 1)],
    "Baeckerei_3": [(194, 140, 10, 13), (254, 137, 9, 13), (250, 212, 41, 17, 1), (137, 220, 16, 14, 1)],
    "Bergwerk": [(195, 117, 7, 10), (210, 205, 6, 13)],
    "Bibliothek": [(194, 113, 10, 14), (267, 113, 7, 13), (184, 203, 16, 31, 1), (222, 199, 16, 31, 1), (109, 199, 9, 26, 1), (266, 199, 10, 26, 1)],
    "Forsthaus": [(194, 141, 10, 14), (258, 147, 8, 13), (215, 213, 10, 12), (66, 213, 6, 9)],
    "Forsthaus_2": [(190, 141, 10, 14), (255, 145, 8, 13), (216, 213, 10, 12), (65, 209, 6, 9)],
    "Forsthaus_3": [(252, 140, 12, 18), (210, 215, 10, 14)],
    "Gasthaus": [(190, 128, 11, 14), (256, 133, 9, 14), (216, 203, 20, 17), (287, 195, 8, 16), (258, 203, 9, 14)],
    "Glashuette": [(67, 205, 6, 9), (184, 203, 6, 8), (287, 199, 7, 11), (204, 163, 38, 28, 1)],
    "Goldschmiede": [(140, 197, 26, 29, 1), (237, 195, 26, 29, 1), (140, 73, 8, 9)],
    "Haus": [(252, 132, 10, 17), (110, 203, 9, 16), (185, 219, 9, 16), (238, 217, 11, 18), (270, 207, 10, 18)],
    "HausAngler": [(190, 127, 10, 12), (257, 135, 9, 14), (182, 195, 6, 10), (210, 193, 10, 16)],
    "HausBaecker": [(138, 203, 22, 21, 1), (217, 207, 12, 13)],
    "HausBau": [(142, 140, 10, 13), (258, 132, 9, 12), (195, 192, 12, 12), (257, 190, 8, 17), (132, 179, 6, 8)],
    "HausBerg": [(262, 112, 7, 13), (215, 197, 10, 17), (262, 190, 9, 17), (112, 167, 7, 10)],
    "HausGarten": [(192, 132, 10, 12), (254, 140, 8, 12)],
    "HausGelehrt": [(192, 87, 12, 14), (234, 177, 10, 16), (144, 167, 6, 9), (207, 177, 6, 9)],
    "HausHandel": [(194, 130, 10, 13), (246, 130, 8, 12), (227, 210, 38, 18, 1), (144, 210, 28, 16, 1)],
    "HausHirte": [(196, 150, 9, 12), (258, 157, 9, 12), (217, 223, 13, 13), (257, 220, 10, 18)],
    "HausHolz": [(192, 133, 10, 13), (260, 147, 8, 14), (214, 213, 10, 12)],
    "HausImker": [(190, 141, 12, 11), (216, 205, 14, 14), (260, 192, 5, 7)],
    "HausKasse": [(194, 125, 12, 14), (260, 130, 8, 14), (212, 195, 10, 17), (262, 195, 10, 17), (64, 197, 6, 9), (186, 195, 5, 8), (184, 250, 6, 9)],
    "HausKraeuter": [(194, 130, 8, 13), (252, 137, 9, 16), (210, 210, 13, 13), (255, 203, 8, 14)],
    "HausSchmied": [(134, 183, 13, 12), (188, 195, 14, 12), (257, 139, 9, 11), (184, 250, 13, 13), (260, 197, 9, 12), (278, 220, 6, 9)],
    "HausStein": [(168, 203, 10, 13), (208, 197, 10, 14), (258, 139, 7, 13), (259, 197, 10, 18), (67, 199, 6, 9), (184, 250, 7, 10)],
    "Haus_2": [(247, 100, 14, 21), (115, 187, 13, 20), (250, 197, 14, 21)],
    "Haus_3": [(150, 147, 13, 14), (246, 150, 11, 16), (246, 227, 10, 20), (152, 219, 9, 7)],
    "Haus_4": [(246, 133, 11, 14), (144, 218, 10, 12), (270, 210, 9, 14)],
    "Imkerei": [(194, 139, 9, 14), (258, 148, 8, 12), (216, 213, 9, 14)],
    "Kaeserei": [(195, 147, 7, 12), (258, 163, 8, 10), (217, 218, 9, 10), (287, 215, 9, 13), (186, 215, 5, 8)],
    "Kochhaus": [(194, 139, 10, 14), (257, 140, 9, 13), (210, 207, 10, 12), (260, 203, 10, 16)],
    "Koehlerei": [(157, 247, 20, 12, 1), (244, 177, 6, 8), (304, 220, 6, 9)],
    "Kontor": [(136, 145, 16, 12), (260, 140, 9, 14), (207, 195, 10, 16), (257, 190, 10, 16), (279, 223, 6, 8)],
    "Lager": [(126, 157, 8, 14), (202, 152, 10, 13), (236, 153, 9, 13)],
    "Lehmgrube": [(194, 130, 10, 13)],
    "Mosterei": [(186, 121, 10, 15), (288, 112, 6, 13), (196, 190, 10, 15), (260, 191, 8, 15), (287, 179, 6, 14)],
    "Muehle": [(147, 143, 9, 14), (240, 147, 9, 14), (227, 193, 10, 16)],
    "Raeucherei": [(195, 125, 10, 14), (255, 147, 8, 13), (255, 203, 10, 13), (68, 200, 6, 9), (129, 152, 6, 7)],
    "Rathaus": [(194, 135, 10, 16), (260, 145, 8, 13), (262, 207, 9, 17), (187, 200, 7, 11)],
    "Saegewerk": [(194, 140, 10, 14), (257, 145, 9, 14), (188, 202, 6, 8), (212, 203, 10, 16), (110, 120, 7, 10)],
    "Saegewerk_2": [(194, 141, 10, 14), (255, 145, 9, 14), (187, 203, 6, 8), (214, 205, 10, 16), (110, 122, 7, 10)],
    "Saegewerk_3": [(192, 141, 10, 14), (256, 150, 8, 13), (190, 205, 6, 8), (214, 208, 10, 14), (110, 125, 7, 10)],
    "Sandgrube": [(194, 157, 10, 16), (256, 159, 8, 13), (212, 223, 10, 16), (258, 211, 10, 12), (185, 217, 5, 7)],
    "Schmelze": [(144, 213, 17, 18, 1), (237, 215, 17, 17, 1), (185, 175, 8, 16), (288, 193, 9, 14)],
    "Schmiede": [(195, 139, 10, 14), (264, 145, 8, 13), (187, 209, 6, 8), (287, 201, 10, 14), (144, 233, 22, 29, 1)],
    "Schule": [(128, 187, 13, 16), (262, 132, 7, 16), (169, 192, 8, 14), (210, 187, 10, 17), (264, 188, 10, 18)],
    "Steinbruch": [(116, 193, 6, 9)],
    "Toepferei": [(194, 125, 11, 12), (257, 137, 7, 14), (114, 183, 6, 10), (264, 255, 14, 12, 1), (220, 277, 14, 12, 1)],
    "Universitaet": [(118, 120, 7, 17), (266, 123, 6, 16), (112, 197, 8, 21, 1), (224, 210, 12, 21, 1), (266, 193, 8, 20), (169, 195, 6, 9), (246, 193, 6, 9)],
    "Uhrturm": [(173, 163, 20, 22, 1), (222, 160, 10, 21, 1), (175, 229, 8, 12)],
    "Markthalle": [(165, 258, 72, 24, 1), (262, 262, 46, 20, 1), (272, 181, 7, 11)],
    "Handelstor": [(112, 190, 7, 10), (257, 197, 8, 12), (92, 178, 5, 8)],
    "MitteHafen": [(190, 68, 34, 20, 1)],
    "MitteBerg": [(100, 240, 9, 12, 1), (186, 254, 9, 12, 1), (168, 85, 10, 13, 1), (200, 104, 8, 13, 1), (221, 108, 12, 24, 1), (238, 124, 14, 24, 1),
                  (154, 132, 12, 20, 1), (232, 190, 8, 11, 1), (266, 220, 14, 28, 1), (184, 277, 7, 11, 1)],
    "MitteMarkt": [(191, 205, 46, 34, 1), (110, 200, 20, 26, 1), (270, 200, 24, 28, 1)],
    "MitteMoor": [(190, 157, 8, 13), (131, 187, 6, 10), (130, 232, 7, 11, 1), (261, 156, 9, 12, 1), (190, 60, 130, 62, 1), (190, 116, 115, 16, 1), (265, 225, 26, 24, 1)],
    "MitteAlm": [(178, 165, 30, 30, 1)],
    "Denkmal": [(105, 224, 8, 13), (258, 252, 10, 15), (277, 226, 8, 12)],
    "Weberei": [(112, 140, 7, 11), (195, 140, 10, 13), (257, 145, 9, 10), (256, 205, 9, 10), (297, 203, 8, 10), (137, 195, 6, 8)],
}
TREES = {"birke": "Baum_birke_1", "tanne": "Baum_tanne_1", "apfel": "Baum_apfel_1", "kirsche": "Baum_kirsche_2", "pflaume": "Baum_pflaume_2"}

def hsv(rgb):
    top, low = rgb.max(2), rgb.min(2)
    span = np.maximum(top - low, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.where(top == r, ((g - b) / span) % 6, np.where(top == g, (b - r) / span + 2, (r - g) / span + 4)) * 60
    return hue, np.where(top > 0, span / np.maximum(top, 1e-6), 0), top

def place(name, size, width, height, bottom):
    pic = Image.open(os.path.join(src, name + ".png")).convert("RGBA")
    k = min(width / pic.width, height / pic.height)
    pic = pic.resize((round(pic.width * k), round(pic.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", size)
    out.paste(pic, ((size[0] - pic.width) // 2, bottom - pic.height))
    return out, pic

def save(rgb, alpha, path):
    data = np.dstack([np.clip(rgb, 0, 1) * 255, alpha]).round().astype("uint8")
    data[data[..., 3] == 0] = 0
    Image.fromarray(data).save(path)

for target, name in HOUSES.items():
    if not os.path.exists(os.path.join(src, name + ".png")): continue
    out, pic = place(name, (384, 384), 305, 340, 346)
    data = np.array(out).astype(float); rgb = data[..., :3] / 255
    if target in LEAVES:
        hue, sat, _ = hsv(rgb)
        leaf = N.gaussian_filter((((hue > 60) & (hue < 160) & (sat > .3)) * 1.0), .8) * np.clip((.62 - np.arange(384) / 384) * 14, 0, 1)[:, None]
        rgb = rgb * (1 - leaf[..., None]) + np.clip(rgb.mean(2, keepdims=True) * 1.5 * np.array(LEAVES[target]), 0, 1) * leaf[..., None]
    # Houses are drawn darker in the game, trees are not.
    if target.startswith("Dorflinde") or target == "MitteObst": rgb = np.clip(rgb * 1.28, 0, 1)
    save(rgb, data[..., 3], "assets/painted/haus/%s.png" % target)
    val = rgb.max(2)
    night = rgb * np.array([.72, .78, .95])
    yy, xx = np.mgrid[0:384, 0:384]
    glow = np.zeros_like(val)
    if target.startswith("Dorflinde"): WINDOWS[target] = LANTERNS
    for x, y, rx, ry, *fire in WINDOWS.get(target, []):
        spot = np.clip((1.12 - np.hypot((xx - x) / rx, (yy - y) / ry)) * 5, 0, 1)
        if fire:
            color = rgb * np.array([1.08, .98, .80]); pane = spot
        else:
            # Panes are either clearly darker or clearly brighter than their frame.
            middle = np.median(val[spot > .5])
            pane = np.clip(((.40 - val) if middle < .45 else (val - middle + .12)) * 7, 0, 1) * spot
            color = np.array([1.0, .80, .40]) * (.86 + .14 * val[..., None])
        night = night * (1 - pane[..., None]) + color * pane[..., None]
        glow = np.maximum(glow, pane)
    halo = N.gaussian_filter(glow, 6)[..., None] * np.array([.45, .28, .08])
    save(night + halo, data[..., 3], "assets/painted/haus/nacht/%s.png" % target)

def without(rgb, mask, solid):
    """Covers every masked spot with a nearby piece of leaves that fits its rim best."""
    out = rgb.copy(); labels, count = N.label(mask)
    # Large clusters in tiles, so that a fruitless piece of that size exists.
    yy, xx = np.mgrid[0:mask.shape[0], 0:mask.shape[1]]
    labels = np.unique(np.where(mask, labels * 10000 + yy // 16 * 100 + xx // 16, 0), return_inverse=True)[1].reshape(mask.shape)
    free = solid & ~mask
    for i, (rows, cols) in enumerate(N.find_objects(labels)):
        y0, y1, x0, x1 = max(rows.start - 2, 0), rows.stop + 2, max(cols.start - 2, 0), cols.stop + 2
        spot = labels[y0:y1, x0:x1] == i + 1
        rim = N.binary_dilation(spot, iterations=2) & free[y0:y1, x0:x1]
        best = None
        for dy in range(-72, 73, 4):
            for dx in range(-72, 73, 4):
                ya, xa = y0 + dy, x0 + dx
                if ya < 0 or xa < 0 or ya + spot.shape[0] > rgb.shape[0] or xa + spot.shape[1] > rgb.shape[1]: continue
                piece = rgb[ya:ya + spot.shape[0], xa:xa + spot.shape[1]]
                cost = (~free[ya:ya + spot.shape[0], xa:xa + spot.shape[1]])[spot].mean() * 40
                if rim.any(): cost += np.abs(piece - rgb[y0:y1, x0:x1])[rim].mean()
                if best is None or cost < best[0]: best = (cost, piece)
        soft = N.gaussian_filter(spot * 1.0, .6)[..., None]
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - soft) + best[1] * soft
    return out

for target, name in TREES.items():
    if not os.path.exists(os.path.join(src, name + ".png")): continue
    out, pic = place(name, (384, 448), 372, 427, 434)
    data = np.array(out).astype(float); rgb = data[..., :3] / 255; alpha = data[..., 3]
    hue, sat, val = hsv(rgb)
    rows = np.where(alpha.max(1) > 40)[0]; height = (np.arange(448) - rows[0]) / (rows[-1] - rows[0])
    leaf = N.gaussian_filter((((hue > 45) & (hue < 170) & (sat > .18)) * 1.0), .8)[..., None]
    crown = leaf * np.clip((.80 - height) * 12, 0, 1)[:, None, None]
    grey = rgb.mean(2, keepdims=True)
    # Fruit: the season pictures are bare (as after the harvest); unripe and ripe
    # fruit are layers of their own for the game.
    xx0 = np.arange(384)[None, :]
    fruity = target in ("apfel", "kirsche", "pflaume")
    if target == "pflaume": ripe = (hue > 195) & (hue < 345) & (sat > .10) & (height < .52)[:, None]
    # The cherry trunk is reddish too: only pure red or brightly lit orange is a cherry.
    elif target == "kirsche": ripe = ((hue < 12) | (hue > 335) | ((hue < 26) & (val > .62))) & (sat > .68) & (height < .60)[:, None]
    else: ripe = ((hue < 40) | (hue > 335)) & (sat > .55) & (height < .49)[:, None]
    if target == "kirsche": ripe = ripe & ~((np.abs(xx0 - 196) < 22) & (height > .42)[:, None])
    apple = ripe & (val > .12) & fruity
    apple = N.gaussian_filter(N.binary_dilation(N.binary_opening(apple, np.ones((2, 2))), iterations=1) * 1.0, .7)[..., None]
    full = rgb
    if fruity:
        save(full, alpha, "assets/painted/baum/%s_reif.png" % target)
        save(full * 1.3, alpha * apple[..., 0], "assets/painted/baum/%s_fruechte.png" % target)
        light = val[..., None] * (1.25 if target == "pflaume" else .95)
        save(light * np.array([.62, .86, .30]), alpha * apple[..., 0], "assets/painted/baum/%s_unreif.png" % target)
        rgb = without(rgb, N.binary_dilation(apple[..., 0] > .05, iterations=2), alpha > 200)
        # Second round for half hidden fruit in shade or bright sun.
        hue, sat, val = hsv(rgb); low = height < (.62 if target == "kirsche" else .56)
        rest = ((hue > 188) & (hue < 345) & (sat > .06)) if target == "pflaume" else ((hue < 21) | (hue > 325)) & (sat > .45)
        if target == "kirsche": rest &= (np.abs(xx0 - 192) > 60) | (height < .25)[:, None]  # not the reddish trunk
        rest = N.binary_dilation(N.binary_opening(rest & low[:, None] & (val > .1), np.ones((2, 2))), iterations=3)
        rgb = without(rgb, rest, alpha > 120)
        hue, sat, val = hsv(rgb); grey = rgb.mean(2, keepdims=True)
        leaf = N.gaussian_filter((((hue > 45) & (hue < 170) & (sat > .18)) * 1.0), .8)[..., None]
        crown = leaf * np.clip((.80 - height) * 12, 0, 1)[:, None, None]
        apple = apple * 0
    def tinted(color, part): return rgb * (1 - part) + np.clip(grey * 1.55 * np.array(color), 0, 1) * part
    if target == "tanne": spring, autumn = tinted([.92, 1.25, .55], leaf * .35), tinted([.85, 1.0, .5], leaf * .3)
    else:
        part = np.maximum(crown * .85, apple); spring = rgb * (1 - part) + np.array([1.0, .84, .91]) * np.clip(.62 + .75 * grey, 0, 1) * part if fruity else tinted([.95, 1.3, .5], crown * .6)
        autumn = tinted([1.45, 1.1, .25] if target == "birke" or fruity else [1.5, .78, .25], crown * .9)
    # Snow lies on everything that faces up (brighter than what is below it).
    up = np.clip((N.gaussian_filter(val, 1) - N.shift(N.gaussian_filter(val, 1), (-5, 0), order=1)) * 5 + .45, 0, 1)
    snow = np.clip(np.maximum(leaf[..., 0] * (.35 + .65 * up), apple[..., 0] * .9), 0, 1)[..., None]
    white = np.array([.90, .95, 1.0]) * (.55 + .5 * np.clip(val * 1.25, 0, 1))[..., None]
    winter = (rgb * .75 + grey * .25) * (1 - snow) + white * snow
    for season, pixels in [("fruehling", spring), ("sommer", rgb), ("herbst", autumn), ("winter", winter)]:
        save(pixels, alpha, "assets/painted/baum/%s_%s.png" % (target, season))
