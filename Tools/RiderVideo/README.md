# Virtual Gears on YouTube

No filming needed. The channel cut opens on an original **Illustrated ride**: a marker reaches the climb and the gear drops from 12 to 11. It then shows a Virtual Gears simulator screen and explains pairing on the separate Zwift device. The illustration does not recreate Zwift's interface or use gameplay footage.

## Optional filmed edition

If using footage instead, supply all three landscape clips from the same physical ride:

| File | Minimum usable footage | What to show |
|---|---:|---|
| `shift.mp4` | 6 s | A real gear change in Zwift. Frame its gear number before and after; use a synchronized inset for the chain staying on one sprocket. |
| `connect.mp4` | 7 s | Virtual Gears connecting on the iPhone or iPad with the Zwift shifting option selected. |
| `pair.mp4` | 8 s | The trainer pairing in Zwift on the second device, followed by **Start Shifting** in Virtual Gears. |

Trim from frame zero and leave the bottom quarter free for titles. Keep raw footage, working compositions and MP4s outside Git. The App Store simulator preview and private App Review recording are **not** substitutes for these shots.

## Preview or finish the edit

On macOS, from the repository root (Python with Pillow, `ffprobe`, `ffmpeg` and Node required):

```sh
cut="$(mktemp -d)/illustrated-ride"
uv run --with pillow python Tools/RiderVideo/build.py "$cut"
npx --yes hyperframes@0.9.15 check "$cut"
npx --yes hyperframes@0.9.15 render "$cut" --fps 30 --no-best-effort -o "$cut/ride.mp4"
```

The default output is the illustrated edit. To use approved clips instead, choose a new output directory and add `--shots /path/to/approved-clips`. The quiet, caption-led edit uses no music or source audio. Check playback with `captions.vtt` enabled, and check the gear number on a phone. `ffprobe` should report H.264, 1920 × 1080, 30 fps and 26 seconds. The same folder contains the thumbnail and upload title, description and links.

After the owner approves the cut and publishes it on the dedicated channel, use its real watch URL on the homepage and README with the thumbnail and the text **Watch the first shift in Zwift**. No placeholder channel or video links. For Apple, keep the separate portrait app preview; check its mode labels against the shipping build before reuse.
