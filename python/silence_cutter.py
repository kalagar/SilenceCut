import argparse
import os
import re
import signal
import subprocess
import sys


class CutterError(Exception):
    """A failure with a message meant for the user."""


def run_ffmpeg(args, duration, label):
    """Run ffmpeg, print "<label>: N%" lines, and return its log lines."""
    command = ["ffmpeg", "-nostdin", "-nostats", "-progress", "pipe:1", *args]
    process = subprocess.Popen(
        command,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf-8",
        errors="replace",
    )
    log = []
    last_percent = -1
    try:
        for line in process.stdout:
            match = re.match(r"out_time_us=(\d+)", line)
            if match:
                percent = min(100, int(int(match.group(1)) / 1e6 / duration * 100))
                if percent > last_percent:
                    print(f"{label}: {percent}%", flush=True)
                    last_percent = percent
            elif not re.match(r"\w+=", line):
                log.append(line.rstrip())
        if process.wait() != 0:
            raise CutterError("FFmpeg failed:\n" + "\n".join(log[-5:]))
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
    return log


def detect_silence(input_file, silence_level, silence_duration, video_duration):
    log = run_ffmpeg(
        [
            "-i",
            input_file,
            "-vn",
            "-af",
            f"silencedetect=n=-{silence_level}dB:d={silence_duration}",
            "-f",
            "null",
            "-",
        ],
        video_duration,
        "Detecting silence",
    )
    return parse_silence_log(log, video_duration)


def parse_silence_log(lines, video_duration):
    silence_intervals = []
    start_time = None
    for line in lines:
        # FFmpeg can report a slightly negative start for silence at the beginning.
        start_match = re.search(r"silence_start: (-?[\d.]+)", line)
        end_match = re.search(r"silence_end: (-?[\d.]+)", line)
        if start_match:
            start_time = max(0.0, float(start_match.group(1)))
        if end_match and start_time is not None:
            silence_intervals.append((start_time, float(end_match.group(1))))
            start_time = None
    if start_time is not None:  # Silent until the end of the file
        silence_intervals.append((start_time, video_duration))
    return silence_intervals


def probe(input_file, *args):
    result = subprocess.run(
        ["ffprobe", "-v", "error", *args, "-of", "default=nw=1:nk=1", input_file],
        capture_output=True,
        encoding="utf-8",
        errors="replace",
    )
    if result.returncode != 0:
        raise CutterError(f"Could not read the video: {result.stderr.strip()}")
    return result.stdout.strip()


def get_video_duration(input_file):
    streams = probe(input_file, "-show_entries", "stream=codec_type").split()
    for kind in ("video", "audio"):
        if kind not in streams:
            raise CutterError(f"The file has no {kind} track.")
    try:
        return float(probe(input_file, "-show_entries", "format=duration"))
    except ValueError:
        raise CutterError("Could not read the video's duration.") from None


def encoders_for(video_codec):
    """Encoders to try in order. "h264" uses the Mac's hardware encoder when it can."""
    if video_codec != "h264":
        return [video_codec]
    if sys.platform == "darwin":
        return ["h264_videotoolbox", "libx264"]
    return ["libx264"]


def generate_ffmpeg_args(
    input_file,
    output_file,
    silence_intervals,
    video_duration,
    video_codec,
    video_bitrate,
    video_preset,
    video_profile,
    audio_codec,
    audio_bitrate,
    audio_sample_rate,
):
    if silence_intervals:
        segments = []
        current_position = 0

        for start, end in silence_intervals:
            if current_position < start:
                segments.append(f"between(t,{current_position},{start})")
            current_position = end

        if current_position < video_duration:
            segments.append(f"between(t,{current_position},{video_duration})")

        if not segments:
            raise CutterError("The whole video is silent at this threshold.")

        segments_str = "+".join(segments)
        filter_complex = f"[0:v]select='{segments_str}',setpts=N/FRAME_RATE/TB[v];[0:a]aselect='{segments_str}',asetpts=N/SR/TB[a]"
    else:
        # No silence detected; keep the entire video
        filter_complex = "[0:v]trim=start=0:end={0},setpts=PTS-STARTPTS[v];[0:a]atrim=start=0:end={0},asetpts=PTS-STARTPTS[a]".format(
            video_duration
        )

    # H.264 profile names such as "high" don't exist in H.265, which picks its own.
    # The hvc1 tag is what lets QuickTime play H.265.
    if video_codec == "libx265":
        codec_args = ["-tag:v", "hvc1"] if output_file.lower().endswith((".mp4", ".mov", ".m4v")) else []
    else:
        codec_args = ["-profile:v", video_profile]
    if video_codec != "h264_videotoolbox":  # It has no speed presets
        codec_args += ["-preset", video_preset]

    ffmpeg_args = [
        "-y",
        "-i",
        input_file,
        "-filter_complex",
        filter_complex,
        "-map",
        "[v]",
        "-map",
        "[a]",
        "-c:v",
        video_codec,
        "-b:v",
        video_bitrate,
        "-pix_fmt",
        "yuv420p",  # 4:2:2 and 4:4:4 sources (ProRes) fail or won't play widely otherwise
        *codec_args,
        "-c:a",
        audio_codec,
        "-b:a",
        audio_bitrate,
        "-ar",
        audio_sample_rate,  # Audio encoding settings
        output_file,
    ]
    return ffmpeg_args


def main():
    # Set up argument parser
    parser = argparse.ArgumentParser(description="Remove silent moments from a video.")
    parser.add_argument("-i", "--input", required=True, help="The input video file.")
    parser.add_argument("-o", "--output", required=True, help="The output video file.")
    parser.add_argument(
        "-vc",
        "--video_codec",
        default="h264",
        help="The video codec (default: h264, which is hardware encoding on macOS "
        "with libx264 as fallback, and libx264 elsewhere).",
    )
    parser.add_argument(
        "-vb", "--video_bitrate", default="8M", help="The video bitrate (default: 8M)."
    )
    parser.add_argument(
        "-vp",
        "--video_preset",
        default="medium",
        help="The video preset (default: medium).",
    )
    parser.add_argument(
        "-vpr",
        "--video_profile",
        default="high",
        help="The video profile (default: high).",
    )
    parser.add_argument(
        "-ac", "--audio_codec", default="aac", help="The audio codec (default: aac)."
    )
    parser.add_argument(
        "-ab",
        "--audio_bitrate",
        default="128k",
        help="The audio bitrate (default: 128k).",
    )
    parser.add_argument(
        "-asr",
        "--audio_sample_rate",
        default="48000",
        help="The audio sample rate (default: 48000).",
    )
    parser.add_argument(
        "-sl",
        "--silence_level",
        type=int,
        default=30,
        help="The silence detection level in dB (default: 30).",
    )
    parser.add_argument(
        "-sd",
        "--silence_duration",
        type=float,
        default=0.5,
        help="The silence detection duration in seconds (default: 0.5).",
    )
    parser.add_argument(
        "-y",
        "--overwrite",
        action="store_true",
        help="Replace the output file if it exists.",
    )
    args = parser.parse_args()

    # Assign arguments to variables
    input_file = args.input
    output_file = args.output
    video_codec = args.video_codec
    video_bitrate = args.video_bitrate
    video_preset = args.video_preset
    video_profile = args.video_profile
    audio_codec = args.audio_codec
    audio_bitrate = args.audio_bitrate
    audio_sample_rate = args.audio_sample_rate
    silence_level = args.silence_level
    silence_duration = args.silence_duration

    if os.path.exists(output_file):
        if os.path.exists(input_file) and os.path.samefile(input_file, output_file):
            raise CutterError("The output must be a different file from the input.")
        if not args.overwrite:
            raise CutterError(f"{output_file} already exists. Use -y to replace it.")

    video_duration = get_video_duration(input_file)
    silence_intervals = detect_silence(
        input_file, silence_level, silence_duration, video_duration
    )

    # Encode next to the output, so a failed run never damages an existing file.
    root, extension = os.path.splitext(output_file)
    partial_file = f"{root}.partial-{os.getpid()}{extension}"
    removed = sum(end - start for start, end in silence_intervals)
    try:
        encoders = encoders_for(video_codec)
        for encoder in encoders:
            ffmpeg_args = generate_ffmpeg_args(
                input_file,
                partial_file,
                silence_intervals,
                video_duration,
                encoder,
                video_bitrate,
                video_preset,
                video_profile,
                audio_codec,
                audio_bitrate,
                audio_sample_rate,
            )
            try:
                run_ffmpeg(ffmpeg_args, max(video_duration - removed, 0.1), "Creating video")
                break
            except CutterError:
                if encoder == encoders[-1]:
                    raise
                print(f"{encoder} failed, trying the next encoder.", flush=True)
        os.replace(partial_file, output_file)
    finally:
        if os.path.exists(partial_file):
            os.remove(partial_file)
    print(f"Removed {removed:.1f} s of silence.", flush=True)


if __name__ == "__main__":
    # Turn a cancel into a normal exit, so ffmpeg and the partial file are cleaned up.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    try:
        main()
    except FileNotFoundError as error:
        if error.filename in ("ffmpeg", "ffprobe"):
            sys.exit(f"{error.filename} was not found. Install FFmpeg and try again.")
        sys.exit(str(error))
    except (CutterError, OSError) as error:
        sys.exit(str(error))
