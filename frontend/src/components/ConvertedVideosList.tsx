import React from 'react';
import axios from 'axios';
import { VideoProcessingTask } from '../types';

const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api';

interface ConvertedVideosListProps {
  tasks: VideoProcessingTask[];
  onTaskDeleted: (taskId: string) => void;
  loading: boolean;
}

const ConvertedVideosList: React.FC<ConvertedVideosListProps> = ({ 
  tasks, 
  onTaskDeleted, 
  loading 
}) => {
  // Filter only completed tasks with output files
  const convertedTasks = tasks.filter(task => 
    task.status === 'completed' && task.output_file
  );

  const handleDelete = async (taskId: string): Promise<void> => {
    if (window.confirm('Are you sure you want to delete this converted video?')) {
      try {
        await axios.delete(`${API_BASE_URL}/tasks/${taskId}/delete/`);
        onTaskDeleted(taskId);
      } catch (error: any) {
        console.error('Error deleting task:', error);
        alert('Error deleting task: ' + (error.response?.data?.detail || error.message));
      }
    }
  };

  const downloadFile = (fileUrl: string, filename: string): void => {
    const link = document.createElement('a');
    link.href = fileUrl;
    link.download = filename;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  const formatDate = (dateString: string): string => {
    return new Date(dateString).toLocaleString();
  };

  const formatFileSize = (bytes: number): string => {
    if (bytes === 0) return '0 Bytes';
    const k = 1024;
    const sizes = ['Bytes', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  };

  if (convertedTasks.length === 0) {
    return (
      <div className="card">
        <h2>Converted Videos</h2>
        <div className="empty-state">
          <div className="empty-icon">📹</div>
          <p>No converted videos yet. Complete a conversion to see your videos here!</p>
        </div>
      </div>
    );
  }

  return (
    <div className="card">
      <h2>Converted Videos ({convertedTasks.length})</h2>
      <div className="converted-videos-list">
        {convertedTasks.map((task) => (
          <div key={task.id} className="converted-video-item">
            <div className="video-header">
              <div className="video-info">
                <h4>
                  {task.input_file ? task.input_file.split('/').pop() : 'Unknown file'}
                </h4>
                <p className="video-meta">
                  Converted on {formatDate(task.updated_at)}
                </p>
              </div>
              <div className="video-status">
                <span className="status-badge completed">
                  ✅ Completed
                </span>
              </div>
            </div>

            <div className="video-details">
              <div className="video-settings">
                <h5>Conversion Settings</h5>
                <div className="settings-grid">
                  <div className="setting-item">
                    <span className="setting-label">Silence Level:</span>
                    <span className="setting-value">{task.silence_level} dB</span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Silence Duration:</span>
                    <span className="setting-value">{task.silence_duration}s</span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Video Codec:</span>
                    <span className="setting-value">{task.video_codec}</span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Video Bitrate:</span>
                    <span className="setting-value">{task.video_bitrate}</span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Video Profile:</span>
                    <span className="setting-value">
                      {task.video_profile}
                      {task.video_profile === 'high' && (
                        <span className="profile-note" title="Profile automatically adjusted for video compatibility">
                          *
                        </span>
                      )}
                    </span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Audio Codec:</span>
                    <span className="setting-value">{task.audio_codec}</span>
                  </div>
                  <div className="setting-item">
                    <span className="setting-label">Audio Bitrate:</span>
                    <span className="setting-value">{task.audio_bitrate}</span>
                  </div>
                </div>
              </div>

              <div className="video-actions">
                <button
                  className="btn btn-primary btn-download"
                  onClick={() => downloadFile(
                    `${API_BASE_URL.replace('/api', '')}${task.output_file}`,
                    task.output_file!.split('/').pop() || 'output.mp4'
                  )}
                  title="Download converted video"
                >
                  📥 Download Video
                </button>
                
                <button
                  className="btn btn-danger btn-delete"
                  onClick={() => handleDelete(task.id)}
                  title="Delete this converted video"
                >
                  🗑️ Delete
                </button>
              </div>
            </div>

            {task.output_file && (
              <div className="output-file-info">
                <p className="output-path">
                  <strong>Output:</strong> {task.output_file.split('/').pop()}
                </p>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};

export default ConvertedVideosList;
