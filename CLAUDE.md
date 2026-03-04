# Claude Chrome Workspace

Chrome ブラウザ操作のためのワークスペース分離ツール。

## 判断フローチャート

```
ブラウザ操作が必要
  │
  ├─ 情報取得（テキスト・リンク・商品一覧等）
  │    → evaluate_script で DOM 抽出 → take_screenshot で確認
  │
  ├─ ページ操作（スクロール・フォーム入力・ボタンクリック）
  │    ├─ CSS セレクタやテキストで要素を特定できる
  │    │    → evaluate_script で操作
  │    └─ 特定できない（動的 UI、セレクタ不明）
  │         → take_snapshot で uid 取得 → click(uid) で操作
  │
  └─ ページの全体構造把握が必要
       → take_snapshot（最終手段）
```

**原則: evaluate_script を最初に試す。take_snapshot は evaluate_script で解決できない場合のフォールバック。**

## なぜ evaluate_script 優先か（実測データ）

同一タスク（Amazon でランプを検索）を2セッションで比較:

| 指標 | evaluate_script 優先 | take_snapshot 使用 |
|------|---------------------|-------------------|
| ツール呼び出し数 | 5回 | 9回（+4回の後処理） |
| take_snapshot 後処理 | なし | Bash(python) + Grep + Bash + Read |

take_snapshot は巨大な a11y ツリー（200KB超）を返すため、結果のパースに追加ツール呼び出しが必要になる。evaluate_script なら必要なデータだけを JSON で返せる。

## 典型パターン

### パターン1: ページ情報を取得

```javascript
() => ({
  title: document.title,
  url: location.href,
  h1: document.querySelector('h1')?.textContent?.trim(),
  description: document.querySelector('meta[name="description"]')?.content
})
```

### パターン2: スクロール

```javascript
() => {
  window.scrollBy(0, window.innerHeight * 2);
  return { scrollY: window.scrollY, scrollHeight: document.documentElement.scrollHeight };
}
```

### パターン3: リスト・商品データを抽出

```javascript
() => {
  const items = [...document.querySelectorAll('[data-component-type="s-search-result"]')].slice(0, 10);
  return items.map(el => ({
    title: el.querySelector('h2')?.textContent?.trim(),
    price: el.querySelector('.a-price .a-offscreen')?.textContent?.trim(),
    rating: el.querySelector('.a-icon-alt')?.textContent?.trim(),
    url: el.querySelector('h2 a')?.href
  })).filter(i => i.title);
}
```

### パターン4: フォーム入力・送信

```javascript
() => {
  const input = document.querySelector('input[type="search"], input[name="q"], #twotabsearchtextbox');
  if (!input) return { error: 'search input not found' };
  input.value = '検索ワード';
  input.dispatchEvent(new Event('input', { bubbles: true }));
  const form = input.closest('form');
  if (form) form.submit();
  return { submitted: true };
}
```

### パターン5: リンクをクリック

```javascript
() => {
  const link = [...document.querySelectorAll('a')].find(a => a.textContent.includes('対象テキスト'));
  if (!link) return { error: 'link not found' };
  link.click();
  return { clicked: link.href };
}
```

## take_snapshot の使用基準

**使うべき場面:**
- evaluate_script で要素を特定できなかった場合のフォールバック
- `chrome__click` / `chrome__fill` を使う必要がある場合（uid 必須）

**使ってはいけない場面:**
- ページのテキスト内容を読み取りたいだけ → evaluate_script
- リスト・テーブルのデータを抽出したい → evaluate_script
- スクロールしたい → evaluate_script

## 必須ルール

1. **click は uid 必須** — 座標指定（x, y）は非対応。必ず snapshot の uid を使う
2. **ページ遷移後は snapshot 再取得** — uid はページ状態に紐づく一時的なもの。SPA 内画面切替も含む
3. **ブラウザ操作は他ツールと並列にしない** — 片方のエラーで両方巻き添え失敗する。ブラウザ操作は単独実行
4. **`handle_dialog` は `accept` / `dismiss`** — `decline` は無効値
5. **`confirm()` が出るページは `initScript` で制御** — `navigate_page` の `initScript` で `window.confirm = () => false` を注入してダイアログブロックを防止
6. **ダイアログ発生時は先に処理** — snapshot がタイムアウトしたら、まず `handle_dialog` でダイアログを処理してから再試行

## ファイル構成

- `scripts/` — Chrome 起動・管理のシェルスクリプト
- `skills/` — Claude Code スキル定義
