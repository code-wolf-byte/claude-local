#!/usr/bin/env bash
# Stop the anthropic-to-ollama proxy started by start-proxy.sh.
# Usage: stop-proxy.sh [port]

PORT="${1:-4001}"
PID_FILE="/tmp/ollama-proxy-${PORT}.pid"

if [ -f "${PID_FILE}" ]; then
    PID=$(cat "${PID_FILE}")
    if kill -0 "${PID}" 2>/dev/null; then
        kill "${PID}"
        echo "stopped proxy (PID ${PID})"
    else
        echo "proxy PID ${PID} not running"
    fi
    rm -f "${PID_FILE}"
else
    # Fallback: find by port
    PID=$(lsof -ti "tcp:${PORT}" 2>/dev/null | head -1)
    if [ -n "${PID}" ]; then
        kill "${PID}"
        echo "stopped proxy on port ${PORT} (PID ${PID})"
    else
        echo "no proxy found on port ${PORT}"
    fi
fi
