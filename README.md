# Signal Realtime Dashboard

Real-time data streaming system with Kafka → Redis → WebSocket → Streamlit dashboard. Optimized for mobile clients.

## Architecture

```
Kafka (signal_stream) 
  ↓ [kafka_consumer.py]
Redis (signal:* cache, TTL 300s)
  ↓ [websocket_server.py - polls every 1s]
WebSocket Server (FastAPI, /ws endpoint)
  ↓ [dashboard_ws.py - Streamlit]
Dashboard UI
```

## Features

✅ **Robust error handling** - Redis/Kafka reconnection logic, graceful degradation  
✅ **Production-ready** - Health checks, structured logging, environment config  
✅ **Containerized** - Multi-stage Dockerfile, docker-compose for local dev  
✅ **Deployment ready** - Railway.io & Render.com configs included  
✅ **WebSocket optimization** - Connection pooling, dead client cleanup, message batching  
✅ **Streamlit enhancements** - Session state management, better UI/UX  

## Local Development

### Prerequisites
- Docker & Docker Compose
- Or: Python 3.11+, Redis 7+, Kafka 3.5+

### Start with Docker Compose
```bash
cp .env.example .env
docker-compose up -d
```

Services:
- 🔗 WebSocket Server: `ws://localhost:8000/ws`
- 📊 Dashboard: `http://localhost:8501`
- 🔴 Redis: `localhost:6379`
- 📬 Kafka: `localhost:9092`

### Or: Manual Setup
```bash
# Terminal 1: Redis
redis-server

# Terminal 2: Kafka + Zookeeper (use Confluent Docker images or local Kafka)
# See docker-compose.yml for setup

# Terminal 3: WebSocket Server
python websocket_server.py

# Terminal 4: Kafka Consumer
python kafka_consumer.py

# Terminal 5: Dashboard
streamlit run dashboard_ws.py
```

## Configuration

Set via `.env` file (see `.env.example`):
- `REDIS_HOST`, `REDIS_PORT`, `REDIS_DB`
- `KAFKA_BOOTSTRAP_SERVERS`, `KAFKA_TOPIC`, `KAFKA_GROUP`
- `POLL_INTERVAL` (WebSocket polling rate, default 1s)
- `SIGNAL_TTL` (Redis key expiry, default 300s)
- `WS_URL` (Dashboard WebSocket URL)
- `PORT` (WebSocket server port)
- `ENV` (production / development)

## API Endpoints

### WebSocket
- `ws://localhost:8000/ws` - Real-time signal stream

### HTTP (REST)
- `GET /health` - Health check (Redis + client count)
- `GET /signals` - Fetch all current signals as JSON

## Production Deployment

### Railway.io
```bash
railway login
railway init
# Update railway.json with your services
railway up
```

Set env vars in Railway dashboard:
- `REDIS_HOST`, `KAFKA_BOOTSTRAP_SERVERS` (use Railway internal domains)
- Add Redis & Kafka plugins to your Railway project

### Render.com
```bash
git push (triggers auto-deploy via render.yaml)
```

In Render dashboard:
1. Create Redis service (Render Database)
2. Create Kafka service or connect external Kafka
3. Deploy WebSocket, Consumer, and Dashboard services
4. Set env vars pointing to Redis/Kafka endpoints

### Environment Variables for Production
- `REDIS_HOST` → Railway/Render Redis internal address
- `KAFKA_BOOTSTRAP_SERVERS` → Railway/Render Kafka address or external
- `PORT` → 8000 (or expose via Render/Railway)
- `WS_URL` → Public WebSocket URL (e.g., `wss://app.onrender.com/ws`)
- `ENV` → `production`

## Key Improvements Made

1. **Error Handling**
   - Redis connection retries with exponential backoff
   - Kafka consumer error recovery
   - WebSocket disconnect handling
   - JSON decode validation

2. **Logging**
   - Structured logging for debugging
   - Connection status messages
   - Message processing counters

3. **Performance**
   - Connection pooling (Redis, Kafka)
   - Client connection management (remove dead clients)
   - Configurable polling interval
   - TTL-based cache expiry

4. **DevOps**
   - Health check endpoints
   - Multi-stage Docker build (smaller images)
   - Environment-based configuration
   - Docker Compose for local full-stack testing

5. **Code Quality**
   - Type hints
   - Docstrings
   - PEP 8 compliance
   - Async/await patterns in FastAPI

## Testing

### Local WebSocket Test
```bash
curl -i -N -H "Connection: Upgrade" -H "Upgrade: websocket" http://localhost:8000/ws
```

### Health Check
```bash
curl http://localhost:8000/health
```

### Fetch Signals (REST)
```bash
curl http://localhost:8000/signals
```

## Troubleshooting

**Redis connection failed**
- Ensure Redis is running: `docker ps | grep redis`
- Check `REDIS_HOST` and `REDIS_PORT` env vars

**Kafka connection failed**
- Ensure Kafka + Zookeeper are running
- Verify `KAFKA_BOOTSTRAP_SERVERS` is correct
- Check Kafka logs: `docker logs signal_kafka`

**No signals appearing**
- Check if messages are being published to Kafka topic
- Verify consumer is running: `docker logs signal_kafka_consumer`
- Check Redis has keys: `redis-cli KEYS "signal:*"`

**WebSocket disconnects**
- Check WebSocket server logs: `docker logs signal_websocket`
- Verify network connectivity between services
- Check for firewall issues on ports 8000, 8501

## License

MIT
