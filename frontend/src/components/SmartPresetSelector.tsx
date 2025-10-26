import React, { useState, useEffect } from 'react';
import { 
  getAvailablePlatforms, 
  getAvailableQualityLevels, 
  getRecommendedSettings 
} from '../config/presets';
import { SmartPresetSelectorProps, PlatformKey, QualityKey, VideoSettings } from '../types';

const SmartPresetSelector: React.FC<SmartPresetSelectorProps> = ({ onPresetChange, currentSettings }: SmartPresetSelectorProps) => {
  const [selectedPlatform, setSelectedPlatform] = useState<PlatformKey>('youtube');
  const [selectedQuality, setSelectedQuality] = useState<QualityKey>('medium');
  const [isCustomMode, setIsCustomMode] = useState<boolean>(false);

  const platforms = getAvailablePlatforms();
  const qualityLevels = getAvailableQualityLevels();

  // Apply preset when platform or quality changes
  useEffect(() => {
    if (!isCustomMode) {
      const recommendedSettings = getRecommendedSettings(selectedPlatform, selectedQuality);
      if (recommendedSettings) {
        // Use setTimeout to prevent flickering during rapid changes
        const timeoutId = setTimeout(() => {
          onPresetChange(recommendedSettings);
        }, 100);
        
        return () => clearTimeout(timeoutId);
      }
    }
  }, [selectedPlatform, selectedQuality, isCustomMode, onPresetChange]);

  // Check if current settings match any preset
  useEffect(() => {
    if (currentSettings) {
      const currentPlatform = (currentSettings.platform || 'custom') as PlatformKey;
      const currentQuality = (currentSettings.quality || 'medium') as QualityKey;
      
      if (currentPlatform !== 'custom') {
        setSelectedPlatform(currentPlatform);
        setSelectedQuality(currentQuality);
        setIsCustomMode(false);
      } else {
        setIsCustomMode(true);
      }
    }
  }, [currentSettings]);

  const handlePlatformChange = (platform: PlatformKey): void => {
    // Prevent unnecessary updates if platform is already selected
    if (platform === selectedPlatform) return;
    
    setSelectedPlatform(platform);
    setIsCustomMode(platform === 'custom');
  };

  const handleQualityChange = (quality: QualityKey): void => {
    // Prevent unnecessary updates if quality is already selected
    if (quality === selectedQuality) return;
    
    setSelectedQuality(quality);
  };

  const handleCustomModeToggle = (): void => {
    setIsCustomMode(!isCustomMode);
    if (!isCustomMode) {
      // When switching to custom mode, don't change settings
      return;
    }
    // When switching back to preset mode, apply current selection
    const recommendedSettings = getRecommendedSettings(selectedPlatform, selectedQuality);
    if (recommendedSettings) {
      onPresetChange(recommendedSettings);
    }
  };

  const currentPlatformConfig = platforms.find(p => p.key === selectedPlatform);
  const currentQualityConfig = qualityLevels.find(q => q.key === selectedQuality);

  return (
    <div className="smart-preset-selector">
      <h3>🎯 Smart Presets</h3>
      <p className="preset-description">
        Choose your platform and quality level for automatic optimization
      </p>

      <div className="preset-controls">
        <div className="platform-selection">
          <label className="preset-label">Social Media Platform</label>
          <div className="platform-grid">
            {platforms.map(platform => (
              <button
                key={platform.key}
                className={`platform-option ${selectedPlatform === platform.key ? 'selected' : ''}`}
                onClick={() => handlePlatformChange(platform.key)}
                title={platform.description}
              >
                <span className="platform-icon">{platform.icon}</span>
                <span className="platform-name">{platform.name}</span>
              </button>
            ))}
          </div>
        </div>

        <div className="quality-selection">
          <label className="preset-label">Quality Level</label>
          <div className="quality-grid">
            {qualityLevels.map(quality => (
              <button
                key={quality.key}
                className={`quality-option ${selectedQuality === quality.key ? 'selected' : ''}`}
                onClick={() => handleQualityChange(quality.key)}
                style={{ 
                  borderColor: selectedQuality === quality.key ? quality.color : '#ddd',
                  backgroundColor: selectedQuality === quality.key ? `${quality.color}20` : 'white'
                }}
                title={quality.description}
              >
                <span className="quality-icon">{quality.icon}</span>
                <span className="quality-name">{quality.name}</span>
              </button>
            ))}
          </div>
        </div>

        <div className="preset-info">
          {currentPlatformConfig && currentQualityConfig && !isCustomMode && (
            <div className="preset-summary">
              <h4>📋 Selected Preset: {currentPlatformConfig.name} - {currentQualityConfig.name}</h4>
              <p>{currentPlatformConfig.description}</p>
              <div className="preset-details">
                <div className="detail-item">
                  <strong>Max Duration:</strong> {currentPlatformConfig.maxDuration ? 
                    `${Math.floor(currentPlatformConfig.maxDuration / 60)} minutes` : 'Unlimited'}
                </div>
                <div className="detail-item">
                  <strong>Recommended Aspect Ratios:</strong> {currentPlatformConfig.recommendedAspectRatios.join(', ')}
                </div>
                <div className="detail-item">
                  <strong>Quality:</strong> {currentQualityConfig.description}
                </div>
              </div>
            </div>
          )}

          <div className="custom-mode-toggle">
            <label className="toggle-label">
              <input
                type="checkbox"
                checked={isCustomMode}
                onChange={handleCustomModeToggle}
              />
              <span className="toggle-text">Use Custom Settings</span>
            </label>
            <p className="toggle-description">
              {isCustomMode 
                ? 'You have full control over all settings' 
                : 'Settings are automatically optimized for your selected platform and quality'
              }
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};

export default SmartPresetSelector;
