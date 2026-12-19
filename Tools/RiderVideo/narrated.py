"""Assemble the narrated rider cut from app captures and locally generated voice."""

import argparse
import html
import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
END = 35.2
SCENES = [
    (0, 6.2, "hook", "AN ILLUSTRATED RIDE", "Add Zwift virtual<br>shifting.", "For older Wahoo KICKRs. Tested on the KICKR V5.", None),
    (6.2, 6.2, "connect", "01  /  CONNECT", "Keep your<br>cassette.", "The Cog and Click are optional. Virtual Gears runs on your iPhone or iPad.", "zwift-ready.png"),
    (12.4, 6.3, "pair", "02  /  PAIR", "Shift in Zwift.", "Start here for Zwift, ROUVY or RealVelo. Pair your Click with the riding app.", "pairing.svg"),
    (18.7, 7.8, "ride", "03  /  SHIFT", "Shift in<br>Virtual Gears.", "For other apps, use the buttons or pair your Click with Virtual Gears.", "riding.png"),
    (26.5, 8.7, "download", "YOUR NEXT RIDE STARTS HERE", "Use a Cog and Click.<br>Or keep your cassette.", "Scan the code to get Virtual Gears.", "app-store-qr.png"),
]


def stamp(seconds):
    ms = round(seconds * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02}.{ms % 1000:03}"


def build(output, voice_python):
    output.mkdir(parents=True, exist_ok=False)
    assets = output / "assets"
    assets.mkdir()
    for image in ("zwift-ready.png", "riding.png"):
        shutil.copyfile(ROOT / "docs/screenshots" / image, assets / image)
    shutil.copyfile(ROOT / "VirtualGearsProduct/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png",
                    assets / "app-icon.png")
    shutil.copyfile(HERE / "pairing.svg", assets / "pairing.svg")
    subprocess.run(["swift", str(HERE / "make_qr.swift"), str(assets / "app-store-qr.png")], check=True)
    subprocess.run([voice_python, str(HERE / "narrate.py"), str(assets)], check=True)
    takes = json.loads((assets / "voice.json").read_text())
    captions, audio, cues = [], [], ["WEBVTT\n"]
    for i, take in enumerate(takes):
        start = take["start"]
        duration = take["duration"]
        limit = (takes[i + 1]["start"] if i + 1 < len(takes) else END) - 0.1
        if start + duration > limit:
            raise ValueError(f"Narration take {i + 1} overlaps the next line ({start + duration:.2f}s)")
        end = min(start + max(duration, 2.4), limit)
        cue = html.escape(take["caption"])
        captions.append(
            f'<div id="subtitle{i}" class="clip subtitle" data-start="{start}" data-duration="{end - start:.3f}" '
            f'data-track-index="3"><span>{cue}</span></div>')
        audio.append(f'<audio id="audio{i}" class="clip" src="assets/{take["file"]}" '
                     f'data-start="{start}" data-duration="{duration:.3f}" data-track-index="4"></audio>')
        cues.append(f'{stamp(start)} --> {stamp(end)}\n{take["caption"]}\n')
    scenes = []
    for start, duration, name, eyebrow, heading, detail, image in SCENES:
        if image == "pairing.svg":
            phone = ('<div class="diagram"><img src="assets/pairing.svg" alt="The separate Zwift device pairs '
                     'with Virtual Gears as the trainer and the optional Click as the controller. Virtual Gears connects to the KICKR."></div>')
        elif image == "app-store-qr.png":
            phone = ('<div class="qr-card"><img src="assets/app-store-qr.png" alt="Scan to open Virtual Gears on the App Store">'
                     '<div class="qr-label">SCAN TO DOWNLOAD</div><div class="qr-store">Virtual Gears · App Store</div></div>')
        else:
            phone = (f'<div class="phone"><img src="assets/{image}" alt="Real Virtual Gears app screen from the iOS simulator"></div>'
                     '<div class="sim-label">REAL APP SCREEN · SIMULATOR</div>') if image else ""
        graphic = (HERE / "ride.svg").read_text() if name == "hook" else ""
        brand = ('<div class="brand"><img src="assets/app-icon.png" alt="">'
                 '<span>VIRTUAL GEARS</span></div>') if name == "download" else ""
        scenes.append(
            f'<section id="{name}" class="clip scene {name}" data-start="{start}" '
            f'data-duration="{duration}" data-track-index="1">'
            f'<div class="copy"><div class="eyebrow">{eyebrow}</div>'
            f'<h1>{heading}</h1><p>{detail}</p></div>{phone}{brand}'
            + (f'<div class="route">{graphic}</div>' if graphic else "")
            + '</section>')
    animation = []
    for start, duration, name, *_ in SCENES:
        animation.append(f'edit.fromTo("#{name} .copy", {{opacity:0, y:35}}, '
                         f'{{opacity:1, y:0, duration:0.6, ease:"power2.out"}}, {start});')
        animation.append(f'edit.to("#{name} .phone img", {{scale:1.045, y:-16, duration:{duration}, ease:"none"}}, {start});'
                         if name in ("connect", "ride") else "")
        animation.append(f'edit.fromTo("#{name} .qr-card", {{opacity:0, scale:.92, y:24}}, '
                         f'{{opacity:1, scale:1, y:0, duration:.7, ease:"back.out(1.3)"}}, {start + .2});'
                         if name == "download" else "")
    animation.append("animateRide(edit, 6.2, 3.4);")
    ride_motion = (HERE / "ride-motion.js").read_text()
    (output / "index.html").write_text(f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Virtual Gears — illustrated ride</title>
<script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
<style>
*{{box-sizing:border-box}} body{{margin:0;background:#081b31;color:white;font-family:-apple-system,BlinkMacSystemFont,"Helvetica Neue",sans-serif}}
#film{{position:relative;width:1920px;height:1080px;overflow:hidden}}
.scene{{position:absolute;inset:0;background:linear-gradient(125deg,#0a1c33,#173d5c);overflow:hidden}}
.scene:before{{content:"";position:absolute;left:0;top:0;width:16px;height:100%;background:#75c7fc}}
.scene:after{{content:"";position:absolute;left:0;bottom:0;height:6px;width:100%;background:#213f58}}
.copy{{position:absolute;left:120px;top:205px;width:970px;z-index:3}}
.eyebrow{{font-size:29px;font-weight:700;letter-spacing:5px;color:#8bd5ff}}
h1{{font-size:117px;letter-spacing:-4px;line-height:.98;margin:44px 0 32px}}
p{{font-size:43px;line-height:1.34;color:#dfedf7;max-width:920px}}
.phone{{position:absolute;top:28px;right:125px;width:520px;height:1024px;background:#eef0f6;border:9px solid #172e43;border-radius:41px;overflow:hidden;box-shadow:0 26px 100px #030e1c;z-index:2}}
.phone img{{display:block;width:100%;height:100%;object-fit:contain;transform-origin:center}}
.sim-label{{position:absolute;z-index:4;right:146px;top:51px;background:#102e47;color:white;font-size:28px;padding:11px 15px;letter-spacing:2px;border-radius:4px}}
.route{{position:absolute;inset:0;z-index:1;pointer-events:none}} .route svg{{width:100%;height:100%}}
.hook .copy{{top:112px;width:880px}}
.hook .eyebrow{{color:#ffd681}}
.hook h1{{font-size:122px}}
.hook p{{font-size:41px;max-width:760px}}
.pair .copy{{top:214px;width:900px}}
.diagram{{position:absolute;right:116px;top:215px;width:760px;height:640px;z-index:2}}
.diagram img{{width:100%;height:100%}}
.download .copy{{top:265px;width:1100px}}
.download .eyebrow{{color:#ffd681}}
.brand{{position:absolute;left:120px;top:104px;display:flex;align-items:center;gap:24px;
       color:#dceeff;font-size:32px;font-weight:700;letter-spacing:3px}}
.brand img{{width:100px;height:100px;border-radius:22px}}
.qr-card{{position:absolute;right:155px;top:170px;width:480px;padding:27px 27px 28px;background:#fff;border-radius:28px;box-shadow:0 28px 95px #030e1c;z-index:4;text-align:center}}
.qr-card img{{width:100%;display:block;border-radius:8px}}
.qr-label{{padding-top:17px;color:#102840;font-size:28px;font-weight:700;letter-spacing:3px}}
.qr-store{{padding-top:6px;color:#46627a;font-size:28px}}
.subtitle{{position:absolute;z-index:8;bottom:42px;left:68px;right:790px;text-align:center}}
.subtitle span{{background:rgba(0,0,0,.9);padding:14px 24px;border-radius:9px;font-size:43px;line-height:1.32;font-weight:650;box-decoration-break:clone}}
</style></head>
<body><main id="film" data-composition-id="ride" data-start="0" data-duration="{END}" data-width="1920" data-height="1080">
{chr(10).join(scenes + captions + audio)}
</main><script>window.__timelines = window.__timelines || {{}};
{ride_motion}
const edit = gsap.timeline({{paused:true}});
{chr(10).join(animation)}
edit.to({{}}, {{duration:.01}}, {END - .01});
window.__timelines["ride"] = edit;</script></body></html>""")
    (output / "captions.vtt").write_text("\n".join(cues))
    (output / "youtube.txt").write_text(
        "Virtual shifting for older Wahoo KICKR trainers | Virtual Gears\n\n"
        "Add Zwift virtual shifting to your older Wahoo KICKR, and add virtual shifting to riding apps that don't offer it themselves. The KICKR V5 has been tested. Use a Zwift Cog and Click, or keep the cassette you already have.\n\n"
        "For Zwift, ROUVY and RealVelo, choose Shift in Zwift and pair your optional Click with the riding app. For other apps, choose Shift in Virtual Gears and pair the Click with Virtual Gears.\n\n"
        "The climb is an original illustration. The app screens are from the Virtual Gears iOS simulator.\n\n"
        "Get Virtual Gears: https://apps.apple.com/app/virtual-gears/id6798974307\n"
        "First ride: https://sbroenne.github.io/VirtualGears/first-ride/\n\n"
        "Scan the code at the end of the video to open the App Store on your phone.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    parser.add_argument("--voice-python", required=True, help="Python with kokoro-onnx and numpy")
    args = parser.parse_args()
    if ROOT == args.output.resolve() or ROOT in args.output.resolve().parents:
        parser.error("Choose an output folder outside the checkout")
    build(args.output, args.voice_python)
