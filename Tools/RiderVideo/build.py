"""Build the Virtual Gears channel edit. See README.md for footage and render commands."""

import argparse
import html
import json
import shutil
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
DOCS = ROOT / "docs"
NAVY, INK, BLUE, WHITE = "#102540", "#091b31", "#77c8ff", "#ffffff"
FONT = "/System/Library/Fonts/HelveticaNeue.ttc"
SIZE = (1920, 1080)
STORE = "https://apps.apple.com/app/virtual-gears/id6798974307"
GUIDE = "https://sbroenne.github.io/VirtualGears/first-ride/"
# Length, headline, caption, trimmed physical shot (none for the end card).
SCENES = [
    (6, "Shift in Zwift.", "Pick an easier gear for the climb. Your chain stays put.", "shift.mp4"),
    (7, "Connect your KICKR V5.", "Open Virtual Gears on your iPhone or iPad. Connect the trainer and choose Zwift shifting.", "connect.mp4"),
    (8, "Pair in Zwift.", "On the device running Zwift, pair Virtual Gears as the trainer. Tap Start Shifting in Virtual Gears.", "pair.mp4"),
    (5, "Keep your KICKR V5.", "Get Virtual Gears on the App Store. The first-ride guide is in the description.", None),
]


def text(im, xy, value, size, color=WHITE, bold=True, anchor="la"):
    ImageDraw.Draw(im).text(xy, value, font=ImageFont.truetype(FONT, size, index=int(bold)),
                            fill=color, anchor=anchor)


def brand_card(size):
    w, h = size
    im = Image.new("RGB", size, NAVY)
    scale = w / 1280
    left = int(w * .065)
    text(im, (left, h * .20), "VIRTUAL GEARS", int(40 * scale), BLUE)
    text(im, (left, h * .38), "Shift in Zwift.", int(100 * scale))
    text(im, (left, h * .62), "Keep your KICKR V5.", int(90 * scale))
    return im


def brand_art():
    brand_card((1280, 480)).save(DOCS / "banner.png")
    # Keep the two native app captures; update the headline inside the existing gutter.
    path = DOCS / "app-store/next/creative/header.png"
    im = Image.open(path).convert("RGB")
    ImageDraw.Draw(im).rectangle((940, 220, 2880, 1420), fill=NAVY)
    for y, line, size, color in [(495, "VIRTUAL GEARS", 65, BLUE),
                                 (775, "Shift in Zwift.", 181, WHITE),
                                 (1020, "Keep your KICKR V5.", 154, WHITE)]:
        text(im, (1920, y), line, size, color, anchor="mm")
    im.save(path)


def footage(path, seconds):
    result = subprocess.check_output([
        "ffprobe", "-v", "error", "-select_streams", "v:0", "-show_streams",
        "-of", "json", str(path)])
    v = json.loads(result)["streams"][0]
    if float(v["duration"]) + .001 < seconds:
        raise ValueError(f"{path} must contain at least {seconds}s of video")
    if v["width"] < 1920 or v["height"] < 1080 or v["width"] * 9 != v["height"] * 16:
        raise ValueError(f"{path} needs a landscape 16:9 edit at 1080p or higher")


def stamp(s):
    return f"00:00:{s:02d}.000"


def build(out, shots):
    out.mkdir(parents=True, exist_ok=False)
    (out / "assets").mkdir()
    poster = brand_card((1280, 720))
    poster.save(out / "thumbnail.jpg", quality=94)
    cues, clips, t = ["WEBVTT\n"], [], 0
    for i, (length, title, caption, name) in enumerate(SCENES, 1):
        card = Image.new("RGB", SIZE, NAVY)
        if shots and name:
            shutil.copyfile(shots / name, out / "assets" / name)
            clips.append(f'<video id="take{i}" class="clip take" src="assets/{name}" '
                         f'data-start="{t}" data-duration="{length}" data-track-index="0" muted playsinline></video>')
            card = Image.new("RGBA", SIZE, (0, 0, 0, 0))
            ImageDraw.Draw(card).rectangle((0, 843, 1919, 1079), fill=INK)
            text(card, (72, 875), title, 75)
        elif name:
            text(card, (100, 88), "VIRTUAL GEARS   /   STORYBOARD", 41, BLUE)
            text(card, (100, 304), title, 104)
            details = {
                "shift.mp4": ("Real ride shot needed", "A gear change in Zwift, with the V5 and chain in view."),
                "connect.mp4": ("Setup shot needed", "Show the phone next to the trainer as it connects."),
                "pair.mp4": ("Pairing shot needed", "Show the Zwift trainer selection, then Start Shifting."),
            }
            label, note = details[name]
            text(card, (102, 644), label, 50, BLUE)
            text(card, (102, 726), note, 51, bold=False)
            if i == 1:
                screen = Image.open(DOCS / "screenshots/zwift-riding.png").convert("RGB")
                screen.thumbnail((350, 770), Image.Resampling.LANCZOS)
                card.paste(screen, (1490, 100))
                text(card, (1665, 910), "APP VIEW / SIMULATOR", 27, BLUE, anchor="mm")
        else:
            card = brand_card(SIZE)
            text(card, (125, 920), "On the App Store for iPhone and iPad", 55, BLUE)
        card.save(out / "assets" / f"{i}.png")
        clips.append(f'<img id="card{i}" class="clip" src="assets/{i}.png" alt="{html.escape(title)}" '
                     f'data-start="{t}" data-duration="{length}" data-track-index="1">')
        cues.append(f"{stamp(t)} --> {stamp(t + length)}\n{caption}\n")
        t += length
    (out / "index.html").write_text(f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<title>Virtual Gears channel {'edit' if shots else 'storyboard'}</title>
<script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
<style>*{{margin:0}}body{{background:{NAVY}}}#ride,.clip{{width:1920px;height:1080px}}
#ride{{position:relative;overflow:hidden}}.clip{{position:absolute;inset:0}}</style></head>
<body><main id="ride" data-composition-id="ride" data-start="0" data-duration="{t}" data-width="1920" data-height="1080">
{chr(10).join(clips)}</main>
<script>window.__timelines = window.__timelines || {{}};
const edit = gsap.timeline({{paused:true}});
edit.fromTo("#card4", {{opacity:0}}, {{opacity:1, duration:0.25, immediateRender:false}}, 21);
edit.to({{}}, {{duration:0.01}}, {t} - 0.01);
window.__timelines["ride"] = edit;</script></body></html>""")
    (out / "captions.vtt").write_text("\n".join(cues))
    (out / "youtube.txt").write_text(
        f"Virtual shifting in Zwift on a Wahoo KICKR V5 | Virtual Gears\n\n"
        f"Shift in Zwift on the KICKR V5 you already own. Here's how to connect your trainer and make the first shift.\n\n"
        f"Get Virtual Gears: {STORE}\nFirst ride: {GUIDE}\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path, help="A new directory outside the checkout")
    parser.add_argument("--shots", type=Path, help="Folder of trimmed, approved real-ride clips")
    parser.add_argument("--refresh-art", action="store_true", help="Also refresh the two checked-in banners")
    args = parser.parse_args()
    if ROOT == args.output.resolve() or ROOT in args.output.resolve().parents:
        parser.error("Choose an output folder outside the checkout")
    if args.shots:
        for length, _, _, name in SCENES:
            if name:
                footage(args.shots / name, length)
    build(args.output, args.shots)
    if args.refresh_art:
        brand_art()
