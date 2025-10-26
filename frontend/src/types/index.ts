// Video Processing Task Types
export interface VideoProcessingTask {
  id: string;
  input_file: string;
  output_file?: string;
  status: 'pending' | 'processing' | 'completed' | 'failed';
  progress: number;
  error_message?: string;
  created_at: string;
  updated_at: string;
  silence_level: number;
  silence_duration: number;
  video_codec: string;
  video_bitrate: string;
  video_preset: string;
  video_profile: string;
  audio_codec: string;
  audio_bitrate: string;
  audio_sample_rate: string;
  platform?: string;
  quality?: string;
}

// Platform and Quality Types
export type PlatformKey = 'youtube' | 'instagram' | 'tiktok' | 'facebook' | 'twitter' | 'linkedin' | 'custom';
export type QualityKey = 'low' | 'medium' | 'high' | 'ultra';

export interface PlatformConfig {
  name: string;
  icon: string;
  description: string;
  maxDuration: number | null;
  recommendedAspectRatios: string[];
  settings: {
    [K in QualityKey]: VideoSettings;
  };
}

export interface QualityConfig {
  name: string;
  description: string;
  icon: string;
  color: string;
}

export interface VideoSettings {
  video_codec: string;
  video_bitrate: string;
  video_preset: string;
  video_profile: string;
  audio_codec: string;
  audio_bitrate: string;
  audio_sample_rate: string;
  silence_level: number;
  silence_duration: number;
  platform?: string;
  quality?: string;
}

export interface RecommendedSettings extends VideoSettings {
  platform: string;
  quality: string;
  platformName: string;
  qualityName: string;
  description: string;
}

// Component Props Types
export interface VideoUploadProps {
  onTaskCreated: (task: VideoProcessingTask) => void;
}

export interface TaskListProps {
  tasks: VideoProcessingTask[];
  onTaskDeleted: (taskId: string) => void;
  onTaskUpdated: (task: VideoProcessingTask) => void;
  loading: boolean;
}

export interface SmartPresetSelectorProps {
  onPresetChange: (settings: RecommendedSettings) => void;
  currentSettings: VideoSettings | null;
}

export interface ConversionProgressProps {
  task: VideoProcessingTask;
  onCancel: (taskId: string) => void;
}

// API Response Types
export interface ApiResponse<T> {
  data: T;
  status: number;
  statusText: string;
}

export interface ApiError {
  detail: string;
  error: string;
}

// Form Types
export interface VideoUploadFormData {
  input_file: File;
  silence_level: number;
  silence_duration: number;
  video_codec: string;
  video_bitrate: string;
  video_preset: string;
  video_profile: string;
  audio_codec: string;
  audio_bitrate: string;
  audio_sample_rate: string;
  platform: string;
  quality: string;
}
