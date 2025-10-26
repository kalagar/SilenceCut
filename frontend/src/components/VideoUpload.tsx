import React, { useState, useCallback } from 'react';
import { useDropzone } from 'react-dropzone';
import axios from 'axios';
import SmartPresetSelector from './SmartPresetSelector';
import { VideoUploadProps, VideoSettings, RecommendedSettings, VideoUploadFormData, VideoProcessingTask } from '../types';

const API_BASE_URL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api';

const VideoUpload: React.FC<VideoUploadProps> = ({ onTaskCreated }) => {
  const [settings, setSettings] = useState<VideoSettings>({
    silence_level: 30,
    silence_duration: 0.5,
    video_codec: 'libx264',
    video_bitrate: '8M',
    video_preset: 'medium',
    video_profile: 'high',
    audio_codec: 'aac',
    audio_bitrate: '128k',
    audio_sample_rate: '48000',
    platform: 'youtube',
    quality: 'medium'
  });
  const [uploading, setUploading] = useState<boolean>(false);
  const [message, setMessage] = useState<string>('');
  const [uploadedTask, setUploadedTask] = useState<VideoProcessingTask | null>(null);

  const onDrop = useCallback((acceptedFiles: File[]) => {
    if (acceptedFiles.length > 0) {
      handleUpload(acceptedFiles[0]);
    }
  }, []);

  const { getRootProps, getInputProps, isDragActive } = useDropzone({
    onDrop,
    accept: {
      'video/*': ['.mp4', '.avi', '.mov', '.mkv', '.wmv', '.flv', '.webm']
    },
    multiple: false
  });

  const handleUpload = async (file: File): Promise<void> => {
    setUploading(true);
    setMessage('');

    const formData = new FormData();
    formData.append('input_file', file);
    
    // Add all settings to form data
    Object.keys(settings).forEach(key => {
      formData.append(key, String(settings[key as keyof VideoSettings]));
    });

    try {
      const response = await axios.post(`${API_BASE_URL}/tasks/`, formData, {
        headers: {
          'Content-Type': 'multipart/form-data',
        },
      });
      
      setUploadedTask(response.data);
      onTaskCreated(response.data);
      setMessage('Video uploaded successfully! Ready to convert.');
    } catch (error: any) {
      console.error('Upload error:', error);
      setMessage('Error uploading video: ' + (error.response?.data?.detail || error.message));
    } finally {
      setUploading(false);
    }
  };

  const handleConvert = async (): Promise<void> => {
    if (!uploadedTask) return;

    setUploading(true);
    setMessage('Starting conversion...');

    try {
      const response = await axios.post(`${API_BASE_URL}/tasks/${uploadedTask.id}/convert/`);
      setUploadedTask(response.data);
      setMessage('Conversion started! Check the task list for progress.');
    } catch (error: any) {
      console.error('Convert error:', error);
      setMessage('Error starting conversion: ' + (error.response?.data?.detail || error.message));
    } finally {
      setUploading(false);
    }
  };

  const handleReset = (): void => {
    setUploadedTask(null);
    setMessage('');
    resetToDefaults();
  };

  const handleSettingChange = (key: keyof VideoSettings, value: string | number): void => {
    setSettings(prev => ({
      ...prev,
      [key]: value
    }));
  };

  const handlePresetChange = React.useCallback((presetSettings: RecommendedSettings): void => {
    setSettings(prev => {
      // Only update if settings actually changed
      const hasChanges = Object.keys(presetSettings).some(key => 
        prev[key as keyof VideoSettings] !== presetSettings[key as keyof VideoSettings]
      );
      
      if (!hasChanges) return prev;
      
      return {
        ...prev,
        ...presetSettings
      };
    });
  }, []);

  const resetToDefaults = (): void => {
    setSettings({
      silence_level: 30,
      silence_duration: 0.5,
      video_codec: 'libx264',
      video_bitrate: '8M',
      video_preset: 'medium',
      video_profile: 'high',
      audio_codec: 'aac',
      audio_bitrate: '128k',
      audio_sample_rate: '48000',
      platform: 'youtube',
      quality: 'medium'
    });
  };

  return (
    <div className="card">
      <h2>Upload Video</h2>
      
      {!uploadedTask ? (
        <div
          {...getRootProps()}
          className={`dropzone ${isDragActive ? 'active' : ''}`}
        >
          <input {...getInputProps()} />
          {isDragActive ? (
            <p>Drop the video file here...</p>
          ) : (
            <div>
              <p>Drag & drop a video file here, or click to select</p>
              <p className="file-info">
                Supported formats: MP4, AVI, MOV, MKV, WMV, FLV, WebM
              </p>
            </div>
          )}
        </div>
      ) : (
        <div className="upload-success">
          <div className="success-icon">✅</div>
          <h3>Video Uploaded Successfully!</h3>
          <p className="file-name">{uploadedTask.input_file?.split('/').pop() || 'Unknown file'}</p>
          <div className="upload-actions">
            <button 
              className="btn btn-primary"
              onClick={handleConvert}
              disabled={uploading || uploadedTask.status === 'processing'}
            >
              {uploading ? 'Starting...' : 'Convert Video'}
            </button>
            <button 
              className="btn btn-secondary"
              onClick={handleReset}
              disabled={uploading}
            >
              Upload Another
            </button>
          </div>
        </div>
      )}

      {message && (
        <div className={message.includes('Error') ? 'error-message' : 'success-message'}>
          {message}
        </div>
      )}

      <div className="settings-section">
        <SmartPresetSelector 
          onPresetChange={handlePresetChange}
          currentSettings={settings}
        />
        
        <div className="manual-settings">
          <h3>Manual Settings</h3>
          <p className="manual-description">
            Adjust individual settings if needed (automatically updated by presets above)
          </p>
        
        <div className="settings-grid">
          <div className="form-group">
            <label htmlFor="silence_level">Silence Level (dB)</label>
            <input
              type="number"
              id="silence_level"
              value={settings.silence_level}
              onChange={(e) => handleSettingChange('silence_level', parseInt(e.target.value))}
              min="0"
              max="100"
            />
            <small>Lower values detect quieter sounds as silence</small>
          </div>

          <div className="form-group">
            <label htmlFor="silence_duration">Silence Duration (seconds)</label>
            <input
              type="number"
              id="silence_duration"
              value={settings.silence_duration}
              onChange={(e) => handleSettingChange('silence_duration', parseFloat(e.target.value))}
              min="0.1"
              max="10"
              step="0.1"
            />
            <small>Minimum duration to consider as silence</small>
          </div>

          <div className="form-group">
            <label htmlFor="video_codec">Video Codec</label>
            <select
              id="video_codec"
              value={settings.video_codec}
              onChange={(e) => handleSettingChange('video_codec', e.target.value)}
            >
              <option value="libx264">H.264 (libx264)</option>
              <option value="libx265">H.265 (libx265)</option>
              <option value="libvpx">VP8 (libvpx)</option>
              <option value="libvpx-vp9">VP9 (libvpx-vp9)</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="video_bitrate">Video Bitrate</label>
            <select
              id="video_bitrate"
              value={settings.video_bitrate}
              onChange={(e) => handleSettingChange('video_bitrate', e.target.value)}
            >
              <option value="1M">1 Mbps</option>
              <option value="2M">2 Mbps</option>
              <option value="4M">4 Mbps</option>
              <option value="8M">8 Mbps</option>
              <option value="12M">12 Mbps</option>
              <option value="16M">16 Mbps</option>
              <option value="24M">24 Mbps</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="video_preset">Video Preset</label>
            <select
              id="video_preset"
              value={settings.video_preset}
              onChange={(e) => handleSettingChange('video_preset', e.target.value)}
            >
              <option value="ultrafast">Ultrafast</option>
              <option value="superfast">Superfast</option>
              <option value="veryfast">Veryfast</option>
              <option value="faster">Faster</option>
              <option value="fast">Fast</option>
              <option value="medium">Medium</option>
              <option value="slow">Slow</option>
              <option value="slower">Slower</option>
              <option value="veryslow">Veryslow</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="video_profile">Video Profile</label>
            <select
              id="video_profile"
              value={settings.video_profile}
              onChange={(e) => handleSettingChange('video_profile', e.target.value)}
            >
              <option value="baseline">Baseline</option>
              <option value="main">Main</option>
              <option value="high">High</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="audio_codec">Audio Codec</label>
            <select
              id="audio_codec"
              value={settings.audio_codec}
              onChange={(e) => handleSettingChange('audio_codec', e.target.value)}
            >
              <option value="aac">AAC</option>
              <option value="mp3">MP3</option>
              <option value="opus">Opus</option>
              <option value="vorbis">Vorbis</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="audio_bitrate">Audio Bitrate</label>
            <select
              id="audio_bitrate"
              value={settings.audio_bitrate}
              onChange={(e) => handleSettingChange('audio_bitrate', e.target.value)}
            >
              <option value="64k">64 kbps</option>
              <option value="96k">96 kbps</option>
              <option value="128k">128 kbps</option>
              <option value="192k">192 kbps</option>
              <option value="256k">256 kbps</option>
              <option value="320k">320 kbps</option>
            </select>
          </div>

          <div className="form-group">
            <label htmlFor="audio_sample_rate">Audio Sample Rate</label>
            <select
              id="audio_sample_rate"
              value={settings.audio_sample_rate}
              onChange={(e) => handleSettingChange('audio_sample_rate', e.target.value)}
            >
              <option value="22050">22.05 kHz</option>
              <option value="44100">44.1 kHz</option>
              <option value="48000">48 kHz</option>
              <option value="96000">96 kHz</option>
            </select>
          </div>
        </div>

          <div className="settings-actions">
            <button 
              type="button" 
              className="btn" 
              onClick={resetToDefaults}
              disabled={uploading}
            >
              Reset to Defaults
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default VideoUpload;
