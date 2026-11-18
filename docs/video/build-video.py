#!/usr/bin/env python3
"""Build the newcomer introduction video for the soundbooth.

    python3 docs/video/build-video.py            -> ~/Videos/soundbooth-intro.mp4
    python3 docs/video/build-video.py --voice X  -> use another Piper voice model (.onnx)
    python3 docs/video/build-video.py --engine clone [--ref clip.wav] [--out file.mp4]
                                                  -> narrate in a cloned voice (Chatterbox, clone-tts.py);
                                                     default reference: the operator's clip (with consent)

Pipeline: each narration line below is one visual step (what appears, what is highlighted, the caption).
  1. Piper speaks every line (cached by text, so only changed lines are re-spoken).
  2. Timing comes from the real audio lengths: line + a short pause (longer at the end of a chapter).
  3. render.js (headless Chromium) draws only the transition frames of each step from scenes.html;
     ffmpeg holds the last frame for the rest of the line, then muxes the narration.
Re-run after editing the lines; the output is reproducible. Keep the content in step with SYSTEM-STATE.md and
portal/field-guide.html. Never run while a service is live (it uses several CPU cores for a few minutes).
"""
import argparse, hashlib, json, os, subprocess, sys, wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOME = Path.home()
VENV = HOME / ".local/share/soundbooth/tts-venv/bin/piper"
VOICE = HOME / ".local/share/soundbooth/tts-voices/en_US-lessac-high.onnx"
WORK = HOME / ".cache/soundbooth-video"
OUT = HOME / "Videos/soundbooth-intro.mp4"
CLONE_PY = HOME / ".local/share/soundbooth/clone-venv/bin/python"
CLONE_REF = HOME / ".local/share/soundbooth/voice-ref/operator-ref.wav"
FPS = 30
TRANS = 0.6            # seconds of animation at the start of each line
GAP, CH_GAP, LEAD = 0.45, 1.1, 0.8

# (chapter title or None, scene, ids that appear, ids highlighted, narration)
C = None
LINES = [
 ("Welcome", "sc-title", ["t-eyebrow", "t-h"], [], "Welcome to the soundbooth."),
 (C, "sc-title", ["t-p"], [], "In about five minutes you'll see how sound, slides, the camera and the livestream fit together, what happens by itself on a Sunday, and what to do if something looks wrong."),
 (C, "sc-title", ["t-legend"], [], "The colours help you follow along: amber is sound, teal is picture, pink is the livestream, and blue is the automatic part."),

 ("The three main boxes", "sc-flow", [], [], "Part one. The three main boxes."),
 (C, "sc-flow", ["board"], ["board"], "The mixing board handles all the sound in the room."),
 (C, "sc-flow", ["atem"], ["atem"], "The ATEM is a video switcher. It chooses whether people see the camera or the slides, and it records the service."),
 (C, "sc-flow", ["pc"], ["pc"], "And the booth computer runs the slides, sends the livestream, and drives the TVs outside the sanctuary."),

 ("Follow the sound", "sc-flow", [], [], "Part two. Follow the sound."),
 (C, "sc-flow", ["mics", "w-mics"], ["mics", "w-mics", "board"], "Microphones and instruments go into stage boxes, and from there over a network cable to the mixing board."),
 (C, "sc-flow", ["speakers", "w-speakers", "inears", "w-inears"], ["board", "speakers", "w-speakers", "inears", "w-inears"], "The board sends the house mix to the speakers, and each musician sets their own in-ear mix."),
 (C, "sc-flow", [], ["mics", "w-mics", "board", "w-speakers", "speakers"], "Live sound never goes through the computer."),
 (C, "sc-flow", ["w-ch21"], ["pc", "w-ch21", "board"], "The computer only adds its own playback, like walk-in music or the sound of a video, on channel twenty-one of the board."),

 ("Follow the picture", "sc-flow", [], [], "Part three. Follow the picture."),
 (C, "sc-flow", ["camera", "w-cam"], ["camera", "w-cam", "atem"], "The camera is controlled from the booth. Its picture goes into the ATEM as camera two."),
 (C, "sc-flow", ["w-dp2"], ["pc", "w-dp2", "atem"], "FreeShow, the slide program on the computer, goes into the ATEM as camera three."),
 (C, "sc-flow", ["mv", "w-mv"], ["atem", "w-mv", "mv"], "The ATEM's first output is the multiview monitor in the booth, which shows every input at once."),
 (C, "sc-flow", ["front", "w-front"], ["atem", "w-front", "front"], "Its second output feeds the two big TVs at the front. Usually that's the slides, and you can switch it to the camera when it's wanted."),
 (C, "sc-flow", ["ssd", "w-ssd"], ["atem", "w-ssd", "ssd"], "While the stream is live, the ATEM also records the service to its own disk."),

 ("The livestream", "sc-flow", [], [], "Part four. The livestream."),
 (C, "sc-flow", ["w-mix"], ["board", "w-mix", "atem"], "The board sends its own stereo stream mix to the ATEM, on FlexMixes one and two, so online viewers hear a mix made for them."),
 (C, "sc-flow", ["w-usb"], ["atem", "w-usb", "pc"], "The ATEM passes its program picture and sound to the computer over USB."),
 (C, "sc-flow", ["subsplash", "w-net"], ["pc", "w-net", "subsplash"], "The computer sends that to Subsplash over the internet. That's what online viewers watch."),
 (C, "sc-flow", [], ["pc", "w-net", "subsplash"], "If the internet hiccups, it reconnects by itself, usually within about ten seconds."),

 ("The computer's four screens", "sc-flow", [], [], "Part five. The computer's four screens."),
 (C, "sc-flow", ["booth", "w-dp1"], ["pc", "w-dp1", "booth"], "Screen one is the booth monitor in front of you."),
 (C, "sc-flow", [], ["pc", "w-dp2", "atem"], "Screen two is FreeShow's main output, which goes into the ATEM."),
 (C, "sc-flow", ["stage", "w-dp3"], ["pc", "w-dp3", "stage"], "Screen three is the stage TV on the back wall, so whoever is speaking can see the current and next slide."),
 (C, "sc-flow", ["overflow", "w-dp4"], ["pc", "w-dp4", "overflow"], "Screen four is the two overflow TVs in the chapel and fellowship area. They show the service, with its sound."),

 ("Your desk", "sc-desk", ["d-bar"], [], "Part six. Your desk."),
 (C, "sc-desk", ["d-fs", "d-sp"], ["d-fs", "d-sp"], "The booth monitor is divided into columns. FreeShow is on the left, and Spotify is next to it."),
 (C, "sc-desk", ["d-cam", "d-ops", "d-live"], ["d-cam", "d-ops", "d-live"], "On the right are the camera controls, the Ops panel with Health and Services, and the livestream panel with its countdown and start and stop buttons."),
 (C, "sc-desk", [], ["d-bar"], "The numbered buttons on the top bar bring other tools, like the web browser or your files, into their column and back again."),

 ("A normal Sunday", "sc-sunday", [], [], "Part seven. A normal Sunday."),
 (C, "sc-sunday", ["s-power"], ["s-power"], "Turn the mixing board on first, then the computer, the ATEM and the camera. The computer opens everything by itself."),
 (C, "sc-sunday", ["s-ready"], ["s-ready"], "About fifteen minutes before the stream, your phone gets a message saying whether everything is ready."),
 (C, "sc-sunday", ["s-live"], ["s-live"], "At nine twenty-three the stream starts automatically, as soon as the camera answers, and the ATEM starts recording."),
 (C, "sc-sunday", ["s-run"], ["s-run"], "During the service, you run the slides, the camera and the board."),
 (C, "sc-sunday", ["s-end"], ["s-end"], "At the end, simply switch the camera off. About a minute later the stream ends by itself, and the recording stops shortly after."),

 ("Your phone keeps you informed", "sc-phone", ["n-ready"], [], "Part eight. Your phone keeps you informed."),
 (C, "sc-phone", ["n-live", "n-drop", "n-back", "n-end"], [], "You'll get a message when the stream goes live, if the connection drops and comes back, and when the stream ends."),
 (C, "sc-phone", ["n-cam"], ["n-cam"], "If a message says something needs a person, like a camera that never answered, just follow what it says."),

 ("When something's wrong", "sc-ladder", [], [], "Part nine. When something's wrong."),
 (C, "sc-ladder", ["l1"], ["l1"], "Start with the Health tab. It names the problem, and the Services tab has a restart button for each part."),
 (C, "sc-ladder", ["l2"], ["l2"], "If several things are wrong, restart the computer with the Restart button on the top bar."),
 (C, "sc-ladder", ["l3"], ["l3"], "If the computer won't come back, carry on without it. Sound still works from the board, and the ATEM can record by itself."),
 (C, "sc-ladder", ["l4"], ["l4"], "And if the internet is down, the recording still runs, so the service can be posted afterwards."),

 ("That's the booth", "sc-end", ["e-h"], [], "That's the booth."),
 (C, "sc-end", ["e-p"], [], "Everything in this video is on one page, the Soundbooth Field Guide, so keep it handy. Welcome to the team."),
]


def speak(text, voice, length_scale):
    key = hashlib.sha1(f"{voice}|{length_scale}|{text}".encode()).hexdigest()[:16]
    wav = WORK / "tts" / f"{key}.wav"
    if not wav.exists():
        wav.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([str(VENV), "-m", str(voice), "-f", str(wav), "--length-scale", str(length_scale)],
                       input=text.encode(), check=True, stderr=subprocess.DEVNULL)
    with wave.open(str(wav)) as w:
        return wav, w.getnframes() / w.getframerate(), w.getframerate(), w.getsampwidth(), w.getnchannels()


def speak_clone(lines, ref, exaggeration, cfg):
    """All lines in one Chatterbox run (the model loads once); cached by text + reference."""
    refkey = hashlib.sha1(Path(ref).read_bytes()).hexdigest()[:10]
    outs = []
    for text in lines:
        key = hashlib.sha1(f"clone|{refkey}|{exaggeration}|{cfg}|{text}".encode()).hexdigest()[:16]
        outs.append(WORK / "tts-clone" / f"{key}.wav")
    jobs = [{"text": t, "out": str(o)} for t, o in zip(lines, outs) if not o.exists()]
    if jobs:
        spec = WORK / "clone-jobs.json"
        spec.write_text(json.dumps({"ref": str(ref), "exaggeration": exaggeration, "cfg": cfg, "jobs": jobs}))
        subprocess.run([str(CLONE_PY), str(HERE / "clone-tts.py"), str(spec)], check=True)
    res = []
    for o in outs:
        with wave.open(str(o)) as w:
            res.append((o, w.getnframes() / w.getframerate(), w.getframerate(), w.getsampwidth(), w.getnchannels()))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--voice", default=str(VOICE))
    ap.add_argument("--length-scale", type=float, default=1.08, help=">1 speaks slower")
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--engine", choices=["piper", "clone"], default="piper")
    ap.add_argument("--ref", default=str(CLONE_REF), help="reference clip for --engine clone")
    ap.add_argument("--exaggeration", type=float, default=0.5)
    ap.add_argument("--cfg", type=float, default=0.5)
    a = ap.parse_args()
    WORK.mkdir(parents=True, exist_ok=True)

    # 1. voice
    if a.engine == "clone":
        clips = speak_clone([l[4] for l in LINES], a.ref, a.exaggeration, a.cfg)
    else:
        clips = [speak(l[4], a.voice, a.length_scale) for l in LINES]
    rate, width, chans = clips[0][2], clips[0][3], clips[0][4]
    print(f"narration: {len(LINES)} lines, {sum(c[1] for c in clips):.1f} s of speech")

    # 2. timeline + states
    chapters = [l[0] for l in LINES if l[0]]
    steps, shown_by_scene, prev_focus, prev_scene = [], {}, [], None
    ch_no, ch_title = 0, ""
    for i, (title, scene, add, focus, text) in enumerate(LINES):
        if title:
            ch_no, ch_title = chapters.index(title) + 1, title
        last_in_ch = (i + 1 == len(LINES)) or bool(LINES[i + 1][0])
        dur = clips[i][1] + (CH_GAP if last_in_ch else GAP) + (LEAD if i == 0 else 0)
        shown = list(shown_by_scene.get(scene, []))
        state = {"scene": scene, "shown": shown, "add": add, "focus": focus,
                 "prevFocus": prev_focus if scene == prev_scene else [],
                 "caption": text, "chapter": ch_title if ch_no > 1 else "",
                 "chapterNo": ch_no, "chapters": len(chapters)}
        steps.append({"state": state, "duration": round(dur, 3), "lead": LEAD if i == 0 else 0})
        shown_by_scene[scene] = shown + [x for x in add if x not in shown]
        prev_focus, prev_scene = focus, scene
    total = sum(s["duration"] for s in steps)
    print(f"timeline: {len(steps)} steps, {total:.1f} s ({total / 60:.1f} min)")

    # 3. audio track: lead-in, each line, then its pause
    audio = WORK / "narration.wav"
    with wave.open(str(audio), "wb") as out:
        out.setnchannels(chans); out.setsampwidth(width); out.setframerate(rate)
        for i, s in enumerate(steps):
            with wave.open(str(clips[i][0])) as w:
                frames = w.readframes(w.getnframes())
            if s["lead"]:
                out.writeframes(b"\0" * int(s["lead"] * rate) * width * chans)
            out.writeframes(frames)
            pad = s["duration"] - clips[i][1] - s["lead"]
            out.writeframes(b"\0" * int(pad * rate) * width * chans)

    # 4. frames (render.js) -> concat list with per-frame durations
    plan = WORK / "plan.json"
    plan.write_text(json.dumps({"steps": steps, "fps": FPS, "trans": TRANS,
                                "page": (HERE / "scenes.html").as_uri(), "out": str(WORK / "frames")}))
    env = dict(os.environ, NODE_PATH=str(HOME / "node_modules"))
    subprocess.run(["node", str(HERE / "render.js"), str(plan)], check=True, env=env)

    # 5. mux
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                    "-f", "concat", "-safe", "0", "-i", str(WORK / "frames" / "list.txt"), "-i", str(audio),
                    "-vf", f"fps={FPS},format=yuv420p", "-af", "loudnorm=I=-16:TP=-1.5:LRA=11", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                    "-tune", "animation", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", "-shortest", a.out],
                   check=True)
    print(f"wrote {a.out}")


if __name__ == "__main__":
    sys.exit(main())
