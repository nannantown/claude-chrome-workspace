#!/bin/bash
# Usage: chrome-workspace.sh <workspace-name> <port> [color-hex]
# Example: chrome-workspace.sh work 9222 '#1A73E8'

WORKSPACE_NAME="${1:-default}"
PORT="${2:-9222}"
COLOR_HEX="${3:-}"
USER_DATA_DIR="$HOME/.chrome-workspaces/$WORKSPACE_NAME"

mkdir -p "$USER_DATA_DIR/Default"
echo "$PORT" > "$USER_DATA_DIR/.port"

# Create startup page with workspace name and color
STARTUP_DIR="$USER_DATA_DIR/startup"
mkdir -p "$STARTUP_DIR"

# Determine accent color for startup page
ACCENT="${COLOR_HEX:-#555}"

cat > "$STARTUP_DIR/index.html" <<HTMLEOF
<!DOCTYPE html>
<html><head>
<title>$WORKSPACE_NAME</title>
<style>
  body { margin: 0; height: 100vh; display: flex; flex-direction: column; align-items: center; justify-content: center; background: #1a1a1a; font-family: -apple-system, sans-serif; }
  h1 { color: rgba(255,255,255,0.25); font-size: 28px; font-weight: 200; letter-spacing: 0.3em; text-transform: uppercase; }
  .accent { width: 40px; height: 4px; background: $ACCENT; margin-bottom: 24px; border-radius: 2px; }
</style>
</head>
<body><div class="accent"></div><h1>$WORKSPACE_NAME</h1></body></html>
HTMLEOF

STARTUP_URL="file://$STARTUP_DIR/index.html"

open -na "Google Chrome" --args \
  --remote-debugging-port="$PORT" \
  --remote-allow-origins=* \
  --user-data-dir="$USER_DATA_DIR" \
  "$STARTUP_URL"

echo "Chrome started: workspace=$WORKSPACE_NAME, port=$PORT"
echo "Configure MCP: --browserUrl http://127.0.0.1:$PORT"
