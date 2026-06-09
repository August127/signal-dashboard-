import os
import asyncio
import json
import logging
from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
import redis
from dotenv import load_dotenv

load_dotenv()

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Signal WebSocket Server")

# CORS for cross-origin requests
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Redis configuration
REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", 6379))
REDIS_DB = int(os.getenv("REDIS_DB", 0))

try:
    r = redis.Redis(
        host=REDIS_HOST,
        port=REDIS_PORT,
        db=REDIS_DB,
        decode_responses=True,
        socket_connect_timeout=5,
        socket_keepalive=True,
    )
    r.ping()
    logger.info(f"✓ Connected to Redis at {REDIS_HOST}:{REDIS_PORT}")
except Exception as e:
    logger.error(f"✗ Redis connection failed: {e}")
    raise


class ConnectionManager:
    def __init__(self):
        self.active_connections: list[WebSocket] = []

    async def connect(self, websocket: WebSocket):
        await websocket.accept()
        self.active_connections.append(websocket)
        logger.info(f"Client connected. Total: {len(self.active_connections)}")

    def disconnect(self, websocket: WebSocket):
        if websocket in self.active_connections:
            self.active_connections.remove(websocket)
        logger.info(f"Client disconnected. Total: {len(self.active_connections)}")

    async def broadcast(self, data: list):
        disconnected = []
        for connection in self.active_connections:
            try:
                await connection.send_json({"signals": data, "timestamp": asyncio.get_event_loop().time()})
            except Exception as e:
                logger.warning(f"Failed to send to client: {e}")
                disconnected.append(connection)

        for connection in disconnected:
            self.disconnect(connection)

    def get_active_count(self) -> int:
        return len(self.active_connections)


manager = ConnectionManager()


@app.on_event("startup")
async def startup():
    logger.info("WebSocket server starting...")


@app.on_event("shutdown")
async def shutdown():
    logger.info("WebSocket server shutting down...")


@app.get("/health")
async def health_check():
    """Health check endpoint for Railway/Render"""
    try:
        r.ping()
        return {
            "status": "healthy",
            "redis": "connected",
            "active_clients": manager.get_active_count(),
        }
    except Exception as e:
        return {"status": "unhealthy", "error": str(e)}, 503


@app.get("/signals")
async def get_signals():
    """REST endpoint to fetch current signals"""
    try:
        keys = r.keys("signal:*")
        data = []
        for key in keys:
            try:
                signal = json.loads(r.get(key))
                data.append(signal)
            except json.JSONDecodeError:
                logger.warning(f"Failed to decode signal: {key}")
        return {"signals": data, "count": len(data)}
    except Exception as e:
        logger.error(f"Error fetching signals: {e}")
        return {"error": str(e)}, 500


@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):
    await manager.connect(websocket)
    last_data = None
    poll_interval = float(os.getenv("POLL_INTERVAL", 1))

    try:
        while True:
            await asyncio.sleep(poll_interval)

            try:
                keys = r.keys("signal:*")
                data = []
                for key in keys:
                    try:
                        signal = json.loads(r.get(key))
                        data.append(signal)
                    except (json.JSONDecodeError, TypeError):
                        continue

                # Sort by symbol for consistent ordering
                data.sort(key=lambda x: x.get("symbol", ""))

                if data != last_data:
                    await manager.broadcast(data)
                    last_data = data

            except redis.RedisError as e:
                logger.error(f"Redis error during poll: {e}")
                await asyncio.sleep(poll_interval * 2)  # Back off on error
            except Exception as e:
                logger.error(f"Unexpected error during poll: {e}")

    except WebSocketDisconnect:
        manager.disconnect(websocket)
    except Exception as e:
        logger.error(f"WebSocket error: {e}")
        manager.disconnect(websocket)


if __name__ == "__main__":
    import uvicorn

    port = int(os.getenv("PORT", 8000))
    uvicorn.run(
        "websocket_server:app",
        host="0.0.0.0",
        port=port,
        reload=os.getenv("ENV", "production") == "development",
    )
