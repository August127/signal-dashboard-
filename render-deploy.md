# Signal Realtime Dashboard - Render Deployment Guide

## Quick Start

### 1. Push to GitHub

```bash
git remote add origin https://github.com/YOUR_USERNAME/signal-dashboard.git
git branch -M main
git push -u origin main
```

### 2. Create Services in Render Dashboard

Go to https://dashboard.render.com and create 4 services:

#### Service 1: WebSocket Server
- **Type**: Web Service
- **Name**: signal-websocket
- **Runtime**: Docker
- **Dockerfile**: ./Dockerfile
- **Start Command**: `python websocket_server.py`
- **Plan**: Starter ($7/mo)

Environment Variables:
```
REDIS_HOST=redis-signal.internal
REDIS_PORT=6379
KAFKA_BOOTSTRAP_SERVERS=upstash-kafka-broker.onrender.com:9092
PORT=8000
ENV=production
POLL_INTERVAL=1
```

#### Service 2: Kafka Consumer
- **Type**: Web Service
- **Name**: signal-kafka-consumer
- **Runtime**: Docker
- **Dockerfile**: ./Dockerfile
- **Start Command**: `python kafka_consumer.py`
- **Plan**: Starter ($7/mo)

Environment Variables:
```
REDIS_HOST=redis-signal.internal
REDIS_PORT=6379
KAFKA_BOOTSTRAP_SERVERS=upstash-kafka-broker.onrender.com:9092
KAFKA_TOPIC=signal_stream
KAFKA_GROUP=signal-consumer-group
SIGNAL_TTL=300
```

#### Service 3: Streamlit Dashboard
- **Type**: Web Service
- **Name**: signal-dashboard
- **Runtime**: Docker
- **Start Command**: `streamlit run dashboard_ws.py --server.port 8501`
- **Plan**: Starter ($7/mo)

Environment Variables:
```
WS_URL=wss://signal-websocket.onrender.com/ws
STREAMLIT_SERVER_PORT=8501
STREAMLIT_SERVER_ADDRESS=0.0.0.0
STREAMLIT_CLIENT_TOOLBARPOSITION=bottom
```

#### Service 4: Redis Database
- **Type**: Redis
- **Name**: redis-signal
- **Plan**: Free (256MB)

Click "Create Redis" → Render provisions it automatically

### 3. Configure Kafka (Choose One)

**Option A: Upstash (Recommended - Free)**
1. Go to https://upstash.com/
2. Sign up (free tier available)
3. Create Kafka cluster
4. Get Bootstrap Servers: `xxx.upstash.io:9092`
5. Get Username & Password
6. Add to Render env:
   ```
   KAFKA_BOOTSTRAP_SERVERS=xxx.upstash.io:9092
   KAFKA_USERNAME=xxx
   KAFKA_PASSWORD=xxx
   ```

**Option B: Use Render's Private Network**
Deploy Kafka as another Docker service using `confluentinc/cp-kafka:7.5.0`

### 4. Verify Deployment

After all services deploy:

```bash
# Check WebSocket health
curl https://signal-websocket.onrender.com/health
# Response: {"status":"healthy","redis":"connected","active_clients":0}

# Fetch signals
curl https://signal-websocket.onrender.com/signals

# Access dashboard
https://signal-dashboard.onrender.com
```

## Service URLs

Once deployed:
- 🌐 Dashboard: `https://signal-dashboard.onrender.com`
- 🔗 WebSocket: `wss://signal-websocket.onrender.com/ws`
- 🏥 Health: `https://signal-websocket.onrender.com/health`
- 📋 Signals: `https://signal-websocket.onrender.com/signals`

## Environment Variables Reference

### All Services
```yaml
# Redis
REDIS_HOST: redis-signal.internal (Render internal) or redis.provider.com (external)
REDIS_PORT: 6379

# Kafka
KAFKA_BOOTSTRAP_SERVERS: upstash-url.com:9092 (Upstash) or kafka.internal:9092 (private)
KAFKA_TOPIC: signal_stream
KAFKA_GROUP: signal-consumer-group

# WebSocket Server
PORT: 8000
ENV: production
POLL_INTERVAL: 1
SIGNAL_TTL: 300

# Streamlit Dashboard
WS_URL: wss://signal-websocket.onrender.com/ws
STREAMLIT_SERVER_PORT: 8501
STREAMLIT_SERVER_ADDRESS: 0.0.0.0
```

## Costs Breakdown

| Service | Plan | Cost/Month |
|---------|------|-----------|
| WebSocket Server | Starter | $7 |
| Kafka Consumer | Starter | $7 |
| Dashboard | Starter | $7 |
| Redis | Free | $0 |
| Kafka (Upstash) | Free | $0 |
| **Total** | | **$21/mo** |

Upgrade to Pro ($25/mo each) if you need:
- Always-on (no auto-sleep)
- More CPU/memory
- Priority support

## Auto-Deploy on Push

Render auto-deploys every time you push to `main`:

```bash
git add .
git commit -m "Update dashboard styling"
git push origin main  # Automatically deploys to Render
```

## Monitoring & Logs

In Render Dashboard:
1. Select service
2. Click "Logs" tab
3. View real-time logs
4. Filter by error/warning

## Troubleshooting

### Service shows "Failed"
- Check "Logs" tab for errors
- Verify environment variables are set
- Ensure Dockerfile runs locally first: `docker build -t signal:latest .`

### "Connect refused" on WebSocket
- Check REDIS_HOST is correct (internal or external)
- Verify KAFKA_BOOTSTRAP_SERVERS is reachable
- Check if Redis/Kafka services are running

### Dashboard shows "Disconnected"
- Verify WS_URL in dashboard env vars
- Check browser console (F12 → Console)
- Ensure WebSocket service is healthy: curl the health endpoint

### No signals appearing on dashboard
- Publish test signal to Kafka topic
- Check Kafka Consumer logs for errors
- Verify Redis has data: use Render Redis CLI

### "Port already in use"
- Render manages ports automatically
- Just set PORT=8000 env var
- Don't use hardcoded ports in code

## Advanced Configuration

### Custom Domain
1. Render Dashboard → Select service
2. Settings → Custom Domain
3. Add your domain
4. Update DNS CNAME record

### Rate Limiting
Set in WebSocket Server env:
```
POLL_INTERVAL=2  # Poll Redis every 2 seconds instead of 1
```

### Redis Persistence
Add to Redis service environment:
```
REDIS_APPENDONLY=yes
REDIS_APPENDFSYNC=everysec
```

## Security

### Protect Sensitive Data
1. Use Render's Secrets (not env vars)
2. Set KAFKA_USERNAME/PASSWORD as secrets
3. Enable HTTPS (automatic with .onrender.com)

### Network Security
- All Render services share private network
- External traffic goes through HTTPS only
- Redis only accessible from Render services

## Scaling

### Horizontal Scaling (Multiple Instances)
1. Render Dashboard → Service Settings
2. Enable "Horizontal Scaling"
3. Set min/max instances

### Performance Tuning
- Increase POLL_INTERVAL if Redis load is high
- Use Redis caching for dashboard queries
- Add compression to WebSocket messages

## Backup & Recovery

### Backup Redis Data
1. Render Dashboard → Redis → Backups
2. Enable automatic backups
3. Restore from backup if needed

### Rollback Deployment
1. Render Dashboard → Deployments
2. Select previous deployment
3. Click "Redeploy"

## CI/CD with GitHub Actions

GitHub Actions workflow included (`.github/workflows/deploy.yml`):
```bash
git push origin main  # Automatically runs tests & deploys
```

## Getting Help

- 📚 Render Docs: https://render.com/docs
- 💬 Community: https://render.com/community
- 🐛 Issues: Check repo issues on GitHub
- 📧 Support: support@render.com

---

**Ready to deploy? Start with Step 1: Push to GitHub above!**
