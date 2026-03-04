#!/bin/bash
# Chrome Cache Monitor
# Checks total Chrome cache size and sends macOS notification if over threshold

THRESHOLD_MB=5120  # 5 GB

get_size_mb() {
  du -sm "$1" 2>/dev/null | awk '{print $1}'
}

total=0

# Regular Chrome cache
for dir in \
  "$HOME/Library/Caches/Google/Chrome" \
  "$HOME/Library/Application Support/Google/Chrome/Default/Cache" \
  "$HOME/Library/Application Support/Google/Chrome/Default/Service Worker/CacheStorage"; do
  if [ -d "$dir" ]; then
    size=$(get_size_mb "$dir")
    total=$((total + size))
  fi
done

# Chrome workspaces cache
for ws in "$HOME"/.chrome-workspaces/*/; do
  [ -d "$ws" ] || continue
  for sub in "Default/Cache" "Default/Service Worker" "Default/GPUCache"; do
    if [ -d "$ws/$sub" ]; then
      size=$(get_size_mb "$ws/$sub")
      total=$((total + size))
    fi
  done
done

if [ "$total" -gt "$THRESHOLD_MB" ]; then
  total_gb=$(echo "scale=1; $total / 1024" | bc)
  osascript -e "display notification \"Chrome cache: ${total_gb} GB (threshold: $(echo "scale=1; $THRESHOLD_MB / 1024" | bc) GB). Run: chrome-cache-clean\" with title \"Chrome Cache Alert\" sound name \"Glass\""
fi
