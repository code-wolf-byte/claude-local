# claude-local

A Claude Code plugin that dispatches parallel Ollama sub-agents (qwen3-coder) for focused single-file coding tasks.

## Setup

1. Install the plugin:
   ```bash
   claude --plugin-dir ~/claude-ops/claude-local
   ```
   Or register it permanently in `~/.claude/settings.json` (see below).

2. Ensure `anthropic-to-ollama` and `ollama` are installed and `qwen3-coder` is pulled:
   ```bash
   ollama pull qwen3-coder
   ```

3. Make the scripts executable:
   ```bash
   chmod +x ~/claude-ops/claude-local/scripts/*.sh
   ```

## Usage

```
/local-agents <description of what you want done>
```

Claude will:
1. Start the Ollama proxy if not running
2. Break your task into single-file subtasks
3. Pre-compute each solution (Claude does the thinking)
4. Spawn qwen3-coder agents in parallel — each agent writes one file and runs the build
5. Report results

## Why single-file tasks only?

qwen3-coder via the anthropic-to-ollama proxy is reliable for **write one file + verify build** operations. It struggles with multi-step tool-use (reading multiple files, reasoning, planning). The `/local-agents` command pattern keeps Claude as the planner and uses local agents only for execution.

## Permanent registration

Add to `~/.claude/plugins/installed_plugins.json`:
```json
"claude-local@local": [{
  "scope": "user",
  "installPath": "/home/YOUR_USER/claude-ops/claude-local",
  "version": "1.0.0",
  "installedAt": "2026-06-26T00:00:00.000Z",
  "lastUpdated": "2026-06-26T00:00:00.000Z"
}]
```

Add to `~/.claude/settings.json`:
```json
"enabledPlugins": {
  "claude-local@local": true
}
```

## Scripts

| Script | Purpose |
|--------|---------|
| `scripts/start-proxy.sh [port] [model]` | Start the anthropic-to-ollama proxy (default: port 4001, qwen3-coder) |
| `scripts/run-agents.sh <task1.txt> ...` | Spawn parallel agents, one per task file |
| `scripts/stop-proxy.sh [port]` | Stop the proxy |

## Environment variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `CLAUDE_LOCAL_PORT` | `4001` | Proxy port |
| `CLAUDE_LOCAL_MODEL` | `claude-sonnet-4-6` | Model name sent to proxy (proxy remaps to Ollama model) |
