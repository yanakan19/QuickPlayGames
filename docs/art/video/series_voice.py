"""The male narrator for Days 3 to 11 (series.js), with each word's time for the captions.
usage: python series_voice.py MODEL_DIR WORK"""
import difflib, json, pathlib, re, sys
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
from kokoro_onnx import Kokoro

LINES = {
    3: "Day three. Aim, lock in, and try to stay on the ice.",
    4: "Day four. I rebuilt basketball, so it actually looks like basketball.",
    5: "Day five. Pick a corner. The keeper is waiting.",
    6: "Day six. Slice the fruit. Do not slice the bomb.",
    7: "Day seven. Line it up, pick your power, and pot it.",
    8: "Day eight. Fewest shots wins. Sounds easy.",
    9: "Day nine. Their ships are hiding. Where would you fire?",
    10: "Day ten. One grid. How many words can you find?",
    11: "Day eleven. Two classics. Which one can you beat me at?",
}
models, work = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
work.mkdir(parents=True, exist_ok=True)
tts = Kokoro(str(models / "k.onnx"), str(models / "voices.bin"))
ears = WhisperModel("small.en", compute_type="int8")
plain = lambda w: re.sub(r"[^a-z0-9']", "", w.lower())
for day, line in LINES.items():
    parts = []
    for sentence in re.findall(r"[^.!?]+[.!?]", line):
        one, rate = tts.create(sentence.strip(), voice="am_puck", speed=0.95, lang="en-us")
        loud = np.nonzero(np.abs(one) > 0.01)[0]
        parts += [one[max(0, loud[0] - 500) : loud[-1] + 1500], np.zeros(int(rate * 0.12), dtype=np.float32)]
    said = np.concatenate(parts)
    at16k = np.interp(np.arange(0, len(said) / rate, 1 / 16000), np.arange(len(said)) / rate, said).astype("float32")
    heard = [w for s in ears.transcribe(at16k, word_timestamps=True)[0] for w in s.words]
    words = line.split()
    times = [None] * len(words)
    match = difflib.SequenceMatcher(a=[plain(w) for w in words], b=[plain(w.word) for w in heard], autojunk=False)
    for i, j, n in match.get_matching_blocks():
        for k in range(n):
            times[i + k] = float(heard[j + k].start)
    known = [i for i, t in enumerate(times) if t is not None]
    times = np.interp(range(len(words)), known, [times[i] for i in known])
    end = len(said) / rate
    said_words = [[round(float(t), 3), re.sub(r"[.,?!]", "", w)] for t, w in zip(times, words)]
    said_words.append([round(end + 0.2, 3), ""])  # the captions go once he has finished
    sf.write(work / f"voice{day}.wav", said, rate)
    (work / f"voice{day}.json").write_text(json.dumps({"words": said_words}))
    print(day, round(end, 1))
