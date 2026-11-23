# Virtual Gears on YouTube

Lead with the shift, then show how to get there. Cut three landscape clips from the same **physical KICKR V5 and Zwift ride**. Record with the phone mounted and a second person or fixed camera filming.

| File | Minimum usable footage | What to show |
|---|---:|---|
| `shift.mp4` | 6 s | A real gear change in Zwift. Frame its gear number before and after; use a synchronized inset for the chain staying on one sprocket. |
| `connect.mp4` | 7 s | Virtual Gears connecting on the iPhone or iPad with the Zwift shifting option selected. |
| `pair.mp4` | 8 s | The trainer pairing in Zwift on the second device, followed by **Start Shifting** in Virtual Gears. |

Trim from frame zero and leave the bottom quarter free for titles. Keep raw footage, working compositions and MP4s outside Git. The App Store simulator preview and private App Review recording are **not** substitutes for these shots.

## Preview or finish the edit

On macOS, from the repository root (Python with Pillow, `ffprobe`, `ffmpeg` and Node required):

```sh
cut="$(mktemp -d)/storyboard"
uv run --with pillow python Tools/RiderVideo/build.py "$cut"
npx --yes hyperframes@0.9.15 check "$cut"
npx --yes hyperframes@0.9.15 render "$cut" --fps 30 --no-best-effort -o "$cut/storyboard.mp4"
```

Without `--shots`, the result is a **review storyboard**, with the missing footage marked on screen. For the channel edit, choose a new output directory, add `--shots /path/to/approved-clips` to the build, and render to `ride.mp4`. The quiet, caption-led edit uses no music or source audio. Check playback with `captions.vtt` enabled, and check the gear number on a phone. `ffprobe` should report H.264, 1920 × 1080, 30 fps and 26 seconds. The same folder contains the thumbnail and upload title, description and links. No chapters are needed for this short.

After the owner approves the cut and publishes it on the dedicated channel, use its real watch URL on the homepage and README with the thumbnail and the text **Watch the first shift in Zwift**. No placeholder channel or video links. For Apple, keep the separate portrait app preview; check its mode labels against the shipping build before reuse.
