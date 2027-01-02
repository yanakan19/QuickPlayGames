"""Narration for the preview, one sentence at a time, so captions match the voice exactly.
usage: python voice.py MODEL_DIR   (kokoro-v1.0.onnx as k.onnx and voices.bin; pip install kokoro-onnx soundfile)
Writes narration.wav and narration.json."""
import json, pathlib, re, sys
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

here = pathlib.Path(__file__).parent
models = pathlib.Path(sys.argv[1])
tts = Kokoro(str(models / "k.onnx"), str(models / "voices.bin"))
lines = re.findall(r'reference only\): "(.*)"', (here / "EP01-video-prompts.md").read_text())
audio, scenes, rate = [], [], 24000
for n, line in enumerate(lines):
    at, parts = 0.0, []
    for sentence in re.findall(r"[^.!?]+[.!?]", line):
        said, rate = tts.create(sentence.strip(), voice="am_puck", speed=0.9, lang="en-us")
        loud = np.nonzero(np.abs(said) > 0.01)[0]  # trim the silence at both ends
        said = said[max(0, loud[0] - 600) : loud[-1] + 1800]
        gap = np.zeros(int(rate * 0.1), dtype=said.dtype)
        parts.append([round(at, 3), sentence.strip()])
        audio += [said, gap]
        at += (len(said) + len(gap)) / rate
    if n == len(lines) - 1:  # room for the last words before the end screen
        audio.append(np.zeros(int(rate * 0.45), dtype=audio[-1].dtype))
        at += 0.45
    scenes.append({"seconds": round(at, 3), "parts": parts})
sf.write(here / "narration.wav", np.concatenate(audio), rate)
(here / "narration.json").write_text(json.dumps(scenes, indent=1))
print([s["seconds"] for s in scenes], round(sum(s["seconds"] for s in scenes), 1))
