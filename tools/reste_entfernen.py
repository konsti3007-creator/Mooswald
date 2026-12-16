"""Removes pale rests of the old picture background from the house pictures.
Run: python tools/reste_entfernen.py assets/painted/haus [--probe sheet.png]
Day and night picture get the same mask. Needs numpy, scipy, pillow."""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as N

folder = sys.argv[1]
probe = sys.argv[3] if len(sys.argv) > 3 else None
SKIP = {"Glashuette", "HausGarten", "Akademie", "Weberei"}  # real glass or cloth in the same pale green
ABOVE = {"Angler": 240, "HausAngler": 240}  # the pond below this row is real
tiles = []
for path in sorted(glob.glob(folder + "/*.png")):
    name = os.path.basename(path)[:-4]
    im = np.array(Image.open(path).convert("RGBA")).astype(float)
    if im.shape[:2] != (384, 384): continue
    rgb, alpha = im[..., :3], im[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    pale = (alpha > 0) & (g > r + 5) & (g > b + 2) & (g - np.minimum(r, b) < 42) & (g > 125) & (g < 215)
    grey = rgb.mean(2)
    smooth = np.sqrt(np.maximum(0, N.uniform_filter(grey ** 2, 3) - N.uniform_filter(grey, 3) ** 2)) < 7
    core = N.binary_opening(pale & smooth, np.ones((3, 3)))
    labels, count = N.label(core)
    size = N.sum(core, labels, range(1, count + 1)) if count else []
    core = np.isin(labels, [i + 1 for i, s in enumerate(size) if s >= 30])
    mask = N.binary_dilation(core, iterations=3) & pale | core
    if name in SKIP: mask[:] = False
    if name in ABOVE: mask[ABOVE[name]:] = False
    out = np.where(mask, 0, alpha)
    # Loose crumbs left behind by the removal.
    labels, count = N.label(out > 40, np.ones((3, 3)))
    if count > 1 and mask.any():
        size = N.sum(out > 40, labels, range(1, count + 1))
        near = N.binary_dilation(mask, iterations=4)
        for i, s in enumerate(size):
            if s < 60 and near[labels == i + 1].any(): out[labels == i + 1] = 0
    print(name, int(mask.sum()))
    if probe:
        new = im.copy(); new[..., 3] = out
        back = Image.new("RGBA", (384, 384), (255, 0, 255, 255)); back.alpha_composite(Image.fromarray(new.astype("uint8")))
        tiles.append(back.convert("RGB").resize((190, 190)))
    elif mask.any():
        for target in [path, os.path.join(folder, "nacht", name + ".png")]:
            if not os.path.exists(target): continue
            pic = np.array(Image.open(target).convert("RGBA"))
            pic[..., 3] = np.minimum(pic[..., 3], out.astype("uint8"))
            pic[pic[..., 3] == 0] = 0
            Image.fromarray(pic).save(target)
if probe:
    sheet = Image.new("RGB", (1900, (len(tiles) + 9) // 10 * 190), (255, 0, 255))
    for i, t in enumerate(tiles): sheet.paste(t, (i % 10 * 190, i // 10 * 190))
    sheet.save(probe)
