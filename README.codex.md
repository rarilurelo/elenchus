# Maieutics for Codex (詳細)

このファイルは、`maieutics` リポジトリにおける Codex 専用の詳細 README です。`README.md` のトップから入る場合は Codex セクションを参照してください (英語版は [README.codex.en.md](README.codex.en.md))。

Maieutics の Claude Code 版とは別に、Codex を main session として使うためのスキル群・Custom Agent・運用ルールを同梱しています。Claude Code 版とは強制共通化していません。唯一の意図的な共有点は root の `.maieutics/lenses.json` (v2 schema) のみです。

この版は **SubAgent / Custom Agent 前提**です。Custom Agent が使えない、失敗する、期待形式を返さない、または必要な artifact を読めない場合、別経路で自動継続せず、main session が停止してユーザーにエスカレーションします (Q7=1 strict failure policy)。

## 目的

Maieutics は「実装前に問いを立てる」ためのワークフローです。ユーザーの要求をすぐコードに変換せず、複数の lens で Socratic questioning を行い、Inquiry Record を作り、設計・計画・実装・レビュー・ブランチクローズまでを一連の流れにします。

Codex の main session では次のように使います。

```text
$maieutics この機能を実装する前に Maieutics の inquiry から始めてください。
```

段階ごとに明示する場合は次の形です。

```text
$maieutics-inquiry <要求>
$maieutics-execution-planning 承認済み設計から実行計画を作ってください
$maieutics-delegated-execution 承認済み計画を subagent に分割実行してください
$maieutics-feedback-reconciliation 外部レビューの指摘を照合してください
$maieutics-branch-closing このブランチを閉じる準備をしてください
```

## 同梱物

```text
skills/maieutics/                  Codex 用 orientation skill + 共有 references
skills/maieutics-*/                各 stage skill (inquiry, worktree, execution-planning, delegated-execution, guided-execution, feedback-reconciliation, branch-closing)
.codex/agents/maieutics_*.toml     Codex Custom Agents (lens_questioner, plan_reviewer, task_implementer, spec_reviewer, quality_reviewer, implementation_reviewer, feedback_reconciler)
.codex/config.toml                 subagent の推奨設定 ([agents] max_threads, max_depth)
.maieutics/lenses.json             共有 lenses 設定 (v2 schema, root override; Claude/Codex 双方が読む)
AGENTS.md                          Codex セッション向け運用ルール (Codex-only スコープ)
scripts/install.sh                 repo-local に skill / agent をコピーする safeguards 付きインストーラ
scripts/validate.sh                依存追加なしの静的検証スクリプト
docs/schemas/lenses.v2.schema.json lenses v2 schema (validate.sh が optional に利用)
MIGRATION_NOTES.md                 Codex 版 draft (`the upstream codex-port draft`) からの移植メモ
```

> Note: `.agents/skills/maieutics*` は **installer が target repo 側で生成するもの** です。本リポジトリは `skills/maieutics*` のみを source-of-truth として保持します。

## インストール方法: `scripts/install.sh` (唯一の install path)

Codex 版のインストールは `scripts/install.sh` のみが正式経路です。Codex plugin packaging (Codex plugin manifest や local marketplace example) は今回の pass では同梱していません (Q14; 詳細は本ファイル末尾の Note 参照)。

作業対象のリポジトリに対して、以下のように実行します。

```bash
# 確認のためまず dry-run
bash scripts/install.sh --dry-run /path/to/your/repo

# 問題なければ実際のインストール
bash scripts/install.sh /path/to/your/repo

# 非対話モード (上書き確認をスキップ; CI 等)
bash scripts/install.sh --yes /path/to/your/repo
```

オプション:

- `--dry-run`: 何が変更されるかだけを表示し、target には触れません。
- `--yes` / `-y`: 上書き確認プロンプトをスキップします (非対話モード)。

`install.sh` は以下を target にコピーします。

```text
/path/to/your/repo/.agents/skills/maieutics*    # source の skills/maieutics* を生成
/path/to/your/repo/.codex/agents/maieutics_*.toml
/path/to/your/repo/.codex/config.toml           # 既存ファイルがある場合は上書きしません
/path/to/your/repo/.maieutics/lenses.json       # 既存ファイルがある場合は上書きしません
```

`AGENTS.md` は **インストーラから target 側に書き込みません**。意図的な制約です — 既存の `AGENTS.md` を上書きしないこと、Codex 専用ルールがどこに同居するかをユーザーが明示的に決めることを優先しています。

### target repo の `AGENTS.md` を手動マージする手順

1. target repo に既存 `AGENTS.md` がない場合: 本リポジトリの `AGENTS.md` を `cp` するか、内容を貼り付けてください。
2. target repo に既存 `AGENTS.md` がある場合: 本リポジトリの `AGENTS.md` の "Maieutics operating rules for Codex" 以下のセクションを、既存 `AGENTS.md` に追記してください。Codex は作業前に `AGENTS.md` を読むため、Maieutics を暗黙トリガーしたい場合に有効です。
3. マージ後、`$maieutics` で動作確認してください。

## Validation

依存追加なしで動く静的検証は `scripts/validate.sh` に集約されています。

```bash
bash scripts/validate.sh --verbose
```

検証内容:

- 必須ファイル (`.codex/agents/*.toml`, `skills/maieutics*/SKILL.md`, `.maieutics/lenses.json` 等) の存在確認
- 禁止ファイル (Codex plugin manifest, sidecar AGENTS rule file, checksums manifest, local marketplace example 等) の不在確認
- JSON / TOML / Bash syntax のパース
- Markdown 内の相対リンクが実在するかのスキャン
- Custom Agent 名が SKILL.md / AGENTS.md から参照されているかの整合性
- (optional) lenses v2 schema 適合 (`jsonschema` がある場合のみ)
- top README に Codex section があるかの確認
- `install.sh` が `CODEX_SKILL_DIRS` 明示 allowlist を使っているかの確認

`SKIP` (jsonschema 未インストール等) は all-pass 扱い。`FAIL` が 1 件でも残れば実装は完了とみなしません。

## 推奨の使い方

1. Codex を作業対象リポジトリの root で起動します。
2. `$maieutics` または `$maieutics-inquiry` を明示して開始します。
3. Maieutics が最初に `git worktree` を作り、`docs/plans/YYYY-MM-DD-<topic>-inquiry-record.md` を作成します。
4. Lens ごとの質問生成・設計・実行計画・レビューは Codex custom agent に委譲します。
5. main session は「ユーザーとの対話」「durable artifact の更新」「承認ゲート」「SubAgent 失敗時のエスカレーション」だけに集中します。

## SubAgent 失敗時の扱い

次のいずれかが起きたら、その stage を停止します。

- 必須 custom agent が存在しない、または呼び出せない
- custom agent が失敗、タイムアウト、空応答、期待形式外の応答を返す
- custom agent が必要 artifact を読めない
- custom agent が `needs-user-input` / `blocked` 相当の結果を返す

main session は自動で別の worker や自前実行に切り替えません。次をユーザーへ提示し、明示的な指示を得てから進めます。

```text
- 失敗した agent 名
- 対象 task / lens / review 名
- 読ませた artifact path
- 失敗内容と残リスク
- 推奨される次の選択肢: retry / main-session による手動続行 / plan 修正 / 中止
```

## Claude Code 版との主な違い

- Claude Code の `Skill` ツールによる明示ロードは、Codex の `$skill`・implicit skill matching・`AGENTS.md` に置き換えています。
- Claude Code の SubAgent (Task/Agent) は、Codex の `.codex/agents/*.toml` Custom Agents に置き換えています。
- Codex main session では、delegation は native custom agent に一本化しています。外部 worker 経路は同梱していません。
- レビューラウンドの上限は固定回数ではなく、5 round ごとにユーザー確認を入れる方式です。Critical / Important が残る場合、勝手に完了せずユーザーにエスカレーションします。
- Codex の `maieutics_task_implementer` は Claude 同等の安全契約 (依存 install 禁止 / remote git 禁止 / worktree 外作業禁止 / scope 変更禁止) を持ちます。

## なぜ Codex plugin packaging を同梱しないか (Q14)

本リポジトリの今回の整備では、Codex plugin manifest と local marketplace example を **意図的に同梱していません** (Inquiry Q14)。理由:

- 主要な配布手段は `scripts/install.sh` 経由の repo-local install (Q2=b) で、まずそれを安定化させる方針
- Plugin packaging は別の inquiry (バージョニング・公開チャネル・互換性) を伴うため、別 pass で再検討する余地がある

将来 Codex plugin としての配布が必要になれば、別の inquiry/design/plan で復活を検討します。

## 注意

このパッケージは、公式ドキュメントと提供された Claude Code 実行履歴・既存 maieutics 実装をもとに作成した Codex 版です。Markdown / TOML / JSON / Bash の静的整合性は `scripts/validate.sh` で確認していますが、Codex CLI への実環境インストールでの end-to-end 動作検証はこの pass のスコープ外です。
