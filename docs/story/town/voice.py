"""Voice-over and one-word caption timings from script.json.
usage: python voice.py MODEL_DIR   (k.onnx, voices.bin; pip install kokoro-onnx soundfile faster-whisper; ffmpeg with rubberband)
Writes narration.wav and words.json."""
import difflib, json, pathlib, re, subprocess, sys
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
from kokoro_onnx import Kokoro

here = pathlib.Path(__file__).parent
models = pathlib.Path(sys.argv[1])
tts = Kokoro(str(models / "k.onnx"), str(models / "voices.bin"))
script = json.loads((here / "script.json").read_text())
rate, audio, scenes, at = 24000, [], [], 0.0
for key, line in script:
    start = at
    for sentence in re.findall(r"[^.!?]+[.!?]", line):
        said, rate = tts.create(sentence.strip(), voice="am_eric", speed=1.04, lang="en-us")
        sf.write(here / "s.wav", said, rate)
        # a stock voice moved up to the reference's pitch
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", here / "s.wav", "-af", "rubberband=pitch=1.2", here / "p.wav"], check=True)
        said, rate = sf.read(here / "p.wav", dtype="float32")
        loud = np.nonzero(np.abs(said) > 0.01)[0]
        said = said[max(0, loud[0] - 500) : loud[-1] + 1500]
        gap = np.zeros(int(rate * 0.12), dtype=np.float32)
        audio += [said, gap]
        at += (len(said) + len(gap)) / rate
    scenes.append({"key": key, "start": round(start, 3), "end": round(at, 3), "line": line})
(here / "s.wav").unlink(), (here / "p.wav").unlink()
full = np.concatenate(audio)
sf.write(here / "narration.wav", full, rate)

# caption times: listen to the voice, then line its words up with the script's words
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", here / "narration.wav", "-ar", "16000", here / "w.wav"], check=True)
heard = []
segments, _ = WhisperModel("small.en", compute_type="int8").transcribe(sf.read(here / "w.wav", dtype="float32")[0], word_timestamps=True)
for s in segments:
    heard += [(w.word, w.start) for w in s.words]
(here / "w.wav").unlink()
plain = lambda w: re.sub(r"[^a-z0-9]", "", w.lower())
for scene in scenes:
    words = scene["line"].split()
    near = [(plain(w), t) for w, t in heard if scene["start"] - 0.15 <= t < scene["end"] - 0.05]
    times = [None] * len(words)
    for a, b, n in difflib.SequenceMatcher(None, [plain(w) for w in words], [w for w, _ in near], autojunk=False).get_matching_blocks():
        for k in range(n):
            times[a + k] = near[b + k][1]
    known = [(-1, scene["start"])] + [(i, t) for i, t in enumerate(times) if t is not None] + [(len(words), scene["end"])]
    for (i, t), (j, u) in zip(known, known[1:]):
        for k in range(i + 1, j):
            times[k] = t + (u - t) * (k - i) / (j - i)
    scene["words"] = [[round(float(t), 3), re.sub(r"[.,!?]", "", w)] for w, t in zip(words, times)]
(here / "words.json").write_text(json.dumps(scenes, separators=(",", ":")))
print(round(len(full) / rate, 1), "s,", sum(len(s["words"]) for s in scenes), "words,", len(heard), "heard")
