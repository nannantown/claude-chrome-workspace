# Claude Chrome Workspace

Workspace isolation tool for Chrome browser operations.

## Browser Operation Decision Flow

```
Browser operation needed
  ├─ Info retrieval / scroll / form / click
  │    → evaluate_script (CSS selector / text match)
  │    → take_screenshot to verify
  │
  └─ Only when evaluate_script cannot identify elements
       → take_snapshot for uid → click(uid) / fill(uid)
```

**Always try evaluate_script first. take_snapshot is a fallback.**

take_snapshot returns the full a11y tree (200KB+), requiring extra tool calls. evaluate_script returns only the needed data as JSON.

## Rules

1. **click/fill requires uid** — Use uid from snapshot. No coordinate support
2. **Re-fetch snapshot after navigation** — uids are ephemeral. Includes SPA transitions
3. **No parallel browser ops** — Prevents collateral failures
4. **`handle_dialog` accepts `accept` / `dismiss`** — `decline` is invalid
5. **Use `initScript` for `confirm()` pages** — Inject `window.confirm = () => false`
6. **Handle dialogs first** — Run `handle_dialog` before snapshot

## File Structure

- `scripts/` — Chrome launch/management shell scripts
- `skills/` — Claude Code skill definitions
