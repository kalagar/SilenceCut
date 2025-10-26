from django.contrib import admin
from .models import VideoProcessingTask


@admin.register(VideoProcessingTask)
class VideoProcessingTaskAdmin(admin.ModelAdmin):
    list_display = ['id', 'status', 'progress', 'created_at', 'updated_at']
    list_filter = ['status', 'created_at']
    search_fields = ['id']
    readonly_fields = ['id', 'created_at', 'updated_at']
