---
description: Spawn parallel qwen3-coder (Ollama) sub-agents for focused single-file coding tasks. Each agent gets a pre-written solution — no multi-step reasoning required from the local model.
argument-hint: "<task description>"
allowed-tools: Bash, Read, Write, Edit
---

# /local-agents — Ollama Sub-Agent Dispatcher

The user invoked this with: $ARGUMENTS

## How this works

qwen3-coder (via anthropic-to-ollama) is reliable for **single-operation tasks**: write one file, run one build command, report back. It fails on open-ended multi-step tasks. This command follows that constraint.

## Steps

1. **Start the proxy** using the helper script if it isn't already up:
   ```bash
   ~/claude-ops/claude-local/scripts/start-proxy.sh
   ```
   Wait until `curl -s http://localhost:4001/health` returns `{"status":"ok"}`.

2. **Understand the task** from `$ARGUMENTS`. Break it into 2–5 independent subtasks where each subtask touches exactly one file and has a clear acceptance criterion.

3. **Pre-compute each solution yourself** (you are the main model — do the thinking here). For each subtask:
   - Read the relevant file(s)
   - Determine the exact change needed
   - Write the complete new file content (or a precise diff) to a temp file:
     ```bash
     cat > /tmp/agent_task_N.txt << 'TASK'
     Write EXACTLY the following content to <path/to/file.rs>:

     <COMPLETE FILE CONTENT HERE>

     Then run: cargo build --release 2>&1 | tail -5
     Report: SUCCESS or FAILURE with any error lines.
     TASK
     ```

4. **Spawn agents in parallel** — one per subtask:
   ```bash
   ~/claude-ops/claude-local/scripts/run-agents.sh /tmp/agent_task_1.txt /tmp/agent_task_2.txt ...
   ```
   This script spawns one `claude -p` process per task file, all in parallel, writes results to `/tmp/agent_result_N.txt`, and waits for all to finish.

5. **Collect and report** results by reading each `/tmp/agent_result_N.txt` and summarising what succeeded or failed. Fix any failures yourself if the build broke.

## Constraints

- Keep each subtask to **one file write + one build check**. No reading, no reasoning.
- Provide the **complete file content** in the prompt — agents must not need to read existing files.
- If a task requires reading first, do that reading yourself (step 3) and embed the result in the agent prompt.
- Max 5 agents at once (proxy throughput).
