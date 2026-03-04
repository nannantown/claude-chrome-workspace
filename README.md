# Claude Chrome Workspace

Claude Code で Chrome ブラウザを操作するためのワークスペース分離ツール。

プロジェクトごとに専用の Chrome インスタンスを CDP (Chrome DevTools Protocol) 経由で起動し、デスクトップの Chrome と干渉しないようにします。

## 仕組み

```
                    ┌─────────────────────────┐
                    │      Claude Code        │
                    └────────┬────────────────┘
                             │ MCP (stdio)
                    ┌────────▼────────────────┐
                    │  chrome-devtools-mcp     │
                    │  (npx auto-install)      │
                    └────────┬────────────────┘
                             │ CDP (port 9222+)
                    ┌────────▼────────────────┐
                    │  Dedicated Chrome        │
                    │  --user-data-dir         │
                    │  --remote-debugging-port │
                    └─────────────────────────┘
```

- 各プロジェクトに固有のポートを割り当て
- Chrome プロファイルはワークスペースごとに分離（ログイン状態は別々）
- `claude` コマンド実行時に Chrome を自動起動（shell wrapper）

## 前提条件

- **macOS**
- **Google Chrome**
- **Claude Code** (`npm install -g @anthropic-ai/claude-code`)
- **Node.js** (npx が使えること)
- **python3**, **curl**

## インストール

### リポジトリをクローン

```bash
git clone https://github.com/nannantown/claude-chrome-workspace.git
cd claude-chrome-workspace
bash install.sh
```

### ワンコマンド

```bash
curl -fsSL https://raw.githubusercontent.com/nannantown/claude-chrome-workspace/main/install.sh -o /tmp/ccw-install.sh && \
  git clone https://github.com/nannantown/claude-chrome-workspace.git /tmp/claude-chrome-workspace && \
  cd /tmp/claude-chrome-workspace && bash install.sh && \
  rm -rf /tmp/claude-chrome-workspace /tmp/ccw-install.sh
```

## 使い方

### 1. ワークスペースのセットアップ

プロジェクトディレクトリで Claude Code を起動し、`/chrome-workspace` と入力:

```
$ cd ~/projects/my-app
$ claude
> /chrome-workspace
```

対話形式でワークスペース名とテーマカラーを選択すると、以下が自動設定されます:

- `~/.chrome-workspaces/<name>/` — Chrome プロファイル
- `.mcp.json` — MCP 接続設定
- Chrome が自動起動

### 2. 日常の使い方

セットアップ後は `claude` コマンドを実行するだけで Chrome が自動起動します:

```
$ cd ~/projects/my-app
$ claude    # Chrome が自動起動し、MCP 接続される
```

### 3. 管理コマンド

| コマンド | 説明 |
|---------|------|
| `/chrome-workspace` | セットアップ済みなら管理メニュー（再起動・色変更・リネーム・削除） |
| `chrome-workspace-init <name>` | CLI からワークスペースを初期化 |
| `chrome-cache-check` | Chrome キャッシュサイズをチェック（5GB 超で通知） |
| `chrome-cache-clean` | Chrome キャッシュを清掃 |

## アンインストール

```bash
cd claude-chrome-workspace
bash install.sh --uninstall
```

インストールされたスキル、スクリプト、`.zshrc` の設定を削除します。
Chrome プロファイル (`~/.chrome-workspaces/`) は手動で削除してください。

## ファイル構成

```
~/.claude/
├── skills/chrome-workspace/SKILL.md  — Claude Code スキル定義
├── scripts/
│   ├── chrome-workspace.sh           — Chrome 起動スクリプト
│   ├── chrome-workspace-init.sh      — プロジェクト初期化
│   ├── chrome-cache-check.sh         — キャッシュ監視
│   └── chrome-cache-clean.sh         — キャッシュ清掃
└── chrome-next-port                  — ポート番号カウンター

~/.chrome-workspaces/
└── <workspace-name>/                 — Chrome プロファイル（ワークスペースごと）
```

## トラブルシューティング

### Chrome が起動しない
- Google Chrome が `/Applications/Google Chrome.app` にインストールされているか確認
- `open -na "Google Chrome" --args --version` で動作確認

### CDP 接続できない
- `curl http://127.0.0.1:<PORT>/json/version` でポートを確認
- 同じポートで別の Chrome が動いていないか確認

### 別デスクトップの Chrome が操作される
- `.mcp.json` のポートと起動した Chrome のポートが一致しているか確認
- `chrome-devtools-mcp` (MCP) のツールを使っているか確認（Claude-in-Chrome ではなく）

## License

MIT
