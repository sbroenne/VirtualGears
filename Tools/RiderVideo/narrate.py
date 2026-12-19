"""Generate the timed, local voiceover for the Virtual Gears video."""

import json
import sys
import wave
from pathlib import Path

import numpy as np
from kokoro_onnx import Kokoro

output = Path(sys.argv[1])
models = Path.home() / ".picard-code/voice/models"
voice = Kokoro(str(models / "kokoro-v1.0.onnx"), str(models / "voices-v1.0.bin"))

# Starts are matched to the animation beats in narrated.py.
lines = [
    (0.4, "Add Zwift virtual shifting to your older Wahoo KICKR.",
     "Add Zwift virtual shifting to your older Wahoo KICKR."),
    (4.0, "The KICKR V5 has been tested.",
     "The KICKR V five has been tested."),
    (6.6, "Keep your existing cassette.",
     "Keep your existing cassette."),
    (9.5, "A Zwift Cog and Click are optional.",
     "A Zwift Cog and Click are optional."),
    (13.1, "Pair Virtual Gears as the trainer in Zwift.",
     "Pair Virtual Gears as the trainer in Zwift."),
    (16.3, "Pair your Click with Zwift.",
     "Pair your Click with Zwift."),
    (20.2, "Add shifting to other riding apps.",
     "Add shifting to other riding apps."),
    (23.2, "Use the buttons or pair your Click with Virtual Gears.",
     "Use the buttons or pair your Click with Virtual Gears."),
    (28.2, "Scan the code with your phone.",
     "Scan the code with your phone."),
    (30.7, "Find Virtual Gears on the App Store.",
     "Find Virtual Gears on the App Store."),
]
metadata = []
for index, (start, caption, spoken) in enumerate(lines):
    samples, rate = voice.create(spoken, voice="af_heart", speed=1.0, lang="en-us")
    filename = f"voice-{index}.wav"
    with wave.open(str(output / filename), "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(rate)
        target.writeframes((np.clip(samples, -1, 1) * 32767).astype("<i2").tobytes())
    metadata.append(
        {"start": start, "caption": caption, "file": filename, "duration": len(samples) / rate}
    )
(output / "voice.json").write_text(json.dumps(metadata, indent=2))
