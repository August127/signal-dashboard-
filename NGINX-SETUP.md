# Signal Dashboard - Nginx Reverse Proxy Deployment

## Local Testing

### Start all services with Nginx

```bash
# Build and start
docker-compose up -d

# Wait for services to be ready
sleep 10

# Test endpoints
curl http://localhost:8080/health
curl http://localhost:8080/signals
curl http://localhost:8080/
```

All services now accessible through **single port 8080**:
- Dashboard: http://localhost:8080
- WebSocket: ws://localhost:8080/ws
- Health: http://localhost:8080/health
- Signals: http://localhost:8080/signals

### View logs

```bash
# All services
docker-compose logs -f

# Nginx only
docker-compose logs -f nginx

# WebSocket
docker-compose logs -f websocket_server

# Dashboard
docker-compose logs -f dashboard
```

### Stop services

```bash
docker-compose down
```

---

## Railway Deployment

### Step 1: Update Environment Variables

The Nginx service will expose port 8080, but Railway will map it to 80.

Update `websocket_server.py` to use correct headers:

The app already handles X-Forwarded-Proto, so no changes needed.

### Step 2: Deploy on Railway

1. **Nginx API Gateway** (Primary Service)
   - Name: `api-gateway`
   - Dockerfile: `Dockerfile.nginx`
   - Port: 8080 (Railway maps to 80)
   - Auto-deploy on push

2. **WebSocket Server** (Background)
   - Name: `websocket-server`
   - Dockerfile: `Dockerfile`
   - Start: `python websocket_server.py`
   - Environment:
     ```
     REDIS_HOST=redis.railway.internal
     KAFKA_BOOTSTRAP_SERVERS=kafka.upstash.io:9092
     PORT=8000
     ENV=production
     ```

3. **Kafka Consumer** (Background)
   - Name: `kafka-consumer`
   - Dockerfile: `Dockerfile`
   - Start: `python kafka_consumer.py`
   - Environment:
     ```
     REDIS_HOST=redis.railway.internal
     KAFKA_BOOTSTRAP_SERVERS=kafka.upstash.io:9092
     ```

4. **Dashboard** (Background)
   - Name: `dashboard`
   - Dockerfile: `Dockerfile`
   - Start: `streamlit run dashboard_ws.py --server.port 8501`
   - Environment:
     ```
     WS_URL=wss://YOUR_DOMAIN/ws
     STREAMLIT_SERVER_PORT=8501
     STREAMLIT_SERVER_ADDRESS=0.0.0.0
     ```

5. **Redis Database**
   - Add from Railway Marketplace
   - Plan: Free (500MB)

6. **Kafka** (if not using Upstash)
   - Or use Upstash free tier (recommended)

### Step 3: Link Services

In Railway Dashboard, set private network:
- All services automatically connect via `service-name.railway.internal`
- Nginx connects to `websocket-server:8000` and `dashboard:8501`

### Step 4: Set Domain

1. Get Railway domain: `https://api-gateway-xxx.railway.app`
2. Or add custom domain in service settings

### Step 5: Test Deployment

```bash
# Health check
curl https://api-gateway-xxx.railway.app/health

# Signals API
curl https://api-gateway-xxx.railway.app/signals

# WebSocket
wss://api-gateway-xxx.railway.app/ws

# Dashboard
https://api-gateway-xxx.railway.app
```

---

## URL Structure After Deployment

| Endpoint | URL |
|----------|-----|
| Dashboard | `https://api.yourdomain.com/` |
| WebSocket | `wss://api.yourdomain.com/ws` |
| Health Check | `https://api.yourdomain.com/health` |
| Signals API | `https://api.yourdomain.com/signals` |

**All from a single domain!** 🎉

---

## Features

✅ **Rate Limiting**
- API: 10 req/sec per IP
- WebSocket: 100 req/sec per IP

✅ **Security Headers**
- X-Frame-Options
- X-Content-Type-Options
- X-XSS-Protection

✅ **WebSocket Support**
- Proper upgrade headers
- Long timeout (86400s)
- Connection keep-alive

✅ **Streamlit Compatibility**
- Buffering disabled
- Static files routing (_stcore/)
- WebSocket upgrade support

✅ **Health Checks**
- Nginx health endpoint
- Automatic service restart on failure

---

## Troubleshooting

### "Cannot connect to backend"

Check nginx logs:
```bash
docker-compose logs nginx
```

Verify services are running:
```bash
docker-compose ps
```

### WebSocket disconnects

Ensure `WS_URL` environment variable is correct in dashboard:
```
WS_URL=wss://your-domain.com/ws
```

### Dashboard shows blank

Check Streamlit logs:
```bash
docker-compose logs dashboard
```

Verify `STREAMLIT_SERVER_PORT=8501`

### Nginx 502 Bad Gateway

Services may not be ready. Wait 10 seconds and retry.

Check service health:
```bash
curl http://localhost:8080/health
```

---

## Performance Tips

1. **Enable Nginx caching** for static files
2. **Increase worker processes** for high traffic
3. **Enable gzip compression** in nginx.conf
4. **Use CDN** for static assets
5. **Monitor WebSocket connections** with dashboards

---

## Custom Domain Setup

### On Railway

1. Go to service → Settings → Custom Domain
2. Add your domain (e.g., `api.example.com`)
3. Add DNS CNAME record pointing to Railway URL
4. Wait for SSL certificate (automatic)

### DNS Configuration

```
CNAME api.example.com → api-gateway-xxx.railway.app
```

---

## Production Checklist

- [ ] Nginx health check passing
- [ ] All services deployed and healthy
- [ ] Environment variables set correctly
- [ ] Custom domain configured (optional)
- [ ] SSL certificate active
- [ ] Logs monitored for errors
- [ ] Rate limiting tuned for your traffic
- [ ] Backup Redis enabled
- [ ] Monitoring & alerts configured

---

## Next Steps

1. Test locally with `docker-compose up`
2. Push changes to GitHub
3. Deploy Nginx service to Railway first
4. Deploy other services
5. Test all endpoints
6. Monitor logs for errors
7. Add custom domain (optional)
