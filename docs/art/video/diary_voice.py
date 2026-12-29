"""Female voice-over for a build diary: the whole script is spoken in one pass, then the scene cuts and
word captions are timed from the audio.
usage: python diary_voice.py MODEL_DIR   (k.onnx, voices.bin; pip install kokoro-onnx soundfile faster-whisper)
Writes day1-voice.wav and day1-voice.json, which day1.js picks up."""
import difflib, json, os, pathlib, re, sys
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel
from kokoro_onnx import Kokoro

# (scene in day1.js, what she is saying when it is up): read as one script, so no line stands alone
DAY1 = [
    ("day", "So, this is day one of building my first Roblox game,"),
    ("empty", "and it's got no characters at all!"),
    ("games", "It's just quick one-on-one games,"),
    ("next", "so tell me, which one should I add next?"),
]
VOICE, SPEED = "af_heart", 1.17
# MALE=1: the story videos' narrator (docs/story/town/voice.py): short sentences, one at a time, small gaps
MALE = bool(os.environ.get("MALE"))
if MALE:
    DAY1 = [
        ("day", "This is day one of my first Roblox game."),
        ("empty", "And there are no characters. At all."),
        ("games", "Just quick one on one games."),
        ("next", "Which one should I add next?"),
    ]
    VOICE, SPEED = "am_puck", 0.95
here = pathlib.Path(__file__).parent
models = pathlib.Path(sys.argv[1])
tts = Kokoro(str(models / "k.onnx"), str(models / "voices.bin"))
ears = WhisperModel("small.en", compute_type="int8")

if MALE:
    parts = []
    for sentence in re.findall(r"[^.!?]+[.!?]", " ".join(line for _, line in DAY1)):
        one, rate = tts.create(sentence.strip(), voice=VOICE, speed=SPEED, lang="en-us")
        loud = np.nonzero(np.abs(one) > 0.01)[0]
        parts += [one[max(0, loud[0] - 500) : loud[-1] + 1500], np.zeros(int(rate * 0.12), dtype=np.float32)]
    said = np.concatenate(parts)
else:
    said, rate = tts.create(" ".join(line for _, line in DAY1), voice=VOICE, speed=SPEED, lang="en-us",
                            sentence_pause=0.1, clause_pause=0.0)
loud = np.nonzero(np.abs(said) > 0.01)[0]
said = said[max(0, loud[0] - int(0.05 * rate)) : loud[-1] + int(0.1 * rate)]
# no breath longer than LONGEST: the middle of a longer silence is cut out
LONGEST = 0.3
loud = np.nonzero(np.abs(said) > 0.01)[0]
keep = np.ones(len(said), bool)
for a, b in zip(loud[:-1], loud[1:]):
    spare = int(b - a - LONGEST * rate)
    if spare > 0:
        keep[(a + b - spare) // 2 : (a + b + spare) // 2] = False
said = said[keep]
at16k = np.interp(np.arange(0, len(said) / rate, 1 / 16000), np.arange(len(said)) / rate, said).astype("float32")
heard = [w for s in ears.transcribe(at16k, word_timestamps=True)[0] for w in s.words]

def plain(word):
    return re.sub(r"[^a-z0-9']", "", word.lower().replace("one", "1"))

# her own words, on the times whisper heard them (it may split or spell some differently)
words = [w for _, line in DAY1 for w in line.split()]
times = [None] * len(words)
match = difflib.SequenceMatcher(a=[plain(w) for w in words], b=[plain(w.word) for w in heard], autojunk=False)
for i, j, n in match.get_matching_blocks():
    for k in range(n):
        times[i + k] = float(heard[j + k].start)
known = [i for i, t in enumerate(times) if t is not None]
times = np.interp(range(len(words)), known, [times[i] for i in known])

total = round((len(said) / rate + 0.15) * 30) / 30
first = np.cumsum([0] + [len(line.split()) for _, line in DAY1])
cuts = [0.0] + [round((times[i] - 0.15) * 30) / 30 for i in first[1:-1]] + [total]
scenes = [{"scene": name, "seconds": round(cuts[n + 1] - cuts[n], 3),
           "words": [[round(float(times[i]), 3), re.sub(r"[.,?!]", "", words[i])] for i in range(first[n], first[n + 1])]}
          for n, (name, _) in enumerate(DAY1)]
sf.write(here / "day1-voice.wav", np.pad(said, (0, int(round(total * rate)) - len(said))), rate)
(here / "day1-voice.json").write_text(json.dumps(scenes, indent=1))
print(" ".join(w.word.strip() for w in heard))
print(len(said) / rate, total, [s["seconds"] for s in scenes], len(known), "of", len(words))
