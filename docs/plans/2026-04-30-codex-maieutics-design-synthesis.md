# Codex版 Maieutics スキル群 並列実装 Design Synthesis

**Date:** 2026-04-30
**Inquiry Record:** `docs/plans/2026-04-30-codex-maieutics-inquiry-record.md`
**Status:** approved
**Worktree:** `.worktrees/codex-maieutics-skills`
**Branch:** `feature/codex-maieutics-skills`

---

## Overview

Claude Code 版 maieutics と並列に、Codex を main session とする maieutics スキル群を同じリポジトリに追加する。`the upstream codex-port draft` のドラフトを出発点として、ユーザー承認済みの方針 (root side-by-side 配置・repo-local-first 配布・v2 lenses schema 統一・root `AGENTS.md` 新設・Custom Agent strict failure ポリシー保持・Claude-equivalent な task implementer 禁則・bilingual ドキュメント等) に従って取り込み・適合・静的検証する。

共通化は強制せず、Claude/Codex の両ワークフローは独立した delegation 機構を持つ:
- **Codex 版**: main = Codex CLI session、delegation = Codex 内部の Custom Agent (SubAgent)
- **Claude 版**: main = Claude Code、delegation = `codex exec` を subprocess 起動 (既存維持)

唯一の意図的な共有点は root `.maieutics/lenses.json` (v2 schema) のみ。これは Claude/Codex 両者の inquiry/review stage が読み取る。

## Authoritative Inputs

- Raw user input (Inquiry Record の "Raw User Input" セクション)
- Round 1 (Q1〜Q11) + 派生 follow-ups (F1〜F4) + Round 2 (Q12) + Section 4 design clarification (D4.4) のユーザー回答
- Codex draft (`the upstream codex-port draft/`) の構造と内容 (read-only reference)
- 既存 Claude 版 maieutics の構造 (`the maieutics repository/skills/`, `.claude-plugin/`, `hooks/`)
- Lenses default v2 schema (`skills/inquiry/references/lenses.default.json`)

## Goals

1. Codex 版 maieutics スキル群を Claude 版と並列に repo に配置する (Codex CLI + Custom Agents で完結するワークフロー)
2. 既存 Claude 版を破壊しない / 最小影響に留める (副作用は top README, root `.maieutics/lenses.json` 新設、`.gitignore` 更新の 3 箇所のみ)
3. `scripts/install.sh` を Codex の **唯一の install path** として整備 (safeguards 付き; Q14 で plugin packaging は drop された)
4. Strict Custom Agent failure policy を保持 (失敗 → user escalate、auto fallback なし)
5. Bilingual (日英) ドキュメント整備
6. 静的検証を documented commands (`scripts/validate.sh`) として整備

## Non-Goals

1. Claude 版と Codex 版の共通化 (root `.maieutics/lenses.json` 以外は強制共有しない)
2. End-to-end Codex CLI smoke test (今回は静的検証まで; 将来オプトイン)
3. 既存 Claude skills の改修 / リファクタ (別 PR / 別 inquiry のスコープ)
4. `AGENTS.maieutics.md` sidecar 形態の提供 (root `AGENTS.md` で完結)
5. `.agents/skills/` mirror の commit (installer が生成)
6. `CHECKSUMS.sha256` integrity manifest の維持
7. **Codex plugin packaging** (`.codex-plugin/plugin.json`, `examples/marketplace.json`) — Q14 (Plan Review Round 8) で drop。`scripts/install.sh` 単独経路に集中。将来必要なら別 inquiry で復活させる。

## Chosen Approach

**Approach B: 層別ボトムアップ** (Q14 後は 8 層に縮小; 各層で完結 + 検証)

層構成:
1. `.gitignore` 更新 (`.agents/` 追加)
2. Lenses 層 (`.maieutics/lenses.json` v2 + `skills/maieutics/references/lenses.default.json` v2)
3. Codex Custom Agents 層 (`.codex/config.toml` + `.codex/agents/maieutics_*.toml` × 7)
4. Codex Skills 層 (`skills/maieutics*/` × 8 + `skills/maieutics/references/`)
5. ~~Plugin manifest 層~~ — **Q14 で drop**
6. Orientation 層 (root `AGENTS.md` 新設; `examples/marketplace.json` も Q14 で drop)
7. Documentation 層 (top `README.md` / `README.en.md` の dual 化、`README.codex.md` / `README.codex.en.md` 新設、`MIGRATION_NOTES.md` 配置)
8. Installer 層 (`scripts/install.sh` safeguards 付き)
9. 静的検証層 (`scripts/validate.sh` + ドキュメント記載)

## Alternatives Considered

### Option A: Direct Import + Adapt (単発スイープ)
- Pros: 最短経路、commit history 単純
- Cons: 大きな変更単位、review 困難、検証で出た問題で全体再調整リスク

### Option B: 層別ボトムアップ (推奨; 採用)
- Pros: 各層独立 review 可、Maieutics の bite-sized タスク哲学に整合、検証層で発見した問題が局所化
- Cons: 工程数多、commit 多

### Option C: Adapter-Style (共通化志向)
- Pros: 重複削減
- Cons: 「共通化を強制しない」方針に反する、Claude/Codex evolution が結合する。**棄却**。

### Recommendation
Option B を採用。理由:
1. ユーザーの確定事項 (Q3=c 静的検証あり) と整合: 層ごとに検証できる
2. Maieutics 哲学 (bite-sized tasks, TDD-like commits) と整合
3. 途中の見落としがあっても局所手戻りで済む
4. delegated-execution / execution-planning 段階で 1 タスク = 1 層 (または細分) として綺麗に分割できる

## Architecture

### リポジトリレイアウト (実装後)

```
maieutics/
├── .claude-plugin/                       # 既存 untouched (Claude plugin manifest)
│   └── plugin.json
├── .codex/                               # 新規 (commit する; ignore しない)
│   ├── config.toml                       # [agents] max_threads=6, max_depth=1
│   └── agents/                           # 7 Custom Agent TOML
│       ├── maieutics_lens_questioner.toml
│       ├── maieutics_plan_reviewer.toml
│       ├── maieutics_task_implementer.toml
│       ├── maieutics_spec_reviewer.toml
│       ├── maieutics_quality_reviewer.toml
│       ├── maieutics_implementation_reviewer.toml
│       └── maieutics_feedback_reconciler.toml
├── .maieutics/                           # 新規
│   └── lenses.json                       # v2 schema (root override)
├── hooks/                                # 既存 untouched (Claude SessionStart hook)
├── skills/
│   ├── inquiry/                          # 既存 Claude skill, untouched
│   ├── execution-planning/               # 既存 Claude skill, untouched
│   ├── delegated-execution/              # 既存 Claude skill, untouched
│   ├── guided-execution/                 # 既存 Claude skill, untouched
│   ├── using-git-worktrees/              # 既存 Claude skill, untouched
│   ├── closing-the-branch/               # 既存 Claude skill, untouched
│   ├── feedback-reconciliation/          # 既存 Claude skill, untouched
│   ├── maieutics-orientation/            # 既存 Claude skill, untouched
│   ├── maieutics/                        # 新規 Codex orientation skill + 共有 references
│   │   ├── SKILL.md
│   │   ├── references/
│   │   │   ├── lenses.default.json       # v2 schema (Codex bundled fallback)
│   │   │   ├── prompts/
│   │   │   │   ├── question-generator.md
│   │   │   │   ├── plan-reviewer.md
│   │   │   │   ├── implementation-reviewer.md
│   │   │   │   ├── spec-reviewer.md
│   │   │   │   ├── quality-reviewer.md
│   │   │   │   └── feedback-reconciler.md
│   │   │   └── templates/
│   │   │       ├── inquiry-record-template.md
│   │   │       ├── design-synthesis-template.md
│   │   │       ├── execution-plan-template.md
│   │   │       ├── plan-review-record-template.md
│   │   │       ├── implementation-review-record-template.md
│   │   │       └── feedback-record-template.md
│   ├── maieutics-inquiry/                # 新規
│   ├── maieutics-execution-planning/     # 新規
│   ├── maieutics-delegated-execution/    # 新規
│   ├── maieutics-guided-execution/       # 新規
│   ├── maieutics-worktree/               # 新規
│   ├── maieutics-feedback-reconciliation/# 新規
│   └── maieutics-branch-closing/         # 新規
├── scripts/                              # 新規
│   ├── install.sh                        # safeguards 付き repo-local installer
│   └── validate.sh                       # 静的検証集約スクリプト
├── AGENTS.md                             # 新規 (Codex-only スコープ)
├── README.md                             # 既存に Codex section 追記 (dual)
├── README.en.md                          # 既存に Codex section 追記 (dual)
├── README.codex.md                       # 新規 (Codex 専用詳細, JP)
├── README.codex.en.md                    # 新規 (Codex 専用詳細, EN)
├── MIGRATION_NOTES.md                    # 新規 (codex-port draft からの移植メモ)
├── LICENSE                               # 既存 untouched
└── .gitignore                            # 既存に `.agents/` 追加
```

### 主要設計判断

a) **共有点は root `.maieutics/lenses.json` のみ** (v2 schema)
b) **Codex skills の references は `skills/maieutics/references/` に集約** (各 stage skill から `../maieutics/references/...` で参照)
c) **delegation 経路は両者で完全に独立** — Codex は内部 SubAgent (Custom Agent)、Claude は `codex exec` subprocess
d) **Codex plugin packaging は drop** (Q14)。Claude plugin manifest (`.claude-plugin/plugin.json`) は untouched で維持。Codex の install 経路は `scripts/install.sh` のみ。
e) **AGENTS.md は Codex-only** (Claude には既存の SessionStart hook 経由で `maieutics-orientation` が inject されるので不要)

### .gitignore 変更

```diff
 .worktrees/
 worktrees/
 .DS_Store
 node_modules/
 .claude/
+.agents/
```

`.codex/` は **commit する** (custom agents と config は source なので) — ignore しない。

## Data / State Flow

### Inquiry stage の例

```
User: "this feature を実装したい"
   │
   ▼ (Codex session 起動時に AGENTS.md 暗黙読み込み)
[main Codex session]
   │── inquiry trigger に match → invoke $maieutics-inquiry skill
   ▼
[maieutics-inquiry skill]
   │  1. project context 探索
   │  2. lenses config load (root `.maieutics/lenses.json` 優先 → bundled fallback)
   │  3. $maieutics-worktree でブランチ作成
   │  4. Inquiry Record 生成 (templates/inquiry-record-template.md ベース)
   │  5. アクティブな lens 各々に対し Custom Agent dispatch
   ▼ (parallel, 最大 max_threads=6)
[maieutics_lens_questioner × N] ── read-only
   │  入力: Inquiry Record path / lenses config path / target lens id
   │  処理: repo 探索 + 質問生成
   │  出力: JSON (status, lens_id, lens_summary, questions[], assumptions)
   ▼ (戻り値を main session が集約)
[main Codex session]
   │── duplicate 質問 merge / lens attribution 保持
   │── Inquiry Record に Round N を追記
   │── User に raw question + supplement で提示
   ▼
User: 回答
   ▼
[main Codex session]
   │── Inquiry Record に answer 追記 + assumption 更新
   │── 全 lens exhausted? → No なら次 round / Yes なら approach 提案
   ▼
   approach 提示 → 設計 sectional 提示 → Design Synthesis 書 → $maieutics-execution-planning
```

### 全 stage lifecycle

```
$maieutics or AGENTS.md 暗黙起動
    ▼
$maieutics-inquiry ──→ $maieutics-worktree (内部呼び出し)
    ▼ (Design Synthesis 承認後)
$maieutics-execution-planning ──→ maieutics_plan_reviewer (review loop)
    ▼ (Execution Plan 承認後)
$maieutics-delegated-execution         ↔   $maieutics-guided-execution
    │  per task:                            │  main session 自身が実装
    │   - maieutics_task_implementer        │   - reviewer のみ Custom Agent
    │   - maieutics_spec_reviewer
    │   - maieutics_quality_reviewer
    │  最終: maieutics_implementation_reviewer
    ▼
$maieutics-branch-closing  ←─── 外部フィードバック到達時:
                                $maieutics-feedback-reconciliation
                                  → maieutics_feedback_reconciler
                                  → routing back to inquiry/planning/execution
```

## Error Handling

### Custom Agent 失敗 (Q7=1 strict)

失敗の定義:
- 起動不能 (TOML 不在 / 読めず / 無効)
- 実行失敗 (exit !=0 / timeout / panic)
- 出力不正 (JSON parse 失敗 / schema 違反 / lens_id 不一致)
- 入力依存失敗 (artifact 読めず)
- 自己ブロック (`status: "needs-user-input"` / `"blocked"`)

失敗時挙動:
1. main session: その stage を停止
2. 直近の durable artifact (例: implementation review record) に escalation entry を追記
3. user に提示: failed agent 名 / stage / target task,lens,review / artifact paths / 失敗内容 / 次の選択肢 4 つ (retry / 手動続行 / plan 修正 / 中止)
4. user 指示を待つ (auto fallback なし)

### Review loop 停止条件

| Loop | 停止条件 |
|---|---|
| Inquiry per-lens | 全 active lens が `meaningful-questions-exhausted` |
| Plan review | Critical/Important findings 全解消 |
| Spec review (per task) | 同上 |
| Quality review (per task) | 同上 |
| Final implementation review | 同上 |
| Feedback reconciliation | 全 item が classify 済 |

3 round 試して Critical/Important が残る場合 → user escalate (Codex 版は **3-round で escalate**、Claude 版の "5-round checkpoint, no hard limit" とは意図的に非対称)。

### Inquiry Record confirmation gate

review reviewer が Inquiry Record 更新を提案した場合:
1. 提案を Plan/Implementation Review Record に**先に記録**
2. user に `以下を Inquiry Record に反映してよいですか` と問う
3. yes と答えてはじめて Inquiry Record を更新
4. 自動更新は禁止

### Task implementer の test fail 時 (D4.4=1)

Claude 版同等戦略:
- per task で pre-task HEAD を `git rev-parse HEAD` で記録
- test fail の場合 `git reset --hard <hash> && git clean -fd` で巻き戻し
- fix 指示を含めて agent を再起動

### Worktree / git 関連

- worktree 作成失敗 → user にエラー報告 + 続行/中止確認 (auto retry なし)
- `git rev-parse HEAD` 失敗 → task 開始しない、user escalate

### Installer (`scripts/install.sh`)

| 状況 | 挙動 |
|---|---|
| target path 不正 | usage error 表示 + exit |
| 上書き発生 | `--dry-run` で事前確認可。デフォルトは確認プロンプト (yes/no) |
| 既存 `.codex/config.toml`, `.maieutics/lenses.json` | 上書きしない (skip) |
| 既存 `AGENTS.md` | 上書きしない、merge candidate path を表示 |
| `cp` 失敗 | エラー表示 + exit |

### 静的検証 (`scripts/validate.sh`)

- 失敗発見時は手動修正 → 再検証
- CI 化はしない

## Testing Strategy

このリポジトリには test 基盤が無い。Q3=c で「+ 静的検証」までを done と定めた。

### 静的検証 (`scripts/validate.sh` 1 本に集約)

| 検証種別 | 対象 | 方法 |
|---|---|---|
| JSON parse | `.maieutics/lenses.json`, `skills/maieutics/references/lenses.default.json` | `python3 -m json.tool` (Q14 で `.codex-plugin/plugin.json` と `examples/marketplace.json` は drop) |
| TOML parse | `.codex/config.toml`, `.codex/agents/maieutics_*.toml` | `python3 -c "import tomllib; tomllib.load(open(p, 'rb'))"` |
| ~~YAML basic structure check~~ | `skills/maieutics/agents/openai.yaml` | **Q14 で drop** (openai.yaml は plugin display metadata で plugin packaging とともに drop された) |
| Markdown 相対 link 整合 | 各 `SKILL.md` から `../maieutics/references/...` への参照 | カスタム小スクリプト |
| Bash syntax check | `scripts/install.sh`, `scripts/validate.sh` | `bash -n` |
| Bash dry-run | `scripts/install.sh --dry-run` | 一時ディレクトリ target でコピー対象表示 |
| Custom Agent 名 ↔ SKILL.md 整合 | `.codex/agents/*.toml` の `name` と SKILL.md 内 `maieutics_*` 記述 | grep + diff 系小スクリプト |
| Lenses schema (v2) 適合 | `.maieutics/lenses.json`, `skills/maieutics/references/lenses.default.json` | `docs/schemas/lenses.v2.schema.json` で `jsonschema` validate (任意) |
| AGENTS.md 内参照 | root `AGENTS.md` 内の `$maieutics-*` skill 名 / Custom Agent 名 | grep ベース小スクリプト |

依存: `python3` (parse 系), `bash`。任意で `jsonschema` (pip), `markdown-link-check` (npm)。

### 開発時の review 段階での validation

`delegated-execution` で各 task 完了ごとに、関連する narrow validation コマンドを task 定義に記載する。

### Smoke test に含めない (Q3=c 境界)

- `scripts/install.sh` を実 target repo で走らせる E2E
- `codex` CLI で実際の Maieutics workflow runtime 検証
- Custom Agent の runtime 呼び出し確認
- plugin marketplace への実 install

## Lens-Specific Notes

### Product / Value
- 「Codex 版が repo に並列に存在する」状態を最終ゴールとする (Q1=a, settled)
- `scripts/install.sh` が repo-local install の主経路として機能する (Q2=b)
- 静的検証を documented commands として整備 (Q3=c)
- Codex 専用 README は `README.codex.{md,en.md}` で bilingual (Q9=1 + F4=1)
- Top README は dual entry (Q8=1)
- Custom Agent failure → escalate を user UX に明示 (Q7=1)
- E2E smoke test は今回 scope 外 (将来オプトイン)

### Security / Risk
- `.codex/agents/maieutics_*.toml` は **`maieutics_task_implementer` のみ workspace-write**、他 6 agent は read-only
- `maieutics_task_implementer` の SKILL.md / TOML 内に **Claude-equivalent 禁則** 明示: 依存 install 禁止 / remote git (push/fetch/pull) 禁止 / worktree 外作業禁止 (Q10=1)
- `scripts/install.sh` は `--dry-run` / 上書き発生時の対話確認 / `--yes` 非対話モード明示をサポート (Q11=1)
- Installer は `.codex/config.toml`, `.maieutics/lenses.json`, `AGENTS.md` を上書きしない
- ~~Codex plugin manifest の `interface.capabilities` は Read/Write のみ~~ — Q14 で plugin packaging が drop されたため、この pass では `.codex-plugin/plugin.json` 自体を作らず、関連 capabilities 検証も対象外
- 静的検証に secret 検査は含めない (Q10=1 の境界、Q10 で「より厳格」option=3 は選ばれず)

### Maintainability / Operations
- `skills/maieutics-*` のみ commit、`.agents/skills/` は commit しない (`.gitignore` で除外) (Q4=a)
- installer が `skills/maieutics-*` から `.agents/skills/` を生成 (Q4=a の含意)
- `CHECKSUMS.sha256` は持たない (Q12=1)
- `AGENTS.maieutics.md` sidecar は削除 (root `AGENTS.md` で完結) (F1=1)
- 静的検証は `scripts/validate.sh` 1 本に集約
- 既存 Claude skills は untouched (改修は別 PR; Goal #2, Non-Goal #3)
- `.codex/` は commit する (custom agents/config は source)

### UX / Workflow
- Top README は Codex section を Claude section と並列に書く (片方優先しない) (Q8=1)
- Codex 専用詳細は `README.codex.{md,en.md}` で top README からリンク (F4=1)
- 全 Codex 用 user-facing docs は bilingual (Q9=1)
- Custom Agent failure 時は構造化 escalation message (failed agent / stage / artifact paths / 失敗種別 / 次の選択肢 4 つ) (Q7=1, Section 4.1.2)
- Inquiry Record 更新の confirmation gate は日本語固定 (`以下を Inquiry Record に反映してよいですか`)
- Installer は `--dry-run` をサポートし、上書き発生時は対話確認 (Q11=1)
- Installer が `AGENTS.md` を上書きしない (manual merge を user に促す) (F1=1 + Q11=1 派生)

### Architecture / Integration
- Codex source は repo root に side-by-side 配置 (Q1=a)
- `.codex/`, `skills/maieutics-*`, `scripts/`, root `AGENTS.md` を root 直下に置く (Q1=a; `.codex-plugin/` と `examples/` は Q14 で drop)
- `.maieutics/lenses.json` (root) は v2 schema (Q5=c)
- Codex bundled `skills/maieutics/references/lenses.default.json` も v2 schema (F3=1)
- 共有 references は `skills/maieutics/references/` に集約 (各 stage skill は `../maieutics/references/...` で参照)
- Codex skills と Claude skills は `skills/` 配下で並ぶが naming で衝突しない (`maieutics-inquiry` vs `inquiry`)
- Codex/Claude の delegation 機構は完全に独立 (Codex = Custom Agent, Claude = `codex exec` subprocess)

## Open Questions / Explicit Tradeoffs

### Tradeoff: 「3-round で escalate」 vs Claude 版の「5-round user checkpoint」
- Codex 版は draft の方針通り 3-round 後 user escalate
- Claude 版は最近の改修で 5-round user checkpoint (no hard limit) に変更済み
- 両者で意図的に非対称 — 「共通化を強制しない」方針 (Q1=a, F2=a) との整合
- 将来両者を揃えたくなった場合は別 inquiry で議論する

### Tradeoff: root `.maieutics/lenses.json` を 1 個追加することによる Claude 振る舞いへの影響
- Claude 版 inquiry skill は `.maieutics/lenses.json` を優先する仕様
- 今回 root に置く v2 schema は Claude bundled default と同 schema なので互換性破綻なし
- ただし lens 内容を Codex 版で更新した場合、Claude 振る舞いも自動的に変わる
- 受容: ユーザーが Q5=c で明示選択

### Superseded: Plugin manifest の version 番号
- ~~Q13 (Round 3): `0.1.0` (このリポジトリ landing 初版にリセット)~~
- **Q14 (Round 8) で superseded: Codex plugin packaging を drop したため、`.codex-plugin/plugin.json` 自体を作らない。version 議論は moot。**
- 将来 Codex plugin packaging を再検討する際に Q13 を参照すれば良い。
