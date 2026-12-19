# Virtual Gears on YouTube

No Zwift filming needed. The channel cut opens on an original **Illustrated ride**, followed by large captures of the actual Virtual Gears app running in the simulator. The Zwift interface is not recreated. The video has a locally generated voiceover, subtitles visible in the video, and a matching WebVTT file for the upload.

## Optional filmed edition

If using footage instead, supply all three landscape clips from the same physical ride:

| File | Minimum usable footage | What to show |
|---|---:|---|
| `shift.mp4` | 6 s | A real gear change in Zwift. Frame its gear number before and after; use a synchronized inset for the chain staying on one sprocket. |
| `connect.mp4` | 7 s | Virtual Gears connecting on the iPhone or iPad with **Shift in Zwift** selected. |
| `pair.mp4` | 8 s | The trainer pairing in Zwift on the second device, followed by **Start Shifting** in Virtual Gears. |

Trim from frame zero and leave the bottom quarter free for titles. Keep raw footage, working compositions and MP4s outside Git. The App Store simulator preview and private App Review recording are **not** substitutes for these shots.

## Narrated preview

The narration follows the approved positioning: Zwift virtual shifting for older KICKRs, virtual shifting for other riding apps that lack it, and the choice to keep the cassette or use a Cog and Click. It uses the locally installed Kokoro voice environment from Picard Code. It requires Python with `kokoro-onnx`, `numpy`, the Kokoro model and its voices file, plus `ffmpeg` and Node. From the repository root on macOS:

```sh
cut="$(mktemp -d)/narrated-ride"
python3 Tools/RiderVideo/narrated.py "$cut" --voice-python "$HOME/.picard-code/voice/bin/python3"
npx --yes hyperframes@0.9.15 check "$cut"
npx --yes hyperframes@0.9.15 render "$cut" --fps 30 --no-best-effort -o "$cut/render.mp4"
ffmpeg -i "$cut/render.mp4" -c:v copy -af "loudnorm=I=-16:LRA=11:TP=-1.5" -c:a aac -b:a 192k "$cut/ride.mp4"
```

The app screens are `docs/screenshots/zwift-ready.png` and `docs/screenshots/riding.png`, captured from the actual iOS app using debug fixtures. They are explicitly labelled as simulator screens; no image claims to show a physical ride or Zwift's interface. The route, rider and virtual-gear indicator are original illustrations. The end card uses the actual app icon. Each voiced line has matching on-screen subtitles and a WebVTT cue. The final card has a locally generated, scan-verified QR code to the official App Store listing. Check the mix and phone-size readability before publishing. The video copy includes the V5-tested evidence and presents the Cog and Click as optional.

The earlier silent storyboard remains available through `build.py`; it is not the narrated preview.

After the owner approves the cut and publishes it on the dedicated channel, use its real watch URL on the homepage and README with the thumbnail and the text **Watch the first shift in Zwift**. No placeholder channel or video links. For Apple, keep the separate portrait app preview; check its mode labels against the shipping build before reuse.

## Rider artwork

On macOS with Pillow installed, run `python3 Tools/RiderVideo/build.py "$(mktemp -d)/storyboard" --refresh-art` from the repository root. This also rebuilds the README banner, homepage preview and local App Store header and search artwork from `docs/logo.png` and the original `docs/screenshots/` simulator captures. It does not upload them.
