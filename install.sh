#!/bin/bash
# Claude Chrome Workspace Installer
# Usage:
#   Install:    bash install.sh
#   Uninstall:  bash install.sh --uninstall
set -euo pipefail

# ─── Config ───────────────────────────────────────
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DIR="$CLAUDE_DIR/skills/chrome-workspace"
SCRIPTS_DIR="$CLAUDE_DIR/scripts"
PORT_FILE="$CLAUDE_DIR/chrome-next-port"
ZSHRC="$HOME/.zshrc"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m'

ok()   { echo -e "  ${GREEN}[OK]${NC} $1"; }
fail() { echo -e "  ${RED}[FAIL]${NC} $1"; }
warn() { echo -e "  ${YELLOW}[SKIP]${NC} $1"; }

# ─── Uninstall ────────────────────────────────────
if [[ "${1:-}" == "--uninstall" ]]; then
  echo "Uninstalling Claude Chrome Workspace..."
  echo ""

  # Remove skill
  if [[ -d "$SKILLS_DIR" ]]; then
    rm -rf "$SKILLS_DIR"
    ok "Removed $SKILLS_DIR"
  else
    warn "Skill directory not found"
  fi

  # Remove templates
  if [[ -f "$CLAUDE_DIR/templates/claudemd-chrome.md" ]]; then
    rm "$CLAUDE_DIR/templates/claudemd-chrome.md"
    ok "Removed $CLAUDE_DIR/templates/claudemd-chrome.md"
  fi

  # Remove scripts
  for script in chrome-workspace.sh chrome-workspace-init.sh chrome-cache-check.sh chrome-cache-clean.sh; do
    if [[ -f "$SCRIPTS_DIR/$script" ]]; then
      rm "$SCRIPTS_DIR/$script"
      ok "Removed $SCRIPTS_DIR/$script"
    fi
  done

  # Remove port counter
  if [[ -f "$PORT_FILE" ]]; then
    rm "$PORT_FILE"
    ok "Removed $PORT_FILE"
  fi

  # Remove zshrc additions
  if [[ -f "$ZSHRC" ]]; then
    # Create backup
    cp "$ZSHRC" "$ZSHRC.bak"

    # Remove the claude() function block and aliases
    python3 << 'PYEOF'
import re, os

zshrc = os.path.expanduser("~/.zshrc")
with open(zshrc) as f:
    content = f.read()

# Remove the claude() wrapper function (comment + function block)
content = re.sub(
    r'# Chrome auto-launch wrapper for Claude Code\nclaude\(\) \{.*?\n\}\n*',
    '', content, flags=re.DOTALL
)

# Remove chrome-workspace aliases
for alias in [
    r"alias chrome-workspace-init='~/.claude/scripts/chrome-workspace-init.sh'\n?",
    r"alias chrome-cache-check='~/.claude/scripts/chrome-cache-check.sh'\n?",
    r"alias chrome-cache-clean='~/.claude/scripts/chrome-cache-clean.sh'\n?",
]:
    content = re.sub(alias, '', content)

with open(zshrc, 'w') as f:
    f.write(content)
PYEOF
    ok "Removed claude() wrapper and aliases from .zshrc (backup: .zshrc.bak)"
  fi

  echo ""
  echo "Uninstall complete. Restart your terminal to apply changes."
  echo "Note: ~/.chrome-workspaces/ was NOT removed (contains browser profiles)."
  echo "  To remove profiles: rm -rf ~/.chrome-workspaces/"
  exit 0
fi

# ─── Install ──────────────────────────────────────
echo "Installing Claude Chrome Workspace..."
echo ""

# Prerequisites check
echo "Checking prerequisites..."
errors=0

if ! command -v python3 &>/dev/null; then
  fail "python3 not found"; errors=$((errors + 1))
else
  ok "python3"
fi

if ! command -v curl &>/dev/null; then
  fail "curl not found"; errors=$((errors + 1))
else
  ok "curl"
fi

if ! command -v npx &>/dev/null; then
  fail "npx not found (install Node.js)"; errors=$((errors + 1))
else
  ok "npx (Node.js)"
fi

if [[ -d "/Applications/Google Chrome.app" ]]; then
  ok "Google Chrome"
else
  fail "Google Chrome not found in /Applications"; errors=$((errors + 1))
fi

if ! command -v claude &>/dev/null; then
  warn "claude CLI not found (install: npm install -g @anthropic-ai/claude-code)"
fi

if [[ $errors -gt 0 ]]; then
  echo ""
  fail "Missing $errors prerequisite(s). Please install them and retry."
  exit 1
fi

echo ""

# 1. Copy skill
echo "Installing skill..."
mkdir -p "$SKILLS_DIR"
cp "$REPO_DIR/skills/chrome-workspace/SKILL.md" "$SKILLS_DIR/SKILL.md"
ok "Copied SKILL.md to $SKILLS_DIR/"

# 2. Copy templates
echo "Installing templates..."
TEMPLATES_DIR="$CLAUDE_DIR/templates"
mkdir -p "$TEMPLATES_DIR"
cp "$REPO_DIR/templates/claudemd-chrome.md" "$TEMPLATES_DIR/claudemd-chrome.md"
ok "Copied claudemd-chrome.md to $TEMPLATES_DIR/"

# 3. Copy scripts
echo "Installing scripts..."

mkdir -p "$SCRIPTS_DIR"
for script in chrome-workspace.sh chrome-workspace-init.sh chrome-cache-check.sh chrome-cache-clean.sh; do
  cp "$REPO_DIR/scripts/$script" "$SCRIPTS_DIR/$script"
  chmod +x "$SCRIPTS_DIR/$script"
  ok "Installed $script"
done

# 4. Initialize port counter
if [[ ! -f "$PORT_FILE" ]]; then
  echo "9222" > "$PORT_FILE"
  ok "Initialized chrome-next-port to 9222"
else
  warn "chrome-next-port already exists ($(cat "$PORT_FILE"))"
fi

# 5. Add to .zshrc
echo "Configuring shell..."
touch "$ZSHRC"

if grep -q 'chrome-workspace' "$ZSHRC" 2>/dev/null || grep -q '# Chrome auto-launch wrapper' "$ZSHRC" 2>/dev/null; then
  warn ".zshrc already contains chrome-workspace configuration"
else
  cat >> "$ZSHRC" << 'ZSHEOF'

# Chrome auto-launch wrapper for Claude Code
claude() {
  if [[ -f .mcp.json ]]; then
    local port
    port=$(grep -o '"http://127.0.0.1:[0-9]*"' .mcp.json 2>/dev/null | grep -o '[0-9]\{4,\}' | head -1)
    if [[ -n "$port" ]] && ! curl -s --max-time 1 "http://127.0.0.1:$port/json/version" > /dev/null 2>&1; then
      local workspace
      workspace=$(basename "$PWD")
      echo "Launching Chrome (port $port)..."
      ~/.claude/scripts/chrome-workspace.sh "$workspace" "$port" > /dev/null 2>&1
      local i
      for i in {1..15}; do
        sleep 1
        if curl -s --max-time 1 "http://127.0.0.1:$port/json/version" > /dev/null 2>&1; then
          echo "Chrome ready."
          break
        fi
      done
    fi
  fi
  command claude "$@"
}

alias chrome-workspace-init='~/.claude/scripts/chrome-workspace-init.sh'
alias chrome-cache-check='~/.claude/scripts/chrome-cache-check.sh'
alias chrome-cache-clean='~/.claude/scripts/chrome-cache-clean.sh'
ZSHEOF
  ok "Added claude() wrapper and aliases to .zshrc"
fi

echo ""
echo -e "${GREEN}Installation complete!${NC}"
echo ""
echo "Next steps:"
echo "  1. Restart your terminal (or run: source ~/.zshrc)"
echo "  2. Navigate to a project directory"
echo "  3. Run: /chrome-workspace (inside Claude Code)"
echo ""
echo "Available commands:"
echo "  chrome-workspace-init <name>  - Initialize workspace for current project"
echo "  chrome-cache-check            - Check Chrome cache size"
echo "  chrome-cache-clean            - Clean Chrome cache"
