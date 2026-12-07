"""Compare larp in-world frame captures between runs (shot-ab.sh).

Shots do not land on the same frame numbers from run to run, so each test frame
is matched to its nearest reference frame (mean abs difference on a small
thumbnail, within a sliding window of time order), then compared at full
capture size. Reports, per pair: mean abs diff, 99.9th percentile, and the
largest 16x16 block of strong difference (where a NaN/inf blot would show).
Usage: shot-diff.py REF_DIR TEST_DIR [OUT_DIR for worst-pair images]
"""
import sys, re, os
import numpy as np
from PIL import Image

def world_start(d):
    """Epoch time of the run's first frame line with over 1000 draws (WORLD_START file written by shot-ab.sh)."""
    try:
        return float(open(os.path.join(d, 'WORLD_START')).read())
    except OSError:
        sys.exit(f"{d}: no WORLD_START (the run never reached the world); nothing compared")

def load(d):
    t0 = world_start(d)
    fs = sorted((int(re.search(r'(\d+)', f).group(1)), f) for f in os.listdir(d) if f.startswith('frame-') and f.endswith('.png'))
    return [(n, os.path.join(d, f)) for n, f in fs if os.path.getmtime(os.path.join(d, f)) >= t0]

def img(p):
    return np.asarray(Image.open(p).convert('RGB'), dtype=np.int16)

def thumb(a):
    h, w = a.shape[0] // 8 * 8, a.shape[1] // 8 * 8
    return a[:h, :w].reshape(h // 8, 8, w // 8, 8, 3).mean(axis=(1, 3))

def blocks(d):
    """Largest count of 16x16 blocks whose mean abs diff exceeds 48 (of 255), and the worst block's mean."""
    g = d.max(axis=2).astype(np.float32)
    h, w = g.shape[0] // 16 * 16, g.shape[1] // 16 * 16
    b = g[:h, :w].reshape(h // 16, 16, w // 16, 16).mean(axis=(1, 3))
    return int((b > 48).sum()), float(b.max())

ref, test = load(sys.argv[1]), load(sys.argv[2])
out = sys.argv[3] if len(sys.argv) > 3 else None
ref_imgs = [img(p) for _, p in ref]
ref_th = [thumb(a) for a in ref_imgs]
# Only in-world frames with content (skip near-black loading frames).
rows = []
for n, p in test:
    a = img(p)
    if a.mean() < 8:
        continue
    t = thumb(a)
    dists = [np.abs(t - r).mean() for r in ref_th]
    j = int(np.argmin(dists))
    d = np.abs(a - ref_imgs[j]) if a.shape == ref_imgs[j].shape else None
    if d is None:
        continue
    nb, worst = blocks(d)
    rows.append((n, ref[j][0], float(d.mean()), float(np.percentile(d, 99.9)), nb, worst, p, ref[j][1], d))
print(f"{len(rows)} frames compared ({os.path.basename(sys.argv[2].rstrip('/'))} vs {os.path.basename(sys.argv[1].rstrip('/'))})")
md = np.array([r[2] for r in rows]); nbs = np.array([r[4] for r in rows])
print(f"mean abs diff: median {np.median(md):.2f}, 90th {np.percentile(md, 90):.2f}, max {md.max():.2f}")
print(f"strong 16x16 blocks per frame: median {np.median(nbs):.0f}, 90th {np.percentile(nbs, 90):.0f}, max {nbs.max()}")
for r in sorted(rows, key=lambda r: -r[4])[:6]:
    print(f"  test frame {r[0]} ~ ref frame {r[1]}: mean {r[2]:.2f}, p99.9 {r[3]:.0f}, strong blocks {r[4]}, worst block {r[5]:.0f}")
if out:
    os.makedirs(out, exist_ok=True)
    for r in sorted(rows, key=lambda r: -r[4])[:3]:
        a, b = img(r[6]).astype(np.uint8), img(r[7]).astype(np.uint8)
        heat = np.clip(r[8].max(axis=2) * 4, 0, 255).astype(np.uint8)
        heat = np.stack([heat, heat // 4, heat // 4], axis=2)
        Image.fromarray(np.concatenate([b, a, heat], axis=1)).save(os.path.join(out, f"pair-{r[0]}-vs-{r[1]}.png"))
