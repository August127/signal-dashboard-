# Deployment Guide

## Railway.io Deployment

### Prerequisites
- Railway account (https://railway.app)
- GitHub repo connected to Railway
- Docker Hub account (optional, for image caching)

### Step 1: Push to GitHub
```bash
git init
git add .
git commit -m "Initial commit"
git remote add origin https://github.com/YOUR_USERNAME/signal-dashboard.git
git branch -M main
git push -u origin main
```

### Step 2: Railway Setup
1. Go to https://railway.app/dashboard
2. Click "New Project" → "Deploy from GitHub repo"
3. Select `signal-dashboard` repo
4. Create services:
   - **WebSocket Server**: Build from Dockerfile
   - **Kafka Consumer**: `command: python kafka_consumer.py`
5. Add plugins:
   - Redis (Railway Marketplace)
   - PostgreSQL (optional, for logging)
6. Set environment variables:
   ```
   REDIS_HOST=redis.railway.internal (or Railway Redis hostname)
   KAFKA_BOOTSTRAP_SERVERS=kafka-broker:9092 (use external Kafka or Railway)
   PORT=8000
   ENV=production
   ```
7. Deploy

### Step 3: Configure External Services
- If using external Kafka: set `KAFKA_BOOTSTRAP_SERVERS` to broker URL
- If using Railway Redis: Railway auto-injects `REDIS_HOST`

### Step 4: Access
- WebSocket: `wss://your-app.railway.app/ws`
- Health: `https://your-app.railway.app/health`

---

## Render.com Deployment

### Prerequisites
- Render account (https://render.com)
- GitHub repo connected to Render
- Dockerfile in repo

### Step 1: Push to GitHub (same as Railway)

### Step 2: Render Setup
1. Go to https://dashboard.render.com
2. Click "New" → "Web Service"
3. Connect GitHub repo → Select `signal-dashboard`
4. Configure:
   - **Name**: signal-websocket
   - **Environment**: Docker
   - **Build Command**: (auto-detected)
   - **Start Command**: `python websocket_server.py`
   - **Plan**: Starter or Pro

### Step 3: Environment Variables
In Render dashboard → Environment:
```
REDIS_HOST=redis-service-name.render.internal
KAFKA_BOOTSTRAP_SERVERS=kafka:9092
PORT=8000
ENV=production
```

### Step 4: Add Services
Create additional services:
- **Kafka Consumer**: Same repo, `command: python kafka_consumer.py`
- **Dashboard**: Same repo, `command: streamlit run dashboard_ws.py --server.port 8501`
- **Redis**: Use Render Marketplace

### Step 5: Access
- WebSocket: `wss://signal-websocket.onrender.com/ws`
- Dashboard: `https://signal-dashboard.onrender.com`
- Health: `https://signal-websocket.onrender.com/health`

---

## Environment Variables Reference

### WebSocket Server
```
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_DB=0
KAFKA_BOOTSTRAP_SERVERS=localhost:9092
PORT=8000
ENV=production
POLL_INTERVAL=1
```

### Kafka Consumer
```
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_DB=0
KAFKA_BOOTSTRAP_SERVERS=localhost:9092
KAFKA_TOPIC=signal_stream
KAFKA_GROUP=signal-consumer-group
KAFKA_FETCH_WAIT=10
SIGNAL_TTL=300
```

### Dashboard
```
WS_URL=ws://localhost:8000/ws
STREAMLIT_SERVER_PORT=8501
STREAMLIT_SERVER_ADDRESS=0.0.0.0
```

---

## CI/CD with GitHub Actions

File: `.github/workflows/deploy.yml`

Features:
- Auto-deploy to Railway on push to `main`
- Build and push Docker image to Docker Hub
- Caching with GitHub Actions

### Setup:
1. Add secrets in GitHub repo settings:
   - `RAILWAY_TOKEN`: Get from Railway dashboard
   - `DOCKER_USERNAME`: Your Docker Hub username
   - `DOCKER_PASSWORD`: Your Docker Hub token

2. Update `.github/workflows/deploy.yml` with your usernames

3. Push to GitHub → auto-deploy starts

---

## Troubleshooting

### Railway: Build fails
- Check build logs in Railway dashboard
- Ensure `Dockerfile` is in root
- Verify `requirements.txt` has all dependencies

### Render: Service unhealthy
- Check logs: Dashboard → Select service → Logs
- Verify health endpoint: `/health`
- Check env vars are set correctly

### WebSocket connection refused
- Verify ports are exposed: Railway/Render should auto-expose
- Check firewall: both services must be in same internal network
- Use internal URLs for Kafka/Redis (e.g., `redis.railway.internal`)

### Kafka not found
- If using external Kafka: verify broker URL is accessible
- If using Railway/Render Kafka: use internal service URL
- Check credentials if auth is required

---

## Monitoring

### Railway
- Dashboard shows real-time logs
- Metrics tab for CPU/Memory/Network
- Alerts can be configured

### Render
- Logs available in dashboard
- Metrics in service details
- Email alerts for failures

---

## Scaling

### Railway
- Upgrade plan to add more resources
- Enable autoscaling in settings

### Render
- Scale on Starter+ plans
- Use environment variables to tune performance

---

## Costs

### Railway
- Pay-as-you-go ($5-50/month typical)
- Free tier limited

### Render
- Starter: Free tier with limitations
- Standard+: $7-50/month

---

## Local Testing Before Deploy

```bash
# Build image
docker build -t signal-dashboard:latest .

# Test with docker-compose
docker-compose up -d

# Run tests
curl http://localhost:8000/health
curl http://localhost:8000/signals

# View logs
docker-compose logs -f websocket_server

# Stop all
docker-compose down
```

---

## Next Steps

1. Update README with your deployed URLs
2. Set up monitoring/alerts
3. Configure auto-scaling if needed
4. Set up backups for Redis data
5. Add authentication if exposing to internet
