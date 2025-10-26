from rest_framework import serializers
from .models import VideoProcessingTask


class VideoProcessingTaskSerializer(serializers.ModelSerializer):
    class Meta:
        model = VideoProcessingTask
        fields = [
            'id', 'input_file', 'output_file', 'status', 'progress', 
            'error_message', 'created_at', 'updated_at',
            'silence_level', 'silence_duration', 'video_codec', 
            'video_bitrate', 'video_preset', 'video_profile',
            'audio_codec', 'audio_bitrate', 'audio_sample_rate'
        ]
        read_only_fields = ['id', 'output_file', 'status', 'progress', 
                          'error_message', 'created_at', 'updated_at']


class VideoProcessingTaskCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = VideoProcessingTask
        fields = [
            'input_file', 'silence_level', 'silence_duration', 
            'video_codec', 'video_bitrate', 'video_preset', 
            'video_profile', 'audio_codec', 'audio_bitrate', 
            'audio_sample_rate'
        ]
