#!/bin/bash
set -e

echo "🚀 Starting Render deployment for Signal Dashboard..."
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check prerequisites
echo "📋 Checking prerequisites..."

if ! command -v git &> /dev/null; then
    echo -e "${RED}✗ Git not found. Please install Git.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Git${NC}"

if ! command -v curl &> /dev/null; then
    echo -e "${RED}✗ curl not found.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ curl${NC}"

# Step 1: Push to GitHub
echo ""
echo "1️⃣  Pushing code to GitHub..."
read -p "Enter your GitHub username: " github_user
read -p "Enter your repository name (default: signal-dashboard): " repo_name
repo_name=${repo_name:-signal-dashboard}

git remote add origin https://github.com/${github_user}/${repo_name}.git 2>/dev/null || git remote set-url origin https://github.com/${github_user}/${repo_name}.git
git branch -M main
git push -u origin main

echo -e "${GREEN}✓ Code pushed to GitHub${NC}"
echo "📍 Repository: https://github.com/${github_user}/${repo_name}"

# Step 2: Prompt for Render setup
echo ""
echo "2️⃣  Next steps in Render Dashboard:"
echo ""
echo "   a) Go to https://dashboard.render.com"
echo "   b) Click 'New' → 'Web Service'"
echo "   c) Select your GitHub repository: ${repo_name}"
echo "   d) Configure services:"
echo ""
echo "      🔹 Service 1: signal-websocket"
echo "         - Dockerfile: ./Dockerfile"
echo "         - Start: python websocket_server.py"
echo "         - Plan: Starter ($7/mo)"
echo ""
echo "      🔹 Service 2: signal-kafka-consumer"
echo "         - Dockerfile: ./Dockerfile"
echo "         - Start: python kafka_consumer.py"
echo "         - Plan: Starter ($7/mo)"
echo ""
echo "      🔹 Service 3: signal-dashboard"
echo "         - Start: streamlit run dashboard_ws.py --server.port 8501"
echo "         - Plan: Starter ($7/mo)"
echo ""
echo "   e) Add Redis from Render Marketplace (Free tier)"
echo ""

# Step 3: Environment variables template
echo "3️⃣  Environment Variables to Add:"
echo ""
cat > render-env-template.txt << 'EOF'
# WebSocket Server Environment
REDIS_HOST=redis-signal.internal
REDIS_PORT=6379
KAFKA_BOOTSTRAP_SERVERS=kafka-signal.internal:9092
PORT=8000
ENV=production
POLL_INTERVAL=1

# Kafka Consumer Environment
KAFKA_TOPIC=signal_stream
KAFKA_GROUP=signal-consumer-group
SIGNAL_TTL=300

# Dashboard Environment
WS_URL=wss://signal-websocket.onrender.com/ws
STREAMLIT_SERVER_PORT=8501
STREAMLIT_SERVER_ADDRESS=0.0.0.0
EOF

echo "   Saved to: render-env-template.txt"
echo "   Copy these to Render Dashboard for each service"

# Step 4: Verification
echo ""
echo "4️⃣  After deployment, verify with:"
echo ""
echo "   curl https://signal-websocket.onrender.com/health"
echo "   curl https://signal-websocket.onrender.com/signals"
echo "   https://signal-dashboard.onrender.com"
echo ""

echo -e "${GREEN}✅ Setup complete!${NC}"
echo ""
echo "📚 Full guide: https://github.com/${github_user}/${repo_name}/blob/main/render-deploy.md"
echo ""
echo "💡 Tips:"
echo "   • Auto-deploy: Push to main → Render auto-deploys"
echo "   • View logs: Render Dashboard → Service → Logs"
echo "   • Health endpoint: /health returns service status"
echo ""
