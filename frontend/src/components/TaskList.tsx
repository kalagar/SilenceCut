import React from 'react';
import axios from 'axios';
import ConversionProgress from './ConversionProgress';
import { TaskListProps, VideoProcessingTask } from '../types';

const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api';

const TaskList: React.FC<TaskListProps> = ({ tasks, onTaskDeleted, loading, onTaskUpdated }) => {
  // Filter only pending and processing tasks
  const activeTasks = tasks.filter(task => 
    task.status === 'pending' || task.status === 'processing' || task.status === 'failed'
  );

  const handleDelete = async (taskId: string): Promise<void> => {
    if (window.confirm('Are you sure you want to delete this task?')) {
      try {
        await axios.delete(`${API_BASE_URL}/tasks/${taskId}/delete/`);
        onTaskDeleted(taskId);
      } catch (error: any) {
        console.error('Error deleting task:', error);
        alert('Error deleting task: ' + (error.response?.data?.detail || error.message));
      }
    }
  };

  const handleStartConversion = async (taskId: string): Promise<void> => {
    try {
      const response = await axios.post<VideoProcessingTask>(`${API_BASE_URL}/tasks/${taskId}/convert/`);
      if (onTaskUpdated) {
        onTaskUpdated(response.data);
      }
    } catch (error: any) {
      console.error('Error starting conversion:', error);
      alert('Error starting conversion: ' + (error.response?.data?.detail || error.message));
    }
  };

  const formatDate = (dateString: string): string => {
    return new Date(dateString).toLocaleString();
  };

  if (activeTasks.length === 0) {
    return (
      <div className="card">
        <h2>Active Tasks</h2>
        <div className="empty-state">
          <div className="empty-icon">⏳</div>
          <p>No active tasks. Upload a video to get started!</p>
        </div>
      </div>
    );
  }

  return (
    <div className="card">
      <h2>Active Tasks ({activeTasks.length})</h2>
      <div className="task-list">
        {activeTasks.map((task) => (
          <div key={task.id} className="task-item">
            <div className="task-header">
              <h4>
                {task.input_file ? task.input_file.split('/').pop() : 'Unknown file'}
              </h4>
              <span className={`status ${task.status}`}>
                {task.status.charAt(0).toUpperCase() + task.status.slice(1)}
              </span>
            </div>

            <ConversionProgress 
              task={task} 
              onCancel={(taskId) => handleDelete(taskId)}
            />

            <div className="task-details">
              <div className="task-info">
                <p><strong>Created:</strong> {formatDate(task.created_at)}</p>
                <p><strong>Updated:</strong> {formatDate(task.updated_at)}</p>
                
                <div className="settings-summary">
                  <p><strong>Settings:</strong></p>
                  <ul>
                    <li>Silence Level: {task.silence_level} dB</li>
                    <li>Silence Duration: {task.silence_duration} seconds</li>
                    <li>Video: {task.video_codec} @ {task.video_bitrate}</li>
                    <li>Audio: {task.audio_codec} @ {task.audio_bitrate}</li>
                  </ul>
                </div>
              </div>

              <div className="task-actions">
                {task.status === 'pending' && (
                  <button
                    className="btn btn-primary"
                    onClick={() => handleStartConversion(task.id)}
                  >
                    Start Conversion
                  </button>
                )}
                
                
                <button
                  className="btn btn-danger"
                  onClick={() => handleDelete(task.id)}
                >
                  Delete Task
                </button>
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

export default TaskList;
