"""Mux unmodified Godot contact review frames and sampled rain mix settings."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import wave


ROOT = Path(__file__).resolve().parent.parent
FRAMES = ROOT / "qa/evidence/downpour/impacts/after"
ORDER = ("vesper_gutter", "jing_setts", "brumere_bench", "brumere_stone", "vesper_kerb")
RATE = 48000
FFMPEG = shutil.which("ffmpeg") or next((ROOT / "qa/sound/tools/imageio_ffmpeg/binaries").glob("ffmpeg-*.exe"), None)


def render(shots):
    if not FFMPEG:
        raise SystemExit("ffmpeg required")
    cmd = [str(FFMPEG), "-hide_banner", "-loglevel", "error", "-y"]
    mix, clips = [], []
    for i, name in enumerate(shots):
        source = FRAMES / name
        if len(list(source.glob("[0-9][0-9][0-9].jpg"))) != 120:
            raise SystemExit(f"Incomplete capture: {name}")
        cmd += ["-threads", "2", "-framerate", "30", "-i", str(source / "%03d.jpg")]
        clips.append(f"[{i}:v]")
    # Use the six rain bus inputs with each pose's measured volume and pitch.
    # Advance the loops across cuts. No city dialogue, music or other buses.
    tracks = ["drops", "sheets", "gust", "paving", "film", "canopy"]
    rates = {}
    for k, key in enumerate(tracks):
        path = ROOT / "game/audio" / f"weather_{key}.wav"
        with wave.open(str(path), "rb") as stream:
            rates[key] = stream.getframerate()
        cmd += ["-stream_loop", "-1", "-i", str(path)]
        channels = "".join(f"[t{k}_{i}]" for i in range(len(shots)))
        mix.append(f"[{len(shots)+k}:a]asplit={len(shots)}{channels}")
    for i, name in enumerate(shots):
        voices = json.loads((FRAMES / f"{name}.json").read_text(encoding="utf8"))
        channels = []
        for k, key in enumerate(tracks):
            gain, pitch = voices[key]
            mix.append(f"[t{k}_{i}]atrim=start={4*i}:duration=6,asetpts=PTS-STARTPTS,"
                       f"asetrate={round(rates[key]*pitch)},aresample={RATE},"
                       f"atrim=duration=4,volume={gain}[v{k}_{i}]")
            channels.append(f"[v{k}_{i}]")
        mix.append("".join(channels) + f"amix=inputs={len(tracks)}:normalize=0,"
                   f"afade=t=in:d=0.055,afade=t=out:st=3.945:d=0.055[a{i}]")
    mix.append("".join(clips) + f"concat=n={len(shots)}:v=1:a=0[video]")
    mix.append("".join(f"[a{i}]" for i in range(len(shots))) + f"concat=n={len(shots)}:v=0:a=1[audio]")
    cmd += ["-filter_complex", ";".join(mix), "-map", "[video]", "-map", "[audio]",
            "-threads", "4", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "15",
            "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
            str(FRAMES.parent / "rain_impacts.mp4")]
    subprocess.run(cmd, check=True)


if __name__ == "__main__":
    render(sys.argv[1:] or ORDER)
