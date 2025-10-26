#!/bin/bash

echo "Fixing database migration issue..."
echo "================================="

# Stop the current backend container
echo "Stopping backend container..."
docker-compose stop backend

# Run migrations in the backend container
echo "Running database migrations..."
docker-compose run --rm backend python manage.py makemigrations
docker-compose run --rm backend python manage.py migrate

# Start the backend container again
echo "Starting backend container..."
docker-compose start backend

echo ""
echo "Database fixed! The API should now work properly."
echo "You can access the application at http://localhost:3000"
