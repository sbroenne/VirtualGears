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
    (6, "Add Zwift virtual shifting.", "Add Zwift virtual shifting to your older Wahoo KICKR. Tested on the KICKR V5.", "shift.mp4"),
    (7, "Keep your cassette.", "A Zwift Cog and Click are optional. Choose Shift in Zwift for Zwift, ROUVY or RealVelo.", "connect.mp4"),
    (8, "Pair in Zwift.", "In Zwift, pair Virtual Gears as the trainer and your optional Click as the controller. Tap Start Shifting in Virtual Gears.", "pair.mp4"),
    (5, "Add shifting to more apps.", "For other apps, use the buttons or pair your Click with Virtual Gears.", None),
]


def text(im, xy, value, size, color=WHITE, bold=True, anchor="la"):
    ImageDraw.Draw(im).text(xy, value, font=ImageFont.truetype(FONT, size, index=int(bold)),
                            fill=color, anchor=anchor)


def brand_card(size):
    w, h = size
    im = Image.new("RGB", size, NAVY)
    scale = w / 1280
    left = int(w * .065)
    text(im, (left, h * .12), "VIRTUAL GEARS", int(31 * scale), BLUE)
    text(im, (left, h * .28), "Add Zwift virtual shifting", int(48 * scale))
    text(im, (left, h * .42), "to your older Wahoo KICKR.", int(48 * scale))
    text(im, (left, h * .61), "And add virtual shifting to riding apps that don't offer it themselves.",
         int(27 * scale), bold=False)
    text(im, (left, h * .78), "Use a Zwift Cog and Click, or keep the cassette you already have.",
         int(24 * scale), BLUE, bold=False)
    return im


def brand_art():
    brand_card((1280, 480)).save(DOCS / "banner.png")
    path = DOCS / "app-store/next/creative/header.png"
    im = Image.open(path).convert("RGB")
    ImageDraw.Draw(im).rectangle((940, 220, 2880, 1420), fill=NAVY)
    # Keep the simulator screens current while preserving the approved creative layout.
    screen_frame = (105, 427, 1101, 2592)
    panels = [
        (DOCS / "app-store/next/iphone-medium/01-zwift.png", (235, 165, 840, 1481)),
        (DOCS / "app-store/next/iphone-medium/02-buttons.png", (2923, 165, 3528, 1481)),
    ]
    for source, (left, top, right, bottom) in panels:
        with Image.open(source) as screenshot:
            screen = screenshot.crop(screen_frame).convert("RGB")
            screen = screen.resize((right - left, bottom - top), Image.Resampling.LANCZOS)
        im.paste(screen, (left, top))
    for y, line, size, color, bold in [
        (410, "VIRTUAL GEARS", 65, BLUE, True),
        (610, "Add Zwift virtual shifting", 118, WHITE, True),
        (755, "to your older Wahoo KICKR.", 118, WHITE, True),
        (940, "And add virtual shifting to riding apps", 58, WHITE, False),
        (1015, "that don't offer it themselves.", 58, WHITE, False),
        (1120, "Use a Zwift Cog and Click, or keep the cassette you already have.", 47, BLUE, False),
    ]:
        text(im, (1920, y), line, size, color, bold=bold, anchor="mm")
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
        elif i == 1:
            card = Image.new("RGBA", SIZE, (0, 0, 0, 0))
            text(card, (96, 82), "VIRTUAL GEARS   /   ILLUSTRATED RIDE", 44, BLUE)
            text(card, (96, 200), title, 126)
            text(card, (100, 395), "An easier gear for the climb.", 65, bold=False)
            text(card, (100, 815), "Tested on the KICKR V5.", 72)
            text(card, (100, 920), "Your chain stays put.", 56, BLUE, bold=False)
            ride = (Path(__file__).with_name("ride.svg")).read_text()
            clips.append(f'<div id="illustration" class="clip" style="z-index:0" data-start="{t}" '
                         f'data-duration="{length}" data-track-index="2">{ride}</div>')
        elif i == 2:
            text(card, (96, 94), "01   /   ON YOUR iPHONE OR iPAD", 45, BLUE)
            text(card, (96, 285), title, 90)
            text(card, (98, 496), "Open Virtual Gears and choose", 63, bold=False)
            text(card, (98, 575), "Shift in Zwift.", 63, bold=False)
            with Image.open(DOCS / "screenshots/zwift-riding.png") as screen:
                screen.thumbnail((430, 835), Image.Resampling.LANCZOS)
                card.paste(screen, (1510 - screen.width // 2, 66))
            text(card, (1510, 961), "App screen from simulator", 40, BLUE, anchor="mm")
        elif i == 3:
            text(card, (96, 94), "02   /   ON YOUR ZWIFT DEVICE", 45, BLUE)
            text(card, (96, 250), title, 119)
            text(card, (98, 415), "Choose Virtual Gears as the trainer.", 78, bold=False)
            text(card, (98, 520), "Pair your optional Click with Zwift.", 64, BLUE, bold=False)
            ImageDraw.Draw(card).line((100, 625, 1818, 625), fill="#396180", width=3)
            text(card, (96, 705), "BACK IN VIRTUAL GEARS", 45, BLUE)
            text(card, (96, 810), "Tap Start Shifting. Then ride.", 88)
        else:
            card = brand_card(SIZE)
            text(card, (125, 920), "On the App Store for iPhone and iPad", 55, BLUE)
        card.save(out / "assets" / f"{i}.png")
        clips.append(f'<img id="card{i}" class="clip" style="z-index:1" src="assets/{i}.png" alt="{html.escape(title)}" '
                     f'data-start="{t}" data-duration="{length}" data-track-index="1">')
        cues.append(f"{stamp(t)} --> {stamp(t + length)}\n{caption}\n")
        t += length
    (out / "index.html").write_text(f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<title>Virtual Gears channel {'ride' if shots else 'illustrated ride'}</title>
<script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
<style>*{{margin:0}}body{{background:{NAVY}}}#ride,.clip{{width:1920px;height:1080px}}
#ride{{position:relative;overflow:hidden}}.clip{{position:absolute;inset:0}}</style></head>
<body><main id="ride" data-composition-id="ride" data-start="0" data-duration="{t}" data-width="1920" data-height="1080">
{chr(10).join(clips)}</main>
<script>window.__timelines = window.__timelines || {{}};
{'' if shots else Path(__file__).with_name("ride-motion.js").read_text()}
const edit = gsap.timeline({{paused:true}});
{'' if shots else 'animateRide(edit, 6, 2.5);'}
edit.fromTo("#card4", {{opacity:0}}, {{opacity:1, duration:0.25, immediateRender:false}}, 21);
edit.to({{}}, {{duration:0.01}}, {t} - 0.01);
window.__timelines["ride"] = edit;</script></body></html>""")
    (out / "captions.vtt").write_text("\n".join(cues))
    (out / "youtube.txt").write_text(
        f"Virtual shifting for older Wahoo KICKR trainers | Virtual Gears\n\n"
        f"Add Zwift virtual shifting to your older Wahoo KICKR. "
        + ("See how to make your first shift." if shots else
           "Add virtual shifting to riding apps that don't offer it themselves. "
           "Use a Zwift Cog and Click, or keep the cassette you already have.")
        + f"\n\n"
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
