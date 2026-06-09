import os
import json
import logging
import time
from kafka import KafkaConsumer
from kafka.errors import KafkaError
import redis
from dotenv import load_dotenv

load_dotenv()

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)

# Configuration
KAFKA_BOOTSTRAP_SERVERS = os.getenv("KAFKA_BOOTSTRAP_SERVERS", "localhost:9092").split(",")
KAFKA_TOPIC = os.getenv("KAFKA_TOPIC", "signal_stream")
KAFKA_GROUP = os.getenv("KAFKA_GROUP", "signal-consumer-group")

REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", 6379))
REDIS_DB = int(os.getenv("REDIS_DB", 0))
SIGNAL_TTL = int(os.getenv("SIGNAL_TTL", 300))

logger.info(f"Kafka brokers: {KAFKA_BOOTSTRAP_SERVERS}")
logger.info(f"Kafka topic: {KAFKA_TOPIC}")
logger.info(f"Redis: {REDIS_HOST}:{REDIS_PORT}")


def connect_redis():
    """Connect to Redis with retries"""
    max_retries = 5
    for attempt in range(max_retries):
        try:
            r = redis.Redis(
                host=REDIS_HOST,
                port=REDIS_PORT,
                db=REDIS_DB,
                decode_responses=True,
                socket_connect_timeout=5,
            )
            r.ping()
            logger.info("✓ Connected to Redis")
            return r
        except Exception as e:
            logger.warning(f"Redis connection attempt {attempt + 1}/{max_retries} failed: {e}")
            if attempt < max_retries - 1:
                time.sleep(2 ** attempt)
            else:
                raise


def connect_kafka():
    """Connect to Kafka with retries"""
    max_retries = 5
    for attempt in range(max_retries):
        try:
            consumer = KafkaConsumer(
                KAFKA_TOPIC,
                bootstrap_servers=KAFKA_BOOTSTRAP_SERVERS,
                group_id=KAFKA_GROUP,
                value_deserializer=lambda x: json.loads(x.decode("utf-8")),
                fetch_max_wait_ms=int(os.getenv("KAFKA_FETCH_WAIT", 10)),
                session_timeout_ms=6000,
                heartbeat_interval_ms=3000,
                auto_offset_reset="latest",
            )
            logger.info("✓ Connected to Kafka")
            return consumer
        except KafkaError as e:
            logger.warning(f"Kafka connection attempt {attempt + 1}/{max_retries} failed: {e}")
            if attempt < max_retries - 1:
                time.sleep(2 ** attempt)
            else:
                raise


def main():
    try:
        r = connect_redis()
        consumer = connect_kafka()

        logger.info("Starting Kafka consumer loop...")
        message_count = 0

        for msg in consumer:
            try:
                data = msg.value

                # Validate data structure
                if not isinstance(data, dict) or "symbol" not in data:
                    logger.warning(f"Invalid message format: {data}")
                    continue

                # Store in Redis with TTL
                key = f"signal:{data['symbol']}"
                r.set(key, json.dumps(data), ex=SIGNAL_TTL)
                message_count += 1

                if message_count % 100 == 0:
                    logger.info(f"Processed {message_count} messages")

            except json.JSONDecodeError as e:
                logger.error(f"JSON decode error: {e}")
            except redis.RedisError as e:
                logger.error(f"Redis error: {e}")
                # Attempt to reconnect
                try:
                    r = connect_redis()
                except Exception as reconnect_error:
                    logger.error(f"Failed to reconnect to Redis: {reconnect_error}")
                    raise
            except Exception as e:
                logger.error(f"Unexpected error processing message: {e}")

    except KeyboardInterrupt:
        logger.info("Shutting down gracefully...")
    except Exception as e:
        logger.error(f"Fatal error: {e}")
        raise
    finally:
        try:
            consumer.close()
            r.close()
            logger.info("Resources closed")
        except:
            pass


if __name__ == "__main__":
    main()
