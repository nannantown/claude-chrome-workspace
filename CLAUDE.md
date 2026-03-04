# Claude Chrome Workspace

Chrome ブラウザ操作のためのワークスペース分離ツール。

## ブラウザ操作の判断フロー

```
ブラウザ操作が必要
  ├─ 情報取得・スクロール・フォーム操作・クリック
  │    → evaluate_script（CSS セレクタ/テキストで特定）
  │    → take_screenshot で結果確認
  │
  └─ evaluate_script で要素を特定できない場合のみ
       → take_snapshot で uid 取得 → click(uid) / fill(uid)
```

**evaluate_script を常に最初に試す。take_snapshot はフォールバック。**

take_snapshot は a11y ツリー全体（200KB超）を返すため、後処理にツール呼び出しが追加で必要になる。evaluate_script なら必要なデータだけを JSON で返せる。

## 必須ルール

1. **click/fill は uid 必須** — snapshot の uid を使う。座標指定は非対応
2. **ページ遷移後は snapshot 再取得** — uid は一時的。SPA 内画面切替も含む
3. **ブラウザ操作は他ツールと並列にしない** — 巻き添え失敗を防止
4. **`handle_dialog` は `accept` / `dismiss`** — `decline` は無効値
5. **`confirm()` が出るページは `initScript` で制御** — `window.confirm = () => false` を注入
6. **ダイアログ発生時は先に処理** — snapshot 前に `handle_dialog` を実行

## ファイル構成

- `scripts/` — Chrome 起動・管理のシェルスクリプト
- `skills/` — Claude Code スキル定義
