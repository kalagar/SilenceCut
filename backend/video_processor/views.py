from rest_framework import status
from rest_framework.decorators import api_view
from rest_framework.response import Response
from rest_framework.views import APIView
from django.shortcuts import get_object_or_404
from .models import VideoProcessingTask
from .serializers import VideoProcessingTaskSerializer, VideoProcessingTaskCreateSerializer
from .tasks import process_video_task


class VideoProcessingTaskView(APIView):
    def get(self, request, task_id=None):
        """Get task status or list all tasks."""
        if task_id:
            task = get_object_or_404(VideoProcessingTask, id=task_id)
            serializer = VideoProcessingTaskSerializer(task)
            return Response(serializer.data)
        else:
            tasks = VideoProcessingTask.objects.all().order_by('-created_at')
            serializer = VideoProcessingTaskSerializer(tasks, many=True)
            return Response(serializer.data)
    
    def post(self, request):
        """Create a new video processing task (upload only)."""
        serializer = VideoProcessingTaskCreateSerializer(data=request.data)
        if serializer.is_valid():
            task = serializer.save()
            # Don't start processing automatically - wait for convert command
            
            response_serializer = VideoProcessingTaskSerializer(task)
            return Response(response_serializer.data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


@api_view(['GET'])
def task_status(request, task_id):
    """Get the status of a specific task."""
    task = get_object_or_404(VideoProcessingTask, id=task_id)
    serializer = VideoProcessingTaskSerializer(task)
    return Response(serializer.data)


@api_view(['POST'])
def start_conversion(request, task_id):
    """Start the conversion process for a task."""
    task = get_object_or_404(VideoProcessingTask, id=task_id)
    
    if task.status != 'pending':
        return Response(
            {'error': 'Task is not in pending status'}, 
            status=status.HTTP_400_BAD_REQUEST
        )
    
    # Start processing asynchronously
    process_video_task.delay(str(task.id))
    
    # Update task status to processing
    task.status = 'processing'
    task.save()
    
    serializer = VideoProcessingTaskSerializer(task)
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['DELETE'])
def delete_task(request, task_id):
    """Delete a task and its associated files."""
    task = get_object_or_404(VideoProcessingTask, id=task_id)
    
    # Delete files if they exist
    if task.input_file:
        task.input_file.delete(save=False)
    if task.output_file:
        task.output_file.delete(save=False)
    
    task.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)
