#!/bin/bash

# Render Quick Deploy Script
# Usage: bash render-quick-deploy.sh

set -e

echo "🚀 Signal Dashboard - Render Quick Deploy"
echo "=========================================="
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Step 1: GitHub Setup
echo -e "${BLUE}Step 1: GitHub Repository${NC}"
read -p "GitHub username: " GITHUB_USER
read -p "Repository name (default: signal-dashboard): " REPO_NAME
REPO_NAME=${REPO_NAME:-signal-dashboard}

git remote remove origin 2>/dev/null || true
git remote add origin https://github.com/${GITHUB_USER}/${REPO_NAME}.git
git branch -M main
git push -u origin main

echo -e "${GREEN}✓ Pushed to GitHub${NC}"
echo ""

# Step 2: Generate Render Config
echo -e "${BLUE}Step 2: Generating Render Config${NC}"

cat > .render-config.json << EOF
{
  "github_repo": "https://github.com/${GITHUB_USER}/${REPO_NAME}",
  "services": [
    {
      "name": "signal-websocket",
      "type": "web",
      "dockerfile": "./Dockerfile",
      "startCommand": "python websocket_server.py",
      "plan": "starter",
      "envVars": {
        "REDIS_HOST": "redis-signal.internal",
        "REDIS_PORT": "6379",
        "KAFKA_BOOTSTRAP_SERVERS": "REPLACE_WITH_UPSTASH_URL",
        "PORT": "8000",
        "ENV": "production"
      }
    },
    {
      "name": "signal-kafka-consumer",
      "type": "web",
      "dockerfile": "./Dockerfile",
      "startCommand": "python kafka_consumer.py",
      "plan": "starter",
      "envVars": {
        "REDIS_HOST": "redis-signal.internal",
        "KAFKA_BOOTSTRAP_SERVERS": "REPLACE_WITH_UPSTASH_URL"
      }
    },
    {
      "name": "signal-dashboard",
      "type": "web",
      "startCommand": "streamlit run dashboard_ws.py --server.port 8501",
      "plan": "starter",
      "envVars": {
        "WS_URL": "wss://signal-websocket.onrender.com/ws",
        "STREAMLIT_SERVER_PORT": "8501"
      }
    }
  ]
}
EOF

echo -e "${GREEN}✓ Config generated: .render-config.json${NC}"
echo ""

# Step 3: Instructions
echo -e "${BLUE}Step 3: Manual Setup in Render Dashboard${NC}"
echo ""
echo "1. Go to: https://dashboard.render.com"
echo "2. Click: New → Web Service"
echo "3. Connect GitHub: ${GITHUB_USER}/${REPO_NAME}"
echo ""
echo -e "${YELLOW}Service 1: signal-websocket${NC}"
echo "   Name: signal-websocket"
echo "   Dockerfile: ./Dockerfile"
echo "   Start Command: python websocket_server.py"
echo "   Region: Singapore"
echo "   Plan: Starter"
echo ""
echo -e "${YELLOW}Service 2: signal-kafka-consumer${NC}"
echo "   Name: signal-kafka-consumer"
echo "   Dockerfile: ./Dockerfile"
echo "   Start Command: python kafka_consumer.py"
echo "   Region: Singapore"
echo "   Plan: Starter"
echo ""
echo -e "${YELLOW}Service 3: signal-dashboard${NC}"
echo "   Name: signal-dashboard"
echo "   Start Command: streamlit run dashboard_ws.py --server.port 8501"
echo "   Region: Singapore"
echo "   Plan: Starter"
echo ""
echo -e "${YELLOW}Database: Redis${NC}"
echo "   From Render Marketplace"
echo "   Plan: Free tier (256MB)"
echo ""

# Step 4: Kafka Setup
echo -e "${BLUE}Step 4: Kafka Setup${NC}"
echo ""
echo "Create Kafka cluster (choose one):"
echo ""
echo "Option A: Upstash (Recommended - Free)"
echo "   1. Go to: https://upstash.com/"
echo "   2. Create free Kafka cluster"
echo "   3. Get Bootstrap Server URL"
echo "   4. Add to KAFKA_BOOTSTRAP_SERVERS env var"
echo ""
echo "Option B: Render Kafka Service"
echo "   1. Deploy another web service with Kafka"
echo "   2. Use kafka-signal.internal:9092"
echo ""

# Step 5: Environment Variables
echo -e "${BLUE}Step 5: Set Environment Variables${NC}"
echo ""
echo "Copy to Render Dashboard for each service:"
echo ""
cat > render-env-vars.txt << 'EOF'
# WebSocket Server
REDIS_HOST=redis-signal.internal
REDIS_PORT=6379
KAFKA_BOOTSTRAP_SERVERS=your-upstash-url.upstash.io:9092
PORT=8000
ENV=production
POLL_INTERVAL=1

# Kafka Consumer
KAFKA_TOPIC=signal_stream
KAFKA_GROUP=signal-consumer-group
SIGNAL_TTL=300

# Dashboard
WS_URL=wss://signal-websocket.onrender.com/ws
STREAMLIT_SERVER_PORT=8501
STREAMLIT_SERVER_ADDRESS=0.0.0.0
EOF

echo "   Saved to: render-env-vars.txt"
echo "   Copy each section to the respective service"
echo ""

# Step 6: Verify
echo -e "${BLUE}Step 6: After Deployment${NC}"
echo ""
echo "Test your services:"
echo "   WebSocket Health: curl https://signal-websocket.onrender.com/health"
echo "   Signals API: curl https://signal-websocket.onrender.com/signals"
echo "   Dashboard: https://signal-dashboard.onrender.com"
echo ""

# Step 7: Auto-Deploy
echo -e "${BLUE}Step 7: Auto-Deploy on Push${NC}"
echo ""
echo "Every push to main auto-deploys:"
echo "   git add ."
echo "   git commit -m 'Update dashboard'"
echo "   git push origin main"
echo ""

echo -e "${GREEN}=========================================="
echo "✅ Setup Complete!"
echo "==========================================${NC}"
echo ""
echo "📚 Full Guide: ./RENDER-DEPLOY.md"
echo "📊 Repository: https://github.com/${GITHUB_USER}/${REPO_NAME}"
echo "🌐 Dashboard (after deploy): https://signal-dashboard.onrender.com"
echo ""
