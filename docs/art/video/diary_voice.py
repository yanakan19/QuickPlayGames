"""Female voice-over for a build diary: one sentence per scene, with word times for captions.
usage: python diary_voice.py MODEL_DIR   (k.onnx, voices.bin; pip install kokoro-onnx soundfile faster-whisper)
Writes day1-voice.wav and day1-voice.json, which day1.js picks up."""
import json, pathlib, re, subprocess, sys
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
from kokoro_onnx import Kokoro

# (scene in day1.js, shortest it may be in seconds, what she says)
DAY1 = [
    ("home", 3.0, "My first Roblox game has zero characters."),
    ("four", 2.8, "No walking, no map."),
    ("chess", 3.2, "Just games you play against one person."),
    ("popup", 4.0, "You pick one, and you're in."),
    ("cup", 3.0, "I build it with AI help."),
    ("ttt", 3.2, "Which game should I add next?"),
]
here = pathlib.Path(__file__).parent
models = pathlib.Path(sys.argv[1])
tts = Kokoro(str(models / "k.onnx"), str(models / "voices.bin"))
ears = WhisperModel("small.en", compute_type="int8")
audio, scenes, at = [], [], 0.0
for stage, least, line in DAY1:
    said, rate = tts.create(line, voice="af_heart", speed=1.05, lang="en-us")
    loud = np.nonzero(np.abs(said) > 0.01)[0]
    said = said[max(0, loud[0] - 500) : loud[-1] + 1500]
    seconds = round(max(least, len(said) / rate + 0.5) * 30) / 30
    sf.write(here / "w.wav", said, rate)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", here / "w.wav", "-ar", "16000", here / "x.wav"], check=True)
    heard = [w for s in ears.transcribe(sf.read(here / "x.wav", dtype="float32")[0], word_timestamps=True)[0] for w in s.words]
    words = line.split()
    step = len(said) / rate / len(words)
    times = [float(w.start) for w in heard] if len(heard) == len(words) else [i * step for i in range(len(words))]
    scenes.append({"stage": stage, "seconds": seconds, "words": [[round(at + t, 3), re.sub(r"[.,?!]", "", w)] for t, w in zip(times, words)]})
    audio.append(np.pad(said, (0, int(round(seconds * rate)) - len(said))))
    at += seconds
(here / "w.wav").unlink(), (here / "x.wav").unlink()
sf.write(here / "day1-voice.wav", np.concatenate(audio), rate)
(here / "day1-voice.json").write_text(json.dumps(scenes, indent=1))
print([s["seconds"] for s in scenes], round(at, 1))
