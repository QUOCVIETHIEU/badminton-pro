"""Build assets/athletes.bin with NumPy and the CC0 files in models/SOURCES.md."""

from pathlib import Path
import sys
import struct
import numpy as np
from collections import defaultdict

source = Path(sys.argv[1])
faces = defaultdict(list)
v = []
for line in (source / "base.obj").read_text().splitlines():
    a = line.split()
    if not a:
        continue
    if a[0] == "v":
        v.append([float(i) for i in a[1:]])
    if a[0] == "g":
        g = a[1]
    if a[0] == "f":
        faces[g].append([int(i.split("/")[0]) - 1 for i in a[1:]])


def morph(name):
    m = np.zeros((len(v), 3))
    t = np.loadtxt(source / (name + ".target"))
    m[t[:, 0].astype(int)] = t[:, 1:]
    return m


def male(f):
    return (
        np.array(v)
        + f * morph("asian-male-young")
        + (1 - f) * morph("caucasian-male-young")
        + (0.83 - 0.38 * f) * morph("universal-male-young-maxmuscle-averageweight")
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


def write(p, t, rgb):
    n = np.zeros_like(p)
    a, b, c = p[t].transpose(1, 0, 2)
    normal = np.cross(b - a, c - a)
    for k in t.T:
        np.add.at(n, k, normal)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-10)
    out.write(struct.pack("<II", len(p), len(t)))
    out.write(np.c_[p, n].astype("<f4").tobytes())
    out.write(rgb.clip(0, 255).astype("u1").tobytes())
    out.write(t.astype("<u2").tobytes())


def head(blue, detail):
    eye = joint("l-eye")
    # Rotate into right-handed game coordinates (right, forward, up).
    p = pts[:, [0, 2, 1]] * [-1, 1, 1] + [0, 0.78 - eye[2], -eye[1]]
    t = tri[(p[tri, 2].min(axis=1) > -1.44)]
    p, t = compact(p, t)
    if detail:
        p, t = refine(p, t)
    else:
        p, t = reduced(p, t, 0.092)
    p = smooth(p, t)
    x, y, z = p.T
    u = abs(x)

    def spot(cx, cy, w, h):
        return np.exp(-(((u - cx) / w) ** 2) - ((z - cy) / h) ** 2) * (y > 0.34)

    base = [185, 125, 98] if blue else [203, 146, 113]
    rgb = np.tile(np.array(base, dtype=float), (len(p), 1))

    def tint(weight, color):
        nonlocal rgb
        rgb += np.reshape(weight, (-1, 1)) * np.array(color)

    tint(spot(0.31, -0.015, 0.2, 0.108), [-30, -30, -28])
    tint(spot(0.42, -0.24, 0.17, 0.13), [12, -4, 0])
    tint(spot(0, -0.4, 0.17, 0.05), [-42, -38, -32])
    tint(spot(0, -0.705, 0.23, 0.093), [-3, -29, -13])
    tint(spot(0, -0.692, 0.21, 0.022), [-66, -35, -27])
    tint(spot(0, -0.94, 0.43, 0.22), [-20, -13, -9])
    tint(spot(0.31, 0.14, 0.21, 0.04), [-42, -37, -29])
    tint(spot(0.3, 0.046, 0.17, 0.021), [-73, -61, -43])
    tint((z < -0.96) * np.clip((y - 0.05) * 2, 0, 1), [-21, -18, -14])
    tint(spot(0.32, -0.11, 0.18, 0.039), [-13, -15, -12])
    tint(spot(0.48, -0.52, 0.22, 0.15), [-14, -11, -7])
    tint(spot(0, -0.14, 0.057, 0.21), [17, 13, 9])
    # Fine variations in complexion and a subtle beard shadow.
    noise = np.random.default_rng(17).normal(size=len(x))
    tint(noise, [2, 1.8, 1.6])
    tint(
        np.clip((-z - 0.56) * 3, 0, 1)
        * np.clip((y - 0.12) * 3, 0, 1)
        * np.clip((z + 1.26) * 6, 0, 1)
        * (0.75 + 0.16 * noise),
        [-24, -13, -6] if blue else [-15, -9, -5],
    )
    # Hairline swept up over the temples and tapered at the nape.
    theta = np.arctan2(x, y)
    edge = np.interp(
        y,
        [-0.9, -0.43, -0.2, 0.05, 0.18, 0.29, 0.42, 0.65, 0.85],
        [-0.55, -0.35, 0.02, 0.144, 0.015, 0.13, 0.39, 0.505, 0.53],
    )
    edge += 0.024 * np.sin(11 * theta) + 0.011 * np.sin(34 * theta)
    f = np.clip((z - edge + 0.03) * 17, 0, 1)
    crown = np.clip((z - 0.23) * 1.3, 0, 1)
    wave = np.sin(theta * 43 + z * 7) + 0.6 * np.sin(theta * 109 - z * 15)
    hair = (
        np.array([24, 21, 24] if blue else [34, 26, 25])
        + ((wave * 5 + 5) * (0.48 + crown))[:, None]
    )
    rgb = rgb * (1 - f[:, None]) + hair * f[:, None]
    p[:, 0] += f * (x * 0.045 + crown**2 * (0.052 if blue else -0.114))
    p[:, 1] += f * (y * 0.053 + crown * 0.047)
    p[:, 2] += f * (0.029 + 0.016 * wave + crown**2 * (0.056 if blue else 0.13))
    # Shape the brows along the forehead, tapering at both ends.
    arc = 0.105 + 0.068 * np.sin(np.clip((u - 0.115) / 0.42, 0, 1) * 2.65)
    brow = (
        np.exp(-(((z - arc) / 0.037) ** 4))
        * np.clip((u - 0.107) * 23, 0, 1)
        * np.clip((0.565 - u) * 12, 0, 1)
        * (y > 0.62)
    )
    rgb += brow[:, None] * (np.array([38, 26, 26]) - rgb)
    # Extend the open neck loop under the shirt. The runtime blends it
    # toward the collar as the player looks up.
    edges = np.vstack((t[:, :2], t[:, 1:], t[:, [2, 0]]))
    _, idx, counts = np.unique(
        np.sort(edges, axis=1), axis=0, return_inverse=True, return_counts=True
    )
    rim = edges[(counts[idx.flatten()] == 1) & (z[edges].max(axis=1) < -1.02)]
    ring, link = np.unique(rim, return_inverse=True)
    link = link.reshape(-1, 2)
    start = p[ring]
    alpha = np.arctan2(start[:, 0], start[:, 1] + 0.21)
    last = ring
    for i in range(1, 6):
        blend = i / 5
        target = np.column_stack(
            [
                np.sin(alpha) * 0.62,
                np.cos(alpha) * 0.64 - 0.28,
                np.full_like(alpha, -2.03),
            ]
        )
        next_ring = len(p) + np.arange(len(ring))
        p = np.vstack((p, start * (1 - blend) + target * blend))
        rgb = np.vstack((rgb, rgb[ring] * (1 - 0.14 * blend)))
        a, b = last[link].T
        c, d = next_ring[link].T
        t = np.vstack((t, np.column_stack((b, a, c)), np.column_stack((b, c, d))))
        last = next_ring
    write(p * 0.104, t, rgb)
    print("head", blue, detail, len(p), len(t))


with open("assets/athletes.bin", "wb") as out:
    for blue in [True, False]:
        pts = male(0.99 if blue else 0.39)
        for detail in [True, False]:
            head(blue, detail)


# Store the same skin in both bone frames for weighted bending.
def limb(arm, blue, detail):
    a, b, c = [
        joint("l-" + name)
        for name in (
            ["shoulder", "elbow", "hand"] if arm else ["upper-leg", "knee", "ankle"]
        )
    ]

    def unit(x):
        return x / np.linalg.norm(x)

    axis = unit(b - a)
    axis2 = unit(c - b)
    side = unit(np.cross(axis, axis2))

    def frame(origin, end):
        z = unit(end - origin)
        return np.column_stack(
            [side, np.cross(z, side), z / np.linalg.norm(end - origin)]
        )

    first, second = frame(a, b), frame(b, c)
    local = (pts - a) @ first
    last = (pts - b) @ second
    keep = (local[:, 2] > 0.19) & (last[:, 2] < 0.91) & (pts[:, 0] > 0)
    if arm:
        keep &= (pts[:, 0] > 1.93) & (pts[:, 1] > 1.5) & (local[:, 2] > 0.235)
    else:
        keep &= pts[:, 1] < -0.55
    p, t = compact(pts, tri[keep[tri].all(1)])
    if detail:
        p, t = refine(p, t)
    else:
        p, t = reduced(p, t, 0.126 if arm else 0.163)
    p = smooth(p, t)
    u = (p - a) @ first
    l = (p - b) @ second
    weight = np.clip(((u[:, 2] - 1 + l[:, 2]) * 0.5 + 0.23) / 0.46, 0, 1)
    weight = weight**2 * (3 - 2 * weight)
    u[:, :2] *= 0.108 if arm else 0.105
    l[:, :2] *= 0.108 if arm else 0.105
    print("arm" if arm else "leg", len(p), u[:, 2].min(), l[:, 2].max())
    out.write(struct.pack("<II", len(p), len(t)))
    out.write(np.c_[u, l, weight].astype("<f4").tobytes())
    out.write(t.astype("<u2").tobytes())


with open("assets/athletes.bin", "ab") as out:
    for blue in [True, False]:
        pts = male(0.99 if blue else 0.39)
        for detail in [True, False]:
            for arm in [True, False]:
                limb(arm, blue, detail)
