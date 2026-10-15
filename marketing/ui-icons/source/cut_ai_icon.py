# Cuts an AI-made icon (one object on a plain flat light grey background, e.g. from Figma AI or ChatGPT) out of its
# background: a flood fill from the edges takes away the grey that touches them, then the result is cropped and
# padded to a 512 x 512 transparent PNG. Then outline_emoji.py gives it the thin dark outline, then upload it.
#   python cut_ai_icon.py <ai.png> <out.png> [tolerance]
# tolerance (default 14): how far from the background grey still counts as background. Raise it if grey shadow is
# left around the object; lower it if white parts of the object get eaten (14 kept the noob gift box whole).
# For a 2 x 2 sheet of four icons, crop each quarter first.
import sys
from PIL import Image, ImageDraw, ImageFilter

src, out = sys.argv[1], sys.argv[2]
thresh = int(sys.argv[3]) if len(sys.argv) > 3 else 14
KEY = (255, 0, 255)
im = Image.open(src).convert("RGB")
w, h = im.size
work = im.copy()
edges = [(x, 0) for x in range(0, w, 4)] + [(x, h - 1) for x in range(0, w, 4)] + \
        [(0, y) for y in range(0, h, 4)] + [(w - 1, y) for y in range(0, h, 4)]
for p in edges:
    c = work.getpixel(p)
    if c != KEY and max(c) - min(c) < 14 and sum(c) / 3 > 170:  # (a light grey: the background)
        ImageDraw.floodfill(work, p, KEY, thresh=thresh)
mask = Image.new("L", (w, h), 255)
px, mp = work.load(), mask.load()
for y in range(h):
    for x in range(w):
        if px[x, y] == KEY:
            mp[x, y] = 0
mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
rgba = im.convert("RGBA")
rgba.putalpha(mask)
rgba = rgba.crop(rgba.getbbox())
side = int(max(rgba.size) * 1.02)
square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
square.paste(rgba, ((side - rgba.width) // 2, (side - rgba.height) // 2), rgba)
square.resize((512, 512), Image.LANCZOS).save(out)
print("saved", out)
