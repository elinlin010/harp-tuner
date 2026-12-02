#!/usr/bin/env python3
"""Keeps only the store screenshots that really changed after a re-render.

Run it after tool/store_screenshots/generate.sh. For every PNG under
store/screenshots/ or store/creative_assets/ that git reports as modified, it compares the new render
with the committed one (HEAD):

  - within tolerance (anti-aliasing noise from another Flutter or font
    build): the committed file is restored, so git shows no change;
  - really different: the new file stays, and a before | after image goes to
    build/store_screenshots/compare/ for review.

New files (no committed version) always count as changed.

    python3 tool/store_screenshots/compare.py            # default tolerance
    python3 tool/store_screenshots/compare.py --max-changed 0.001

Prints one line per changed screenshot and a summary, and exits 0. Needs
Pillow.
"""
import argparse
import io
import pathlib
import subprocess
import sys

from PIL import Image, ImageChops, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
# Store screenshots and the App Store header / search results art.
SHOTS = ["store/screenshots", "store/creative_assets"]
COMPARE_DIR = ROOT / "build/store_screenshots/compare"

# A pixel counts as different when any channel moves by more than this.
PIXEL_THRESHOLD = 24
# A screenshot counts as changed when more than this fraction of pixels differ.
# Two renders with the same Flutter and fonts are pixel-identical; this only
# absorbs stray anti-aliasing from a different toolchain. Real UI changes are
# far larger: the gauge's octave digit alone is ~0.16% of a phone screenshot.
DEFAULT_MAX_CHANGED = 0.0001


def git(*args, binary=False):
    out = subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True)
    return out.stdout if binary else out.stdout.decode()


def changed_fraction(old, new):
    if old.size != new.size:
        return 1.0
    diff = ImageChops.difference(old.convert("RGB"), new.convert("RGB"))
    # Per pixel: the largest channel difference.
    r, g, b = diff.split()
    peak = ImageChops.lighter(ImageChops.lighter(r, g), b)
    mask = peak.point(lambda v: 255 if v > PIXEL_THRESHOLD else 0)
    hist = mask.histogram()
    return hist[255] / (old.size[0] * old.size[1])


def side_by_side(old, new, label, out):
    height = 1200
    def scaled(img):
        w = round(img.size[0] * height / img.size[1])
        return img.convert("RGB").resize((w, height), Image.LANCZOS)
    a, b = scaled(old), scaled(new)
    gap, top = 24, 56
    canvas = Image.new("RGB", (a.size[0] + b.size[0] + gap * 3, height + top + gap), "white")
    canvas.paste(a, (gap, top))
    canvas.paste(b, (a.size[0] + gap * 2, top))
    draw = ImageDraw.Draw(canvas)
    draw.text((gap, 16), f"BEFORE  {label}", fill="black")
    draw.text((a.size[0] + gap * 2, 16), "AFTER", fill="black")
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--max-changed", type=float, default=DEFAULT_MAX_CHANGED,
                        help="fraction of differing pixels that still counts as unchanged")
    args = parser.parse_args()

    modified = [p for p in git("diff", "--name-only", "--", *SHOTS).splitlines() if p.endswith(".png")]
    untracked = [p for p in git("ls-files", "--others", "--exclude-standard", "--", *SHOTS).splitlines()
                 if p.endswith(".png")]

    if COMPARE_DIR.exists():
        for old in COMPARE_DIR.glob("*.png"):
            old.unlink()

    changed, restored = [], 0
    for rel in modified:
        new = Image.open(ROOT / rel)
        old = Image.open(io.BytesIO(git("show", f"HEAD:{rel}", binary=True)))
        fraction = changed_fraction(old, new)
        if fraction <= args.max_changed:
            git("checkout", "HEAD", "--", rel)
            restored += 1
            continue
        label = rel.split("/", 1)[1]
        side_by_side(old, new, label, COMPARE_DIR / (label.replace("/", "__")))
        changed.append((rel, fraction))

    for rel in untracked:
        changed.append((rel, 1.0))

    for rel, fraction in changed:
        print(f"changed  {rel}  ({fraction:.1%} of pixels)")
    print(f"{len(changed)} changed, {restored} within tolerance (restored)")
    if changed and COMPARE_DIR.exists() and any(COMPARE_DIR.glob("*.png")):
        print(f"before | after images: {COMPARE_DIR.relative_to(ROOT)}/")
    return 0


if __name__ == "__main__":
    sys.exit(main())
