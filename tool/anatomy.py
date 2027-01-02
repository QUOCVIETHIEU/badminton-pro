"""Build assets/athletes.bin and assets/skin with NumPy, ImageMagick and the
CC0 files in models/SOURCES.md.

python anatomy.py <shapes> <skins> <weights file>, from the project folder.
"""

from pathlib import Path
import sys
import json
import struct
import subprocess
import numpy as np
from collections import defaultdict

RACES = ["african", "asian", "caucasian"]
source = Path(sys.argv[1])
skins = Path(sys.argv[2])
weights = json.loads(Path(sys.argv[3]).read_text())["weights"]
faces = defaultdict(list)
seams = defaultdict(list)
v = []
vt = []
for line in (source / "base.obj").read_text().splitlines():
    a = line.split()
    if not a:
        continue
    if a[0] == "v":
        v.append([float(i) for i in a[1:]])
    if a[0] == "vt":
        vt.append([float(i) for i in a[1:3]])
    if a[0] == "g":
        g = a[1]
    if a[0] == "f":
        faces[g].append([int(i.split("/")[0]) - 1 for i in a[1:]])
        seams[g].append([int(i.split("/")[1]) - 1 for i in a[1:]])


def morph(name):
    m = np.zeros((len(v), 3))
    t = np.loadtxt(source / (name + ".target"))
    m[t[:, 0].astype(int)] = t[:, 1:]
    return m


def body(sex, muscle=None):
    """An athlete between the peoples of the world, fairly muscled."""
    if muscle is None:
        muscle = 0.62 if sex == "male" else 0.42
    m = np.array(v)
    for r in RACES:
        m = m + morph(f"{r}-{sex}-young") / 3
    return m + muscle * morph(
        f"universal-{sex}-young-maxmuscle-averageweight"
    )


def joint(name):
    return pts[np.unique(faces["joint-" + name])].mean(axis=0)


# Source: MakeHuman hm08, CC0. See models/SOURCES.md.
tri = np.array(
    [
        (face[0], face[i - 1], face[i])
        for face in faces["body"]
        for i in range(2, len(face))
    ]
)
# The same corners on the picture of the skin.
trim = np.array(
    [
        (face[0], face[i - 1], face[i])
        for face in seams["body"]
        for i in range(2, len(face))
    ]
)
vt = np.array(vt)


# The strip of skin below the print of a kit: 2048 by 1024, in which every
# piece of the source has its place. Only what a player shows is on it: the
# head, one arm and hand, and one leg, which the other side wears mirrored.
WIDE, TALL = 2048, 1024


def islands():
    """Which island of the picture each of its points is on."""
    parent = np.arange(len(vt))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for a, b, c in trim:
        parent[find(b)] = find(a)
        parent[find(c)] = find(a)
    return np.array([find(a) for a in range(len(vt))])


class Piece:
    """A rectangle of a source picture of [size] pixels, from [low] to [high]
    in its uv, laid at [x], [y] of the strip [scale] times as large, and
    [turned] on its side."""

    def __init__(self, low, high, size, x, y, scale=1.0, turned=False, rim=5):
        self.low = np.floor(np.array(low) * size - rim)
        self.high = np.ceil(np.array(high) * size + rim)
        self.size, self.x, self.y = size, x, y
        self.scale, self.turned = scale, turned
        wide, tall = (self.high - self.low) * scale
        self.wide, self.tall = (tall, wide) if turned else (wide, tall)
        assert x + self.wide <= WIDE and y + self.tall <= TALL, (x, y, wide, tall)

    def on(self, uv):
        """Where [uv] is on the strip, in widths of it below the kit."""
        a = (np.asarray(uv) * self.size - self.low) * self.scale
        b = (self.high - np.asarray(uv) * self.size) * self.scale
        q = np.column_stack([b[:, 1], b[:, 0]] if self.turned else [a[:, 0], b[:, 1]])
        return (q + [self.x, self.y]) / WIDE + [0, 1]

    def cut(self, image):
        """This piece of [image], as it lies on the strip."""
        wide, tall = int(round(self.wide)), int(round(self.tall))
        x, y = np.meshgrid(np.arange(wide) + 0.5, np.arange(tall) + 0.5)
        x, y = x / self.scale, y / self.scale
        if self.turned:
            u, w = self.high[0] - y, self.high[1] - x
        else:
            u, w = self.low[0] + x, self.high[1] - y
        return sample(image, u, self.size - w, self.scale)

    def put(self, strip, image):
        q = self.cut(image)
        x, y = int(self.x), int(self.y)
        strip[y : y + q.shape[0], x : x + q.shape[1]] = q


def sample(image, x, y, scale):
    """[image] at [x], [y] in pixels, over as many as one of them covers."""
    n = max(1, int(np.ceil(1 / scale)))
    total = 0
    for i in range(n):
        for j in range(n):
            px = x + ((i + 0.5) / n - 0.5) / scale - 0.5
            py = y + ((j + 0.5) / n - 0.5) / scale - 0.5
            px = np.clip(px, 0, image.shape[1] - 1.001)
            py = np.clip(py, 0, image.shape[0] - 1.001)
            a, b = px.astype(int), py.astype(int)
            s, t = (px - a)[..., None], (py - b)[..., None]
            total = total + (
                (image[b, a] * (1 - s) + image[b, a + 1] * s) * (1 - t)
                + (image[b + 1, a] * (1 - s) + image[b + 1, a + 1] * s) * t
            )
    return total / n / n


def picture(path):
    size = subprocess.check_output(["magick", "identify", "-format", "%w %h", str(path)])
    wide, tall = map(int, size.split())
    raw = subprocess.check_output(["magick", str(path), "-depth", "8", "RGBA:-"])
    return np.frombuffer(raw, np.uint8).reshape(tall, wide, 4) / 255.0


def write(path, image, *options):
    raw = np.round(np.clip(image, 0, 1) * 255).astype(np.uint8)
    kind = "RGBA" if raw.shape[2] == 4 else "RGB"
    size = f"{raw.shape[1]}x{raw.shape[0]}"
    subprocess.run(
        ["magick", "-size", size, "-depth", "8", f"{kind}:-", *options, path],
        input=raw.tobytes(),
        check=True,
    )


def unit(x):
    return x / np.linalg.norm(x)


def bones(arm):
    """The joints of a limb, and the frames of its two bones."""
    a, b, c = [
        joint("l-" + name)
        for name in (
            ["shoulder", "elbow", "hand"] if arm else ["upper-leg", "knee", "ankle"]
        )
    ]
    axis = unit(b - a)
    axis2 = unit(c - b)
    side = unit(np.cross(axis, axis2))

    def frame(origin, end):
        z = unit(end - origin)
        return np.column_stack(
            [side, np.cross(z, side), z / np.linalg.norm(end - origin)]
        )

    return a, b, c, side, axis2, frame(a, b), frame(b, c)


def shown(arm, detail):
    """Which points of the body belong to the limb as far as it shows."""
    a, b, _, _, _, first, second = bones(arm)
    local = (pts - a) @ first
    last = (pts - b) @ second
    keep = (local[:, 2] > 0.19) & (last[:, 2] < 0.91) & (pts[:, 0] > 0)
    if not arm:
        return keep & (pts[:, 1] < -0.55)
    keep &= (pts[:, 0] > (1.93 if sex == "male" else 1.68)) & (pts[:, 1] > 1.5)
    keep &= local[:, 2] > 0.235
    if detail:
        # The hand with it, in one piece.
        keep |= (last[:, 2] > 0.5) & (pts[:, 0] > 2.6)
    return keep


island = islands()


def piece_of(corners, *place, **more):
    used = vt[np.unique(corners)]
    return Piece(used.min(0), used.max(0), 2048, *place, **more)


def lay_out():
    """The pieces of skin, and which of them each corner of the body is on."""
    m = np.array(v)
    spot = np.zeros(len(vt), int)
    spot[trim] = tri
    at = m[spot]
    of = island[trim[:, 0]]
    middle = m[tri].mean(1)
    found = {}
    for name, test in {
        "head": lambda q: (q[:, 1] > 5.5) & (abs(q[:, 0]) < 1.5),
        "hand": lambda q: (q[:, 0] > 3) & (q[:, 1] > 0),
    }.items():
        best = [i for i in np.unique(of) if test(at[np.isin(np.arange(len(vt)), trim[of == i])]).all()]
        found[name] = max(best, key=lambda i: (of == i).sum())
    rest = [i for i in np.unique(of) if (of == i).sum() > 50]
    mouth = [i for i in rest if i != found["head"] and (abs(middle[of == i][:, 0]) < 0.6).all() and (middle[of == i][:, 1] > 5.5).all()]
    global pts, sex
    arm = leg = False
    for sex in ["male", "female"]:
        pts = body(sex, 1.0 if sex == "male" else 0.70)
        arm = arm | shown(True, True)[tri].all(1)
        leg = leg | shown(False, True)[tri].all(1)
    arm = arm & (of != found["hand"])
    # The foot of the neck is on the picture of the body.
    neck = (of != found["head"]) & (abs(middle[:, 0]) < 1.6) & (middle[:, 1] > 5.8)
    for i in mouth:
        neck &= of != i
    pieces = {
        "head": (of == found["head"], piece_of(trim[of == found["head"]], 4, 4, turned=True)),
        "hand": (of == found["hand"], piece_of(trim[of == found["hand"]], 1392, 4)),
        "arm": (arm, piece_of(trim[arm], 1802, 4, scale=0.71, turned=True)),
        "leg": (leg, piece_of(trim[leg], 1392, 404, scale=0.92)),
    }
    pieces["neck"] = (neck, piece_of(trim[neck], 1900, 730, scale=0.5, turned=True))
    for k, i in enumerate(mouth):
        pieces[f"mouth{k}"] = (of == i, piece_of(trim[of == i], 1940, 420 + 110 * k, scale=0.28))
    for name, (_, p) in pieces.items():
        print("piece", name, int(p.x), int(p.y), int(p.wide), int(p.tall))
    return pieces


PIECES = lay_out()
SHOWN = np.zeros(len(tri), bool)


def placed_on_strip(chosen):
    """For each corner of the [chosen] faces, its place on the strip."""
    SHOWN[chosen] = True
    at = np.zeros((len(chosen), 3, 2))
    done = np.zeros(len(chosen), bool)
    for which, piece in PIECES.values():
        mine = which[chosen] & ~done
        at[mine] = piece.on(vt[trim[chosen[mine]]].reshape(-1, 2)).reshape(-1, 3, 2)
        done |= mine
    assert done.all(), (~done).sum()
    return at



def compact(p, t):
    sel, idx = np.unique(t, return_inverse=True)
    return p[sel], idx.reshape(-1, 3)


def refine(p, t):
    a, b, c = t.T
    edges = np.stack([np.stack([a, b], 1), np.stack([b, c], 1), np.stack([c, a], 1)])
    pairs, idx = np.unique(np.sort(edges.reshape(-1, 2)), axis=0, return_inverse=True)
    x, y, z = idx.reshape(3, -1) + len(p)
    return np.vstack([p, p[pairs].mean(1)]), np.vstack(
        [np.array(q).T for q in [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]]
    )


def smooth(p, t):
    # Relax tessellation noise without softening the eyelids or lip contours.
    edges = np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    a, b = np.vstack([edges, edges[:, ::-1]]).T
    for factor in [0.45, -0.31, 0.36]:
        avg = np.column_stack([np.bincount(a, weights=v[b]) for v in p.T])
        p += factor * (avg / np.bincount(a)[:, None] - p)
    return p


def reduced(p, t, size):
    _, idx = np.unique(np.round(p / size), axis=0, return_inverse=True)
    idx = idx.flatten()
    result = np.column_stack(
        [np.bincount(idx, weights=x) / np.bincount(idx) for x in p.T]
    )
    t = idx[t]
    return result, t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])]


# The head library. One mesh fits every face: what makes one a girl from
# Seoul or a broad man from Lagos is how far each target moves its points.
# lib/heads.dart mixes them, adds the hair and paints the skin.
PAIRS = {
    "eye": "scale-incr scale-decr corner1-up corner1-down corner2-up "
    "corner2-down epicanthus-in epicanthus-out eyefold-down eyefold-up "
    "height2-incr height2-decr trans-in trans-out bag-incr eyefold-convex "
    "eyefold-concave",
    "ear": "scale-incr scale-decr wing-incr wing-decr lobe-incr shape-pointed "
    "shape-round shape-square",
    "cheek": "bones-incr bones-decr volume-incr volume-decr",
}
SINGLE = {
    "head": "round square oval rectangular triangular invertedtriangular "
    "diamond fat-incr fat-decr scale-horiz-incr scale-horiz-decr "
    "scale-vert-incr scale-vert-decr",
    "eyebrows": "angle-down angle-up trans-up trans-down trans-forward",
    "nose": "scale-horiz-incr scale-horiz-decr scale-vert-incr "
    "scale-vert-decr scale-depth-incr scale-depth-decr hump-incr "
    "curve-concave curve-convex point-up point-down point-width-incr "
    "point-width-decr nostrils-width-incr nostrils-width-decr volume-incr "
    "volume-decr width1-incr width1-decr width2-incr width2-decr "
    "flaring-incr flaring-decr greek-incr",
    "mouth": "scale-horiz-incr scale-horiz-decr upperlip-volume-incr "
    "upperlip-volume-decr lowerlip-volume-incr lowerlip-volume-decr "
    "upperlip-height-incr upperlip-height-decr lowerlip-height-incr "
    "lowerlip-height-decr angles-up angles-down cupidsbow-incr",
    "chin": "width-incr width-decr height-incr height-decr prominent-incr "
    "prominent-decr cleft-incr bones-incr bones-decr triangle",
    "forehead": "nubian-incr nubian-decr scale-vert-incr scale-vert-decr "
    "temple-incr temple-decr",
    "neck": "scale-horiz-incr scale-horiz-decr double-incr",
}


# The small pictures at the foot of the strip, from a sheet of their own that
# is clear between the hairs.
SMALL = 740
CARDS = [("eyebrows", f"eyebrow{n}") for n in ["001", "004", "002", "012", "011", "003"]]
CARDS += [("eyelashes", f"eyelashes{n}") for n in ["01", "02"]]
IRISES = [0x2C1B15, 0x4F3120, 0x6E5A2C, 0x4E6B46, 0x4A7390]
EYE = 136
small = np.zeros((TALL - SMALL, WIDE, 4))
spots = iter(
    [(4 + 228 * i, SMALL + 146 + 70 * j, 220, 62) for i in range(6) for j in range(2)]
    + [(708 + 168 * i, SMALL + 2 + 72 * j, 160, 66) for i in range(4) for j in range(2)]
)


def card(kind, name):
    """A [name]d card of hair: what each point hangs on, how far beside that
    it is, its place on the strip, and the faces."""
    folder = skins / kind / name
    at, share, off, on = [], [], [], False
    scale = {}
    m = np.array(v)
    for line in (folder / f"{name}.mhclo").read_text().splitlines():
        a = line.split()
        if not a:
            continue
        if a[0].endswith("_scale"):
            axis = "xyz".index(a[0][0])
            i, j = int(a[1]), int(a[2])
            scale[axis] = abs(m[i, axis] - m[j, axis]) / float(a[3])
        if on and a[0].isdigit():
            one = len(a) == 1
            at.append([int(a[0])] * 3 if one else [int(x) for x in a[:3]])
            share.append([1, 0, 0] if one else [float(x) for x in a[3:6]])
            off.append([0, 0, 0] if one else [float(x) for x in a[6:9]])
        on = on or a[0] == "verts"
    off = np.array(off) * [scale[i] for i in range(3)]
    uv, corners, marks = [], [], []
    for line in (folder / f"{name}.obj").read_text().splitlines():
        a = line.split()
        if a and a[0] == "vt":
            uv.append([float(x) for x in a[1:3]])
        if a and a[0] == "f":
            q = [[int(x) - 1 for x in c.split("/")[:2]] for c in a[1:]]
            for i in range(2, len(q)):
                corners.append([q[0][0], q[i - 1][0], q[i][0]])
                marks.append([q[0][1], q[i - 1][1], q[i][1]])
    uv, corners, marks = np.array(uv), np.array(corners), np.array(marks)
    image = picture(folder / f"{name}.png")
    size = image.shape[0]
    assert size == image.shape[1]
    # One picture for each strip of hair.
    parent = list(range(len(uv)))

    def find(a):
        while parent[a] != a:
            a = parent[a]
        return a

    for a, b, c in marks:
        parent[find(b)] = find(a)
        parent[find(c)] = find(a)
    group = np.array([find(a) for a in marks[:, 0]])
    strips = []
    for g in np.unique(group):
        q = uv[np.unique(marks[group == g])]
        low, high = q.min(0), q.max(0)
        for s in strips:
            # Strips that share their picture share its copy.
            both = np.clip(np.minimum(high, s[1]) - np.maximum(low, s[0]), 0, 1)
            if both.prod() > 0.7 * (high - low).prod():
                s[0], s[1] = np.minimum(low, s[0]), np.maximum(high, s[1])
                s[2].append(g)
                break
        else:
            strips.append([low, high, [g]])
    place = np.zeros((len(uv), 2))
    print(name, "strips", len(strips))
    for low, high, groups in strips:
        x, y, wide, tall = next(spots)
        # Hairs only, without the empty rest.
        by = min(wide / ((high - low)[0] * size + 4), tall / ((high - low)[1] * size + 4))
        piece = Piece(low, high, size, x, y, scale=by, rim=2)
        q = piece.cut(image * [0, 0, 0, 1] + [1, 1, 1, 0])
        if kind == "eyelashes":
            # Fine hairs, the lower ones hardly to be seen.
            q[..., 3] *= 0.40 if high[1] < 0.5 else 0.85
        else:
            # As full as a brow is from a little way off.
            q[..., 3] = np.clip((blurred(q[..., 3], 1) + q[..., 3]) * 0.62, 0, 1) ** 0.75
        small[y - SMALL : y - SMALL + q.shape[0], x : x + q.shape[1]] = q
        mine = np.unique(marks[np.isin(group, groups)])
        place[mine] = piece.on(uv[mine])
    # A point for each of its places.
    pair, corners = np.unique(
        np.c_[corners.reshape(-1), marks.reshape(-1)], axis=0, return_inverse=True
    )
    a, b = pair.T
    return (
        np.array(at)[a],
        np.array(share)[a],
        off[a][:, [0, 2, 1]] * [-1, 1, 1],
        place[b],
        corners.reshape(-1, 3),
    )


def eyes():
    """Eyes in every colour, seen from the front, side by side."""
    image = picture(skins / "eyes/materials/grey_eye.png")[:, :, :3]
    # The pupil of the lower eye, and the iris round it.
    part = image[512:, :600].mean(2)
    y, x = np.nonzero(part < 0.12)
    x, y = np.median(x), np.median(y) + 512
    print("pupil", x, y)
    wide = 118 / 0.52
    at = (np.arange(EYE) + 0.5) / EYE * 2 - 1
    u, w = np.meshgrid(at, at)
    cut = sample(image, x + u * wide, y + w * wide, EYE / (2 * wide))
    r = np.hypot(u, w) / 0.52
    inside = np.clip((1.04 - r) / 0.10, 0, 1)[..., None]
    light = cut.mean(2, keepdims=True)
    for i, colour in enumerate(IRISES):
        rgb = np.array([colour >> 16, colour >> 8 & 255, colour & 255]) / 255
        iris = light**1.25 * (0.75 * rgb + 0.25 * rgb.mean()) * (2.6 if i < 2 else 1.9)
        white = np.clip(cut * 1.16, 0, 1)
        left = 4 + i * (EYE + 4)
        small[2 : 2 + EYE, left : left + EYE, :3] = white * (1 - inside) + iris * inside
        small[2 : 2 + EYE, left : left + EYE, 3] = 1


def blurred(a, r):
    """[a] with each pixel the average of those within [r], three times."""
    for _ in range(3):
        for axis in (0, 1):
            pad = [(r + 1, r) if k == axis else (0, 0) for k in range(a.ndim)]
            total = np.cumsum(np.pad(a, pad, mode="edge"), axis)
            n = a.shape[axis]
            a = (
                np.take(total, np.arange(2 * r + 1, 2 * r + 1 + n), axis)
                - np.take(total, np.arange(n), axis)
            ) / (2 * r + 1)
    return a


def painted(share, corners, wide, tall):
    """[share] of each corner, filled in over its face, at [corners]."""
    area = np.zeros((tall, wide))
    for (a, b, c), q in zip(share, corners):
        if max(a, b, c) <= 0:
            continue
        x, y = q[:, 0], q[:, 1]
        x0, x1 = int(x.min()) - 1, int(x.max()) + 2
        y0, y1 = int(y.min()) - 1, int(y.max()) + 2
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if d == 0:
            continue
        s = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / d
        t = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / d
        inside = (s > -0.1) & (t > -0.1) & (s + t < 1.1)
        value = a + (b - a) * np.clip(s, 0, 1) + (c - a) * np.clip(t, 0, 1)
        part = area[y0:y1, x0:x1]
        part[inside] = np.maximum(part[inside], value[inside])
    return area


SKINS = {
    "asian-male": "young_asian_male/young_lightskinned_male_diffuse3",
    "asian-female": "young_asian_female/young_lightskinned_female_diffuse3",
    "caucasian-male": "young_caucasian_male/young_lightskinned_male_diffuse",
    "caucasian-female": "young_caucasian_female/young_lightskinned_female_diffuse",
    "african-male": "young_african_male/young_darkskinned_male_diffuse",
    "african-female": "young_african_female/young_darkskinned_female_diffuse",
}


def paint(ref):
    """The strips: how much lighter or redder each spot is than the skin as a
    whole, so that one picture does for every tone. The scalp is even, for
    hair to grow on."""
    which, piece = PIECES["head"]
    which = np.flatnonzero(which)
    at = (piece.on(vt[trim[which]].reshape(-1, 2)) - [0, 1]) * WIDE
    x, y, z = ref[tri[which]].transpose(2, 0, 1)
    line = np.interp(
        y, [-0.2, 0.0, 0.10, 0.3, 0.45, 0.62, 0.8], [-3, -1.3, -0.5, -0.10, 0.05, 0.35, 0.40]
    )
    bald = np.clip((z - line) / 0.14, 0, 1)
    bald = painted(bald, at.reshape(-1, 3, 2), WIDE, TALL)
    bald = np.clip(blurred(bald, 8), 0, 1)[..., None]
    # Only what a player shows is kept: all else is filled in from its rim.
    kept = np.zeros((TALL, WIDE))
    for name, (mine, p) in PIECES.items():
        which = np.flatnonzero(mine & SHOWN)
        q = (p.on(vt[trim[which]].reshape(-1, 2)) - [0, 1]) * WIDE
        kept = np.maximum(
            kept, painted(np.ones((len(which), 3)), q.reshape(-1, 3, 2), WIDE, TALL)
        )
    kept = kept[..., None]
    for name, file in SKINS.items():
        image = picture(skins / "skins" / (file + ".png"))[:, :, :3]
        strip = np.ones((TALL, WIDE, 3))

        def area(p, whole):
            x, y = int(p.x), int(p.y)
            return whole[y : y + int(round(p.tall)), x : x + int(round(p.wide))]

        for part, (_, p) in PIECES.items():
            q, own = p.cut(image), area(p, kept)
            mean = np.median(q[own[..., 0] > 0.5], axis=0)
            if part == "head":
                # The face, without the scalp.
                b = area(p, bald)
                face = np.median(q[(b[..., 0] < 0.02) & (own[..., 0] > 0.5)], axis=0)
                mean = face
            elif part.startswith("mouth") or part == "neck":
                mean = face
            else:
                mean = face * (mean / face) ** 0.75
            q = q / mean
            if "african" in name:
                # Its dark blues are mostly noise.
                q = q * 0.4 + q.mean(2, keepdims=True) * 0.6
            if part == "head":
                # Shaved hair is darker: only the grain of it stays.
                about = blurred(q * own, 24) / np.maximum(blurred(own, 24), 1e-3)
                even = np.clip(q / np.maximum(about, 0.05), 0.85, 1.12) ** 0.6
                q = q * (1 - b) + even * b
            if part in ("leg", "arm"):
                # Hardly any of the red of the knees and the folds.
                about = blurred(q * own, 30) / np.maximum(blurred(own, 30), 1e-3)
                q = q / np.maximum(about, 0.3) ** 0.65
            fill, some = q * own, own
            for r in (2, 6, 20):
                near = blurred(fill * own, r) / np.maximum(blurred(own, r), 1e-4)
                fill = np.where((some < 0.5) & (blurred(own, r) > 0.02), near, fill)
                some = np.maximum(some, blurred(own, r) > 0.02)
            q = np.where(some > 0.5, fill, 1.0)
            x, y = int(p.x), int(p.y)
            strip[y : y + q.shape[0], x : x + q.shape[1]] = q
        # Room above for what is lighter than the whole: the palms of dark
        # skin most of all.
        room = 0.62 if "african" in name else 0.93
        strip = strip * room
        knee = 0.92
        strip = np.where(
            strip > knee, 1 - (1 - knee) * np.exp(-(strip - knee) / (1 - knee)), strip
        )
        write(f"assets/skin/{name}.jpg", strip, "-quality", "88")


def heads():
    global pts
    base = np.array(v)
    full = {}
    for sex in ["male", "female"]:
        for r in RACES:
            full[f"{r}-{sex}"] = base + morph(f"{r}-{sex}-young")
    middle = sum(full.values()) / 6
    eyeball = np.unique(faces["helper-l-eye"])

    def placed(m):
        """In game axes (right, forward, up) about the height of the eyes."""
        e = m[eyeball].mean(axis=0)
        return m[:, [0, 2, 1]] * [-1, 1, 1] + [0, 0.78 - e[2], -e[1]]

    def ball(m):
        q = m[eyeball]
        return np.r_[abs(q.mean(axis=0)[0]), (q.max(0) - q.min(0)).mean() / 2]

    ref = placed(middle)
    pts = middle
    chosen = np.flatnonzero(ref[tri, 2].min(axis=1) > -1.44)
    t = tri[chosen]
    seam = placed_on_strip(chosen)
    used, t = np.unique(t, return_inverse=True)
    t = t.reshape(-1, 3)
    p = ref[used]
    # Brows and lashes hang on points of the skin and some beside it.
    cards = [card(*c) for c in CARDS]
    beside = np.setdiff1d(np.unique(np.concatenate([c[0] for c in cards])), used)
    used = np.r_[used, beside]
    _, group = np.unique(np.round(p / 0.092), axis=0, return_inverse=True)
    group = group.flatten()
    far = group[t]
    far = far[
        (far[:, 0] != far[:, 1]) & (far[:, 1] != far[:, 2]) & (far[:, 2] != far[:, 0])
    ]
    moves = {}
    for name, m in full.items():
        moves[name] = (placed(m) - ref, ball(m) - ball(middle))

    def feature(name, files, still=False):
        m = middle + sum(morph(f) for f in files)
        d = (placed(m) - ref) if still else (m - middle)[:, [0, 2, 1]] * [-1, 1, 1]
        moves[name] = (d, ball(m) - ball(middle))

    for sex in ["male", "female"]:
        for name, file in [
            ("muscle", "maxmuscle-averageweight"),
            ("heavy", "averagemuscle-maxweight"),
            ("slim", "averagemuscle-minweight"),
        ]:
            feature(f"{name}-{sex}", [f"universal-{sex}-young-{file}"], True)
    for part, names in PAIRS.items():
        for n in names.split():
            feature(f"{part}-{n}", [f"{s}-{part}-{n}" for s in "lr"])
    for part, names in SINGLE.items():
        for n in names.split():
            feature(f"{part}-{n}", [f"{part}-{n}"])
    out.write(
        struct.pack("<IIIII", len(p), len(beside), len(t), len(far), len(moves))
    )
    out.write(ref[used].astype("<f4").tobytes())
    out.write(t.astype("<u2").tobytes())
    out.write(seam.astype("<f4").tobytes())
    out.write(group.astype("<u2").tobytes())
    out.write(far.astype("<u2").tobytes())
    out.write(ball(middle).astype("<f4").tobytes())
    for name, (d, eye) in moves.items():
        d = d[used]
        most = max(abs(d).max(), 1e-6)
        q = np.round(d / most * 32767).astype("<i2")
        at = np.flatnonzero(abs(d).max(axis=1) > 0.0006)
        label = name.encode()
        out.write(struct.pack("<II", len(label), len(at)) + label)
        out.write(struct.pack("<fff", most / 32767, *eye))
        out.write(at.astype("<u2").tobytes() + q[at].tobytes())
    number = np.full(len(v), -1)
    number[used] = np.arange(len(used))
    out.write(struct.pack("<I", len(cards)))
    for at, share, off, uv, corners in cards:
        out.write(struct.pack("<II", len(at), len(corners)))
        out.write(number[at].astype("<u2").tobytes())
        out.write(np.c_[share, off, uv].astype("<f4").tobytes())
        out.write(corners.astype("<u2").tobytes())
    global unmoved
    unmoved = ref
    print("head", len(p), len(t), group.max() + 1, len(far), len(moves))


with open("assets/athletes.bin", "wb") as out:
    heads()
eyes()
write("assets/skin/small.png", small)


def turn(axis, angle):
    x, y, z = axis
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


# Metres to a unit of the source, for the arm and hand of each.
SIZE = {"male": 0.1055, "female": 0.1005}
HANDLE = 0.0145
# How far the first two joints of each finger bend round it.
FIST = [(0.80, 1.15), (0.95, 1.30), (1.05, 1.35), (1.10, 1.35)]
# Where the ball of a thumb at ease points: along the fingers, aside, and
# out of the back of the hand.
THUMB = (0.56, 0.69, -0.46)
THICK = [0.0088, 0.0092, 0.0088, 0.0076]


class Hand:
    """A left hand about its wrist, in metres: along the fingers, to the
    thumb, and out of its back."""

    def __init__(self):
        k, o = SIZE[sex], joint("l-hand")
        knuckles = [joint(f"l-finger-{i}-1") for i in range(1, 6)]
        along = unit((knuckles[2] + knuckles[3]) / 2 - o)
        thumb = knuckles[1] - knuckles[4]
        thumb = unit(thumb - along * (thumb @ along))
        back = np.cross(along, thumb)
        # The thumb hangs to the side of the palm.
        if (joint("l-finger-1-3") - o) @ back > 0:
            back = -back
        self.frame = np.stack([along, thumb, back])
        self.p = (pts - o) @ self.frame.T * k
        self.joints = [
            [(joint(f"l-finger-{i}-{n}") - o) @ self.frame.T * k for n in range(1, 5)]
            for i in range(1, 6)
        ]
        self.share = [
            [self.weight(f"finger{i}-{n}.L") for n in (1, 2, 3)] for i in range(1, 6)
        ]
        self.whole = sum(
            self.weight(n)
            for n in weights
            if n.endswith(".L") and n.startswith(("finger", "metacarpal", "wrist"))
        )

    @staticmethod
    def weight(name):
        a, q = np.zeros(len(v)), np.array(weights[name])
        a[q[:, 0].astype(int)] = q[:, 1]
        return a

    def bend(self, i, n):
        """Turning about this bends joint [n] of finger [i] into the palm."""
        d = unit(self.joints[i][n + 1] - self.joints[i][n])
        return unit(np.cross([0, 0, 1.0], d))

    def pose(self, turns):
        out = self.p.copy()
        for i in range(5):
            m, at = np.eye(3), self.joints[i][0].copy()
            for n in range(3):
                m = m @ turns[i][n]
                q = at + (self.p - self.joints[i][n]) @ m.T
                out += self.share[i][n][:, None] * (q - self.p)
                at = at + m @ (self.joints[i][n + 1] - self.joints[i][n])
        return out

    def chain(self, i, turns):
        m, at = np.eye(3), self.joints[i][0]
        line = [at]
        for n in range(3):
            m = m @ turns[n]
            at = at + m @ (self.joints[i][n + 1] - self.joints[i][n])
            line.append(at)
        return np.array(line)

    def easy(self):
        """Open at ease: the fingers side by side, each a little more bent
        than the last, and the thumb beside the palm."""
        turns = [None] * 5
        # Which way each finger points across the palm, to the side of the
        # thumb. They fan out in the source.
        for i, m, goal in zip(range(1, 5), [0.72, 0.84, 0.96, 1.08], [0.06, 0.0, -0.055, -0.13]):
            d = self.joints[i][3] - self.joints[i][0]
            bent = [turn(self.bend(i, n), by * m) for n, by in enumerate([0.30, 0.46, 0.26])]
            turns[i] = [turn([0, 0, 1.0], goal - np.arctan2(d[1], d[0])) @ bent[0]] + bent[1:]
        # The ball of the thumb goes to the index finger and a little into
        # the palm; its last two joints stay almost straight.
        now = unit(self.joints[0][1] - self.joints[0][0])
        goal = unit(np.array(THUMB))
        axis = np.cross(now, goal)
        side = turn(unit(axis), np.arcsin(np.linalg.norm(axis)))
        turns[0] = [side] + [turn(self.bend(0, n), by) for n, by in ((1, 0.10), (2, 0.18))]
        p = self.pose(turns)
        # Soften the creases where one finger runs into the next.
        fingers = sum(sum(digit) for digit in self.share)
        patch = tri[(fingers[tri] > 0).any(axis=1)]
        used, local = np.unique(patch, return_inverse=True)
        relaxed = smooth(p[used], local.reshape(-1, 3))
        p[used] += 0.6 * fingers[used, None] * (relaxed - p[used])
        return p

    def grip(self):
        """Round a handle: the points, where its middle line runs, and which
        way, to the side of the thumb."""
        # Keep every joint flexed. An extended index can otherwise score
        # well by following the handle lengthwise instead of wrapping it.
        steps = [np.radians(np.arange(a, b, 5.0)) for a, b in ((25, 90), (45, 112), (20, 80))]
        # Turn the fingers towards one another before curling. Use the
        # same rotation for the search and for the exported skin.
        close = [None] + [turn([0, 0, 1.0], a) for a in (-0.42, -0.16, -0.06, 0.06)]
        sets = []
        for i in range(1, 5):
            r = [np.array([turn(self.bend(i, n), a) for a in steps[n]]) for n in range(3)]
            r[0] = close[i] @ r[0]
            j = self.joints[i]
            d = [j[n + 1] - j[n] for n in range(3)]
            two = np.einsum("aij,bjk->abik", r[0], r[1])
            three = np.einsum("abij,cjk->abcik", two, r[2])
            shape = three.shape[:3]
            a = np.broadcast_to((r[0] @ d[0])[:, None, None], shape + (3,))
            b = np.broadcast_to((two @ d[1])[:, :, None], shape + (3,))
            c = three @ d[2]
            first, second = j[0] + a, j[0] + a + b
            line = [j[0] + a * u for u in (0.35, 0.65, 1)]
            line += [first + b * u for u in (0.35, 0.7, 1)]
            line += [second + c * u for u in (0.45, 0.9)]
            # The last joint follows the middle one, and the first bends most.
            strain = 0.5 * (steps[2][None, None, :] - 0.8 * steps[1][None, :, None]) ** 2
            strain = strain + 1.0 * (steps[0][:, None, None] - FIST[i - 1][0]) ** 2
            strain = strain + 1.6 * (steps[1][None, :, None] - FIST[i - 1][1]) ** 2
            sets.append((np.stack(line, -2), strain))

        near = np.array([0.35, 0.35, 0.5, 1, 1, 1, 1, 1])

        def solve(heart, way):
            total, at = 0, []
            for (line, strain), thick in zip(sets, THICK):
                q = line - heart
                gap = np.linalg.norm(q - (q @ way)[..., None] * way, axis=-1)
                gap = gap - HANDLE - thick
                cost = 900 * np.maximum(0, -gap - 0.0008) + 160 * near * np.maximum(0, gap)
                cost = cost.sum(-1) + strain
                best = np.unravel_index(cost.argmin(), cost.shape)
                total += cost[best]
                at.append(best)
            return total, at

        middle = sum(self.joints[i][0] for i in range(1, 5)) / 4
        held = (self.whole > 0.5) & (self.p[:, 0] > 0.02) & (self.p[:, 0] < middle[0] - 0.01)
        palm = self.p[held & (sum(self.share[0]) < 0.2)]
        best = None
        for slant in (0.45, 0.5, 0.55, 0.60):
            for dip in (-0.2, -0.12, -0.05, 0.02, 0.1):
                way = unit(np.array([slant, 0.9, dip]))
                for x in (-0.023, -0.020, -0.017, -0.014, -0.011):
                    for z in (0.012, 0.0145, 0.017, 0.0195):
                        heart = middle + [x, 0, -(z + HANDLE)]
                        total, at = solve(heart, way)
                        total += 3 * abs(slant - 0.55)
                        # The palm gives way, but only so far.
                        q = palm - heart
                        sunk = HANDLE - np.linalg.norm(q - (q @ way)[:, None] * way, axis=1)
                        total += 400 * max(0, sunk.max() - 0.008)
                        if best is None or total < best[0]:
                            best = (total, heart, way, at)
        total, heart, way, at = best
        turns = [None] + [
            [turn(self.bend(i, n), steps[n][at[i - 1][n]]) for n in range(3)]
            for i in range(1, 5)
        ]

        for i in range(1, 5):
            turns[i][0] = close[i] @ turns[i][0]

        def off(p):
            q = p - heart
            return q - way * (q @ way)

        # The thumb: over the far side of the handle, past the first finger.
        goal = heart + way * 0.026 + (HANDLE + 0.016) * unit(
            off(heart + np.array([-0.2, 0, -1.0]))
        )
        first = self.chain(1, turns[1])
        beside = [first[1] * (1 - u) + first[2] * u for u in (0, 0.5, 1)]
        beside += [first[2] * (1 - u) + first[3] * u for u in (0.5, 1)]
        beside = np.array(beside)
        joints = self.joints[0]

        def thumb(x):
            a, b = [
                unit(np.cross([0, 0, 1.0], unit(joints[n + 1] - joints[n])) + [0, 0, x[5]])
                for n in (1, 2)
            ]
            m = turn([1, 0, 0], x[0]) @ turn([0, 1, 0], x[1]) @ turn([0, 0, 1], x[2])
            return [m, turn(a, x[3]), turn(b, x[4])]

        def cost(x):
            line = self.chain(0, thumb(x))
            c = 150 * np.linalg.norm(line[3] - goal)
            for k in (1, 2):
                for u in (0, 0.5, 1.0):
                    p = line[k] * (1 - u) + line[k + 1] * u
                    # Its root is soft and lies against the handle.
                    room = 0.0095 if k == 2 else 0.002 + 0.0075 * u
                    c += 400 * max(0, HANDLE + room - np.linalg.norm(off(p)))
                    gap = np.linalg.norm(beside - p, axis=1)
                    c += 250 * np.maximum(0, 0.0185 - gap).sum()
            return c + 0.10 * (x[:3] ** 2).sum() + 0.05 * (x[3:5] ** 2).sum() + 0.02 * x[5] ** 2

        rng = np.random.default_rng(3)
        x = np.zeros(6)
        least = cost(x)
        for i in range(6000):
            y = x + rng.normal(size=6) * 0.5 * (1 - i / 6500)
            y = np.clip(y, [-0.9, -0.95, -0.9, -0.1, 0, -1], [0.9, 0.65, 0.85, 1.0, 0.9, 1])
            c = cost(y)
            if c < least:
                x, least = y, c
        turns[0] = thumb(x)
        print("grip", round(total, 2), way.round(2), (heart - middle).round(4), "thumb", round(least, 2))
        p = self.pose(turns)
        # Settle the pads side by side around the shaft.
        spacing = 0.018 if sex == "male" else 0.0155
        for i in range(1, 5):
            line = self.chain(i, turns[i])
            for n, weight in enumerate(self.share[i]):
                mid = (line[n] + line[n + 1]) * .5
                q = off(mid)
                slide = (2.85 - i) * spacing - (mid - heart) @ way
                snug = np.clip(np.linalg.norm(q) - HANDLE - THICK[i - 1], 0, .004)
                p += weight[:, None] * (way * slide * .85 - unit(q) * snug)
        # Soften creases from blending adjacent knuckles before clearing the grip.
        fingers = sum(sum(digit) for digit in self.share)
        patch = tri[(fingers[tri] > 0).any(axis=1)]
        used, local = np.unique(patch, return_inverse=True)
        relaxed = smooth(p[used], local.reshape(-1, 3))
        p[used] += fingers[used, None] * (relaxed - p[used])
        # Flesh gives way to the handle.
        q = p - heart
        u = q @ way
        out = q - u[:, None] * way
        far = np.linalg.norm(out, axis=1)
        # Match the flared butt and tapered wrap in Body.racket, with a
        # half-millimetre margin for the faces between skin vertices.
        radius = np.interp(u, [-.046, -.040, .073], [.018, .015, .014]) + .0005
        deep = (far < radius) & (self.p[:, 0] > 0.02) & (abs(u) < 0.09)
        p[deep] += out[deep] / np.maximum(far[deep], 1e-6)[:, None] * (
            radius[deep] - far[deep]
        )[:, None]
        return p, heart, way


def halved(at):
    """The corners [at] of faces cut the way [refine] cuts them."""
    a, b, c = at.transpose(1, 0, 2)
    x, y, z = (a + b) / 2, (b + c) / 2, (c + a) / 2
    return np.concatenate(
        [np.stack(q, 1) for q in [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]]
    )


# Store the same skin in both bone frames for weighted bending.
def limb(arm, detail):
    a, b, c, side, axis2, first, second = bones(arm)
    keep = shown(arm, detail)
    chosen = np.flatnonzero(keep[tri].all(1))
    used, t = np.unique(tri[chosen], return_inverse=True)
    t, p = t.reshape(-1, 3), pts[used]
    if detail:
        at = placed_on_strip(chosen)
        if not arm:
            p, t = refine(p, t)
            at = halved(at)
            p = smooth(p, t)
    else:
        p, t = reduced(p, t, 0.126 if arm else 0.163)
        p = smooth(p, t)
    u = (p - a) @ first
    l = (p - b) @ second
    # Close up an elbow bends short, so that its bone shows.
    bend = (0.28 if arm else 0.30) if detail else 0.46
    weight = np.clip(((u[:, 2] - 1 + l[:, 2]) * 0.5 + bend / 2) / bend, 0, 1)
    weight = weight**2 * (3 - 2 * weight)
    wide = (SIZE[sex] if detail else 0.108) if arm else 0.105
    u[:, :2] *= wide
    l[:, :2] *= wide
    row = [u, l, weight]
    if not detail:
        print("arm" if arm else "leg", len(p), len(t))
        out.write(struct.pack("<II", len(p), len(t)))
        out.write(np.column_stack(row).astype("<f4").tobytes())
        out.write(t.astype("<u2").tobytes())
        return
    # A point for each place a corner has on the picture of the skin.
    key = np.c_[t.reshape(-1), np.round(at.reshape(-1, 2) * 1e5).astype(int)]
    key, where, corners = np.unique(key, axis=0, return_index=True, return_inverse=True)
    of = key[:, 0]
    _, lead = np.unique(of, return_index=True)
    print("arm" if arm else "leg", len(p), len(of), len(t), "close up")
    out.write(struct.pack("<II", len(of), len(t)))
    if arm:
        hand = Hand()
        grip, heart, way = hand.grip()
        easy = hand.easy()
        flat = np.column_stack([side, np.cross(axis2, side), axis2])
        row += [np.clip(hand.whole[used], 0, 1), grip[used], easy[used]]
        # Where the thumb points from the forearm, which way round the hand
        # is, and the handle in it.
        out.write(
            np.r_[
                hand.frame[1] @ flat, np.linalg.det(hand.frame), heart, way
            ].astype("<f4").tobytes()
        )
    out.write(np.column_stack(row)[of].astype("<f4").tobytes())
    out.write(at.reshape(-1, 2)[where].astype("<f4").tobytes())
    out.write(lead[of].astype("<u2").tobytes())
    out.write(corners.reshape(-1, 3).astype("<u2").tobytes())


with open("assets/athletes.bin", "ab") as out:
    for sex in ["male", "female"]:
        # Full arms and legs, with the muscles to be seen.
        pts = body(sex, 1.0 if sex == "male" else 0.70)
        for detail in [True, False]:
            for arm in [True, False]:
                limb(arm, detail)
paint(unmoved)
