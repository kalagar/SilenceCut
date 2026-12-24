"""End-to-end check on generated clips. Needs ffmpeg. Run: npm test"""
import os
import shutil
import subprocess
import sys
import tempfile

from silence_cutter import get_video_duration, parse_silence_log

SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "silence_cutter.py")


def make_clip(path, volume, *codec):
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "testsrc=d=6:s=320x240:r=30",
         "-f", "lavfi", "-i", f"aevalsrc='{volume}*sin(2*PI*440*t)':d=6:s=48000",
         *(codec or ("-pix_fmt", "yuv420p")), path],
        check=True,
    )


def cut(*args, **options):
    return subprocess.run(
        [sys.executable, SCRIPT, *args], capture_output=True, text=True, **options
    )


assert parse_silence_log(["silence_start: -0.02", "silence_end: 1.5 | x"], 9) == [(0, 1.5)]
assert parse_silence_log(["silence_start: 7"], 9) == [(7, 9)]

with tempfile.TemporaryDirectory() as folder:
    clip, silent, out = (os.path.join(folder, n) for n in ("a.mp4", "silent.mp4", "out.mp4"))
    make_clip(clip, "between(t,1,3)+between(t,4,5)")  # 3 s of sound, 3 s of silence
    make_clip(silent, "0")

    result = cut("-i", clip, "-o", out)
    assert result.returncode == 0, result.stderr
    assert abs(get_video_duration(out) - 3) < 0.3, get_video_duration(out)
    assert "Creating video: " in result.stdout

    before = os.path.getsize(out)
    assert cut("-i", clip, "-o", out).returncode != 0  # Won't overwrite without -y
    assert cut("-i", clip, "-o", clip, "-y").returncode != 0  # Won't replace its input
    assert "whole video is silent" in cut("-i", silent, "-o", out, "-y").stderr
    failed = cut("-i", clip, "-o", out, "-y", "-vc", "nonsense")
    assert failed.returncode != 0 and "FFmpeg failed" in failed.stderr
    assert os.path.getsize(out) == before  # Failed runs leave the old file alone
    assert cut("-i", clip, "-o", out, "-y").returncode == 0
    assert sorted(os.listdir(folder)) == ["a.mp4", "out.mp4", "silent.mp4"]

    for pixels in ("yuv422p10le", "yuv444p10le"):
        prores = os.path.join(folder, pixels + ".mov")
        make_clip(prores, "between(t,1,3)", "-c:v", "prores_ks", "-pix_fmt", pixels)
        result = cut("-i", prores, "-o", out, "-y")
        assert result.returncode == 0, result.stderr

    # Every encoder setting the app offers must work. Keep in step with src/settings.js.
    for extra in (["-vc", "libx264"], ["-vc", "libx265"], ["-vpr", "main"], ["-vpr", "baseline"], ["-asr", "44100"]):
        result = cut("-i", clip, "-o", out, "-y", *extra)
        assert result.returncode == 0, (extra, result.stderr)

    # With the hardware encoder broken, macOS must fall back to libx264.
    if sys.platform == "darwin":
        bin_folder = os.path.join(folder, "bin")
        os.mkdir(bin_folder)
        fake, tried = os.path.join(bin_folder, "ffmpeg"), os.path.join(folder, "tried")
        with open(fake, "w") as script:
            script.write(
                '#!/bin/sh\ncase "$*" in\n'
                f'*h264_videotoolbox*) echo hardware >> "{tried}"; exit 1;;\n'
                f'*libx264*) echo software >> "{tried}";;\nesac\n'
                f'exec "{shutil.which("ffmpeg")}" "$@"\n'
            )
        os.chmod(fake, 0o755)
        env = {**os.environ, "PATH": bin_folder + os.pathsep + os.environ["PATH"]}
        result = cut("-i", clip, "-o", out, "-y", env=env)
        assert result.returncode == 0, result.stderr
        with open(tried) as log:
            assert log.read().split() == ["hardware", "software"]
        assert abs(get_video_duration(out) - 3) < 0.3

print("ok")
