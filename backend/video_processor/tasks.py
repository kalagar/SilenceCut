from celery import shared_task
from .models import VideoProcessingTask
from .silence_cutter import process_video


@shared_task
def process_video_task(task_id):
    """Celery task to process video asynchronously."""
    try:
        task = VideoProcessingTask.objects.get(id=task_id)
        process_video(task)
        return f"Task {task_id} completed successfully"
    except VideoProcessingTask.DoesNotExist:
        return f"Task {task_id} not found"
    except Exception as e:
        return f"Task {task_id} failed: {str(e)}"
