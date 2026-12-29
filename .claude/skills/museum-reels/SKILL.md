---
name: museum-reels
description: Make "In this town..." story reels that promote Museum Hide-and-Seek. Use when asked to write, voice, animate or finish a promo reel, short or TikTok for the game.
---

# Museum reels

## What the popular ones do (checked 2026-12-29, YouTube and Instagram)
- One strange town rule in the first sentence, shown on screen at once.
- A narrator you care about, a problem, a twist at the end. A story, not a list of game features.
- Big readable faces: cry, shock, smile. Close-up after every surprise. No masked or blank heads.
- A new angle or place about every 1 to 2 seconds; the camera always moves.
- One-word captions, sound effects on every hit, warm lighting, detailed sets.
- Our first reels (recorded in Studio) failed on all of these but captions.

Stories are original. No copied plots, characters or music from other creators.
The game is named in the post caption, not inside the story.

## Tools
- Scripts: `reels/scripts/*.txt` (`#` lines are notes).
- Animation: [Roblox-shorts-kit](https://github.com/kuorwel/Roblox-shorts-kit) (MIT), pinned to commit
  `2560eb63354bde16f31b01a2658259a12058494f`. Read its `SKILL.md` and `engine/PLAYBOOK.md` first.
  Clone it outside this repo; do not copy it in. Read the diff before moving the pin.
- Needs Blender 5.2+, ffmpeg, Python 3.10 to 3.13. A dedicated GPU renders much faster.
- Setup: `python setup.py --no-music`. Without that flag it downloads a third party's song from
  YouTube. Use only music we have the right to use.

## Steps for one reel
1. Copy the script to `<workspace>/videos/<slug>/script.txt`.
2. Sounds: `python3 reels/make_sfx.py <workspace>/sfx`. For cue names the kit has no level for,
   add `{"gain": -3}` to `<workspace>/sfx/pack.json`.
3. Voice: `python3 reels/fish_tts.py reels/scripts/<slug>.txt <workspace>/videos/<slug>/audio/raw.wav`.
   Skip the kit's `tts.py`; carry on from its "Voice processing" step.
4. Shots, preview, render, finish: as in the kit's `SKILL.md`.
5. Watch and listen to the final file before posting. A person posts it.

## Keys
Fish Audio key: `FISH_API_KEY` or `~/.config/fishaudio/key`. Never commit, print or paste it in chat.
