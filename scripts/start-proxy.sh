#!/usr/bin/env bash
# Start the anthropic-to-ollama proxy on port 4001 if not already running.
# Usage: start-proxy.sh [port] [model]

PORT="${1:-4001}"
MODEL="${2:-qwen3-coder}"
LOG="/tmp/anthropic-to-ollama.log"

# Already up?
if curl -s "http://localhost:${PORT}/health" >/dev/null 2>&1; then
    echo "proxy already running on port ${PORT}"
    exit 0
fi

# Ensure ollama is running
if ! curl -s http://localhost:11434/api/tags >/dev/null 2>&1; then
    echo "starting ollama..."
    ollama serve >/dev/null 2>&1 &
    sleep 2
fi

# Start proxy
echo "starting anthropic-to-ollama proxy on port ${PORT} (model: ${MODEL})..."
anthropic-to-ollama "${PORT}" "${MODEL}" >"${LOG}" 2>&1 &
PROXY_PID=$!

# Wait up to 10s for readiness
for i in $(seq 1 20); do
    if curl -s "http://localhost:${PORT}/health" >/dev/null 2>&1; then
        echo "proxy ready (PID ${PROXY_PID})"
        echo "${PROXY_PID}" > "/tmp/ollama-proxy-${PORT}.pid"
        exit 0
    fi
    if ! kill -0 "${PROXY_PID}" 2>/dev/null; then
        echo "proxy crashed on startup. log:"
        tail -20 "${LOG}"
        exit 1
    fi
    sleep 0.5
done

echo "proxy did not become ready in time. log:"
tail -20 "${LOG}"
kill "${PROXY_PID}" 2>/dev/null
exit 1
