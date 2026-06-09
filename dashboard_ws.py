import os
import json
import logging
import streamlit as st
import websocket
from dotenv import load_dotenv

load_dotenv()

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

st.set_page_config(
    page_title="Realtime Mobile Dashboard",
    layout="wide",
    initial_sidebar_state="expanded",
)

st.title("📊 Realtime Mobile Dashboard")

# Configuration
WS_URL = os.getenv("WS_URL", "ws://localhost:8000/ws")

# Sidebar
with st.sidebar:
    st.header("Configuration")
    st.info(f"🔗 Connected to: {WS_URL}")

# Main content
col1, col2 = st.columns([3, 1])

with col1:
    signals_container = st.container()

with col2:
    status_container = st.container()

# State management
if "signals" not in st.session_state:
    st.session_state.signals = []
if "connected" not in st.session_state:
    st.session_state.connected = False
if "last_update" not in st.session_state:
    st.session_state.last_update = None


def update_display():
    """Update the dashboard display"""
    with status_container:
        if st.session_state.connected:
            st.success("🟢 Connected")
        else:
            st.error("🔴 Disconnected")

        if st.session_state.last_update:
            st.caption(f"Updated: {st.session_state.last_update}")

    with signals_container:
        if st.session_state.signals:
            signals = st.session_state.signals
            st.subheader(f"Signals ({len(signals)})")

            # Display as table
            data = []
            for signal in signals:
                data.append({
                    "Symbol": signal.get("symbol", "N/A"),
                    "Price": f"${signal.get('price', 0):.2f}",
                    "Change": f"{signal.get('change', 0):.2f}%",
                    "Volume": f"{signal.get('volume', 0):,}",
                })

            st.dataframe(data, use_container_width=True)

            # Show raw JSON in expander
            with st.expander("📋 Raw Data"):
                st.json(signals)
        else:
            st.info("Waiting for signal data...")


def on_message(ws, message):
    """Handle WebSocket messages"""
    try:
        payload = json.loads(message)
        st.session_state.signals = payload.get("signals", [])
        st.session_state.connected = True

        from datetime import datetime
        st.session_state.last_update = datetime.now().strftime("%H:%M:%S")

    except json.JSONDecodeError as e:
        logger.error(f"JSON decode error: {e}")
    except Exception as e:
        logger.error(f"Error processing message: {e}")


def on_error(ws, error):
    """Handle WebSocket errors"""
    logger.error(f"WebSocket error: {error}")
    st.session_state.connected = False


def on_close(ws, close_status_code, close_msg):
    """Handle WebSocket close"""
    logger.info("WebSocket closed")
    st.session_state.connected = False


def on_open(ws):
    """Handle WebSocket open"""
    logger.info("WebSocket connected")
    st.session_state.connected = True


# Initial display
update_display()

# WebSocket connection (runs once per session)
if "ws" not in st.session_state:
    try:
        ws = websocket.WebSocketApp(
            WS_URL,
            on_message=on_message,
            on_error=on_error,
            on_close=on_close,
            on_open=on_open,
        )
        st.session_state.ws = ws

        # Run WebSocket in background (for Streamlit)
        import threading
        ws_thread = threading.Thread(target=ws.run_forever, daemon=True)
        ws_thread.start()

        st.info("🔄 Connecting to WebSocket server...")

    except Exception as e:
        st.error(f"Failed to connect: {e}")
        logger.error(f"Connection error: {e}")

# Refresh display periodically
import time
time.sleep(1)
st.rerun()
