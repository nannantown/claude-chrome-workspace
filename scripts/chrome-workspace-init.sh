#!/bin/bash
# Usage: chrome-workspace-init <workspace-name> [port]
# Run in a project directory to set up Chrome workspace.
# Port is auto-assigned if not specified.
set -euo pipefail

NAME="${1:-}"
if [[ -z "$NAME" ]]; then
  echo "Usage: chrome-workspace-init <workspace-name> [port]"
  echo "Example: chrome-workspace-init work"
  exit 1
fi

COUNTER_FILE="$HOME/.claude/chrome-next-port"

if [[ -n "${2:-}" ]]; then
  PORT="$2"
else
  if [[ -f "$COUNTER_FILE" ]]; then
    PORT=$(cat "$COUNTER_FILE")
  else
    PORT=9222
  fi
  echo $((PORT + 1)) > "$COUNTER_FILE"
fi

SETTINGS=".mcp.json"

python3 << PYEOF
import json, os

settings_path = "$SETTINGS"
port = $PORT

if os.path.exists(settings_path):
    with open(settings_path) as f:
        data = json.load(f)
else:
    data = {}

if "mcpServers" not in data:
    data["mcpServers"] = {}

data["mcpServers"]["chrome"] = {
    "type": "stdio",
    "command": "npx",
    "args": ["-y", "chrome-devtools-mcp@latest", "--browserUrl", f"http://127.0.0.1:{port}"]
}

with open(settings_path, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PYEOF

# Add Chrome rules to CLAUDE.md if not present
CLAUDEMD="CLAUDE.md"
TEMPLATE_DIR="$(dirname "$(dirname "$(readlink -f "$0")")")/templates"
TEMPLATE="$HOME/.claude/templates/claudemd-chrome.md"

# Fallback: check repo templates dir
if [[ ! -f "$TEMPLATE" ]] && [[ -f "$TEMPLATE_DIR/claudemd-chrome.md" ]]; then
  TEMPLATE="$TEMPLATE_DIR/claudemd-chrome.md"
fi

if [[ -f "$TEMPLATE" ]]; then
  if [[ -f "$CLAUDEMD" ]]; then
    if ! grep -q 'chrome-devtools-mcp' "$CLAUDEMD" 2>/dev/null; then
      echo "" >> "$CLAUDEMD"
      cat "$TEMPLATE" >> "$CLAUDEMD"
      echo "  Added Chrome rules to existing CLAUDE.md"
    else
      echo "  CLAUDE.md already contains Chrome rules"
    fi
  else
    cat "$TEMPLATE" > "$CLAUDEMD"
    echo "  Created CLAUDE.md with Chrome rules"
  fi
fi

echo "Workspace '$NAME' configured:"
echo "  Port: $PORT"
echo "  Project: $(pwd)"
echo ""
echo "Just run 'claude' — Chrome will auto-launch."
