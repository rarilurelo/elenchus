# Codex版 Maieutics スキル群 並列実装 Inquiry Record

**Date:** 2026-04-30
**Topic Slug:** codex-maieutics
**Lenses Config:** skills/inquiry/references/lenses.default.json (bundled default, v2)
**External Engine:** codex
**Status:** ready-for-design
**Worktree:** `.worktrees/codex-maieutics-skills`
**Branch:** `feature/codex-maieutics-skills`

---

## Raw User Input (Verbatim)

> the upstream codex-port draft
> ここに、このmaieuticsのcodex versionを書いています。これについて、つぎのお願いをしたいです。
> 1. ここにあるclaude codeをmainとしたmaieuticsと並列に存在する (無理に共通化とかはせず) 形で、codexをmainとしたmaieuticsを書いて欲しい
> inquiryして実装方法を考えてください。

---

## Reference Material (Read-only Inputs)

- 既存リポジトリ: `the maieutics repository` (Claude Code 版 maieutics)
  - `skills/` — distributable skills (inquiry, execution-planning, delegated-execution, guided-execution, using-git-worktrees, closing-the-branch, feedback-reconciliation, maieutics-orientation)
  - `.claude-plugin/plugin.json` — Claude Code plugin manifest
  - `hooks/` — Claude Code SessionStart hook that injects maieutics-orientation
  - `README.md`, `README.en.md` — Claude Code 版ドキュメント (bilingual)
  - `.maieutics/` — 空ディレクトリ (worktree には存在しない; git は空ディレクトリを追跡しない)
- 参考ドラフト: `the upstream codex-port draft` (作業中の Codex 版ドラフト)
  - `.codex-plugin/plugin.json` — Codex plugin manifest
  - `skills/maieutics*` と `.agents/skills/maieutics*` — 8 SKILL files の二重ツリー (内容は完全一致)
  - `.codex/agents/*.toml` — 7 Codex custom agents (lens_questioner, plan_reviewer, task_implementer, spec_reviewer, quality_reviewer, implementation_reviewer, feedback_reconciler)
  - `.codex/config.toml` — `[agents] max_threads = 6, max_depth = 1`
  - `.maieutics/lenses.json` — 5-lens default config (v1 schema; live repo の v2 と乖離)
  - `AGENTS.maieutics.md` — Codex のための運用ルール
  - `scripts/install.sh` — repo-local 配布用インストーラ
  - `examples/marketplace.json` — local plugin marketplace 例

---

## Settled Decisions

> Latest explicit user answers win.

- 同じリポジトリ `maieutics` に Claude Code 版と並列で Codex 版を共存させる
- 共通化は強制しない (既存 Claude 版の skills には触れない、または最小限の影響に留める)
- ~~Codex plugin manifest (`.codex-plugin/plugin.json`) の `"version"` は `0.1.0`~~ (Q13=2; **superseded by Q14: Codex plugin 同梱せず**)
- Q14 (Plan Review Round 8): **Codex plugin packaging を今回の pass では drop**。`scripts/install.sh` のみを Codex の install 経路とする。`.codex-plugin/`, `examples/marketplace.json` は同梱しない。Claude plugin (`.claude-plugin/plugin.json`) は untouched で維持。
- 配布は `scripts/install.sh` 経由の repo-local install のみ (Q2=b の「plugin は補助」は Q14 で「同梱せず」に改訂)。Codex plugin packaging は将来再検討の余地あり (今回は drop)。

---

## Assumptions

### Confirmed Assumptions

- Codex版とClaude版を同じmaieuticsリポジトリに並列共存させる
  - Source: user-answer
  - Last Updated: 2026-04-30
- Claude版とCodex版で強制共通化はしない (既存Claude skillsはuntouched/最小影響)
  - Source: user-answer
  - Last Updated: 2026-04-30
- 既存リポジトリは markdown + JSON/TOML config + bash hook で構成され、ソースコード/テスト/ビルドシステムは無い
  - Source: repo-evidence
  - Last Updated: 2026-04-30
- Codex draft は SubAgent / Custom Agent 前提で、必須エージェントが失敗した場合は自動フォールバックせずユーザーへエスカレーションする方針
  - Source: repo-evidence (codex-port README, AGENTS.maieutics.md, skills/maieutics/SKILL.md)
  - Last Updated: 2026-04-30
- Claude側のlenses defaultはv2 (`shared_lenses` + stage objects)、Codex draft側はv1 (flat lens array)
  - Source: repo-evidence
  - Last Updated: 2026-04-30
- Codex draft の `skills/` と `.agents/skills/` は内容完全一致の二重ツリー
  - Source: repo-evidence (architecture lens が `diff -qr` で確認)
  - Last Updated: 2026-04-30
- Codex draft は full rewrite の対象ではなく、出発点として採用し、ユーザー承認済み方針に合わせて適合・取り込みする (Round 11 で Working から promote)
  - Source: raw user input + Round 1 confirmed implementation scope
  - Last Updated: 2026-04-30
- Codex版は Codex CLI + Custom Agents 経由で動き、Claude Code の `Skill` ツールには依存しない (Round 11 で Working から promote)
  - Source: repo-evidence + user-answer Q7 (strict Custom Agent failure policy)
  - Last Updated: 2026-04-30

### Working Assumptions

- (none remaining)

### Invalidated Assumptions

- (なし)

---

## Inquiry Rounds

### Round 1

**Lenses Run:** product, security, maintainability, ux, architecture

**Lens Status:**
- product: needs-user-input (4 raw questions)
- security: needs-user-input (2 raw questions)
- maintainability: needs-user-input (3 raw questions)
- ux: needs-user-input (4 raw questions)
- architecture: needs-user-input (5 raw questions)

**Lens Summaries**

- **product**
  - Explored: 既存repo + Codex draft の README/AGENTS/install/manifest
  - Known: 並列共存・共通化非強制・SubAgent-only失敗ポリシー
  - Unresolved: distribution primary path / "done" の定義 / 言語 / 失敗ポリシー意図
- **security**
  - Explored: Custom agent TOML, install.sh, Claude側implementer-prompt
  - Known: workspace-write は task_implementer のみ
  - Unresolved: task implementer の禁止操作 / install.sh の安全策
- **maintainability**
  - Explored: 二重ツリー差分、lensesスキーマ差、AGENTS.md存在状況
  - Known: 並列共存・共通化非強制・無テスト
  - Unresolved: 二重ツリーをコミットするか / lenses v1 vs v2 / AGENTS.md 配置
- **ux**
  - Explored: live README (bilingual)、Codex draft README、orientation/install手順
  - Known: 2インストール経路、$maieutics エントリーポイント、hard-stop 失敗UX
  - Unresolved: トップREADME統合度 / primary install path / AGENTS.md提供形態 / 失敗UX強度
- **architecture**
  - Explored: 両 plugin manifest、refs相対パス、`.agents/skills` mirror、AGENTS.md不在
  - Known: 並列共存・skill命名差・refs配置差・schema差
  - Unresolved: 配置 (root vs subtree) / `.maieutics/lenses.json` 追加是非 / `.agents/skills` mirror / 第一級distribution path / AGENTS.md形態

**Aggregated Questions (after dedup across lenses)**

11 questions, see "Open Questions" section below for the full text presented to the user. Cross-lens merge map:
- Q1 ← ARCH-Q1
- Q2 ← PRODUCT-Q1 + UX-Q2 + ARCH-Q4 (distribution path priority)
- Q3 ← PRODUCT-Q2 ("done" definition)
- Q4 ← MAINT-Q1 + ARCH-Q3 (`.agents/skills` mirror commit policy)
- Q5 ← MAINT-Q2 + ARCH-Q2 (lenses schema + root override)
- Q6 ← MAINT-Q3 + UX-Q3 + ARCH-Q5 (AGENTS.md placement)
- Q7 ← PRODUCT-Q4 + UX-Q4 (Custom Agent-only failure policy)
- Q8 ← UX-Q1 (README dual vs split)
- Q9 ← PRODUCT-Q3 (bilingual docs)
- Q10 ← SEC-Q1 (task implementer prohibited operations)
- Q11 ← SEC-Q2 (install.sh safety guardrails)

**User Answers (Verbatim)**

> Q1: a — Root side-by-side
> Q2: b — Repo-local-first
> Q3: c — Import + adapt + docs + 静的検証
> Q4: a — skills/ のみコミット
> Q5: c — Root に v2 揃え
> Q6: 2 — Root AGENTS.md を追加
> Q7: 1 — Strict 保持
> Q8: 1 — Dual top-level README
> Q9: 1 — Bilingual
> Q10: 1 — Claude 同等の制約
> Q11: 1 — Safeguards 追加
> F1: 1 — AGENTS.maieutics.md は削除
> F2: a — Root AGENTS.md は Codex のみ (Claude は既存 SessionStart hook)
> F3: 1 — Codex bundled lenses default も v2
> F4: 1 — README.codex.md / README.codex.en.md を root 直下

**All Round 1 + follow-ups resolved.**

### Round 2

**Lenses Run:** product, security, maintainability, ux, architecture

**Lens Status:**
- product: meaningful-questions-exhausted
- security: meaningful-questions-exhausted
- maintainability: needs-user-input (MAINT-Q4: CHECKSUMS.sha256 の扱い)
- ux: meaningful-questions-exhausted
- architecture: meaningful-questions-exhausted

**Generated Question (Round 2)**
- _Codex Raw (MAINT-Q4):_ Should the Codex port keep a committed checksum manifest such as CHECKSUMS.sha256?
  - Context: draft の checksum は `.agents/skills/` mirror や `AGENTS.maieutics.md` を含み、Q4=a / F1=1 で stale になる
  - Why this matters: 編集ごとの再生成負荷 vs 静的検証の明示性
  - Observed evidence: `the upstream codex-port draft/CHECKSUMS.sha256`
  - Choices: 1=コミットしない / 2=再生成して commit / 3=生成スクリプトのみ提供

**User Answer (Verbatim)**
> Q12: 1

**Resolved (Round 2):**
- Q12 = 1 (CHECKSUMS.sha256 はコミットしない。validation はドキュメント化されたコマンドで実行)

**Design-Stage Clarifications (post-inquiry, captured during design Section 4):**
- D4.4 = 1 (`maieutics_task_implementer` の test fail 時、main session は pre-task HEAD を記録し `git reset --hard <hash> && git clean -fd` で reset → fix 指示を含めて agent を再起動。Claude 版と同じ戦略)
  - Source: user-answer (Section 4 design dialogue)
  - Last Updated: 2026-04-30

### Round 3 (maintainability only)

**Lens Status:**
- maintainability: meaningful-questions-exhausted

**全 active lens が `meaningful-questions-exhausted` 達成。Inquiry phase 完了。**

**Assumption Updates**
- Confirmed (added this round):
  - Codex 実装は repo root に side-by-side 配置 (Source: user-answer Q1)
  - ~~配布の主は `scripts/install.sh` 経由の repo-local install、plugin packaging は補助 (Source: user-answer Q2)~~ — superseded by Q14
  - Codex 版の install 経路は `scripts/install.sh` のみ。Codex plugin packaging は今回 drop (Source: user-answer Q2 + Q14, Last Updated: 2026-04-30)
  - Done = import/adapt + docs + 静的検証 (JSON/TOML/links/scripts validation) (Source: user-answer Q3)
  - `.agents/skills/` は commit せず installer が生成 (Source: user-answer Q4)
  - Root `.maieutics/lenses.json` を v2 schema で新設 (Source: user-answer Q5)
  - Codex skill bundled `references/lenses.default.json` も v2 schema (Source: user-answer F3)
  - Root `AGENTS.md` を新設 (Codex-only スコープ。Claude には既存 SessionStart hook で orientation を流す) (Source: user-answer Q6 + F2)
  - `AGENTS.maieutics.md` sidecar は削除 (root AGENTS.md で完結) (Source: user-answer F1)
  - Custom Agent failure → escalate to user の strict 方針を保持 (Source: user-answer Q7)
  - Top README は Dual (Claude/Codex 両用エントリ) (Source: user-answer Q8)
  - 日英 README 並行整備 (Source: user-answer Q9)
  - Codex 専用 README は root に `README.codex.md` / `README.codex.en.md` (Source: user-answer F4)
  - `maieutics_task_implementer` は Claude-equivalent な禁則を明示 (依存 install 禁止 / remote git 禁止 / worktree 外作業禁止) (Source: user-answer Q10)
  - `scripts/install.sh` には dry-run / 上書き挙動明示 / 確認プロンプト等の safeguards を追加 (Source: user-answer Q11)
- Working: (none remaining)
- Invalidated: (none)

---

## Open Questions

> 提示順は blocking → important、レンズグループ表示。
> ユーザーは選択肢の番号 (例: "Q1: 2" / "Q1: 1+独自意見") か自由記述で答えてよい。

### Architecture (primary)

#### Q1 [BLOCKING] Codex 実装ファイル群の配置場所
**Codex Raw (ARCH-Q1):** Where should the Codex implementation live structurally in the maieutics repo: directly at the repo root using the draft's paths, or inside a Codex-specific subtree to keep it physically separated from the existing Claude plugin surfaces?

- **Context:** 既存 Claude 版は `.claude-plugin/`, `skills/`, `hooks/` を repo root 直下に置いている。Codex draft も `.codex-plugin/`, `skills/maieutics*`, `.codex/`, `scripts/` を root 直下に想定している。両方を root に置くと `skills/` 配下で Claude 版 (`inquiry/`) と Codex 版 (`maieutics-inquiry/`) が同居する。
- **Why this matters:** あらゆる manifest path、references の相対パス、ドキュメント構成、両 plugin の偶発的結合の発生確率を決める。
- **Observed evidence:**
  - `the maieutics repository/.claude-plugin/plugin.json` — root に Claude plugin manifest
  - `the upstream codex-port draft/.codex-plugin/plugin.json` — Codex draft も root を想定 (`./skills/`)
  - `the upstream codex-port draft/skills/maieutics-inquiry/SKILL.md` — Codex skill は `../maieutics/references/...` の相対参照を多用
- **Choices:**
  1. Root side-by-side: root 直下に `.codex-plugin/`, `.codex/`, `skills/maieutics*`, `scripts/`, etc. を Claude のものと並べる (draft の path を変えずに済む)
  2. Codex subtree: `codex/` または `plugins/maieutics-codex/` 等の専用ディレクトリ配下にまとめる (manifest と refs を全て調整)
  3. Hybrid: `.codex-plugin/` だけ root、source は subtree

---

#### Q2 [BLOCKING] 第一級 distribution path
**Codex Raw (ARCH-Q4 / PRODUCT-Q1 / UX-Q2 merged):** Codex 版で「これが本筋」と扱う配布経路はどれですか?

- **Context:** Codex draft は (A) Codex plugin インストール (`.codex-plugin/plugin.json`) と (B) `scripts/install.sh` による repo-local 直接コピー の2経路を提供している。manifest が exposes するのは skills のみだが、installer は agents・config・lenses・AGENTS まで配布する。
- **Why this matters:** どちらを first-class にするかで、磨き込むべきドキュメント・ファイル・整合性チェックの対象が変わる。両方を first-class にすると保守コストが倍増する。
- **Observed evidence:**
  - `.codex-plugin/plugin.json` — `skills: "./skills/"` のみ参照
  - `scripts/install.sh` — skills + `.codex/agents` + `.codex/config.toml` + `.maieutics/lenses.json` + `AGENTS.maieutics.md` を target にコピー
  - `examples/marketplace.json` — local marketplace の例
- **Choices:**
  1. Plugin-first: `.codex-plugin/` と marketplace 経由を主、`scripts/install.sh` はおまけ
  2. Repo-local-first: `scripts/install.sh` を主、plugin packaging はおまけ
  3. Both equally first-class: 両方とも書類・整合性を維持
  4. Side-by-side のみ: install path 最適化はせず、まずは存在することを優先

---

#### Q5 [IMPORTANT] Lenses schema (v1 vs v2) と root `.maieutics/lenses.json`
**Codex Raw (MAINT-Q2 + ARCH-Q2 merged):** Codex defaults を draft の v1 schema のままにするか、live repo の v2 schema に揃えるか? また、root `.maieutics/lenses.json` を新設するか?

- **Context:** Live Claude inquiry skill は `.maieutics/lenses.json` があれば優先利用する。draft は v1、Claude bundled default は v2。root に v1 を置くと Claude 側の振る舞いが変わってしまうリスクがある。
- **Why this matters:** schema 選択は将来の lens metadata 編集 / review stage / inquiry 振る舞いを左右する。root override は Claude/Codex の両方に影響する共有設定になる。
- **Observed evidence:**
  - `skills/inquiry/SKILL.md` — `.maieutics/lenses.json` を優先する旨
  - `skills/inquiry/references/lenses.default.json` — v2 schema
  - codex-port の `.maieutics/lenses.json` — v1 schema
- **Choices:**
  1. Codex 版に bundled default を持たせるが root に置かない (Claude 側に影響なし、Codex 側は別パスで参照)
  2. Root に `.maieutics/lenses.json` (v1) を置く (Codex draft 通り、Claude 振る舞いも変わる)
  3. Root に v2 schema に揃えた `.maieutics/lenses.json` を置く (両方に v2 を強制、共通化方針と矛盾の可能性)
  4. Codex 版を v2 に converted (シェアスキーマだが Codex draft の契約変更)

---

### Product (primary)

#### Q3 [BLOCKING] 「done」の定義 (今回の pass の完了基準)
**Codex Raw (PRODUCT-Q2):** What should count as 'done' for this Codex-main addition in this pass?

- **Context:** repo にテスト/ビルドシステムが無い。codex-port は静的整合性は確認済みだが Codex CLI で end-to-end 検証していないと明記。done の bar を決めないと scope が爆発する。
- **Why this matters:** scope が「draft 取り込み + 適合」程度か、「ドキュメント完備」「静的検証」「smoke test」まで含むかで作業量が大きく変わる。
- **Observed evidence:**
  - `Codex draft README` — ZIP/JSON/TOML/Markdown 整合性のみ確認、E2E 未検証
  - live repo `README.md` — 受け入れ基準の記述なし
  - `the maieutics repository` — テスト/CI なし
- **Choices:**
  1. Import + adapt のみ — repo に Codex 版が「並列に存在する」状態を作る
  2. + ユーザー向けドキュメント更新 — Codex ユーザーが install して開始できる状態
  3. + JSON/TOML/links/scripts のローカル静的検証
  4. + 可能な範囲で Codex workflow smoke test を試行

---

#### Q9 [IMPORTANT] ドキュメントの言語
**Codex Raw (PRODUCT-Q3):** Codex 版ドキュメントは bilingual (日本語+英語) か日本語のみか?

- **Context:** live repo は `README.md` (日本語) と `README.en.md` (英語) の bilingual。Codex draft は日本語のみ。
- **Why this matters:** bilingual parity を要求するなら英訳の作業が増える。
- **Observed evidence:** live repo の bilingual 構成、Codex draft README が日本語のみ
- **Choices:**
  1. Bilingual parity (日英両方更新)
  2. Japanese-first (Codex docs は日本語のみで OK)
  3. Minimal root pointer のみ (Codex 専用 README を別ファイルとし、root README からリンク)

---

#### Q7 [IMPORTANT] Custom Agent-only 失敗ポリシーの扱い
**Codex Raw (PRODUCT-Q4 + UX-Q4 merged):** draft の "Custom Agent / SubAgent-only, no automatic fallback" 挙動を意図された製品要求として保持するか?

- **Context:** draft は必須 custom agent が失敗した場合、main session が自動で別経路に切り替えず、ユーザーにエスカレーションする。Claude 版は main session 内で codex exec を直接呼び出すパターンで、性質が異なる。
- **Why this matters:** 失敗ハンドリングが製品の中核価値か実装詳細かを決める。
- **Observed evidence:**
  - codex-port README, `skills/maieutics/SKILL.md`, `AGENTS.maieutics.md` の3箇所で "no automatic alternate execution path" が明記
- **Choices:**
  1. Strict Custom Agent-only を保持 (失敗時は必ず escalate)
  2. ユーザーが明示承認した場合のみ main-session 手動継続を許可
  3. 実用継続性を優先し fallback path を設計
  4. Skills 内では hard stop を保持しつつ、README で friendly な復旧ガイダンスを提供 (UX-Q4 sub-option)

---

### Maintainability (primary)

#### Q4 [IMPORTANT] `.agents/skills/` mirror をコミットするか
**Codex Raw (MAINT-Q1 + ARCH-Q3 merged):** Codex draft の `skills/` と `.agents/skills/` の二重ツリーをそのままコミットするか、`skills/` を単一ソースとし `.agents/skills/` は install 時に生成するか?

- **Context:** 二重ツリーは内容完全一致 (`diff -qr` 確認)。`scripts/install.sh` は `skills/` から target の `.agents/skills/` にコピーする — つまり repo に `.agents/skills/` を持つ必要は技術的には無い。
- **Why this matters:** コミットすると編集のたびに2箇所同期する保守負担が発生。.gitignore 構成も変わる (`.agents/` は現在 ignored ではない)。
- **Observed evidence:**
  - `Codex draft README` — 両ツリーをそれぞれ別ロールで説明
  - `scripts/install.sh` — `skills/` → target の `.agents/skills/` をコピー
  - 両ツリー内容一致 (`diff -qr` で差分なし)
  - live repo `.gitignore` — `.claude/` のみ ignore、`.agents/` `.codex/` は ignore されていない
- **Choices:**
  1. `skills/` のみコミット、`.agents/skills/` は installer が生成 (推奨候補)
  2. 両方コミット (draft と同じ)
  3. `.agents/skills/` のみコミット、`skills/` は drop

---

#### Q6 [IMPORTANT] AGENTS.md vs AGENTS.maieutics.md sidecar
**Codex Raw (MAINT-Q3 + UX-Q3 + ARCH-Q5 merged):** この repo 自体に root `AGENTS.md` を置くか、`AGENTS.maieutics.md` を sidecar として置くだけか?

- **Context:** Codex は `AGENTS.md` を session start 時に読む。draft は sidecar `AGENTS.maieutics.md` のみ提供し、target repo 側でユーザーが merge する設計。live repo には現在 `AGENTS.md` が存在しない。
- **Why this matters:** root `AGENTS.md` を置くと、この repo で Codex が動く時に Maieutics ルールが暗黙適用される。sidecar のみだと downstream user に手動 merge を求める形になる。
- **Observed evidence:**
  - `AGENTS.maieutics.md` — Codex 運用ルール
  - `MIGRATION_NOTES.md` — `AGENTS.md` への merge 想定を記載
  - `scripts/install.sh` — `AGENTS.maieutics.md` をコピーしユーザーに merge 指示を出す
  - live repo に `AGENTS.md` 不在
- **Choices:**
  1. `AGENTS.maieutics.md` sidecar のみ (manual merge を docs で案内)
  2. Root `AGENTS.md` をこの repo にも追加し維持
  3. 両方: root `AGENTS.md` を minimal にし `AGENTS.maieutics.md` を pointer

---

### UX (primary)

#### Q8 [IMPORTANT] トップ README の構成
**Codex Raw (UX-Q1):** トップ README を Claude/Codex 両用エントリーポイントにするか、Claude-first のままで Codex 専用 README へリンクするか?

- **Context:** 現 root README は Claude Code 中心の説明。Codex draft は専用 README を持つ。
- **Why this matters:** repo に来る user の first-run 体験と Codex 機能の発見性に直結。
- **Observed evidence:** `README.md` (Claude 中心), Codex draft `README.md` (Codex 中心)
- **Choices:**
  1. Dual top-level README (両 path を並列に表示)
  2. Claude-first + Codex 専用 README へのリンク
  3. Top に最小ポインタのみ、Codex docs はサブファイルへ

---

### Security (primary)

#### Q10 [IMPORTANT] Task implementer の禁止操作
**Codex Raw (SEC-Q1):** Codex `maieutics_task_implementer` (唯一の workspace-write エージェント) で明示的に禁止すべき操作はどこまでか?

- **Context:** Claude 側 implementer prompt は依存インストール / リモート git / worktree 外作業を明示禁止。Codex draft の `.toml` には sandbox_mode 以外の明示禁止はない。
- **Why this matters:** 唯一 write 可能な custom agent の安全契約を決め、ガードレールが必要かを決める。
- **Observed evidence:**
  - `.codex/agents/maieutics_task_implementer.toml` — sandbox_mode="workspace-write" のみ
  - `skills/delegated-execution/implementer-prompt.md` (Claude) — 依存 install・remote git・worktree 外作業を明示禁止
  - `skills/maieutics-delegated-execution/SKILL.md` (Codex draft) — 1 task のみ・plan 変更禁止は書かれているが運用禁則はない
- **Choices:**
  1. Claude 同等の制約を追加 (依存 install 禁止・remote git 禁止・worktree 外禁止 等)
  2. Codex の sandbox_mode に委ね、追加禁則は書かない
  3. より厳格 (破壊的ローカルコマンド・secret 検査・承認外ファイル書き込みも禁止)

---

#### Q11 [IMPORTANT] `scripts/install.sh` の安全策
**Codex Raw (SEC-Q2):** `scripts/install.sh` を draft のまま採用するか、書き込みに safeguards を追加するか、または同梱しないか?

- **Context:** installer は任意 target repo に skills / agents / config / lenses / AGENTS を書き込む。dry-run なし、checksum なし、上書き確認なし (config と lenses は既存があれば skip するが他は cp -R で上書き)。
- **Why this matters:** 信頼境界を越える書き込みなので、配布範囲を決める必要がある。
- **Observed evidence:**
  - `scripts/install.sh` — `cp -R` で上書き、`AGENTS.maieutics.md` は常に書き込む、dry-run なし
- **Choices:**
  1. Safeguards 追加で同梱 (dry-run、上書き挙動明示、target path 確認)
  2. draft のまま同梱 (developer 向け convenience として妥当)
  3. installer は同梱しない (plugin path のみ提供)

---

## Ready for Design When

- [x] 全 active lens が `meaningful-questions-exhausted` に達している (Round 3 完了)
- [x] Codex 版スキル群の配置・命名・分離方針が確定している (Q1=a + Q4=a)
- [x] Codex 版がドラフトのまま採用か、再構築かの方針が確定している (Q3=c: import + adapt + docs + 静的検証)
- [x] 配布チャネルの優先順位が確定している (Q2=b: repo-local-first)
- [x] Claude 版との影響範囲 (touched / untouched files) の基準が確定している (Q5=c, Q6=2/F2=a, F1=1)
- [x] Next step is design, not more inquiry
