#!/usr/bin/env bash
# Spawn one claude-local agent per task file, all in parallel.
# Each task file contains a complete prompt for a single-file write operation.
#
# Usage: run-agents.sh <task1.txt> [task2.txt] ... [task5.txt]
# Output: writes results to /tmp/agent_result_<basename>.txt
# Exit code: 0 if all agents succeeded, 1 if any failed

PORT="${CLAUDE_LOCAL_PORT:-4001}"
MODEL="${CLAUDE_LOCAL_MODEL:-claude-sonnet-4-6}"
PIDS=()
RESULTS=()

if [ $# -eq 0 ]; then
    echo "usage: run-agents.sh <task_file> [task_file...]" >&2
    exit 1
fi

if ! curl -s "http://localhost:${PORT}/health" >/dev/null 2>&1; then
    echo "proxy not running on port ${PORT}. Run start-proxy.sh first." >&2
    exit 1
fi

# Spawn all agents in parallel
for task_file in "$@"; do
    if [ ! -f "${task_file}" ]; then
        echo "warning: task file not found: ${task_file}" >&2
        continue
    fi
    base=$(basename "${task_file}" .txt)
    result="/tmp/agent_result_${base}.txt"
    RESULTS+=("${result}")

    ANTHROPIC_BASE_URL="http://localhost:${PORT}" \
    ANTHROPIC_MODEL="${MODEL}" \
    claude -p "$(cat "${task_file}")" --output-format text \
        > "${result}" 2>&1 &
    PIDS+=($!)
    echo "spawned agent for ${base} (PID $!)"
done

# Wait for all agents
ALL_OK=true
for i in "${!PIDS[@]}"; do
    pid="${PIDS[$i]}"
    result="${RESULTS[$i]}"
    wait "${pid}"
    code=$?
    if [ "${code}" -ne 0 ]; then
        echo "agent PID ${pid} exited with code ${code}"
        ALL_OK=false
    fi
    echo "--- result: ${result} ---"
    cat "${result}"
    echo ""
done

if [ "${ALL_OK}" = true ]; then
    echo "all agents completed successfully"
    exit 0
else
    echo "one or more agents failed"
    exit 1
fi
