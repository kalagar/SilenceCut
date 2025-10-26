from django.db import models
import uuid
import os


def upload_to(instance, filename):
    return f'videos/{instance.id}/{filename}'


class VideoProcessingTask(models.Model):
    STATUS_CHOICES = [
        ('pending', 'Pending'),
        ('processing', 'Processing'),
        ('completed', 'Completed'),
        ('failed', 'Failed'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    input_file = models.FileField(upload_to=upload_to)
    output_file = models.FileField(upload_to=upload_to, blank=True, null=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    progress = models.IntegerField(default=0)
    error_message = models.TextField(blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    
    # Processing parameters
    silence_level = models.IntegerField(default=30)
    silence_duration = models.FloatField(default=0.5)
    video_codec = models.CharField(max_length=50, default='libx264')
    video_bitrate = models.CharField(max_length=20, default='8M')
    video_preset = models.CharField(max_length=20, default='medium')
    video_profile = models.CharField(max_length=20, default='high')
    audio_codec = models.CharField(max_length=20, default='aac')
    audio_bitrate = models.CharField(max_length=20, default='128k')
    audio_sample_rate = models.CharField(max_length=20, default='48000')
    
    def __str__(self):
        return f"Task {self.id} - {self.status}"
