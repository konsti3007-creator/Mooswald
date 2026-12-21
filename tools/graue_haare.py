"""Macht aus den Koepfen der fuenf Waldlingkleider graue Koepfe fuer das Alter.

Aufruf: python tools/graue_haare.py  ->  assets/painted/waldling/<0-4>_alt.png
Haar sind braune bis orange Pixel unterhalb der Eichelkappe; Haut ist heller
und rosiger, Augen sind dunkler und bleiben.
"""
import numpy as np
from PIL import Image, ImageFilter

# Unterer Rand der Kappe je Ansicht: Hoehe in der Mitte und am Rand der Zelle.
RAND = [(112, 121), (112, 124), (108, 124), (134, 134), (140, 136)]

for n in range(5):
    pfad = f"assets/painted/waldling/{n}.png"
    bild = Image.open(pfad).convert("RGBA").crop((0, 0, 960, 192))
    a = np.asarray(bild).astype(float) / 255
    hsv = np.asarray(bild.convert("RGB").convert("HSV")).astype(float) / 255
    maske = np.zeros(a.shape[:2])
    for i, (mitte, rand) in enumerate(RAND):
        y, x = np.mgrid[0:192, 0:192]
        weit = np.clip(np.abs(x - 96) / 60, 0, 1) ** 2
        unten = y > mitte + (rand - mitte) * weit
        h, s, v = (hsv[:, i * 192:(i + 1) * 192, k] for k in range(3))
        haut = (v > 0.80) & (s < 0.62) & (h < 0.11)
        maske[:, i * 192:(i + 1) * 192] = unten & (h > 0.02) & (h < 0.14) & (s > 0.33) & (v > 0.16) & ~haut
    weich = Image.fromarray((maske * 255).astype("uint8")).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    m = (np.asarray(weich) / 255)[..., None]
    hell = np.clip(a[..., :3].max(axis=2) * 0.75 + 0.36, 0, 0.97)[..., None]
    grau = hell * np.array([0.95, 0.96, 1.0])
    a[..., :3] = a[..., :3] * (1 - m) + grau * m
    Image.fromarray((a * 255).round().astype("uint8")).save(pfad.replace(".png", "_alt.png"))
