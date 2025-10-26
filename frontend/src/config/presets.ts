import { PlatformConfig, QualityConfig, RecommendedSettings, PlatformKey, QualityKey } from '../types';

// Social Media Platform Presets
export const PLATFORM_PRESETS: Record<PlatformKey, PlatformConfig> = {
  youtube: {
    name: 'YouTube',
    icon: '📺',
    description: 'Optimized for YouTube uploads and streaming',
    maxDuration: 43200, // 12 hours
    recommendedAspectRatios: ['16:9', '9:16', '1:1'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '2M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 35,
        silence_duration: 0.3
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '8M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 30,
        silence_duration: 0.5
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '16M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 25,
        silence_duration: 0.5
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '35M',
        video_preset: 'veryslow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '320k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.3
      }
    }
  },
  instagram: {
    name: 'Instagram',
    icon: '📷',
    description: 'Optimized for Instagram posts, stories, and reels',
    maxDuration: 60, // 1 minute for posts, 15 seconds for stories
    recommendedAspectRatios: ['1:1', '4:5', '16:9', '9:16'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '1M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 30,
        silence_duration: 0.2
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '3M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 25,
        silence_duration: 0.3
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '5M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.3
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '8M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.2
      }
    }
  },
  tiktok: {
    name: 'TikTok',
    icon: '🎵',
    description: 'Optimized for TikTok vertical videos',
    maxDuration: 180, // 3 minutes
    recommendedAspectRatios: ['9:16'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '1.5M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 25,
        silence_duration: 0.2
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '3M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.3
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '5M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.3
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '8M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 10,
        silence_duration: 0.2
      }
    }
  },
  facebook: {
    name: 'Facebook',
    icon: '👥',
    description: 'Optimized for Facebook posts and videos',
    maxDuration: 240, // 4 minutes
    recommendedAspectRatios: ['16:9', '1:1', '4:5', '9:16'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '1M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 30,
        silence_duration: 0.5
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '2M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '48000',
        silence_level: 25,
        silence_duration: 0.5
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '4M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.5
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '8M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.3
      }
    }
  },
  twitter: {
    name: 'Twitter/X',
    icon: '🐦',
    description: 'Optimized for Twitter video posts',
    maxDuration: 140, // 2 minutes 20 seconds
    recommendedAspectRatios: ['16:9', '1:1', '9:16'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '1M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 30,
        silence_duration: 0.3
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '2M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '48000',
        silence_level: 25,
        silence_duration: 0.3
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '4M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.3
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '6M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.2
      }
    }
  },
  linkedin: {
    name: 'LinkedIn',
    icon: '💼',
    description: 'Optimized for LinkedIn professional content',
    maxDuration: 600, // 10 minutes
    recommendedAspectRatios: ['16:9', '1:1'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '1.5M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 30,
        silence_duration: 0.5
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '3M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 25,
        silence_duration: 0.5
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '6M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.5
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '12M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '320k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.3
      }
    }
  },
  custom: {
    name: 'Custom',
    icon: '⚙️',
    description: 'Manual settings - you control everything',
    maxDuration: null,
    recommendedAspectRatios: ['16:9', '9:16', '1:1', '4:5'],
    settings: {
      low: {
        video_codec: 'libx264',
        video_bitrate: '2M',
        video_preset: 'fast',
        video_profile: 'main',
        audio_codec: 'aac',
        audio_bitrate: '128k',
        audio_sample_rate: '44100',
        silence_level: 30,
        silence_duration: 0.5
      },
      medium: {
        video_codec: 'libx264',
        video_bitrate: '8M',
        video_preset: 'medium',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '192k',
        audio_sample_rate: '48000',
        silence_level: 25,
        silence_duration: 0.5
      },
      high: {
        video_codec: 'libx264',
        video_bitrate: '16M',
        video_preset: 'slow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '256k',
        audio_sample_rate: '48000',
        silence_level: 20,
        silence_duration: 0.3
      },
      ultra: {
        video_codec: 'libx264',
        video_bitrate: '35M',
        video_preset: 'veryslow',
        video_profile: 'high',
        audio_codec: 'aac',
        audio_bitrate: '320k',
        audio_sample_rate: '48000',
        silence_level: 15,
        silence_duration: 0.2
      }
    }
  }
};

// Quality level descriptions
export const QUALITY_LEVELS: Record<QualityKey, QualityConfig> = {
  low: {
    name: 'Low Quality',
    description: 'Fast processing, smaller file size, good for quick sharing',
    icon: '⚡',
    color: '#28a745'
  },
  medium: {
    name: 'Medium Quality',
    description: 'Balanced quality and file size, recommended for most uses',
    icon: '⚖️',
    color: '#ffc107'
  },
  high: {
    name: 'High Quality',
    description: 'Better quality, larger file size, good for professional content',
    icon: '⭐',
    color: '#fd7e14'
  },
  ultra: {
    name: 'Ultra Quality',
    description: 'Best quality, largest file size, for premium content',
    icon: '💎',
    color: '#dc3545'
  }
};

// Get recommended settings for a platform and quality
export const getRecommendedSettings = (platform: PlatformKey, quality: QualityKey): RecommendedSettings | null => {
  const platformConfig = PLATFORM_PRESETS[platform];
  if (!platformConfig) return null;
  
  const settings = platformConfig.settings[quality];
  if (!settings) return null;
  
  return {
    ...settings,
    platform: platform,
    quality: quality,
    platformName: platformConfig.name,
    qualityName: QUALITY_LEVELS[quality].name,
    description: `${platformConfig.name} - ${QUALITY_LEVELS[quality].name}`
  };
};

// Get all available platforms
export const getAvailablePlatforms = () => {
  return Object.keys(PLATFORM_PRESETS).map(key => ({
    key: key as PlatformKey,
    ...PLATFORM_PRESETS[key as PlatformKey]
  }));
};

// Get all available quality levels
export const getAvailableQualityLevels = () => {
  return Object.keys(QUALITY_LEVELS).map(key => ({
    key: key as QualityKey,
    ...QUALITY_LEVELS[key as QualityKey]
  }));
};
