"""Turns cut-out pictures into building versions and tree sorts for the game.
Run: python tools/varianten.py <folder with cut-outs>
House: 384 x 384, same margins as the other houses, plus a calculated night
picture. Tree: 384 x 448, the other seasons are recoloured from the summer one."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as N

src = sys.argv[1]
HOUSES = {"Haus_2": "Var_Haus_c_1", "Haus_3": "Var_Haus_d_1", "Haus_4": "Var_Haus_e_1",
    "Angler_2": "Var_Angler_b_1", "Angler_3": "Var_Angler_c_1",
    "Forsthaus_2": "Var_Forsthaus_b_1", "Forsthaus_3": "Var_Forsthaus_c_1",
    "Baeckerei_2": "Var_Baeckerei_b_1", "Baeckerei_3": "Var_Baeckerei_c_1",
    "Saegewerk_2": "Var_Saegewerk_b_1", "Saegewerk_3": "Var_Saegewerk_c_1"}
# Dark windows that shall be lit at night: centre and half size, 0..1 of the cut-out.
WINDOWS = {
    "Angler_2": [(0.5, 0.22, 0.04, 0.06), (0.71, 0.25, 0.035, 0.06), (0.55, 0.44, 0.04, 0.06), (0.34, 0.43, 0.02, 0.03)],
    "Angler_3": [(0.5, 0.22, 0.04, 0.06), (0.71, 0.25, 0.035, 0.06), (0.55, 0.44, 0.04, 0.06), (0.34, 0.43, 0.02, 0.03)],
    "Baeckerei_2": [(0.32, 0.62, 0.06, 0.08), (0.52, 0.29, 0.035, 0.06), (0.72, 0.27, 0.035, 0.06), (0.7, 0.55, 0.16, 0.08)],
    "Baeckerei_3": [(0.32, 0.57, 0.06, 0.07), (0.51, 0.3, 0.035, 0.06), (0.71, 0.3, 0.035, 0.06), (0.7, 0.55, 0.16, 0.08)],
    "Forsthaus_2": [(0.5, 0.2, 0.04, 0.06), (0.72, 0.24, 0.035, 0.06), (0.51, 0.44, 0.04, 0.06), (0.3, 0.42, 0.02, 0.03), (0.09, 0.45, 0.025, 0.04)],
    "Forsthaus_3": [(0.5, 0.23, 0.04, 0.06), (0.72, 0.26, 0.035, 0.06), (0.57, 0.47, 0.04, 0.06), (0.27, 0.44, 0.02, 0.03), (0.09, 0.47, 0.025, 0.04), (0.23, 0.14, 0.025, 0.04)],
    "Haus_2": [(0.67, 0.22, 0.05, 0.07), (0.36, 0.51, 0.04, 0.05), (0.76, 0.54, 0.04, 0.07), (0.73, 0.46, 0.02, 0.03)],
    "Haus_3": [(0.36, 0.36, 0.05, 0.06), (0.71, 0.4, 0.04, 0.06), (0.66, 0.59, 0.05, 0.07)],
    "Haus_4": [(0.33, 0.32, 0.04, 0.06), (0.69, 0.32, 0.04, 0.06), (0.24, 0.55, 0.04, 0.07), (0.46, 0.58, 0.045, 0.07), (0.65, 0.56, 0.045, 0.07), (0.75, 0.52, 0.045, 0.07), (0.355, 0.54, 0.03, 0.04)],
    "Saegewerk_2": [(0.5, 0.23, 0.04, 0.06), (0.72, 0.26, 0.035, 0.06), (0.48, 0.43, 0.03, 0.05), (0.58, 0.44, 0.04, 0.06), (0.28, 0.38, 0.02, 0.03), (0.23, 0.15, 0.025, 0.04)],
    "Saegewerk_3": [(0.5, 0.23, 0.04, 0.06), (0.72, 0.26, 0.035, 0.06), (0.48, 0.43, 0.03, 0.05), (0.58, 0.44, 0.04, 0.06), (0.28, 0.38, 0.02, 0.03), (0.23, 0.15, 0.025, 0.04)],
}
TREES = {"birke": "Baum_birke_1", "tanne": "Baum_tanne_1", "apfel": "Baum_apfel_1"}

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
    out.save("assets/painted/haus/%s.png" % target)
    data = np.array(out).astype(float); rgb = data[..., :3] / 255
    hue, sat, val = hsv(rgb)
    warm = ((hue > 28) & (hue < 58) & (sat > .45) & (val > .88)).astype(float)
    warm = np.clip(N.gaussian_filter(N.binary_opening(warm, np.ones((2, 2))).astype(float), 1.2) * 1.4, 0, 1)
    night = rgb * np.array([.72, .78, .95])
    # Straw and sunny grass are warm too: only glass counts, listed by hand.
    glow = np.zeros_like(warm); yy, xx = np.mgrid[0:384, 0:384]
    for cx, cy, rx, ry in WINDOWS.get(target, []):
        x = (384 - pic.width) // 2 + cx * pic.width; y = 346 - pic.height + cy * pic.height
        glow = np.maximum(glow, np.clip(1.6 - np.hypot((xx - x) / (rx * pic.width), (yy - y) / (ry * pic.height)), 0, 1))
    # Window bars and flowers in front stay dark.
    pane = np.maximum(warm, np.clip((.62 - val) * 4, 0, 1)) * glow
    lit = np.array([1.0, .80, .38]) * (.82 + .25 * val[..., None])
    night = night * (1 - pane[..., None]) + lit * pane[..., None]
    halo = N.gaussian_filter(pane, 7)[..., None] * np.array([.5, .32, .1])
    save(night + halo, data[..., 3], "assets/painted/haus/nacht/%s.png" % target)

for target, name in TREES.items():
    if not os.path.exists(os.path.join(src, name + ".png")): continue
    out, pic = place(name, (384, 448), 372, 427, 434)
    data = np.array(out).astype(float); rgb = data[..., :3] / 255; alpha = data[..., 3]
    hue, sat, val = hsv(rgb)
    rows = np.where(alpha.max(1) > 40)[0]; height = (np.arange(448) - rows[0]) / (rows[-1] - rows[0])
    leaf = N.gaussian_filter((((hue > 45) & (hue < 170) & (sat > .18)) * 1.0), .8)[..., None]
    crown = leaf * np.clip((.80 - height) * 12, 0, 1)[:, None, None]
    grey = rgb.mean(2, keepdims=True)
    # Apples hang only in summer and autumn: blossom in spring, snow in winter.
    apple = (((hue < 40) | (hue > 335)) & (sat > .55) & (val > .25) & (height < .49)[:, None]) * 1.0 if target == "apfel" else np.zeros_like(val)
    apple = N.gaussian_filter(N.binary_dilation(apple > 0, iterations=2) * 1.0, .7)[..., None]
    def tinted(color, part): return rgb * (1 - part) + np.clip(grey * 1.55 * np.array(color), 0, 1) * part
    if target == "tanne": spring, autumn = tinted([.92, 1.25, .55], leaf * .35), tinted([.85, 1.0, .5], leaf * .3)
    else:
        part = np.maximum(crown * .85, apple); spring = rgb * (1 - part) + np.array([1.0, .86, .92]) * (.5 + .6 * grey) * part if target == "apfel" else tinted([.95, 1.3, .5], crown * .6)
        autumn = tinted([1.45, 1.1, .25] if target == "birke" else [1.5, .78, .25], crown * .9)
    # Snow lies on everything that faces up (brighter than what is below it).
    up = np.clip((N.gaussian_filter(val, 1) - N.shift(N.gaussian_filter(val, 1), (-5, 0), order=1)) * 5 + .45, 0, 1)
    snow = np.clip(np.maximum(leaf[..., 0] * (.35 + .65 * up), apple[..., 0] * .9), 0, 1)[..., None]
    white = np.array([.90, .95, 1.0]) * (.55 + .5 * np.clip(val * 1.25, 0, 1))[..., None]
    winter = (rgb * .75 + grey * .25) * (1 - snow) + white * snow
    for season, pixels in [("fruehling", spring), ("sommer", rgb), ("herbst", autumn), ("winter", winter)]:
        save(pixels, alpha, "assets/painted/baum/%s_%s.png" % (target, season))
