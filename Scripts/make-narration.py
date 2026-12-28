#!/usr/bin/env python3
"""Generate the World Time hero narration (web/audio/hero-narration.mp3) with VoiceStudio's local API, line by line,
then join the lines with short pauses and print the cue timings. Paste the printed JSON into CUES in
web/index.html. Needs VoiceStudio running (its local API, port 3900). From the repository folder:
    python3 Scripts/make-narration.py > cues.json
"""
import json, subprocess, sys, os, urllib.request, uuid

OUT = sys.argv[1] if len(sys.argv) > 1 else "web/audio/hero-narration.mp3"
WORK = os.path.join(os.environ.get("TMPDIR", "/tmp"), "worldtime-narration")
os.makedirs(WORK, exist_ok=True)
GAP = 0.45                   # seconds of silence between lines

# (caption, spoken text, [(seconds after line start, action), ...])
LINES = [
    ("This is World Time. Up to three clocks, right in your Mac's menu bar.",
     "This is World Time. Up to three clocks, right in your Mac's menu bar.",
     [(0.0, "reset"), (2.4, "pulse")]),
    ("Each clock shows a flag, a short time zone name, or both.",
     "Each clock shows a flag, a short time zone name, or both.",
     [(0.9, "label:flag"), (2.1, "label:abbreviation"), (3.4, "label:both")]),
    ("Need another city? Search by city, country or time zone, like Sydney.",
     "Need another city? Search by city, country, or time zone, like Sydney.",
     [(0.6, "picker:open"), (3.0, "picker:type"), (4.6, "picker:choose")]),
    ("Click any clock to see all your zones, with the date and how far ahead or behind each one is.",
     "Click any clock to see all your zones, with the date, and how far ahead or behind each one is.",
     [(0.4, "menu:open"), (1.6, "rows")]),
    ("Planning a call? Drag Time travel and every zone moves with it, up to a day ahead or back.",
     "Planning a call? Drag time travel, and every zone moves with it, up to a day ahead or back.",
     [(0.9, "slide:300"), (3.0, "slide:600"), (5.0, "slide:540")]),
    ("Click a row to copy that time, ready to paste into an invite.",
     "Click a row to copy that time, ready to paste into an invite.",
     [(0.6, "copy")]),
    ("Rather keep a clock out of the menu bar? Switch it off. It still shows up in this list.",
     "Rather keep a clock out of the menu bar? Switch it off. It still shows up in this list.",
     [(2.6, "hide")]),
    ("World Time is free. No account, no trial, nothing collected. Just download it and glance up.",
     "World Time is free. No account, no trial, nothing collected. Just download it, and glance up.",
     [(0.3, "now")]),
]

def gen(i, text):
    path = f"{WORK}/{i:02d}.wav"
    boundary = uuid.uuid4().hex
    fields = {"text": text, "language": "English", "profile_id": "c5f11df0", "seed": "42"}
    body = b"".join(
        f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode() for k, v in fields.items()
    ) + f"--{boundary}--\r\n".encode()
    req = urllib.request.Request("http://127.0.0.1:3900/generate", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={boundary}"})
    with urllib.request.urlopen(req, timeout=300) as r, open(path, "wb") as f:
        f.write(r.read())
    return path

def dur(path):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                          "-of", "csv=p=0", path]).decode().strip())

silence = f"{WORK}/gap.wav"
subprocess.check_call(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i",
                       "anullsrc=r=24000:cl=mono", "-t", str(GAP), "-c:a", "pcm_s16le", silence])
cues, parts, t = [], [], 0.0
for i, (caption, spoken, actions) in enumerate(LINES):
    p = gen(i, spoken)
    d = dur(p)
    print(f"line {i}: {d:.2f}s", file=sys.stderr)
    cues.append({"t": round(t, 2), "line": i, "text": caption})
    for off, act in actions:
        cues.append({"t": round(t + off, 2), "do": act})
    parts += [p, silence]
    t += d + GAP
lst = f"{WORK}/list.txt"
with open(lst, "w") as f:
    f.writelines(f"file '{p}'\n" for p in parts[:-1])
subprocess.check_call(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst,
                       "-ac", "1", "-ar", "24000", "-b:a", "64k", OUT])
cues.sort(key=lambda c: (c["t"], "do" in c))
print(json.dumps(cues))
print(f"total {dur(OUT):.2f}s", file=sys.stderr)
