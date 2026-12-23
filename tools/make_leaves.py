"""Paints assets/leaves.png: a spray of leaves (left half) and a fir branch (right half), with
clear surroundings. Drawn from a seeded generator, not from any photograph, so it carries no one
else's rights. The trees of the 3D view are built of cards that wear it (scripts/trees.gd)."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
S, UP = 256, 4                    # size of each half, and how much larger it is drawn before shrinking
rng = random.Random(1866)
N = S * UP


def leaf(d, x, y, a, long, wide, shade):
    """One pointed leaf from its stalk at x, y, growing at angle a."""
    pts = []
    for t, w in ((0, 0), (.25, .8), (.5, 1), (.78, .6), (1, 0), (.78, -.6), (.5, -1), (.25, -.8)):
        pts.append((x + math.cos(a) * long * t - math.sin(a) * wide * w, y + math.sin(a) * long * t + math.cos(a) * wide * w))
    g = int(255 * shade)
    d.polygon(pts, fill=(g, g, int(g * 0.94), 255))


def spray():
    im = Image.new("RGBA", (N, N), (150, 150, 140, 0))
    d = ImageDraw.Draw(im)
    for layer in range(3):                      # darker leaves behind, lighter in front
        for i in range(70):
            a = rng.uniform(0, 2 * math.pi)
            r = N * 0.40 * math.sqrt(rng.random())
            x, y = N / 2 + math.cos(a) * r, N / 2 + math.sin(a) * r
            leaf(d, x, y, a + rng.uniform(-1.1, 1.1), N * rng.uniform(.075, .12), N * rng.uniform(.018, .030),
                 min(1.0, 0.52 + 0.17 * layer + rng.uniform(-.08, .1)))
    return im


def branch():
    """A fir branch pointing up the picture: a stem with side twigs, all needles."""
    im = Image.new("RGBA", (N, N), (140, 150, 140, 0))
    d = ImageDraw.Draw(im)
    for i in range(26):
        t = i / 25
        y = N * (0.96 - 0.90 * t)
        for side in (-1, 1):
            reach = N * (0.44 * (1 - t) ** 0.7 + 0.03) * rng.uniform(.8, 1.05)
            a = -math.pi / 2 + side * 1.05
            for j in range(int(reach / (N * 0.010))):
                q = j * N * 0.010
                x0, y0 = N / 2 + math.cos(a) * q, y + math.sin(a) * q + q * q / N * 0.5
                g = int(255 * min(1.0, 0.55 + 0.45 * q / (N * .45) + rng.uniform(-.1, .1)))
                for s in (-1, 1):
                    b = a + s * rng.uniform(.5, .9)
                    ln = N * rng.uniform(.022, .034)
                    d.line([x0, y0, x0 + math.cos(b) * ln, y0 + math.sin(b) * ln], fill=(g, g, g, 255), width=5)
    return im


out = Image.new("RGBA", (S * 2, S))
out.paste(spray().resize((S, S), Image.LANCZOS), (0, 0))
out.paste(branch().resize((S, S), Image.LANCZOS), (S, 0))
out.save(os.path.join(HERE, "..", "assets", "leaves.png"))
