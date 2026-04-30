# Migration notes: Claude Code Maieutics → Codex main session

> このノートは Codex 版 draft (`the upstream codex-port draft`) からの移植過程で発生した差分・差し戻しを記録します。実装本体は本リポジトリ root の `skills/`, `.codex/`, `AGENTS.md`, `scripts/`, `.maieutics/lenses.json` を参照してください。

## 0. 本リポジトリ取り込みでの主な変更 (codex-port draft からの差分)

- **`AGENTS.maieutics.md` sidecar は削除し、root `AGENTS.md` (Codex-only スコープ) で完結** (Inquiry F1=1, F2=a)。draft では sidecar を target repo にコピーしてユーザーに manual merge させる設計だったが、本リポジトリは `AGENTS.md` を直接持ち、target 側への追加マージ手順は `README.codex.md` / `README.codex.en.md` で案内する。
- **`CHECKSUMS.sha256` integrity manifest は持たない** (Inquiry Q12=1)。draft では編集ごとに再生成する manifest を含んでいたが、stale 化の保守負担が高い。本リポジトリでは `scripts/validate.sh` (依存追加なしの静的検証) を documented validation command とする。
- **`.agents/skills/maieutics*` mirror は commit しない** (Inquiry Q4=a)。draft は `skills/` と `.agents/skills/` の二重ツリーをコミットしていたが、本リポジトリでは `skills/maieutics*` のみを source-of-truth とし、`.agents/skills/maieutics*` は **`scripts/install.sh` が target repo 側で生成する**。`.agents/` は `.gitignore` に追加済み。
- **Codex plugin packaging を本 pass では drop** (Inquiry Q14)。draft の `.codex-plugin/plugin.json` および `examples/marketplace.json` は同梱しない。Codex の install 経路は `scripts/install.sh` のみ。将来必要になれば別 inquiry で復活を検討する。
- **Lenses default は v2 schema に統一** (Inquiry Q5=c, F3=1)。draft の v1 (flat lens array) は採用せず、`skills/inquiry/references/lenses.default.json` (Claude live, v2) を base に Codex 用 bundled (`skills/maieutics/references/lenses.default.json`) と root override (`.maieutics/lenses.json`) を v2 で揃えた。
- **`maieutics_task_implementer` に Claude 同等の禁則を明示** (Inquiry Q10=1)。`.codex/agents/maieutics_task_implementer.toml` の `developer_instructions` に「依存 install 禁止 / remote git 禁止 / worktree 外作業禁止 / scope 変更禁止」を Operational prohibitions として記載した。
- **`scripts/install.sh` に safeguards 追加** (Inquiry Q11=1)。`--dry-run`, `--yes`, 上書き確認、`CODEX_SKILL_DIRS` 明示 allowlist (Claude `maieutics-orientation` skill 誤コピー防止) を入れた。
- **`maieutics-delegated-execution` に pre-task HEAD reset 戦略 (D4.4)** を narrow に追記。test/validation 失敗時のみ `git reset --hard <hash> && git clean -fd` で reset → fix 指示で再 dispatch。
- **bilingual ドキュメント整備** (Inquiry Q9=1)。Codex 専用 README は `README.codex.md` / `README.codex.en.md` を root に配置 (F4=1)、top `README.md` / `README.en.md` には Codex section を追記して dual entrypoint にした。

## 1. 重要な移植ポイント

### Skill invocation

Claude Code 版は `.claude/skills` と `Skill` ツール前提で、`maieutics-orientation` が「最初に必ず読む」役割を持っていました。Codex では repo-local skill は target 側の `.agents/skills` に installer がコピーし、明示的には `$maieutics` または `/skills` から呼び出します。暗黙起動は `SKILL.md` の `description` に依存するため、trigger words を description の冒頭に寄せています。

### SubAgent / worker split

Claude Code 版では lens question generation や plan review / implementation review を別 worker に分けていました。Codex 版では `.codex/agents/*.toml` の custom agent に一本化しています。

- `maieutics_lens_questioner`: lens ごとの質問生成。read-only。
- `maieutics_plan_reviewer`: inquiry/design/plan の整合性レビュー。read-only。
- `maieutics_task_implementer`: plan の 1 task だけ実装。workspace-write。
- `maieutics_spec_reviewer`: 仕様準拠レビュー。read-only。
- `maieutics_quality_reviewer`: 品質レビュー。read-only。
- `maieutics_implementation_reviewer`: 最終実装レビュー。read-only。
- `maieutics_feedback_reconciler`: 外部フィードバック照合。read-only。

### Delegation policy

この移植版では、Codex main session からの delegation は native custom agent に限定します (Q7=1 strict)。custom agent が使えない、失敗する、期待形式を返さない、または artifact を読めない場合は、stage を停止してユーザーにエスカレーションします。main session は自動で別の実行経路に切り替えません。

### 実行履歴から反映した注意点

- main session に skill docs・subagent output・review prompt を貼り込みすぎると context を圧迫するため、references を progressive disclosure に分離する。
- agent の出力が欠落・破損・取り違えの疑いがある場合、その結果を採用せず、失敗内容をユーザーに提示する。
- review loop は固定回数で黙って終了しない。Critical / Important が残るならエスカレーションする。レビューラウンドが 5 round に到達するごとにユーザー確認を入れる。
- `git worktree` は inquiry / brainstorming の早い段階で作る。design / plan を main branch に commit しない。
- Inquiry Record は後続工程の authoritative source とし、外部フィードバックを勝手に user answer として昇格しない。

## 2. Claude Code 版の stage と Codex 版の対応

| Claude Code skill | Codex skill / agent |
|---|---|
| `maieutics-orientation` | `$maieutics` + root `AGENTS.md` (Codex-only) |
| `inquiry` | `$maieutics-inquiry`, `maieutics_lens_questioner` |
| `using-git-worktrees` | `$maieutics-worktree` |
| `execution-planning` | `$maieutics-execution-planning`, `maieutics_plan_reviewer` |
| `delegated-execution` | `$maieutics-delegated-execution`, task/review agents |
| `guided-execution` | `$maieutics-guided-execution` |
| `feedback-reconciliation` | `$maieutics-feedback-reconciliation`, `maieutics_feedback_reconciler` |
| `closing-the-branch` | `$maieutics-branch-closing` |

## 3. Validation について

`scripts/validate.sh --verbose` で必須ファイル/禁止ファイル/JSON/TOML/Bash syntax/Markdown link/Custom Agent 名整合性を確認できます。`jsonschema` がある場合は v2 schema 適合も自動でチェック (なければ SKIP 扱いで全体は pass)。CHECKSUMS.sha256 のような integrity manifest は持ちません。

## 4. 推奨運用

- ユーザーが「実装して」とだけ言った場合でも、`AGENTS.md` に Maieutics ルールを入れておけば main session は inquiry に誘導されます。
- ただし急ぎの小修正や明示的なバイパス要求では、ユーザー指示を優先してください。
- SubAgent は明示しないと起動しないため、skill 内の手順では「spawn / use custom agent X」を明確に書いています。
- `docs/plans/` の durable artifact を更新し、承認済み状態を明示してください。
