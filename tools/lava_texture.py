# Makes the lava sea's picture (tools/studio/build_lava.luau; uploaded as image 81966121622783, 2026-10-14).
# Brice picked Creator Store decal 17893658813 (image 17893658794): dark rock with glowing cracks. Its edges didn't
# match (straight lines where it repeats) and it looked uniform ("twist and turn them randomly 45 degrees 90 180"), so:
# N x N pieces of it, each a random crop turned 0-315 degrees in 45s and maybe flipped, blended into each other along
# wavy edges (soft-edge weights times smooth random blobs, sharpened), wrapping around so the picture repeats with no
# lines; then each colour scaled back to the original's average (the glow). Plain Pillow, no numpy.
# Run: python tools/lava_texture.py <out folder>   -> lava_src.png, LavaSea.png (1024 x 1024), lava_tiled.png (3 x 3)
import io, json, random, sys, urllib.request
from PIL import Image, ImageMath, ImageStat

OUT = (sys.argv[1] if len(sys.argv) > 1 else ".").rstrip("/\\") + "/"
SOURCE_IMAGE = 17893658794
W = 1024  # output size
N = 3  # pieces a side
K = 120  # blend width (px)
P = 6  # how sharp the change from one piece to the next is (weights to this power)
SEED = 7

url = f"https://thumbnails.roblox.com/v1/assets?assetIds={SOURCE_IMAGE}&returnPolicy=PlaceHolder&size=700x700&format=Png"
info = json.load(urllib.request.urlopen(url))["data"][0]
SRC = Image.open(io.BytesIO(urllib.request.urlopen(info["imageUrl"]).read())).convert("RGB")  # 700 x 700
SRC.save(OUT + "lava_src.png")
SW = SRC.size[0]
S = W / N
C = int(S + K) + 2  # piece size
rng = random.Random(SEED)


def piece(i: int) -> Image.Image:
    angle = [0, 90, 180, 270, 45, 135, 225, 315][i % 8]
    img = SRC.transpose(Image.FLIP_LEFT_RIGHT) if rng.random() < 0.5 else SRC
    if angle % 90 == 0:
        img = img.rotate(angle)
        x, y = rng.randint(0, SW - C), rng.randint(0, SW - C)
        return img.crop((x, y, x + C, y + C))
    turned = img.rotate(angle, resample=Image.BICUBIC)
    inner = int(SW / 2**0.5) - 4  # the square fully inside the turned picture
    o = (SW - inner) // 2
    side = min(inner, C)
    x, y = o + rng.randint(0, inner - side), o + rng.randint(0, inner - side)
    return turned.crop((x, y, x + side, y + side)).resize((C, C), Image.BICUBIC)


edge = Image.new("L", (C, C))  # 255 inside, falling to ~0 over K at every side
edge.putdata([255 if (d := min(u, v, C - 1 - u, C - 1 - v)) >= K else int(255 * (d + 1) / (K + 1))
              for v in range(C) for u in range(C)])
edgeF = edge.convert("F")

order = list(range(N * N))
rng.shuffle(order)
acc = [Image.new("F", (W, W), 0.0) for _ in range(3)]
wsum = Image.new("F", (W, W), 1e-9)
for k, cell in enumerate(order):
    i, j = cell % N, cell // N
    chans = [c.convert("F") for c in piece(k).split()]
    blobs = Image.new("L", (6, 6))
    blobs.putdata([rng.randint(90, 255) for _ in range(36)])
    blobs = blobs.resize((C, C), Image.BICUBIC).convert("F")
    wf = ImageMath.lambda_eval(lambda a: ((a["e"] / 255.0) * (a["b"] / 255.0)) ** P, e=edgeF, b=blobs)
    x0, y0 = round(i * S - K / 2), round(j * S - K / 2)
    layer = [Image.new("F", (W, W), 0.0) for _ in range(3)]
    wl = Image.new("F", (W, W), 0.0)
    for dx in (-W, 0, W):  # (wrapping around: the picture repeats seamlessly)
        for dy in (-W, 0, W):
            for c in range(3):
                layer[c].paste(chans[c], (x0 + dx, y0 + dy))
            wl.paste(wf, (x0 + dx, y0 + dy))
    for c in range(3):
        acc[c] = ImageMath.lambda_eval(lambda a: a["acc"] + a["v"] * a["w"], acc=acc[c], v=layer[c], w=wl)
    wsum = ImageMath.lambda_eval(lambda a: a["s"] + a["w"], s=wsum, w=wl)
img = Image.merge("RGB", [ImageMath.lambda_eval(lambda a: a["acc"] / a["s"], acc=acc[c], s=wsum).convert("L")
                          for c in range(3)])
m0, m1 = ImageStat.Stat(SRC).mean, ImageStat.Stat(img).mean
img = Image.merge("RGB", [ch.point(lambda v, g=m0[c] / m1[c]: min(255, int(v * g))) for c, ch in enumerate(img.split())])
img.save(OUT + "LavaSea.png")
tiled = Image.new("RGB", (W * 3, W * 3))
for i in range(3):
    for j in range(3):
        tiled.paste(img, (i * W, j * W))
tiled.resize((1000, 1000), Image.LANCZOS).save(OUT + "lava_tiled.png")
print("ok", img.size)
