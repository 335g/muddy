---
name: setup-commit-gate
description: リポジトリにコミットゲートを導入する。既存のフック方式（husky / lefthook / preq / 素の git hook）を検出して上書きせず chain し、コミット時に `.muddy/check.sh` が走って失敗（exit 非 0）で止まるようにする。検証ロジックは方式非依存の 1 本にし、方式ごとに呼び出し方のアダプタだけ変える。AI の「テスト書きました・緑です」宣言に頼らず、構造で止める。
disable-model-invocation: true
---

# コミットゲートの導入（setup-commit-gate）

AI の「テスト書きました・緑です」宣言は実体が無いことがある。文章ルールを増やしても止まらない。コミット時に機械で検証し、失敗でコミットを止めるゲートを導入する。

## 手順

1. **検出（1 回だけ）**。タスクの頭に 1 回、下表の左列のファイルが有るかを見る。導入済みなら何もしない。
2. **適合（chain）**。検出した方式に合わせて、`.muddy/check.sh` を呼ぶ行を追記する。上書きしない。既存のフックを壊さない。
3. **注入**。`.muddy/check.sh` が無ければ `assets/commit-gate.sh` をコピーして置く。

## 検出と適合

| 検出（ファイルの有無） | 方式 | 適合 |
|---|---|---|
| `.husky/pre-commit`、または package.json の prepare に husky | husky | `.husky/pre-commit` の末尾に muddy の呼び出し 1 行を追記（既存行は残す） |
| `.lefthook.yml` / `lefthook.yml` | lefthook | `pre-commit.commands` に muddy のコマンドを追記（既存は残す） |
| preq の設定ファイル | preq | 要調査。設定形式を確認してから追記方法を決める |
| `.git/hooks/pre-commit`（.sample を除く） | 素の git hook | 既存内容の末尾に `exec <root>/.muddy/check.sh` を追記 |
| どれも無い | なし | `.git/hooks/pre-commit` を新規作成し、`exec <root>/.muddy/check.sh` を書く |

呼び出しは常に `exec <root>/.muddy/check.sh` にし、exit 非 0 でコミットを止める。方式ごとに変わるのは「この 1 本をどう呼ぶか」だけ。

## 検証ロジック

- 検証ロジックは方式非依存の 1 本。`assets/commit-gate.sh` が muddy 自身の実装（skills/ か scripts/ の変更で `scripts/check-skills.mjs` を走らせる）。他のリポジトリに注入するときは、そのリポジトリの検証コマンドに書き換える。
- 導入済みかの確認はタスクの頭に 1 回、ファイルの有無を見るだけ。あればスキップ。毎ターン・毎コミットで導入処理は走らない。実行される検証はコミットごとに 1 回。

## このスキルが扱わないこと

- 型（prefix）ごとの検証ルーティング。prefix は pre-commit では読めない（メッセージが確定するのは commit-msg）。prefix ルーティングは commit-msg が、再現テストの「失敗→緑」の前後比較は pre-push/CI が担う。
- 形式検証（Lean 等）。手続き実行や外部状態は証明対象外。
