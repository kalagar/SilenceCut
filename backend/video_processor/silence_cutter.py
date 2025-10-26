import subprocess
import re
import os
import tempfile
from django.conf import settings


def detect_silence(input_file, silence_log, silence_level, silence_duration):
    """Detect silence in video file using FFmpeg."""
    silence_params = f"n=-{silence_level}dB:d={silence_duration}"
    ffmpeg_command = [
        "ffmpeg",
        "-i",
        input_file,
        "-af",
        f"silencedetect={silence_params}",
        "-f",
        "null",
        "-",
    ]
    with open(silence_log, "w") as log_file:
        subprocess.run(ffmpeg_command, stderr=log_file)


def parse_silence_log(log_file):
    """Parse FFmpeg silence detection log to extract silence intervals."""
    silence_intervals = []
    with open(log_file, "r") as file:
        for line in file:
            start_match = re.search(r"silence_start: (\d+(\.\d+)?)", line)
            end_match = re.search(
                r"silence_end: (\d+(\.\d+)?).*\| silence_duration: (\d+(\.\d+)?)", line
            )
            if start_match:
                start_time = float(start_match.group(1))
            if end_match:
                end_time = float(end_match.group(1))
                silence_intervals.append((start_time, end_time))
    return silence_intervals


def get_video_duration(input_file):
    """Get video duration using FFprobe."""
    result = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            input_file,
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    return float(result.stdout)


def get_video_info(input_file):
    """Get video information including color space using FFprobe."""
    result = subprocess.run(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=pix_fmt,width,height",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            input_file,
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    
    if result.returncode != 0:
        return None
    
    lines = result.stdout.strip().split('\n')
    if len(lines) >= 3:
        return {
            'pix_fmt': lines[0],
            'width': int(lines[1]),
            'height': int(lines[2])
        }
    return None


def get_appropriate_profile(video_info, requested_profile):
    """Determine the appropriate H.264 profile based on video characteristics."""
    if not video_info:
        # If we can't detect video info, use a safe fallback
        if requested_profile == 'high':
            return 'high422'  # More compatible than high
        return requested_profile
    
    pix_fmt = video_info.get('pix_fmt', '').lower()
    
    # Check if the video has 4:2:2 color space
    if '422' in pix_fmt or 'yuv422' in pix_fmt:
        # For 4:2:2 videos, use high422 profile
        if requested_profile in ['high', 'main', 'baseline']:
            return 'high422'
    elif '444' in pix_fmt or 'yuv444' in pix_fmt:
        # For 4:4:4 videos, use high444 profile
        if requested_profile in ['high', 'main', 'baseline', 'high422']:
            return 'high444'
    elif '420' in pix_fmt or 'yuv420' in pix_fmt:
        # For 4:2:0 videos, the original profile should work
        return requested_profile
    elif 'prores' in pix_fmt:
        # ProRes videos are typically 4:2:2, use high422
        if requested_profile in ['high', 'main', 'baseline']:
            return 'high422'
    
    # Default fallback - if we can't determine, try to use a safe profile
    if requested_profile == 'high':
        return 'high422'  # More compatible than high
    
    return requested_profile


def generate_ffmpeg_command(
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
    """Generate FFmpeg command to remove silence from video."""
    if silence_intervals:
        segments = []
        current_position = 0

        for start, end in silence_intervals:
            if current_position < start:
                segments.append(f"between(t,{current_position},{start})")
            current_position = end

        if current_position < video_duration:
            segments.append(f"between(t,{current_position},{video_duration})")

        segments_str = "+".join(segments)
        filter_complex = f"[0:v]select='{segments_str}',setpts=N/FRAME_RATE/TB[v];[0:a]aselect='{segments_str}',asetpts=N/SR/TB[a]"
    else:
        # No silence detected; keep the entire video
        filter_complex = "[0:v]trim=start=0:end={0},setpts=PTS-STARTPTS[v];[0:a]atrim=start=0:end={0},asetpts=PTS-STARTPTS[a]".format(
            video_duration
        )

    ffmpeg_command = [
        "ffmpeg",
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
        "-preset",
        video_preset,
        "-profile:v",
        video_profile,
        "-c:a",
        audio_codec,
        "-b:a",
        audio_bitrate,
        "-ar",
        audio_sample_rate,
        "-y",  # Overwrite output file
        output_file,
    ]
    return ffmpeg_command


def process_video(task):
    """Process video to remove silence."""
    try:
        # Update task status
        task.status = 'processing'
        task.progress = 10
        task.save()

        # Get input file path
        input_file_path = task.input_file.path
        
        # Create temporary directory for processing
        with tempfile.TemporaryDirectory() as temp_dir:
            silence_log = os.path.join(temp_dir, "silence_log.txt")
            
            # Step 1: Detect silence
            task.progress = 20
            task.save()
            detect_silence(input_file_path, silence_log, task.silence_level, task.silence_duration)
            
            # Step 2: Parse silence log
            task.progress = 30
            task.save()
            silence_intervals = parse_silence_log(silence_log)
            
            # Step 3: Get video duration and info
            task.progress = 40
            task.save()
            video_duration = get_video_duration(input_file_path)
            video_info = get_video_info(input_file_path)
            
            # Step 4: Determine appropriate video profile
            appropriate_profile = get_appropriate_profile(video_info, task.video_profile)
            
            # Log profile selection for debugging
            if video_info:
                print(f"Video info: {video_info}")
                print(f"Requested profile: {task.video_profile}, Using profile: {appropriate_profile}")
            else:
                print(f"Could not detect video info, using requested profile: {task.video_profile}")
            
            # Step 5: Generate output filename
            input_filename = os.path.basename(task.input_file.name)
            name, ext = os.path.splitext(input_filename)
            output_filename = f"{name}_no_silence{ext}"
            output_path = os.path.join(temp_dir, output_filename)
            
            # Step 6: Generate FFmpeg command
            task.progress = 50
            task.save()
            ffmpeg_command = generate_ffmpeg_command(
                input_file_path,
                output_path,
                silence_intervals,
                video_duration,
                task.video_codec,
                task.video_bitrate,
                task.video_preset,
                appropriate_profile,  # Use the appropriate profile
                task.audio_codec,
                task.audio_bitrate,
                task.audio_sample_rate,
            )
            
            # Step 7: Execute FFmpeg command
            task.progress = 60
            task.save()
            result = subprocess.run(ffmpeg_command, capture_output=True, text=True)
            
            if result.returncode != 0:
                raise Exception(f"FFmpeg error: {result.stderr}")
            
            # Step 8: Save output file
            task.progress = 90
            task.save()
            
            # Create the output file path in media directory
            output_media_path = os.path.join(settings.MEDIA_ROOT, 'videos', str(task.id), output_filename)
            os.makedirs(os.path.dirname(output_media_path), exist_ok=True)
            
            # Copy the processed file to the media directory
            import shutil
            shutil.copy2(output_path, output_media_path)
            
            # Update task with output file and actual profile used
            task.output_file.name = f'videos/{task.id}/{output_filename}'
            # Store the actual profile used for reference
            if appropriate_profile != task.video_profile:
                # We could add a field to store the actual profile used, but for now just log it
                print(f"Profile adjusted from {task.video_profile} to {appropriate_profile}")
            task.status = 'completed'
            task.progress = 100
            task.save()
            
    except Exception as e:
        task.status = 'failed'
        task.error_message = str(e)
        task.save()
        raise e
