#!/bin/bash

echo "Restarting SilenceCut Web Application with fresh database..."
echo "=========================================================="

# Stop existing containers
echo "Stopping existing containers..."
docker-compose down

# Remove the database volume to start fresh
echo "Removing old database..."
docker volume rm silencecut_redis_data 2>/dev/null || true

# Rebuild and start services
echo "Rebuilding and starting services..."
docker-compose up --build -d

echo ""
echo "Services restarted successfully!"
echo ""
echo "🌐 Frontend: http://localhost:3000"
echo "🔧 Backend API: http://localhost:8000"
echo "📊 Admin Panel: http://localhost:8000/admin"
echo ""
echo "To view logs, run: docker-compose logs -f"
