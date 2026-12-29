#!/usr/bin/env python3
"""Narrate a reel script with Fish Audio. Lines starting with # are notes and are not read.

    python3 reels/fish_tts.py reels/scripts/missing-brother.txt out.wav [--voice VOICE_ID]

The key comes from $FISH_API_KEY or ~/.config/fishaudio/key. Never put it in the repo.
The default model is paid ($15 per million bytes of text). --model s3-pro-free costs nothing.
"""
import argparse, json, os, sys, urllib.error, urllib.request

p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("script")
p.add_argument("out")
p.add_argument("--voice", help="Fish reference_id from the voice library")
p.add_argument("--model", default="s3-pro", choices=["s3-pro", "s3-pro-free"])
a = p.parse_args()

key = os.environ.get("FISH_API_KEY", "").strip()
key_file = os.path.expanduser("~/.config/fishaudio/key")
if not key and os.path.isfile(key_file):
    key = open(key_file).read().strip()
if not key:
    sys.exit("No key. Set FISH_API_KEY or put the key in ~/.config/fishaudio/key")

text = " ".join(l.strip() for l in open(a.script, encoding="utf-8") if l.strip() and not l.startswith("#"))
body = {"text": text, "format": "wav"}
if a.voice:
    body["reference_id"] = a.voice
req = urllib.request.Request(
    "https://api.fish.audio/v1/tts",
    data=json.dumps(body).encode(),
    headers={"Authorization": "Bearer " + key, "Content-Type": "application/json", "model": a.model},
)
try:
    audio = urllib.request.urlopen(req, timeout=300).read()
except urllib.error.HTTPError as e:
    sys.exit(f"Fish Audio error {e.code}: {e.read().decode(errors='replace')[:300]}")
with open(a.out, "wb") as f:
    f.write(audio)
print(f"wrote {a.out} ({len(text.encode())} bytes of text)")
