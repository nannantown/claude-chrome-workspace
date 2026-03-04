#!/bin/bash
# Chrome Cache Cleaner
# Clears cache for regular Chrome and all workspaces

echo "=== Chrome Cache Cleaner ==="
echo ""

freed=0

get_size_mb() {
  du -sm "$1" 2>/dev/null | awk '{print $1}'
}

clean_dir() {
  local dir="$1"
  local label="$2"
  if [ -d "$dir" ]; then
    size=$(get_size_mb "$dir")
    rm -rf "$dir"/*
    freed=$((freed + size))
    echo "  Cleaned $label: ${size} MB"
  fi
}

# Regular Chrome
echo "Regular Chrome:"
clean_dir "$HOME/Library/Caches/Google/Chrome" "Caches"
clean_dir "$HOME/Library/Application Support/Google/Chrome/Default/Cache" "Default/Cache"
clean_dir "$HOME/Library/Application Support/Google/Chrome/Default/Service Worker/CacheStorage" "Service Worker"

# Workspaces
for ws in "$HOME"/.chrome-workspaces/*/; do
  [ -d "$ws" ] || continue
  name=$(basename "$ws")
  echo ""
  echo "Workspace: $name"
  clean_dir "$ws/Default/Cache" "Cache"
  clean_dir "$ws/Default/Service Worker" "Service Worker"
  clean_dir "$ws/Default/GPUCache" "GPUCache"
done

echo ""
freed_gb=$(echo "scale=1; $freed / 1024" | bc)
echo "Total freed: ${freed_gb} GB (${freed} MB)"

osascript -e "display notification \"Freed ${freed_gb} GB of Chrome cache\" with title \"Cache Cleaned\" sound name \"Purr\""
