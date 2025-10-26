from django.urls import path
from . import views

urlpatterns = [
    path('tasks/', views.VideoProcessingTaskView.as_view(), name='task-list-create'),
    path('tasks/<uuid:task_id>/', views.VideoProcessingTaskView.as_view(), name='task-detail'),
    path('tasks/<uuid:task_id>/status/', views.task_status, name='task-status'),
    path('tasks/<uuid:task_id>/convert/', views.start_conversion, name='start-conversion'),
    path('tasks/<uuid:task_id>/delete/', views.delete_task, name='task-delete'),
]
