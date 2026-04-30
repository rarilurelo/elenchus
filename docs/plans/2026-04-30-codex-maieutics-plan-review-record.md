# Codex版 Maieutics スキル群 並列実装 Plan Review Record

**Date:** 2026-04-30
**Topic Slug:** codex-maieutics
**Inquiry Record:** `docs/plans/2026-04-30-codex-maieutics-inquiry-record.md`
**Design Synthesis:** `docs/plans/2026-04-30-codex-maieutics-design-synthesis.md`
**Execution Plan:** `docs/plans/2026-04-30-codex-maieutics-execution-plan.md`
**Review Engine:** codex
**Status:** approved (Round 13)

---

## Review Rounds

### Round 1

**Reviewer Status:** needs-fix
**Inquiry Record Confirmation Status:** not-needed (no inquiry record updates proposed)

**Summary**
設計は概ね settled decisions と整合し、plan も import + v2 lenses + docs + installer + 静的検証をカバーしている。ただし plan の installer 実装が `eval` を path-derived 文字列に対して使う設計で security 上の risk がある。また静的検証が optional な third-party Python パッケージ (PyYAML, jsonschema) に依存する作りになっており、repo の dependency-light 静的検証境界と矛盾する。これらは実装前に修正必須。

**Evidence Highlights**
- Inquiry Record Q11=1: install.sh safeguards (dry-run, overwrite confirmation, --yes)
- Inquiry Record Q3=c: done = import + adapt + docs + 静的検証
- Inquiry Record Q10=1: task_implementer は dependency install 禁止
- Execution Plan Task 42: `action() { eval "$@"; }` を path-derived 文字列に対し使用
- Execution Plan Task 43: PyYAML / jsonschema が無いと FAIL する作り
- 参考 codex-port draft: `cp -R "$ROOT_DIR/skills/"* "$TARGET_DIR/.agents/skills/"` のような直接 quoted invocation で eval を使っていない

**Assumption Summary**
- Confirmed Assumptions Relied On:
  - Codex/Claude を同一 repo に並列共存
  - Repo-local install via scripts/install.sh が first-class
  - Done = import + adapt + docs + 静的検証
  - .agents/skills/ は commit せず installer 生成
  - Root .maieutics/lenses.json と Codex bundled lenses default も v2
  - Root AGENTS.md は Codex-only、sidecar 削除
  - CHECKSUMS.sha256 は持たない
  - task_implementer に Claude-equivalent 禁則
  - install.sh に safeguards (dry-run / 上書き確認 / --yes)
- Working Assumptions Requiring Resolution: なし
- Invalidated Assumptions Referenced: なし

**Blocking Issues**
- **R1 [Critical, security, plan]**: Installer plan uses eval with path-derived shell strings — shell injection / path-splitting risk
  - Recommended fix: eval を排除し、helper 関数で配列/直接呼び出しに統一。dry-run は引数を quoted で表示するだけ。target path に space を含むケースの smoke test を追加。
- **R2 [Important, maintainability, plan]**: 静的検証が optional Python パッケージ依存 (PyYAML, jsonschema)
  - Recommended fix: scripts/validate.sh を dependency-free にする。YAML 検証は basic structure check に変える、または optional non-failing。`pip install jsonschema` の suggestion を消し、unavailable 時は中立的 skip メッセージにする。

**Minor Issues**
- **R3 [Minor, maintainability, plan]**: Task 43 の expected result が「一部 FAIL OK」と Task 44 の「All checks passed」が矛盾
  - Recommended fix: Task 43 の expected を `bash -n` success のみとし、`scripts/validate.sh --verbose` の実行は Task 44 に集約する。

**Questions Asked to User**
- なし (status=needs-fix で controller (私) が自己修正可能)

**User Answers**
- N/A

**Pending Inquiry Record Updates**
- なし (reviewer は inquiry_record_update_candidates を空で返した)

**Confirmed Updates Applied**
- N/A

**Controller Fixes Applied**
- **R1 fix (Task 42, install.sh):**
  - `eval "$@"` を排除し、`run() { ... "$@"; }` で配列直接呼び出しに統一
  - dry-run 表示は `printf '%q'` で quote される `fmt_cmd` helper を新設
  - すべての path 変数を `"..."` で quote
  - smoke test に target path with spaces / quote-like char を追加
  - `shopt -s nullglob` を for ループの前に enable し、glob 不一致時に空 iteration になるよう修正
- **R2 fix (Task 26 yaml validation, Task 43 validate.sh):**
  - Task 26 の YAML 検証を `python3 -c "import yaml; ..."` から `grep -qE '^interface:' && grep -qE '^policy:'` の basic structure check に変更 (PyYAML 依存撤廃)
  - Task 43 の validate.sh も同様に YAML を grep ベースの structure check に変更
  - `jsonschema` 不在時は中立的 `log_skip` メッセージ ("schema validation (jsonschema unavailable; optional check)") に変更、`pip install jsonschema` の suggestion を撤去
  - validate.sh は dependency-free が core であることを設計ノートで明示
- **R3 fix (Task 43 vs Task 44):**
  - Task 43 の Step 2 を `bash -n` syntax check のみに簡略化
  - validate.sh の `--verbose` 実行は Task 44 に集約、all-pass を最終 gate として明示
  - Task 44 を「final gate; FAIL が残る限り完了としない」と明示。`SKIP` (jsonschema 不在) は OK 扱い

**Assumption Updates Applied**
- なし (reviewer は inquiry_record_update_candidates を空で返した)

---

### Round 2

**Reviewer Status:** needs-fix
**Inquiry Record Confirmation Status:** not-needed (no inquiry record updates proposed)

**Summary**
R1 (eval), R2 (PyYAML/jsonschema), R3 (matrix contradiction) は解消。新たに 2 件 Important が surfaced:
- Reset 範囲が D4.4 の test-fail スコープより広く (`blocked OR any review fail` になっていた)
- validate.sh が required file 不在を検出できない (nullglob で missing が消える)

**Evidence Highlights**
- Inquiry Record D4.4 は test-fail 時のみの reset を承認している
- Execution Plan Task 30 で reset 条件が "implementer status `blocked` or any review fails" と broaden されていた
- Execution Plan validate.sh は `nullglob` で missing agent を silently skip する作りだった

**Assumption Summary**
- Confirmed Assumptions Relied On: D4.4 reset スコープ + done = static validation 等 (Round 1 と同様)
- Working / Invalidated: なし

**Blocking Issues**
- **R1 [Important, security, plan]**: Reset policy is broader than D4.4
  - Recommended fix: reset を「implementer が code change 行い、narrow validation/test fail」のみに narrow する
- **R2 [Important, maintainability, plan]**: validate.sh は required Codex files の存在を強制しない
  - Recommended fix: REQUIRED_FILES + FORBIDDEN_FILES を validate.sh に追加し、不在/存在で FAIL

**Minor Issues**
- なし

**Questions Asked to User**
- なし (controller 自己修正可能)

**User Answers**
- N/A

**Pending Inquiry Record Updates**
- なし

**Confirmed Updates Applied**
- N/A

**Controller Fixes Applied**
- **R1 fix (Task 30, maieutics-delegated-execution SKILL.md):**
  - "Steps per task" を 7 ステップに整理し、reset 条件を D4.4 通り narrow に明記:
    - Step 5: "implementer が code change 行い narrow validation/test command が fail した場合のみ reset → fix 指示で再 dispatch"
    - Step 6: "spec/quality review で Critical/Important findings 出ても reset せず changes 保持、targeted fix 指示で再 dispatch"
    - Step 7: "implementer が `blocked` を返したら自動 reset せず stop & escalate (Q7=1)"
- **R2 fix (Task 43, scripts/validate.sh):**
  - Section 0a "Required files present" を追加。43 個の必須ファイル (custom agents 7 + skills 8 SKILL.md + references 13 + plugin/manifest/lenses/AGENTS/READMEs/scripts/examples/schema 等) を REQUIRED_FILES 配列で列挙し、不在を FAIL とする
  - Section 0b "Forbidden artifacts absent" を追加。`AGENTS.maieutics.md` (F1=1), `CHECKSUMS.sha256` (Q12=1) の存在を FAIL とする
  - `.agents/skills/` の git tracking 状態を `git ls-files --error-unmatch` でチェックし、tracked なら FAIL (Q4=a)

**Assumption Updates Applied**
- なし

---

### Round 3

**Reviewer Status:** needs-user-input
**Inquiry Record Confirmation Status:** pending (R1 → 新 Q13 提案)

**Summary**
Round 2 の R1 (reset narrowing) と R2 (required/forbidden file checks) は解消。
新たに 2 件 Important が surfaced:
- R1 (product, plan): Codex plugin manifest version が design synthesis で Open のまま、plan も決めていない (user authority 要)
- R2 (maintainability, alignment): YAML validation の design (PyYAML parse) と plan (grep structure check) が乖離

**Evidence Highlights**
- Design Synthesis "Open Questions" に "Plugin manifest の version 番号" が残置
- Execution Plan Task 34 が "適切に" としか書いていない
- Round 1 で R2 fix を入れた際、design synthesis の Testing Strategy 表を更新し忘れていた

**Assumption Summary**
- Confirmed Assumptions Relied On: 略 (Round 1/2 と同様)
- Working / Invalidated: なし

**Blocking Issues**
- **R1 [Important, product, plan]**: Codex plugin manifest version 未確定
  - User authority 要 (Q13 escalate)
  - Reviewer recommended user question: "For .codex-plugin/plugin.json, should the implementation keep the draft version 0.2.0, reset to an initial repo landing version such as 0.1.0, or use another explicit version?"
- **R2 [Important, maintainability, alignment]**: YAML validation design-plan mismatch
  - Self-fix: design synthesis の Testing Strategy 表を plan の structure check に align (Q3=c + Q10=1 dependency-light boundary を理由として明記)

**Minor Issues**
- なし

**Questions Asked to User**
- Q13: Codex plugin manifest (`.codex-plugin/plugin.json`) の version 番号をどうするか?
  - 選択肢:
    1. `0.2.0` (draft 通り保持)
    2. `0.1.0` (このリポジトリ landing 初版にリセット)
    3. その他 (具体値を指定)

**User Answers**
- Q13: 2 (= `0.1.0` をこのリポジトリ landing 初版として採用)

**Pending Inquiry Record Updates**
- Section: Settled Decisions
  - Change Type: append
  - Related Issues: R1 (Round 3)
  - Rationale: Codex plugin manifest version の authority を user 回答 (Q13=2) に基づき確定
  - Draft Text:
    > - Codex plugin manifest (`.codex-plugin/plugin.json`) の `"version"` は `0.1.0` (このリポジトリ landing 初版としてリセット; Q13=2)
- Section: Assumptions > Confirmed Assumptions
  - Change Type: append
  - Related Issues: R1 (Round 3)
  - Rationale: Settled Decision に対応する Confirmed Assumption を追加
  - Draft Text:
    > - Codex plugin manifest version は `0.1.0` (このリポジトリ landing 初版)
    >   - Source: user-answer (Q13)
    >   - Last Updated: 2026-04-30

**Confirmed Updates Applied**
- 案① applied: Settled Decisions に `Codex plugin manifest version は 0.1.0` を追記
- 案② declined (user 回答 "1でおk" で 案① のみを承認)

---

### Round 4

**Reviewer Status:** needs-fix (4 Important; reviewer は user authority を要求していないが、3-round limit を超えたため controller が user に escalate)
**Inquiry Record Confirmation Status:** not-needed (no inquiry record updates proposed)

**Summary**
Round 3 までの fix は反映済 (R1 reset narrowing, R2 design-plan YAML alignment, Q13 plugin version)。新たに 4 件 Important が surface:
- R1 (architecture, plan): plugin-only install は skills のみで Custom Agent を運ばない caveat 不在
- R2 (ux, plan): installer が AGENTS.md を生成/patch せず、target user に orientation の next-step が伝わりにくい
- R3 (maintainability, plan): validate.sh の forbidden チェックが file presence のみで、docs 内の stale reference を検出しない
- R4 (maintainability, plan): Markdown link 検証が ad hoc で範囲が狭く、Q3=c の "links 検証" を満たしきれない

3-round limit を超過したため user に escalate (Path A: 4 件すべて適用) → user 承認後、controller が self-fix。

**Evidence Highlights**
- Codex draft `.codex-plugin/plugin.json` は `skills` のみ exposes
- 既存 install.sh は AGENTS.md を上書きしない方針 (F1=1 由来)
- validate.sh の forbidden file 検出は presence-only
- 現状の link 検証は SKILL.md → references と top README → README.codex のみカバー

**Assumption Summary**
- Confirmed Assumptions Relied On: 略 (Round 1〜3 と同様)
- Working / Invalidated: なし

**Blocking Issues**
- R1, R2, R3, R4 (上記; すべて Important, plan layer, self-fixable)

**Minor Issues**
- なし

**Questions Asked to User**
- 「Round 4 で 4 件 Important が出た。3-round limit を超えているので、A(全部 fix して Round 5)/B(一部だけ)/C(残したまま commit)/D(中止) のどれにするか?」

**User Answers**
- A (4 件すべて適用して Round 5 を実行)

**Pending Inquiry Record Updates**
- なし (Round 4 の issues は plan-only。inquiry record 変更不要)

**Confirmed Updates Applied**
- N/A

**Controller Fixes Applied**
- **R1 fix (Task 37 README.codex.md, Task 38 README.codex.en.md, validate.sh section 9):**
  - Task 37/38 で「plugin install は skills-only。Custom Agent には scripts/install.sh が必要」を必須記述に追加
  - validate.sh section 9 で grep ベースの caveat 検出を追加 (パターン: `plugin\s*install.*skills-only`, `Custom\s*Agent.*scripts/install\.sh`)
  - Task 37/38 の sanity check に grep 確認を追加
- **R2 fix (Task 37/38 docs, validate.sh section 10):**
  - Task 37/38 で「target repo の AGENTS.md を手動マージする手順」を必須記述に追加
  - validate.sh section 10 で grep ベースの merge guidance 検出を追加 (パターン: `AGENTS\.md.*マージ`, `merge.*AGENTS\.md`, `AGENTS\.md.*manually`)
  - install.sh の stdout に既存「Merge relevant sections into $TARGET_DIR/AGENTS.md manually」を維持し、validate.sh で内容存在を確認
- **R3 fix (validate.sh section 0c):**
  - 「Stale references in tracked content」セクション新設
  - tracked .md/.sh/.toml/.json/.yaml に対し `AGENTS.maieutics.md`, `CHECKSUMS.sha256` を grep
  - allow-list: `MIGRATION_NOTES.md`, `docs/plans/*`, `scripts/validate.sh`
  - `.agents/skills` の mention は `scripts/install.sh`, `README.codex.{md,en.md}`, `AGENTS.md` 以外で fail
- **R4 fix (validate.sh section 5):**
  - 既存の SKILL.md ad hoc 参照チェックを廃止
  - generic な dependency-free Markdown relative-link scanner に置換 (python3 stdlib のみ)
  - `git ls-files '*.md'` で tracked .md を walk、各 .md から inline `[](path)` と reference `[]: path` の link を抽出、external scheme と anchor を除外、相対 path を resolve、不在で FAIL
  - 旧 SKILL.md 参照チェックは generic scanner に subsume される

**Assumption Updates Applied**
- なし

---

### Round 5

**Reviewer Status:** needs-fix (1 Important; design-plan alignment)

**Summary**
Round 4 fix 反映済 (R1-R4)。残り 1 件:
- Design Synthesis Open Questions に "Plugin manifest version" が残置 (Q13 で既に resolved 済)

**Controller Fixes Applied**
- Design Synthesis の "Open Questions / Explicit Tradeoffs" → "Resolved: Plugin manifest version" に書き換え (Q13=2 で resolved を明示)

---

### Round 6

**Reviewer Status:** needs-fix (1 Important; plan smoke command)

**Summary**
Round 5 fix 反映済。残り 1 件:
- Final smoke command が `/tmp/maieutics-test-target` を作らずに install.sh に渡しており、installer が "target is not a directory" で fail する

**Controller Fixes Applied**
- "完了後の検証" の install.sh smoke を `TMP=$(mktemp -d); ...; rm -rf "$TMP"` パターンに統一 (Task 44 と同形)

---

### Round 7

**Reviewer Status:** needs-fix (1 Important; plan execution)

**Summary**
- Task 4 が `mkdir -p .maieutics` をせずに `.maieutics/lenses.json` を作ろうとしていた

**Controller Fixes Applied**
- Task 4 Step 1 に `mkdir -p .maieutics` を追加 (worktree に `.maieutics/` 不在のため)

---

### Round 8

**Reviewer Status:** needs-user-input (1 Important; alignment)
**Inquiry Record Confirmation Status:** confirmed (Q14 → Settled Decisions append)

**Summary**
Codex plugin manifest が `"skills": "./skills/"` を指すと、root side-by-side (Q1=a) によって Claude skills も plugin packaging に含まれる。User authority 要。

**Questions Asked to User**
- Q14: Codex plugin packaging の skills scope どうするか? (混在許容 / experimental 化 / layout 再設計)

**User Discussion**
- 中間提案: "claude-skills/codex-skills でもいいですか?" → discussion → "plugin対応って必要なんだっけ?" → drop の選択肢を提示
- 最終回答: a (Codex plugin packaging を完全に drop)

**Pending Inquiry Record Updates**
- ① Settled Decisions append (Q14 = Codex plugin packaging drop)
- ② Settled Decisions の Q2 解釈改訂 (plugin は補助 → 同梱せず)
- ③ Confirmed Assumptions update (配布の主 → 唯一)

**Confirmed Updates Applied (after user `yes`)**
- ① applied (Q14 settled decision)
- ② applied (Q2 interpretation revised)
- ③ applied (Confirmed Assumption updated)

**Controller Fixes Applied (Q14 反映)**
- **Inquiry Record:**
  - Q13 を strikethrough + Q14 で superseded を明記
  - Settled Decisions に Q14 (plugin drop) を追加
  - Q2 関連の Confirmed Assumption を改訂
- **Design Synthesis:**
  - Goal 3 を「first-class repo-local install path」→「唯一の install path (Q14 で plugin drop)」
  - Non-Goals に新 #7 (Codex plugin packaging を drop) を追加
  - 層構成: 層 5 (Plugin manifest) を drop、層 6 から `examples/marketplace.json` を drop
  - リポジトリレイアウト: `.codex-plugin/`, `examples/`, `skills/maieutics/agents/openai.yaml` を削除
  - 主要設計判断 d) を「Codex plugin packaging は drop」に書き換え
  - Testing Strategy 表: JSON parse 対象から drop ファイル削除、YAML check を drop と明記
  - Lens-Specific Notes Architecture: root に置くファイル一覧から `.codex-plugin/`, `examples/` を除外
  - Open Questions: Plugin manifest version を superseded に書き換え
- **Execution Plan:**
  - Task 26 (`openai.yaml`) / Task 34 (`.codex-plugin/plugin.json`) / Task 36 (`examples/marketplace.json`) を **DROPPED** マーク
  - Task 35 (root AGENTS.md) に Q14 note 追加
  - Task 37 / 38 (README.codex.{md,en.md}): 「インストール方法 B 削除、Q14 note 追加、plugin caveat の grep 確認も削除」
  - validate.sh:
    - REQUIRED_FILES から `.codex-plugin/plugin.json`, `examples/marketplace.json`, `skills/maieutics/agents/openai.yaml` を削除
    - FORBIDDEN_FILES に同 3 つを追加
    - JSON parse 対象から drop ファイルを削除
    - YAML 検証 section を skip
    - Section 9 (plugin caveat) を skip
    - Section 0c (stale references) STALE_PATTERNS に `.codex-plugin/`, `examples/marketplace.json`, `skills/maieutics/agents/openai.yaml` を追加

**Assumption Updates Applied**
- 上記 Confirmed Updates Applied と同期

---

### Round 9

**Reviewer Status:** needs-fix (2 Important + 1 Minor; Q14 残留)

**Findings & Controller Fixes Applied**
- R1 (Important, plan): Plan header still mentioned `.codex-plugin/` and 9 layers
  - Fix: Architecture line から `.codex-plugin/` 削除、層数を 8 に更新
- R2 (Important, plan): Task 39 README placement list に `.codex-plugin/plugin.json` が残置
  - Fix: Task 39/40 (top README) の placement リストから `.codex-plugin/` を削除し、`.codex/config.toml` を追加。Q14 note も追加
- R3 (Minor, plan): Task 13 mkdir に `skills/maieutics/agents` 残置
  - Fix: Task 13 mkdir を `skills/maieutics/references/{templates,prompts}` のみに修正

---

### Round 10

**Reviewer Status:** needs-fix (1 Important + 1 Minor)

**Findings & Controller Fixes Applied**
- R1 (Important, design): Security/Risk セクションに `Codex plugin manifest の interface.capabilities` 残置
  - Fix: 該当行を strikethrough + Q14 note に置換
- R2 (Minor, plan): Task 3 が v2 schema に存在しない `description` field を書き換える指示を含んでいた
  - Fix: Task 3 Step 2 を「`external_engine='codex'` の確認のみ」に変更、`description` 書き換え記述を削除

---

### Round 11

**Reviewer Status:** needs-fix (1 Important; inquiry layer)
**Inquiry Record Confirmation Status:** confirmed (top-level Working Assumptions の reconciliation)

**Findings & Controller Fixes Applied**
- R1 (Important, inquiry): Inquiry Record の top-level Working Assumptions 2件残置 vs Round 1 Assumption Updates の "Working: (none remaining)" の不整合
  - User confirmation: yes (両方 apply)
  - Fix: 2件を Confirmed Assumptions に promote、Working Assumptions を `(none remaining)` に置換

---

### Round 12

**Reviewer Status:** needs-fix (1 Important; plan / installer)

**Findings & Controller Fixes Applied**
- R1 (Important, architecture, plan): installer の `skills/maieutics-*/` glob が既存 Claude `maieutics-orientation` skill も拾う
  - Fix: install.sh の skills 列挙を explicit `CODEX_SKILL_DIRS` allowlist に変更 (Codex 8 skill 名のみ; `maieutics-orientation` は含まない)
  - validate.sh に section 9b "Installer skills allowlist" を新設し以下を検証:
    - `CODEX_SKILL_DIRS=(` の存在
    - `"maieutics-orientation"` が allowlist に含まれない
    - `install.sh --dry-run` smoke を temp dir で実行し output に `maieutics-orientation` が現れない

---

### Round 13 — APPROVED

**Reviewer Status:** approved
**Summary:** "The design synthesis and execution plan are aligned with the latest authoritative inquiry decisions, including Q14 dropping Codex plugin packaging, repo-local install as the only Codex install path, v2 lenses, Codex-only root AGENTS.md, no .agents/skills commit, and no CHECKSUMS. Repository and draft inspection support the plan's boundaries, and the plan includes static validation coverage for the main known risks."

**Issues:** なし
**Questions for user:** なし

---

## Final State

- [x] No Critical issues remain
- [x] No Important issues remain
- [x] No invalidated assumption is still referenced by the design or plan
- [x] No remaining working assumptions block implementation
- [x] Inquiry record, design synthesis, and execution plan are aligned enough to implement
