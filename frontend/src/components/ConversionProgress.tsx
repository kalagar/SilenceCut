import React from 'react';
import { ConversionProgressProps } from '../types';

const ConversionProgress: React.FC<ConversionProgressProps> = ({ task, onCancel }) => {
  const getStatusColor = (status: string): string => {
    switch (status) {
      case 'pending': return '#ffc107';
      case 'processing': return '#007bff';
      case 'completed': return '#28a745';
      case 'failed': return '#dc3545';
      default: return '#6c757d';
    }
  };

  const getStatusIcon = (status: string): string => {
    switch (status) {
      case 'pending': return '⏳';
      case 'processing': return '⚙️';
      case 'completed': return '✅';
      case 'failed': return '❌';
      default: return '❓';
    }
  };

  const getStatusText = (status: string): string => {
    switch (status) {
      case 'pending': return 'Ready to convert';
      case 'processing': return 'Converting video...';
      case 'completed': return 'Conversion completed';
      case 'failed': return 'Conversion failed';
      default: return 'Unknown status';
    }
  };

  return (
    <div className="conversion-progress">
      <div className="progress-header">
        <div className="status-indicator">
          <span className="status-icon">{getStatusIcon(task.status)}</span>
          <span 
            className="status-text"
            style={{ color: getStatusColor(task.status) }}
          >
            {getStatusText(task.status)}
          </span>
        </div>
        {task.status === 'processing' && (
          <button 
            className="btn btn-danger btn-sm"
            onClick={() => onCancel(task.id)}
            title="Cancel conversion"
          >
            Cancel
          </button>
        )}
      </div>

      {task.status === 'processing' && (
        <div className="progress-details">
          <div className="progress-bar-container">
            <div className="progress-bar">
              <div 
                className="progress-bar-fill"
                style={{ 
                  width: `${task.progress}%`,
                  backgroundColor: getStatusColor(task.status)
                }}
              ></div>
            </div>
            <div className="progress-percentage">
              {task.progress}%
            </div>
          </div>
          
          <div className="progress-steps">
            <div className={`progress-step ${task.progress >= 10 ? 'completed' : ''}`}>
              <span className="step-icon">📁</span>
              <span className="step-text">Upload Complete</span>
            </div>
            <div className={`progress-step ${task.progress >= 20 ? 'completed' : ''}`}>
              <span className="step-icon">🔍</span>
              <span className="step-text">Detecting Silence</span>
            </div>
            <div className={`progress-step ${task.progress >= 50 ? 'completed' : ''}`}>
              <span className="step-icon">✂️</span>
              <span className="step-text">Processing Video</span>
            </div>
            <div className={`progress-step ${task.progress >= 90 ? 'completed' : ''}`}>
              <span className="step-icon">💾</span>
              <span className="step-text">Saving Output</span>
            </div>
            <div className={`progress-step ${task.progress >= 100 ? 'completed' : ''}`}>
              <span className="step-icon">🎉</span>
              <span className="step-text">Complete</span>
            </div>
          </div>
        </div>
      )}

      {task.status === 'failed' && task.error_message && (
        <div className="error-details">
          <h4>❌ Conversion Failed</h4>
          <p className="error-message">{task.error_message}</p>
        </div>
      )}

      {task.status === 'completed' && (
        <div className="success-details">
          <h4>✅ Conversion Complete!</h4>
          <p>Your video has been processed successfully and is ready for download.</p>
        </div>
      )}
    </div>
  );
};

export default ConversionProgress;
