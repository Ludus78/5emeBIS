"""5emeBIS's art for the « Brume » window: soft shapes drawn here, and the team's OFL fonts.

    uv run --with pillow python tools/5emebis-art.py [path/to/wowaddons/assets]

Writes 5emeBIS/media/ from scratch: each shape as a white 32-bit TGA padded to a power of two
(what the game loads; the window tints it), the fonts copied with their licenses from the
wowaddons assets, and 5emeBIS/Media.lua with each picture's size and the part of the canvas it fills.
"""
import math
import os
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "wowaddons", "assets")
OUT = os.path.join(HERE, "..", "media")
os.makedirs(OUT, exist_ok=True)
FONTS = ("Marcellus-Regular.ttf", "CrimsonText-Regular.ttf", "CrimsonText-Bold.ttf", "OFL-Marcellus.txt", "OFL-CrimsonText.txt")
missing = [f for f in FONTS if not os.path.exists(os.path.join(ASSETS, f))]
if missing:
    sys.exit("introuvable dans %s : %s" % (ASSETS, ", ".join(missing)))
for old in os.listdir(OUT):   # only what this script writes stays
    os.remove(os.path.join(OUT, old))


def pow2(n):
    p = 1
    while p < n:
        p *= 2
    return p


media = {}


def save(name, im, **extra):
    """Pads to a power of two, top left, and records the part used (u, v) and the size."""
    im = im.convert("RGBA")
    w, h = im.size
    canvas = Image.new("RGBA", (pow2(w), pow2(h)), (0, 0, 0, 0))
    canvas.paste(im, (0, 0))
    canvas.save(os.path.join(OUT, name + ".tga"))
    media[name] = dict(w=w, h=h, u=w / canvas.width, v=h / canvas.height, **extra)


S = 4  # shapes are drawn 4x and scaled down for smooth edges


def shape(w, h, draw_fn):
    big = Image.new("RGBA", (w * S, h * S), (255, 255, 255, 0))
    draw_fn(ImageDraw.Draw(big), w * S, h * S)
    return big.resize((w, h), Image.LANCZOS)


def alpha(w, h, fn):
    """White picture whose opacity is fn(x, y) in 0..1."""
    im = Image.new("RGBA", (w, h))
    im.putdata([(255, 255, 255, max(0, min(255, round(255 * fn(x, y))))) for y in range(h) for x in range(w)])
    return im


W = (255, 255, 255, 255)
# filets et ombres : opaque d'un côté, transparent de l'autre
save("fade-h", alpha(256, 4, lambda x, y: (1 - x / 255) ** 1.4))
save("fade-v", alpha(4, 64, lambda x, y: (y / 63) ** 1.6))
# brume : tache ronde très douce
save("mist", alpha(256, 256, lambda x, y: max(0.0, 1 - math.hypot(x - 127.5, y - 127.5) / 128) ** 2.2))
# lueur autour d'une case choisie : anneau flou, centre vide
glow = Image.new("RGBA", (64, 64), (255, 255, 255, 0))
ImageDraw.Draw(glow).rectangle((10, 10, 53, 53), outline=W, width=5)
glow = glow.filter(ImageFilter.GaussianBlur(4))
save("glow", glow, edge=10)
# losanges (blason, onglet actif), croix, flèche de liste, coche
save("diamond", shape(32, 32, lambda d, w, h: d.polygon([(w / 2, 2 * S), (w - 2 * S, h / 2), (w / 2, h - 2 * S), (2 * S, h / 2)], fill=W)))
save("diamond-edge", shape(32, 32, lambda d, w, h: d.polygon([(w / 2, 2 * S), (w - 2 * S, h / 2), (w / 2, h - 2 * S), (2 * S, h / 2)], outline=W, width=S)))
save("cross", shape(32, 32, lambda d, w, h: (d.line([(w * .2, h * .2), (w * .8, h * .8)], fill=W, width=int(w * .07)),
                                             d.line([(w * .8, h * .2), (w * .2, h * .8)], fill=W, width=int(w * .07)))))
save("arrow", shape(16, 16, lambda d, w, h: d.polygon([(w * .2, h * .36), (w * .8, h * .36), (w * .5, h * .7)], fill=W)))
save("check", shape(32, 32, lambda d, w, h: d.line([(w * .18, h * .52), (w * .42, h * .76), (w * .84, h * .26)], fill=W, width=int(w * .13), joint="curve")))
# pastille « mieux plus tard » : disque vert, flèche claire (en couleur, pas teintée)
def up(d, w, h):
    d.ellipse((S, S, w - S, h - S), fill=(47, 122, 60, 255), outline=(11, 11, 10, 255), width=2 * S)
    d.polygon([(w * .5, h * .22), (w * .76, h * .52), (w * .58, h * .52), (w * .58, h * .78), (w * .42, h * .78), (w * .42, h * .52), (w * .24, h * .52)], fill=(216, 255, 216, 255))
save("up", shape(32, 32, up))

# fonts and their licenses
for f in FONTS:
    shutil.copyfile(os.path.join(ASSETS, f), os.path.join(OUT, f))

lines = ["-- Généré par tools/5emebis-art.py : les images de media/ (taille, part du canevas utilisée). Ne pas modifier à la main.",
         "local _, ns = ...", "ns.MEDIA = {"]
for name, m in media.items():
    extra = "".join(",%s=%s" % (k, v) for k, v in m.items() if k not in ("w", "h", "u", "v"))
    lines.append('  ["%s"]={w=%d,h=%d,u=%.6f,v=%.6f%s},' % (name, m["w"], m["h"], m["u"], m["v"], extra))
lines.append("}")
with open(os.path.join(HERE, "..", "Media.lua"), "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(lines) + "\n")
print(len(media), "images ->", os.path.normpath(OUT))
