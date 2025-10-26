# SilenceCut Web Application

A modern web application for removing silence from videos, built with React frontend and Django backend, all containerized with Docker.

## Features

- 🎥 **Video Upload**: Drag & drop video files with support for multiple formats
- ⚙️ **Customizable Settings**: Fine-tune silence detection and video encoding parameters
- 📊 **Real-time Progress**: Track processing status with live progress updates
- 🔄 **Asynchronous Processing**: Background video processing using Celery
- 📱 **Responsive Design**: Works on desktop and mobile devices
- 🐳 **Dockerized**: Easy deployment with Docker Compose

## Architecture

- **Frontend**: React.js with modern UI components
- **Backend**: Django REST API with Celery for background tasks
- **Database**: SQLite (easily configurable for PostgreSQL/MySQL)
- **Message Broker**: Redis for Celery task queue
- **Video Processing**: FFmpeg for silence detection and video editing
- **Containerization**: Docker with multi-service orchestration

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- At least 4GB of available RAM
- 10GB of free disk space for video processing

### Installation & Running

1. **Clone the repository** (if not already done):
   ```bash
   git clone <repository-url>
   cd SilenceCut
   ```

2. **Start the application**:
   ```bash
   ./start.sh
   ```
   
   Or manually with Docker Compose:
   ```bash
   docker-compose up --build -d
   ```

3. **Access the application**:
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:8000
   - Admin Panel: http://localhost:8000/admin

### Stopping the Application

```bash
docker-compose down
```

To also remove volumes (including processed videos):
```bash
docker-compose down -v
```

## Usage

### 1. Upload a Video

1. Open http://localhost:3000 in your browser
2. Drag and drop a video file onto the upload area, or click to select
3. Supported formats: MP4, AVI, MOV, MKV, WMV, FLV, WebM

### 2. Configure Settings

Adjust the processing parameters:

- **Silence Level (dB)**: Lower values detect quieter sounds as silence (default: 30)
- **Silence Duration (seconds)**: Minimum duration to consider as silence (default: 0.5)
- **Video Codec**: Choose from H.264, H.265, VP8, VP9
- **Video Bitrate**: 1M to 24M depending on quality needs
- **Video Preset**: Balance between encoding speed and quality
- **Audio Settings**: Codec, bitrate, and sample rate options

### 3. Process and Download

1. Click "Upload" to start processing
2. Monitor progress in the task list
3. Download the processed video when complete

## API Endpoints

### Tasks
- `GET /api/tasks/` - List all tasks
- `POST /api/tasks/` - Create new processing task
- `GET /api/tasks/{id}/` - Get task details
- `GET /api/tasks/{id}/status/` - Get task status
- `DELETE /api/tasks/{id}/delete/` - Delete task

### Example API Usage

```bash
# Create a new task
curl -X POST http://localhost:8000/api/tasks/ \
  -F "input_file=@video.mp4" \
  -F "silence_level=30" \
  -F "silence_duration=0.5"

# Check task status
curl http://localhost:8000/api/tasks/{task-id}/status/
```

## Configuration

### Environment Variables

Create a `.env` file in the project root:

```env
# Django Settings
DEBUG=1
SECRET_KEY=your-secret-key-here

# Database (optional - defaults to SQLite)
DATABASE_URL=postgresql://user:password@db:5432/silencecut

# Redis
REDIS_URL=redis://redis:6379

# File Upload Limits
MAX_FILE_SIZE=500MB
```

### Docker Compose Customization

Edit `docker-compose.yml` to:
- Change port mappings
- Add environment variables
- Configure volume mounts
- Adjust resource limits

## Development

### Backend Development

```bash
cd backend
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

### Frontend Development

```bash
cd frontend
npm install
npm start
```

### Running Tests

```bash
# Backend tests
cd backend
python manage.py test

# Frontend tests
cd frontend
npm test
```

## Troubleshooting

### Common Issues

1. **Docker not starting**:
   - Ensure Docker Desktop is running
   - Check available disk space
   - Restart Docker service

2. **Video processing fails**:
   - Check FFmpeg installation in container
   - Verify video file format is supported
   - Check available disk space

3. **Frontend not connecting to backend**:
   - Verify both services are running
   - Check port mappings in docker-compose.yml
   - Clear browser cache

4. **Out of memory errors**:
   - Increase Docker memory limit
   - Process smaller video files
   - Close other applications

### Logs

View service logs:
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f backend
docker-compose logs -f frontend
docker-compose logs -f celery
```

### Performance Optimization

1. **For large videos**:
   - Increase Docker memory allocation
   - Use faster video presets (ultrafast, superfast)
   - Consider using SSD storage

2. **For multiple users**:
   - Use PostgreSQL instead of SQLite
   - Configure Redis persistence
   - Set up load balancing

## Security Considerations

- Change the default SECRET_KEY in production
- Use environment variables for sensitive data
- Configure proper CORS settings
- Set up HTTPS in production
- Implement user authentication if needed
- Add file size and type validation

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review Docker and service logs
3. Create an issue on GitHub
4. Check FFmpeg documentation for video processing issues
