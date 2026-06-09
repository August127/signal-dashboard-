#!/bin/bash
set -e

echo "🔧 Setting up Signal Dashboard project..."

# Create .env if doesn't exist
if [ ! -f .env ]; then
    cp .env.example .env
    echo "✓ Created .env file (update with your values)"
fi

# Build Docker image
echo "🐳 Building Docker image..."
docker build -t signal-dashboard:latest .

# Start services
echo "🚀 Starting services with docker-compose..."
docker-compose up -d

# Wait for services
echo "⏳ Waiting for services to start..."
sleep 5

# Check health
echo "🏥 Checking service health..."
curl -s http://localhost:8000/health | python -m json.tool || echo "WebSocket server not ready yet"

echo ""
echo "✅ Setup complete!"
echo ""
echo "📍 Access points:"
echo "  🔗 WebSocket: ws://localhost:8000/ws"
echo "  📊 Dashboard: http://localhost:8501"
echo "  🏥 Health: http://localhost:8000/health"
echo "  📋 Signals API: http://localhost:8000/signals"
echo ""
echo "📋 View logs:"
echo "  docker-compose logs -f"
echo ""
echo "🛑 Stop services:"
echo "  docker-compose down"
