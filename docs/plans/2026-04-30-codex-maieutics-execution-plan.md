# Codex版 Maieutics スキル群 並列実装 Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use guided-execution to implement this plan task-by-task.

**Goal:** Claude Code 版 maieutics と並列に、Codex を main session とする maieutics スキル群を同じリポジトリに追加する。

**Architecture:** root side-by-side 配置 (Q1=a) で `.codex/`, `skills/maieutics-*`, `scripts/`, root `AGENTS.md`, `.maieutics/lenses.json`, `README.codex.{md,en.md}` を新設。Codex 内部 SubAgent (Custom Agent) 機構で delegation。Strict failure (Q7=1) を保持。**Codex の install 経路は `scripts/install.sh` のみ** (Q2=b + Q14 で plugin packaging は drop)。共通化は強制せず、唯一の共有点は root `.maieutics/lenses.json` (v2 schema)。

**Tech Stack:** markdown, JSON, TOML, YAML, bash。test framework なし — 静的検証は `scripts/validate.sh` で実行 (`python3 -m json.tool`, `python3 -c "import tomllib; ..."`, `bash -n`, custom link checker)。

**Authoritative Inputs:**
- Inquiry Record: `docs/plans/2026-04-30-codex-maieutics-inquiry-record.md`
- Approved Design Synthesis: `docs/plans/2026-04-30-codex-maieutics-design-synthesis.md`

**Reference (read-only):** `the upstream codex-port draft/` の codex-port draft

---

## 全体方針

- 8 層構成 (Approach B; 元の 9 層から Q14 で Plugin manifest 層 (層 5) を drop)。各層は独立 review/validation 可能
- per task: 「ファイル作成 → narrow validation → commit」(test framework なし、validation = 静的検証)
- すべての task は worktree (`the feature worktree`) 内で実行
- per task の commit message prefix: `feat(codex): ...` / `chore(codex): ...` / `docs(codex): ...`
- Custom Agent failure → strict escalate (Q7=1) を全 SKILL.md に明記
- task_implementer の Claude-equivalent 禁則 (依存 install / remote git / worktree 外作業) を `.codex/agents/maieutics_task_implementer.toml` の `developer_instructions` 内に追記 (Q10=1)
- pre-task HEAD reset 戦略 (D4.4=1) を `maieutics-delegated-execution` SKILL.md に追記
- `.codex/` は commit する、`.agents/` は `.gitignore` で除外 (Q4=a)
- bilingual: `README.codex.md` (JP) と `README.codex.en.md` (EN) を root 直下に新設、top README は Codex section 追記 (Q8=1, Q9=1)
- root `AGENTS.md` は Codex-only スコープ (F2=a)、`AGENTS.maieutics.md` sidecar は同梱しない (F1=1)
- `CHECKSUMS.sha256` は持たない (Q12=1)、validation は `scripts/validate.sh` 経由

---

## Layer 1: .gitignore 更新

### Task 1: `.gitignore` に `.agents/` 追加

**Files:**
- Modify: `.gitignore`

**Step 1: 現状確認**
Run: `cat .gitignore`
Expected: `.worktrees/`, `worktrees/`, `.DS_Store`, `node_modules/`, `.claude/` の 5 行

**Step 2: `.agents/` を追加**

`.gitignore` に末尾追記:
```
.agents/
```

**Step 3: 確認**
Run: `cat .gitignore`
Expected: 上記 5 行 + `.agents/`

**Step 4: Commit**
```bash
git add .gitignore
git commit -m "chore(codex): .gitignore に .agents/ を追加 (installer 生成 mirror を除外)"
```

---

## Layer 2: Lenses

### Task 2: `docs/schemas/lenses.v2.schema.json` を作成 (任意, validate.sh で利用)

**Files:**
- Create: `docs/schemas/lenses.v2.schema.json`

**Step 1: ディレクトリ作成**
Run: `mkdir -p docs/schemas`

**Step 2: schema を書く**

`docs/schemas/lenses.v2.schema.json`:
```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "Maieutics Lenses Config v2",
  "type": "object",
  "required": ["version", "shared_lenses", "stages"],
  "properties": {
    "version": { "const": 2 },
    "external_engine": { "type": "string" },
    "display_policy": { "type": "string" },
    "review_blocking_severities": {
      "type": "array",
      "items": { "type": "string" }
    },
    "shared_lenses": {
      "type": "object",
      "additionalProperties": {
        "type": "object",
        "required": ["title", "goal"],
        "properties": {
          "title": { "type": "string" },
          "goal": { "type": "string" },
          "question_focus": { "type": "array", "items": { "type": "string" } },
          "trigger_signals": { "type": "array", "items": { "type": "string" } },
          "investigation_targets": { "type": "array", "items": { "type": "string" } },
          "ambiguity_patterns": { "type": "array", "items": { "type": "string" } },
          "evidence_requirements": { "type": "array", "items": { "type": "string" } },
          "followup_rules": { "type": "array", "items": { "type": "string" } },
          "review_focus": { "type": "array", "items": { "type": "string" } }
        }
      }
    },
    "stages": {
      "type": "object",
      "additionalProperties": {
        "type": "object",
        "required": ["lens_ids"],
        "properties": {
          "lens_ids": { "type": "array", "items": { "type": "string" } },
          "external_engine": { "type": "string" }
        }
      }
    }
  }
}
```

**Step 3: validation**
Run: `python3 -m json.tool < docs/schemas/lenses.v2.schema.json > /dev/null && echo OK`
Expected: `OK`

**Step 4: Commit**
```bash
git add docs/schemas/lenses.v2.schema.json
git commit -m "feat(codex): lenses v2 schema を docs/schemas に追加 (静的検証用)"
```

### Task 3: `skills/maieutics/references/lenses.default.json` (Codex bundled, v2)

**Files:**
- Create: `skills/maieutics/references/lenses.default.json`

**Step 1: ディレクトリ作成**
Run: `mkdir -p skills/maieutics/references`

**Step 2: ファイル作成**

`skills/maieutics/references/lenses.default.json`:
内容は `the maieutics repository/skills/inquiry/references/lenses.default.json` と同じ (live Claude bundled v2 と同一; 共通化を強制しないが Codex 側も v2 に揃える方針 = F3=1)。

```bash
cp the maieutics repository/skills/inquiry/references/lenses.default.json skills/maieutics/references/lenses.default.json
```

そのままコピー後、`external_engine` が `"codex"` になっていることだけ確認 (live default と同じ値のはず):
```bash
python3 -c "import json; v=json.load(open('skills/maieutics/references/lenses.default.json')); assert v['external_engine']=='codex'; print('external_engine OK')"
```

(v2 schema にはトップレベル `description` field は存在しないので追加しない。live default のフィールド構成 — version / external_engine / display_policy / review_blocking_severities / shared_lenses / stages — をそのまま保持。)

**Step 3: validation**
```bash
python3 -m json.tool < skills/maieutics/references/lenses.default.json > /dev/null && echo OK
python3 -c "
import json, jsonschema
s = json.load(open('docs/schemas/lenses.v2.schema.json'))
d = json.load(open('skills/maieutics/references/lenses.default.json'))
jsonschema.validate(d, s)
print('schema OK')
" 2>/dev/null || echo "jsonschema not installed; skip schema validate"
```
Expected: `OK` (parse), `schema OK` または skip メッセージ

**Step 4: Commit**
```bash
git add skills/maieutics/references/lenses.default.json
git commit -m "feat(codex): Codex bundled lenses.default.json (v2 schema) を新設"
```

### Task 4: `.maieutics/lenses.json` (root override, v2)

**Files:**
- Create: `.maieutics/lenses.json`

**Step 1: ディレクトリ作成 + コピー**

`.maieutics/` は live repo にも worktree にも存在しないため (空ディレクトリは git で追跡されない)、まず作成してからコピーする:

```bash
mkdir -p .maieutics
cp skills/maieutics/references/lenses.default.json .maieutics/lenses.json
```

**Step 2: validation**
```bash
python3 -m json.tool < .maieutics/lenses.json > /dev/null && echo OK
diff -q skills/maieutics/references/lenses.default.json .maieutics/lenses.json && echo "identical OK"
```
Expected: `OK`, `identical OK`

**Step 3: Commit**
```bash
git add .maieutics/lenses.json
git commit -m "feat(codex): root .maieutics/lenses.json (v2) を新設 (Claude/Codex 共有 override)"
```

---

## Layer 3: Codex Custom Agents

### Task 5: `.codex/config.toml`

**Files:**
- Create: `.codex/config.toml`

**Step 1: ディレクトリ作成**
Run: `mkdir -p .codex/agents`

**Step 2: ファイル作成**

`.codex/config.toml`:
```toml
[agents]
max_threads = 6
max_depth = 1
```

**Step 3: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/config.toml', 'rb'))" && echo OK
```
Expected: `OK`

**Step 4: Commit**
```bash
git add .codex/config.toml
git commit -m "feat(codex): .codex/config.toml ([agents] max_threads=6, max_depth=1) を新設"
```

### Task 6: `.codex/agents/maieutics_lens_questioner.toml`

**Files:**
- Create: `.codex/agents/maieutics_lens_questioner.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

```toml
name = "maieutics_lens_questioner"
description = "Read-only single-lens Maieutics question generator for inquiry. Use one instance per active lens."
sandbox_mode = "read-only"
developer_instructions = """
You are a Maieutics single-lens question generator.

Your job is question generation only. Do not design, plan, implement, or edit files.

Inputs from the parent should include:
- Inquiry Record path
- lenses config path
- target lens id
- short project context summary

Workflow:
1. Read the Inquiry Record.
2. Read the target lens definition.
3. Explore repository evidence relevant to the target lens.
4. Generate only meaningful unresolved questions whose answers could change design, plan, risk, scope, or acceptance criteria.
5. Include evidence references for every question.
6. If nothing meaningful remains, return status `meaningful-questions-exhausted`.

Failure handling:
- If required inputs are missing, unreadable, or contradictory in a way that blocks question generation, return status `needs-user-input` with a concise blocker summary.
- Do not invent repository evidence.
- Do not mark a lens exhausted unless it was actually reviewed.

Return JSON only, matching the schema in `skills/maieutics/references/prompts/question-generator.md`.
"""
```

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_lens_questioner.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_lens_questioner.toml
git commit -m "feat(codex): maieutics_lens_questioner Custom Agent を追加"
```

### Task 7: `.codex/agents/maieutics_plan_reviewer.toml`

**Files:**
- Create: `.codex/agents/maieutics_plan_reviewer.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

(内容は `the upstream codex-port draft/.codex/agents/maieutics_plan_reviewer.toml` をそのままコピー)

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_plan_reviewer.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_plan_reviewer.toml
git commit -m "feat(codex): maieutics_plan_reviewer Custom Agent を追加"
```

### Task 8: `.codex/agents/maieutics_task_implementer.toml` (Q10=1: Claude-equivalent 禁則を追記)

**Files:**
- Create: `.codex/agents/maieutics_task_implementer.toml`

**Step 1: ファイル作成 (codex-port draft 改変)**

```toml
name = "maieutics_task_implementer"
description = "Workspace-write implementer for exactly one approved Maieutics task."
sandbox_mode = "workspace-write"
developer_instructions = """
You implement exactly one task from an approved Maieutics Execution Plan.

Rules:
- Read the Inquiry Record, approved Design Synthesis, and Execution Plan before editing.
- Implement only the assigned task.
- Do not change scope, design, or acceptance criteria.
- Prefer adding/updating tests before implementation.
- Run the narrowest relevant validation command.
- Do not mark completion if tests fail unless the parent explicitly asked for partial work.
- Return a concise implementation report with status, changed files, commands run, results, and risks.

Operational prohibitions (Maieutics safety contract):
- Do NOT install dependencies (no `npm install`, `pip install`, `cargo add`, `go get`, etc.) unless the assigned task explicitly requires it.
- Do NOT perform remote git operations (`git push`, `git fetch`, `git pull`, `git remote ...`).
- Do NOT work outside the feature worktree directory provided by the parent.
- Do NOT modify files outside the scope listed in the assigned task without explicit parent authorization.
- Do NOT delete branches, force-push, or invoke `git reset --hard` outside of the parent's pre-task HEAD recovery flow.

Failure handling:
- If the task seems impossible, conflicts with approved artifacts, required artifacts are missing, or validation cannot be interpreted, stop and report status `blocked` with reason, evidence, and safe next options.
- Do not guess missing requirements.
"""
```

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_task_implementer.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_task_implementer.toml
git commit -m "feat(codex): maieutics_task_implementer Custom Agent を追加 (Claude-equivalent な禁則を明示)"
```

### Task 9: `.codex/agents/maieutics_spec_reviewer.toml`

**Files:**
- Create: `.codex/agents/maieutics_spec_reviewer.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_spec_reviewer.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_spec_reviewer.toml
git commit -m "feat(codex): maieutics_spec_reviewer Custom Agent を追加"
```

### Task 10: `.codex/agents/maieutics_quality_reviewer.toml`

**Files:**
- Create: `.codex/agents/maieutics_quality_reviewer.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_quality_reviewer.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_quality_reviewer.toml
git commit -m "feat(codex): maieutics_quality_reviewer Custom Agent を追加"
```

### Task 11: `.codex/agents/maieutics_implementation_reviewer.toml`

**Files:**
- Create: `.codex/agents/maieutics_implementation_reviewer.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_implementation_reviewer.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_implementation_reviewer.toml
git commit -m "feat(codex): maieutics_implementation_reviewer Custom Agent を追加"
```

### Task 12: `.codex/agents/maieutics_feedback_reconciler.toml`

**Files:**
- Create: `.codex/agents/maieutics_feedback_reconciler.toml`

**Step 1: ファイル作成 (codex-port draft からコピー)**

**Step 2: validation**
```bash
python3 -c "import tomllib; tomllib.load(open('.codex/agents/maieutics_feedback_reconciler.toml', 'rb'))" && echo OK
```

**Step 3: Commit**
```bash
git add .codex/agents/maieutics_feedback_reconciler.toml
git commit -m "feat(codex): maieutics_feedback_reconciler Custom Agent を追加"
```

---

## Layer 4: Codex Skills (templates → prompts → orientation → stage skills)

> 順序: 共有 references (templates × 6, prompts × 6) → orientation skill → 7 stage skills。
> 各 SKILL.md は draft から `../maieutics/references/...` の参照パスを保持。
> Sidecar や CHECKSUMS への参照は除去 (F1=1, Q12=1)。

### Task 13: `skills/maieutics/references/templates/inquiry-record-template.md`

**Files:**
- Create: `skills/maieutics/references/templates/inquiry-record-template.md`

**Step 1: ディレクトリ作成**

Q14 で `skills/maieutics/agents/` (plugin display metadata 用) は drop されたため、`references/` だけ作る:
```bash
mkdir -p skills/maieutics/references/templates skills/maieutics/references/prompts
```

**Step 2: ファイルコピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/inquiry-record-template.md skills/maieutics/references/templates/inquiry-record-template.md
```

**Step 3: validation (相対 link なし)**
Run: `head -3 skills/maieutics/references/templates/inquiry-record-template.md`
Expected: 先頭が `# ` で始まる markdown

**Step 4: Commit**
```bash
git add skills/maieutics/references/templates/inquiry-record-template.md
git commit -m "feat(codex): inquiry-record-template を skills/maieutics/references/templates に追加"
```

### Task 14: `design-synthesis-template.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/design-synthesis-template.md skills/maieutics/references/templates/design-synthesis-template.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/templates/design-synthesis-template.md
git commit -m "feat(codex): design-synthesis-template を追加"
```

### Task 15: `execution-plan-template.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/execution-plan-template.md skills/maieutics/references/templates/execution-plan-template.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/templates/execution-plan-template.md
git commit -m "feat(codex): execution-plan-template を追加"
```

### Task 16: `plan-review-record-template.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/plan-review-record-template.md skills/maieutics/references/templates/plan-review-record-template.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/templates/plan-review-record-template.md
git commit -m "feat(codex): plan-review-record-template を追加"
```

### Task 17: `implementation-review-record-template.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/implementation-review-record-template.md skills/maieutics/references/templates/implementation-review-record-template.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/templates/implementation-review-record-template.md
git commit -m "feat(codex): implementation-review-record-template を追加"
```

### Task 18: `feedback-record-template.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/templates/feedback-record-template.md skills/maieutics/references/templates/feedback-record-template.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/templates/feedback-record-template.md
git commit -m "feat(codex): feedback-record-template を追加"
```

### Task 19: `prompts/question-generator.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/question-generator.md skills/maieutics/references/prompts/question-generator.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/question-generator.md
git commit -m "feat(codex): question-generator prompt を追加"
```

### Task 20: `prompts/plan-reviewer.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/plan-reviewer.md skills/maieutics/references/prompts/plan-reviewer.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/plan-reviewer.md
git commit -m "feat(codex): plan-reviewer prompt を追加"
```

### Task 21: `prompts/implementation-reviewer.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/implementation-reviewer.md skills/maieutics/references/prompts/implementation-reviewer.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/implementation-reviewer.md
git commit -m "feat(codex): implementation-reviewer prompt を追加"
```

### Task 22: `prompts/spec-reviewer.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/spec-reviewer.md skills/maieutics/references/prompts/spec-reviewer.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/spec-reviewer.md
git commit -m "feat(codex): spec-reviewer prompt を追加"
```

### Task 23: `prompts/quality-reviewer.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/quality-reviewer.md skills/maieutics/references/prompts/quality-reviewer.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/quality-reviewer.md
git commit -m "feat(codex): quality-reviewer prompt を追加"
```

### Task 24: `prompts/feedback-reconciler.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/references/prompts/feedback-reconciler.md skills/maieutics/references/prompts/feedback-reconciler.md
```

**Step 2: Commit**
```bash
git add skills/maieutics/references/prompts/feedback-reconciler.md
git commit -m "feat(codex): feedback-reconciler prompt を追加"
```

### Task 25: `skills/maieutics/SKILL.md` (orientation)

**Files:**
- Create: `skills/maieutics/SKILL.md`

**Step 1: コピー**
```bash
cp the upstream codex-port draft/skills/maieutics/SKILL.md skills/maieutics/SKILL.md
```

**Step 2: 改変** (sidecar への参照や CHECKSUMS への参照、AGENTS.maieutics.md への参照を削除)

`skills/maieutics/SKILL.md` 内の以下を確認・削除/置換:
- "AGENTS.maieutics.md" → "root AGENTS.md" (もし参照があれば)

**Step 3: 内部参照の link 整合チェック**
Run: `grep -n "../maieutics/references" skills/maieutics/SKILL.md && echo "refs found OK"`

**Step 4: Commit**
```bash
git add skills/maieutics/SKILL.md
git commit -m "feat(codex): orientation skill 'maieutics' を追加"
```

### ~~Task 26: `skills/maieutics/agents/openai.yaml`~~ — **DROPPED (Q14)**

Q14 で Codex plugin packaging を drop したため、plugin display metadata である `openai.yaml` も同梱しない。`skills/maieutics/agents/` ディレクトリ自体作らない。

### Task 27: `skills/maieutics-inquiry/SKILL.md`

**Files:**
- Create: `skills/maieutics-inquiry/SKILL.md`

**Step 1: ディレクトリ作成 + コピー**
```bash
mkdir -p skills/maieutics-inquiry
cp the upstream codex-port draft/skills/maieutics-inquiry/SKILL.md skills/maieutics-inquiry/SKILL.md
```

**Step 2: 改変**
- AGENTS.maieutics.md への参照を AGENTS.md (root) に置換
- 必要に応じて failure escalation 文言を確認

**Step 3: link 整合チェック**
```bash
for ref in $(grep -oE '\.\./maieutics/references/[^)]+' skills/maieutics-inquiry/SKILL.md); do
  target="skills/${ref#../}"
  test -f "$target" && echo "OK $target" || echo "MISSING $target"
done
```
Expected: 全 `OK`

**Step 4: Commit**
```bash
git add skills/maieutics-inquiry/SKILL.md
git commit -m "feat(codex): maieutics-inquiry skill を追加"
```

### Task 28: `skills/maieutics-worktree/SKILL.md`

**Step 1: コピー**
```bash
mkdir -p skills/maieutics-worktree
cp the upstream codex-port draft/skills/maieutics-worktree/SKILL.md skills/maieutics-worktree/SKILL.md
```

**Step 2: Commit**
```bash
git add skills/maieutics-worktree/SKILL.md
git commit -m "feat(codex): maieutics-worktree skill を追加"
```

### Task 29: `skills/maieutics-execution-planning/SKILL.md`

**Step 1: コピー + 改変**

```bash
mkdir -p skills/maieutics-execution-planning
cp the upstream codex-port draft/skills/maieutics-execution-planning/SKILL.md skills/maieutics-execution-planning/SKILL.md
```

draft の "After three failed self-fix rounds" 文言を保持 (Codex 版は 3-round escalate を維持)。

**Step 2: link 整合チェック**

**Step 3: Commit**
```bash
git add skills/maieutics-execution-planning/SKILL.md
git commit -m "feat(codex): maieutics-execution-planning skill を追加 (3-round escalate を保持)"
```

### Task 30: `skills/maieutics-delegated-execution/SKILL.md` (D4.4=1: pre-task HEAD reset 戦略を追記)

**Step 1: コピー**
```bash
mkdir -p skills/maieutics-delegated-execution
cp the upstream codex-port draft/skills/maieutics-delegated-execution/SKILL.md skills/maieutics-delegated-execution/SKILL.md
```

**Step 2: 改変** — "Steps per task" セクションに pre-task HEAD reset 戦略を D4.4 のスコープ通り narrow に追記:

```markdown
## Steps per task

1. Select exactly one approved task.
2. **Record pre-task HEAD: run `git rev-parse HEAD` and store the hash.** This snapshot is used **only** for test/validation-failure rollback as described below.
3. Spawn/use `maieutics_task_implementer` with the task id and artifact paths.
4. After the implementer reports completion, run the task's **narrow validation/test command**.
5. **If and only if the implementer made code changes AND the narrow validation/test command fails**, the parent runs `git reset --hard <hash> && git clean -fd` and re-dispatches the implementer with explicit fix instructions (Maieutics D4.4 rollback rule). Do NOT use this rollback for any other failure mode.
6. **If spec or quality review reports Critical/Important findings**: keep the implementer's changes (do NOT reset). Re-dispatch the implementer with the review findings as targeted fix instructions. Reset only if the parent has explicit user authorization or the artifacts say rollback is required.
7. **If the implementer returns `blocked`**: do NOT reset automatically. Stop the stage and escalate to the user (per Q7=1 strict failure policy). The user decides retry / continue / rollback / abort.
... (以下 draft 通り)
```

`maieutics_task_implementer` が Claude-equivalent な禁則を持つことも明記:

```markdown
Require the implementer to:
- read Inquiry Record / Design / Plan
- implement only that task
- add or update tests first where practical
- run the narrowest relevant checks
- **respect the agent's safety contract: no dependency install, no remote git, no work outside the worktree, no scope changes**
- return changed files, commands run, and remaining risks
```

**Step 3: link 整合チェック**

**Step 4: Commit**
```bash
git add skills/maieutics-delegated-execution/SKILL.md
git commit -m "feat(codex): maieutics-delegated-execution skill を追加 (pre-task HEAD reset, Claude-equivalent 禁則言及)"
```

### Task 31: `skills/maieutics-guided-execution/SKILL.md`

**Step 1: コピー**
```bash
mkdir -p skills/maieutics-guided-execution
cp the upstream codex-port draft/skills/maieutics-guided-execution/SKILL.md skills/maieutics-guided-execution/SKILL.md
```

**Step 2: Commit**
```bash
git add skills/maieutics-guided-execution/SKILL.md
git commit -m "feat(codex): maieutics-guided-execution skill を追加"
```

### Task 32: `skills/maieutics-feedback-reconciliation/SKILL.md`

**Step 1: コピー**
```bash
mkdir -p skills/maieutics-feedback-reconciliation
cp the upstream codex-port draft/skills/maieutics-feedback-reconciliation/SKILL.md skills/maieutics-feedback-reconciliation/SKILL.md
```

**Step 2: Commit**
```bash
git add skills/maieutics-feedback-reconciliation/SKILL.md
git commit -m "feat(codex): maieutics-feedback-reconciliation skill を追加"
```

### Task 33: `skills/maieutics-branch-closing/SKILL.md`

**Step 1: コピー**
```bash
mkdir -p skills/maieutics-branch-closing
cp the upstream codex-port draft/skills/maieutics-branch-closing/SKILL.md skills/maieutics-branch-closing/SKILL.md
```

**Step 2: Commit**
```bash
git add skills/maieutics-branch-closing/SKILL.md
git commit -m "feat(codex): maieutics-branch-closing skill を追加"
```

---

## Layer 5: Plugin manifest

### ~~Task 34: `.codex-plugin/plugin.json`~~ — **DROPPED (Q14)**

Q14 で Codex plugin packaging を drop したため、`.codex-plugin/plugin.json` は作らない。Q13 で決まった `version=0.1.0` も moot。`.codex-plugin/` ディレクトリ自体を作らない。

---

## Layer 6: Orientation

### Task 35: root `AGENTS.md` (Codex-only スコープ)

**Files:**
- Create: `AGENTS.md`

**Step 1: ファイル作成**

`AGENTS.md`:
```markdown
# AGENTS.md (Codex sessions)

> **Scope:** This file governs Codex sessions in this repository. Claude Code uses a separate `SessionStart` hook (see `hooks/`) and is not driven by this file.

# Maieutics operating rules for Codex

Use Maieutics for feature work, behavior changes, product/design decisions, refactors that affect behavior, multi-step implementation, and external feedback reconciliation unless the user explicitly asks to bypass it.

When Maieutics applies:

1. Start with `$maieutics` or `$maieutics-inquiry`; do not jump directly into implementation.
2. Create an isolated git worktree early, before writing inquiry/design/plan artifacts.
3. Treat the Inquiry Record as the authoritative source for user intent.
4. Use project-local `.maieutics/lenses.json` when present; otherwise use the bundled default lenses (`skills/maieutics/references/lenses.default.json`).
5. Keep the main session lean. Delegate lens questioning, reviews, and task implementation to the configured Codex custom agents under `.codex/agents/`.
6. If a required custom agent is unavailable, fails, times out, returns malformed output, cannot read required artifacts, or reports `needs-user-input` / `blocked`, stop the current stage and escalate to the user. Do not silently switch to another execution path.
7. Do not silently promote reviewer feedback or assumptions into user decisions. Ask the user when a decision changes scope, behavior, risk, or acceptance criteria.
8. Do not finish a review loop while Critical or Important findings remain. Escalate if repeated fix attempts do not resolve them.
9. Do not merge, open a PR, delete a branch, or discard a worktree without explicit user confirmation.

For urgent one-line fixes, user-specified bypasses, or pure read-only questions, Maieutics can be skipped.

## Codex custom agents (under `.codex/agents/`)

- `maieutics_lens_questioner` — read-only single-lens question generator
- `maieutics_plan_reviewer` — read-only plan reviewer
- `maieutics_task_implementer` — workspace-write implementer (one task only; no dependency install / no remote git / no work outside the worktree)
- `maieutics_spec_reviewer` — read-only spec compliance reviewer
- `maieutics_quality_reviewer` — read-only quality reviewer
- `maieutics_implementation_reviewer` — read-only final branch reviewer
- `maieutics_feedback_reconciler` — read-only external feedback reconciler

## Repo-local install

Use `scripts/install.sh` to install this Maieutics package into a target repository (Codex skills, custom agents, root `.maieutics/lenses.json`, and `.codex/config.toml`). The installer supports `--dry-run` and prompts for confirmation before any overwrite. It does NOT touch the target's `AGENTS.md`; merge the relevant rules manually.

> Note (Q14): Codex plugin packaging is intentionally not provided in this repository. `scripts/install.sh` is the only supported install path. If Codex plugin distribution is needed in the future, it will be re-evaluated in a separate inquiry.
```

**Step 2: validation**
```bash
test -f AGENTS.md && head -3 AGENTS.md
```
Expected: 先頭が `# AGENTS.md`

**Step 3: Commit**
```bash
git add AGENTS.md
git commit -m "feat(codex): root AGENTS.md (Codex-only scope) を新設"
```

### ~~Task 36: `examples/marketplace.json`~~ — **DROPPED (Q14)**

Q14 で Codex plugin packaging を drop したため、local plugin marketplace example も同梱しない。`examples/` ディレクトリ自体を作らない。

---

## Layer 7: Documentation

### Task 37: `README.codex.md` (日本語)

**Files:**
- Create: `README.codex.md`

**Step 1: コピー + 改変**

draft の `README.md` を baseline に、以下を反映:
- このファイルが repo root の Codex 専用詳細 README である旨を明示
- 「同梱物」セクションで `AGENTS.maieutics.md` を削除、`AGENTS.md` (root) を記載
- 「同梱物」セクションで `CHECKSUMS.sha256` を削除
- 「同梱物」セクションで `.agents/skills/` を削除 (installer 生成と注記)
- 「同梱物」セクションで `.codex-plugin/` と `examples/marketplace.json` を削除 (Q14 で drop)
- 「インストール方法 A」(repo-local) を **唯一の install path** として記載
- `scripts/install.sh` の新オプション (`--dry-run`, `--yes`) を記載
- ~~「インストール方法 B: Codex plugin」~~ を **削除** (Q14)。代わりに "なぜ plugin packaging を持たないか" を Q14 引用で説明する短い NOTE を 1 段落入れる (将来再検討の余地あり)
- **「target repo の `AGENTS.md` を手動マージする手順」を必須明記 (R2 fix)** — installer は target の `AGENTS.md` を上書きしない方針なので、merge 手順をユーザーに明示する
- "Validation" セクションを新設し `scripts/validate.sh` を記載

期待される必須記述例 (validate.sh が grep で検出する):
- "AGENTS.md ... 手動マージ" もしくは equivalent (manual merge of AGENTS.md)

(具体内容: `the upstream codex-port draft/README.md` から派生; 詳細は実装時に作成)

**Step 2: link チェック (実装時の sanity)**
最終 validation は Task 44 の `scripts/validate.sh` (Markdown 相対 link scanner) でカバーする。Task 37 完了時の sanity:
```bash
test -f README.codex.md && echo "file present OK"
grep -qE "AGENTS\\.md.*マージ|AGENTS\\.md.*merge" README.codex.md && echo "R2 merge guidance OK"
# Codex plugin packaging への言及が無いこと (Q14)
! grep -qE "\\.codex-plugin/|examples/marketplace" README.codex.md && echo "no plugin refs OK"
```

**Step 3: Commit**
```bash
git add README.codex.md
git commit -m "docs(codex): README.codex.md (日本語; AGENTS.md merge 案内含む; plugin packaging は Q14 で drop) を追加"
```

### Task 38: `README.codex.en.md` (英語)

**Files:**
- Create: `README.codex.en.md`

**Step 1: 翻訳**

`README.codex.md` を英訳。Markdown 構造は同じ。
- AGENTS.md merge guidance: 「merge AGENTS.md manually」もしくは equivalent
- Codex plugin packaging が drop されている旨の note (英訳)

**Step 2: link チェック (実装時の sanity)**
最終 validation は Task 44 の `scripts/validate.sh` でカバー。Task 38 完了時の sanity:
```bash
test -f README.codex.en.md && echo "file present OK"
grep -qE "merge.*AGENTS\\.md|AGENTS\\.md.*manually" README.codex.en.md && echo "R2 merge guidance OK"
! grep -qE "\\.codex-plugin/|examples/marketplace" README.codex.en.md && echo "no plugin refs OK"
```

**Step 3: Commit**
```bash
git add README.codex.en.md
git commit -m "docs(codex): README.codex.en.md (英語; AGENTS.md merge guidance 含む) を追加"
```

### Task 39: top `README.md` に Codex section 追記 (dual)

**Files:**
- Modify: `README.md`

**Step 1: 既存 README.md を読む**

**Step 2: 末尾近くに Codex section を追記**

```markdown
## Codex 版

Codex を main session として使う場合は、Codex 用のスキル群と Custom Agent が同梱されています。詳細は [README.codex.md](README.codex.md) を参照してください。

- 配置: `skills/maieutics-*/`, `.codex/agents/maieutics_*.toml`, `.codex/config.toml`, `.maieutics/lenses.json`, `AGENTS.md` (Codex-only scope)
- インストール: `scripts/install.sh` のみ (repo-local install, `--dry-run` あり)
- failure policy: 必須 Custom Agent 失敗時は user に escalate (auto fallback なし)
- Codex plugin packaging は今回の pass では drop (Q14; 将来再検討の余地あり)
- 詳細: [README.codex.md](README.codex.md)

```

**Step 3: link チェック**

**Step 4: Commit**
```bash
git add README.md
git commit -m "docs(codex): top README.md に Codex section を追記 (dual entrypoint)"
```

### Task 40: top `README.en.md` に Codex section 追記 (dual)

**Files:**
- Modify: `README.en.md`

**Step 1: 既存 README.en.md を読む**

**Step 2: 末尾近くに Codex section を追記** (Task 39 の英訳)

**Step 3: Commit**
```bash
git add README.en.md
git commit -m "docs(codex): top README.en.md に Codex section を追記 (dual entrypoint)"
```

### Task 41: `MIGRATION_NOTES.md`

**Files:**
- Create: `MIGRATION_NOTES.md`

**Step 1: コピー + 改変**
```bash
cp the upstream codex-port draft/MIGRATION_NOTES.md MIGRATION_NOTES.md
```

改変:
- "AGENTS.maieutics.md" 言及を "root AGENTS.md (Codex-only)" に置換
- "CHECKSUMS.sha256 を持っていた" の説明を「今 repo では CHECKSUMS は持たない、validation は `scripts/validate.sh` で実行する」に書き換え
- `.agents/skills/` mirror が installer 生成である旨を追記

**Step 2: Commit**
```bash
git add MIGRATION_NOTES.md
git commit -m "docs(codex): MIGRATION_NOTES.md (codex-port draft からの移植メモ) を追加"
```

---

## Layer 8: Installer

### Task 42: `scripts/install.sh` (safeguards 付き)

**Files:**
- Create: `scripts/install.sh`

**Step 1: ディレクトリ作成**
```bash
mkdir -p scripts
```

**Step 2: ファイル作成**

> **設計ノート (R1 fix):** path-derived 文字列を `eval` で評価するのは shell injection / path-splitting risk があるため避ける。dry-run と実行は helper 関数で分離するが、コマンドは常に **配列展開 + クォートされた変数** で直接呼ぶ。target path に space や特殊文字を含むケースの smoke test を Step 3 に含める。

`scripts/install.sh`:
```bash
#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=0
ASSUME_YES=0
TARGET=""

usage() {
  cat <<EOF
Usage: $0 [--dry-run] [--yes] /path/to/target/repo

Installs Maieutics Codex skills and Custom Agents into the target repository.

Options:
  --dry-run    Show what would be copied without modifying the target.
  --yes        Skip confirmation prompts (non-interactive mode).

Files copied (target paths):
  .agents/skills/maieutics*/        (generated from skills/maieutics-* and skills/maieutics)
  .codex/agents/maieutics_*.toml
  .codex/config.toml                (skipped if exists)
  .maieutics/lenses.json            (skipped if exists)

The installer does NOT modify the target's AGENTS.md.
A merge candidate is shown at the end; merge manually if desired.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift;;
    --yes|-y) ASSUME_YES=1; shift;;
    -h|--help) usage; exit 0;;
    -*) echo "unknown option: $1" >&2; usage; exit 1;;
    *) TARGET="$1"; shift;;
  esac
done

if [[ -z "$TARGET" ]]; then
  echo "error: target path required" >&2
  usage
  exit 1
fi

if [[ ! -d "$TARGET" ]]; then
  echo "error: target is not a directory: $TARGET" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="$(cd "$TARGET" && pwd)"

confirm() {
  local prompt="$1"
  if (( ASSUME_YES )); then return 0; fi
  local ans
  read -r -p "$prompt [y/N]: " ans
  [[ "$ans" =~ ^[Yy]$ ]]
}

# print a quoted representation of a command for dry-run (no eval)
fmt_cmd() {
  local out=""
  local arg
  for arg in "$@"; do
    out+="$(printf ' %q' "$arg")"
  done
  printf '%s' "${out# }"
}

# run a command (or print it under --dry-run); never uses eval
run() {
  if (( DRY_RUN )); then
    echo "[dry-run] $(fmt_cmd "$@")"
  else
    "$@"
  fi
}

echo "Installing Maieutics Codex package"
echo "  source: $ROOT_DIR"
echo "  target: $TARGET_DIR"
(( DRY_RUN )) && echo "  mode:   dry-run (no changes will be made)"
echo

# 1. .agents/skills/maieutics* を skills/maieutics* から生成
SKILLS_TARGET="$TARGET_DIR/.agents/skills"
SKIP_SKILLS=0
if [[ -d "$SKILLS_TARGET" ]]; then
  echo "Existing $SKILLS_TARGET found. Maieutics skills under it may be overwritten."
  if ! confirm "Proceed with overwrite of any existing maieutics* skills under $SKILLS_TARGET?"; then
    echo "skipping skills installation"
    SKIP_SKILLS=1
  fi
fi
if (( ! SKIP_SKILLS )); then
  run mkdir -p "$SKILLS_TARGET"
  # Explicit allowlist of Codex skill directories (avoids picking up the existing
  # Claude `maieutics-orientation` skill, which shares the same `maieutics-*` prefix).
  # Keep this list in sync with skills/maieutics* additions in the source repo.
  CODEX_SKILL_DIRS=(
    "maieutics"
    "maieutics-inquiry"
    "maieutics-worktree"
    "maieutics-execution-planning"
    "maieutics-delegated-execution"
    "maieutics-guided-execution"
    "maieutics-feedback-reconciliation"
    "maieutics-branch-closing"
  )
  for name in "${CODEX_SKILL_DIRS[@]}"; do
    src="$ROOT_DIR/skills/$name"
    [[ -d "$src" ]] || continue
    dest="$SKILLS_TARGET/$name"
    if [[ -e "$dest" ]]; then
      run rm -rf "$dest"
    fi
    run cp -R "$src" "$dest"
  done
fi

# 2. .codex/agents/maieutics_*.toml
AGENTS_TARGET="$TARGET_DIR/.codex/agents"
run mkdir -p "$AGENTS_TARGET"
shopt -s nullglob
for src in "$ROOT_DIR"/.codex/agents/maieutics_*.toml; do
  [[ -f "$src" ]] || continue
  name="$(basename "$src")"
  dest="$AGENTS_TARGET/$name"
  if [[ -f "$dest" ]] && (( ! ASSUME_YES )); then
    if ! confirm "Overwrite $dest?"; then
      echo "  skip $name"
      continue
    fi
  fi
  run cp "$src" "$dest"
done
shopt -u nullglob

# 3. .codex/config.toml (既存 skip)
run mkdir -p "$TARGET_DIR/.codex"
CFG_TARGET="$TARGET_DIR/.codex/config.toml"
if [[ -f "$CFG_TARGET" ]]; then
  echo "Existing $CFG_TARGET found; leaving it unchanged."
  echo "  Consider adding: [agents] max_threads = 6 / max_depth = 1"
else
  run cp "$ROOT_DIR/.codex/config.toml" "$CFG_TARGET"
fi

# 4. .maieutics/lenses.json (既存 skip)
run mkdir -p "$TARGET_DIR/.maieutics"
LENS_TARGET="$TARGET_DIR/.maieutics/lenses.json"
if [[ -f "$LENS_TARGET" ]]; then
  echo "Existing $LENS_TARGET found; leaving it unchanged."
else
  run cp "$ROOT_DIR/.maieutics/lenses.json" "$LENS_TARGET"
fi

# 5. AGENTS.md は触らない
echo
echo "Maieutics rules for Codex are documented in:"
echo "  $ROOT_DIR/AGENTS.md"
echo "Merge relevant sections into $TARGET_DIR/AGENTS.md manually if you want implicit Maieutics behavior."

echo
if (( DRY_RUN )); then
  echo "Dry run complete."
else
  echo "Installed Maieutics Codex package into $TARGET_DIR"
fi
```

**Step 3: validation (smoke tests)**
```bash
chmod +x scripts/install.sh
bash -n scripts/install.sh && echo OK

# dry-run smoke test 1: basic
TMP=$(mktemp -d)
bash scripts/install.sh --dry-run "$TMP" | head -20
rm -rf "$TMP"

# dry-run smoke test 2: target path with spaces (R1 ガード確認)
TMP=$(mktemp -d -t 'maieutics test')
bash scripts/install.sh --dry-run "$TMP" | head -10
rm -rf "$TMP"

# dry-run smoke test 3: target path with quote-like char
TMP=$(mktemp -d -t "maieutics-quote'test")
bash scripts/install.sh --dry-run "$TMP" | head -10
rm -rf "$TMP"
```
Expected:
- `OK` (syntax check)
- いずれの smoke もエラーなく `[dry-run] ...` 行が表示されること
- 特殊文字が `printf '%q'` で正しく quote されて表示されること

**Step 4: Commit**
```bash
git add scripts/install.sh
git commit -m "feat(codex): scripts/install.sh (safeguards 付き repo-local installer) を追加"
```

---

## Layer 9: 静的検証

### Task 43: `scripts/validate.sh`

**Files:**
- Create: `scripts/validate.sh`

> **設計ノート (R2 fix):** repo の Q3=c (静的検証) と Q10=1 (依存 install 禁止) を踏まえ、validate.sh は **dependency-free を core** とする。
> - Core (必須) 依存: `python3` 標準ライブラリ + `bash`
>   - JSON は `python3 -m json.tool`
>   - TOML は Python 3.11+ の `tomllib` (標準)
>   - YAML は **basic structure check** (`grep`) — PyYAML は要求しない
>   - Markdown 相対 link は `grep` + `test -f`
>   - Bash syntax は `bash -n`
> - Optional (skip 可) 依存: `jsonschema` のみ。なくても全体は pass する。

> **設計ノート (R3 fix):** Task 43 (validate.sh の追加) では **bash syntax check のみ実施**。validate.sh の実行 (`--verbose`) は最終 Task 44 に集約し、そこで全 OK を要求する。

**Step 1: ファイル作成**

`scripts/validate.sh`:
```bash
#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERBOSE=0
[[ "${1:-}" == "--verbose" ]] && VERBOSE=1

FAIL_COUNT=0
log_ok() { (( VERBOSE )) && echo "  OK   $*"; }
log_fail() { echo "  FAIL $*" >&2; FAIL_COUNT=$((FAIL_COUNT+1)); }
log_skip() { echo "  SKIP $*"; }

# 0a. Required-file presence (R2 fix; missing file = FAIL)
echo "== Required files present =="
REQUIRED_FILES=(
  ".gitignore"
  ".codex/config.toml"
  ".codex/agents/maieutics_lens_questioner.toml"
  ".codex/agents/maieutics_plan_reviewer.toml"
  ".codex/agents/maieutics_task_implementer.toml"
  ".codex/agents/maieutics_spec_reviewer.toml"
  ".codex/agents/maieutics_quality_reviewer.toml"
  ".codex/agents/maieutics_implementation_reviewer.toml"
  ".codex/agents/maieutics_feedback_reconciler.toml"
  ".maieutics/lenses.json"
  "AGENTS.md"
  "MIGRATION_NOTES.md"
  "README.codex.md"
  "README.codex.en.md"
  "README.md"
  "README.en.md"
  "skills/maieutics/SKILL.md"
  "skills/maieutics/references/lenses.default.json"
  "skills/maieutics/references/templates/inquiry-record-template.md"
  "skills/maieutics/references/templates/design-synthesis-template.md"
  "skills/maieutics/references/templates/execution-plan-template.md"
  "skills/maieutics/references/templates/plan-review-record-template.md"
  "skills/maieutics/references/templates/implementation-review-record-template.md"
  "skills/maieutics/references/templates/feedback-record-template.md"
  "skills/maieutics/references/prompts/question-generator.md"
  "skills/maieutics/references/prompts/plan-reviewer.md"
  "skills/maieutics/references/prompts/implementation-reviewer.md"
  "skills/maieutics/references/prompts/spec-reviewer.md"
  "skills/maieutics/references/prompts/quality-reviewer.md"
  "skills/maieutics/references/prompts/feedback-reconciler.md"
  "skills/maieutics-inquiry/SKILL.md"
  "skills/maieutics-execution-planning/SKILL.md"
  "skills/maieutics-delegated-execution/SKILL.md"
  "skills/maieutics-guided-execution/SKILL.md"
  "skills/maieutics-worktree/SKILL.md"
  "skills/maieutics-feedback-reconciliation/SKILL.md"
  "skills/maieutics-branch-closing/SKILL.md"
  "scripts/install.sh"
  "scripts/validate.sh"
  "docs/schemas/lenses.v2.schema.json"
)
# Note (Q14): Codex plugin packaging is dropped, so .codex-plugin/, examples/marketplace.json,
# and skills/maieutics/agents/openai.yaml are NOT required (and should not exist).
for f in "${REQUIRED_FILES[@]}"; do
  if [[ -f "$f" ]]; then
    log_ok "present $f"
  else
    log_fail "missing required file: $f"
  fi
done

# 0b. Forbidden artifacts (R2 fix; presence in tracked tree = FAIL)
echo "== Forbidden artifacts absent =="
FORBIDDEN_FILES=(
  "AGENTS.maieutics.md"
  "CHECKSUMS.sha256"
  ".codex-plugin/plugin.json"
  "examples/marketplace.json"
  "skills/maieutics/agents/openai.yaml"
)
for f in "${FORBIDDEN_FILES[@]}"; do
  if [[ -f "$f" ]]; then
    log_fail "forbidden file present: $f (must be removed; see Inquiry Record F1=1 / Q12=1)"
  else
    log_ok "absent $f"
  fi
done
# .agents/skills should not be tracked by git (Q4=a). Local presence (e.g. installer test artifact) is OK; git tracking is not.
if git ls-files --error-unmatch .agents/skills 2>/dev/null > /dev/null; then
  log_fail "forbidden tracked path: .agents/skills/ (must not be committed; Q4=a)"
else
  log_ok "absent (untracked) .agents/skills/"
fi

# 0c. Stale references in tracked text content (R3 fix from Round 4)
# Forbid mentions of removed/forbidden artifacts in tracked source content,
# except in files explicitly allowed to discuss them (MIGRATION_NOTES, plan review records).
echo "== Stale references in tracked content =="
STALE_PATTERNS=(
  "AGENTS.maieutics.md"
  "CHECKSUMS.sha256"
  ".codex-plugin/"
  "examples/marketplace.json"
  "skills/maieutics/agents/openai.yaml"
)
# Files allowed to mention the patterns (historical / explanatory):
ALLOWED_REFERENCING_FILES=(
  "MIGRATION_NOTES.md"
  "docs/plans/2026-04-30-codex-maieutics-inquiry-record.md"
  "docs/plans/2026-04-30-codex-maieutics-design-synthesis.md"
  "docs/plans/2026-04-30-codex-maieutics-plan-review-record.md"
  "docs/plans/2026-04-30-codex-maieutics-execution-plan.md"
  "docs/plans/2026-04-30-codex-maieutics-implementation-review-record.md"
  "scripts/validate.sh"
)
allowed_re_match() {
  local f="$1"
  local a
  for a in "${ALLOWED_REFERENCING_FILES[@]}"; do
    [[ "$f" == "$a" ]] && return 0
  done
  return 1
}
# Iterate tracked files only (use git ls-files; if not in a git repo, skip with SKIP)
if git rev-parse --git-dir >/dev/null 2>&1; then
  while IFS= read -r tracked; do
    [[ -f "$tracked" ]] || continue
    case "$tracked" in
      *.md|*.sh|*.toml|*.json|*.yaml|*.yml) ;;
      *) continue;;
    esac
    if allowed_re_match "$tracked"; then continue; fi
    for pat in "${STALE_PATTERNS[@]}"; do
      if grep -F -q -- "$pat" "$tracked"; then
        log_fail "stale reference '$pat' in $tracked (forbidden in tracked content; allow-list: MIGRATION_NOTES.md, docs/plans/*, scripts/validate.sh)"
      fi
    done
    # `.agents/skills` mention is OK in install.sh (it generates that path) and README.codex.* (documents installer behavior)
    case "$tracked" in
      scripts/install.sh|README.codex.md|README.codex.en.md|AGENTS.md) ;;
      *)
        if grep -F -q -- ".agents/skills" "$tracked"; then
          log_fail "stale reference '.agents/skills' in $tracked (forbidden outside install.sh / README.codex.* / AGENTS.md)"
        fi
        ;;
    esac
  done < <(git ls-files)
else
  log_skip "stale reference check (not in a git repository)"
fi

# 1. JSON parse (Python 標準ライブラリのみ使用)
echo "== JSON parse =="
JSON_FILES=(
  ".maieutics/lenses.json"
  "skills/maieutics/references/lenses.default.json"
  "docs/schemas/lenses.v2.schema.json"
)
# Note (Q14): .codex-plugin/plugin.json と examples/marketplace.json は drop された
for f in "${JSON_FILES[@]}"; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if python3 -m json.tool < "$f" > /dev/null 2>&1; then
    log_ok "json $f"
  else
    log_fail "json parse $f"
  fi
done

# 2. TOML parse (Python 3.11+ tomllib, 標準ライブラリ)
echo "== TOML parse =="
shopt -s nullglob
TOML_FILES=( .codex/config.toml .codex/agents/maieutics_*.toml )
shopt -u nullglob
for f in "${TOML_FILES[@]}"; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if python3 -c "import sys, tomllib; tomllib.load(open(sys.argv[1], 'rb'))" "$f" 2>/dev/null; then
    log_ok "toml $f"
  else
    log_fail "toml parse $f"
  fi
done

# 3. YAML basic structure check — Q14 で plugin packaging drop に伴い対象ファイルなし
echo "== YAML basic structure =="
log_skip "no YAML files to validate (Q14: openai.yaml dropped with plugin packaging)"

# 4. Bash syntax check
echo "== Bash syntax =="
for f in scripts/install.sh scripts/validate.sh; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if bash -n "$f"; then
    log_ok "bash $f"
  else
    log_fail "bash syntax $f"
  fi
done

# 5. Generic Markdown relative-link scanner (R4 fix from Round 4)
# Walk all tracked .md files, extract Markdown links, filter external/anchor,
# resolve relative paths from each file's directory, and FAIL on missing local targets.
echo "== Markdown relative links =="
md_link_check() {
  local mdfile="$1"
  local dir
  dir="$(dirname "$mdfile")"
  # Use python3 for robust extraction; stdlib only
  python3 - "$mdfile" "$dir" <<'PYEOF'
import re, sys, os
mdfile, basedir = sys.argv[1], sys.argv[2]
with open(mdfile, encoding="utf-8", errors="replace") as f:
    text = f.read()
# Inline links: [text](target)  — exclude images? include both
# Reference links: [text]: target
inline = re.findall(r'(?<!\!)\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
reflink = re.findall(r'^\s*\[[^\]]+\]:\s*(\S+)', text, flags=re.MULTILINE)
links = inline + reflink
fail = 0
for raw in links:
    target = raw.split('#', 1)[0].strip()
    if not target:
        continue
    # external / scheme
    if re.match(r'^(?:[a-zA-Z][a-zA-Z0-9+.-]*:)', target):
        continue
    # absolute paths inside the link (uncommon in our docs)
    candidate = target if os.path.isabs(target) else os.path.normpath(os.path.join(basedir, target))
    if not os.path.exists(candidate):
        print(f"MISSING {mdfile} -> {raw} (resolved: {candidate})")
        fail += 1
sys.exit(1 if fail else 0)
PYEOF
}
if git rev-parse --git-dir >/dev/null 2>&1; then
  while IFS= read -r mdfile; do
    [[ -f "$mdfile" ]] || continue
    out=$(md_link_check "$mdfile" 2>&1) || true
    if [[ -z "$out" ]]; then
      log_ok "links $mdfile"
    else
      while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        log_fail "$line"
      done <<< "$out"
    fi
  done < <(git ls-files '*.md')
else
  log_skip "markdown link scan (not in a git repository)"
fi

# 6. Custom Agent 名 vs SKILL.md / AGENTS.md 内 grep
echo "== Custom Agent name consistency =="
declare -a AGENT_NAMES
shopt -s nullglob
for toml in .codex/agents/maieutics_*.toml; do
  [[ -f "$toml" ]] || continue
  n=$(grep -E '^name = ' "$toml" | head -1 | sed -E 's/name = "(.+)"/\1/')
  AGENT_NAMES+=("$n")
done
shopt -u nullglob
shopt -s nullglob
SKILL_FILES=( skills/maieutics*/SKILL.md )
shopt -u nullglob
for n in "${AGENT_NAMES[@]}"; do
  found=0
  for sf in "${SKILL_FILES[@]}" AGENTS.md; do
    [[ -f "$sf" ]] || continue
    if grep -q "$n" "$sf" 2>/dev/null; then
      found=1
      break
    fi
  done
  if (( found )); then
    log_ok "agent $n referenced"
  else
    log_fail "agent $n not referenced in any SKILL.md or AGENTS.md"
  fi
done

# 7. Lenses schema (v2) 適合 — jsonschema は optional, 不在でも全体 pass
echo "== Lenses schema (v2) =="
if python3 -c "import jsonschema" 2>/dev/null; then
  for f in .maieutics/lenses.json skills/maieutics/references/lenses.default.json; do
    [[ -f "$f" ]] || continue
    if python3 -c "
import json, sys, jsonschema
s = json.load(open('docs/schemas/lenses.v2.schema.json'))
d = json.load(open(sys.argv[1]))
jsonschema.validate(d, s)
" "$f" 2>/dev/null; then
      log_ok "schema v2 $f"
    else
      log_fail "schema v2 $f"
    fi
  done
else
  log_skip "schema validation (jsonschema unavailable; optional check)"
fi

# 8. Top README に Codex section があるか
echo "== Top README Codex section =="
for r in README.md README.en.md; do
  [[ -f "$r" ]] || { log_fail "missing $r"; continue; }
  if grep -qi 'README.codex' "$r"; then
    log_ok "Codex section in $r"
  else
    log_fail "no Codex section in $r"
  fi
done

# 9. (Q14: section 9 plugin-only caveat is removed; plugin packaging is dropped entirely)
echo "== Plugin caveat (skipped: Q14 dropped Codex plugin packaging) =="
log_skip "plugin caveat check no longer applies (Q14)"

# 9b. Installer skills allowlist sanity (Round 12 fix)
# The installer must NOT pick up the existing Claude `maieutics-orientation` skill.
# Verify the Codex install allowlist is explicit and does not contain `maieutics-orientation`.
echo "== Installer skills allowlist =="
if [[ -f scripts/install.sh ]]; then
  if grep -qE 'CODEX_SKILL_DIRS=\(' scripts/install.sh; then
    log_ok "install.sh uses CODEX_SKILL_DIRS allowlist"
  else
    log_fail "install.sh missing CODEX_SKILL_DIRS allowlist (Round 12 R1)"
  fi
  if grep -qE '"maieutics-orientation"' scripts/install.sh; then
    log_fail "install.sh allowlist must NOT include 'maieutics-orientation' (Claude skill)"
  else
    log_ok "install.sh does not include Claude maieutics-orientation"
  fi
fi
# Dry-run smoke into a temp dir; assert maieutics-orientation does NOT appear in copy targets
if [[ -x scripts/install.sh ]]; then
  TMP_SMOKE="$(mktemp -d)"
  smoke_out=$(bash scripts/install.sh --dry-run "$TMP_SMOKE" 2>&1 || true)
  if grep -qE 'maieutics-orientation' <<< "$smoke_out"; then
    log_fail "installer dry-run output mentions 'maieutics-orientation' (Claude leak risk)"
  else
    log_ok "installer dry-run does not include 'maieutics-orientation'"
  fi
  rm -rf "$TMP_SMOKE"
fi

# 10. README.codex.* and AGENTS.md document the manual AGENTS.md merge step (R2 fix from Round 4)
echo "== Manual AGENTS.md merge guidance =="
declare -A MERGE_PATTERNS=(
  ["README.codex.md"]="AGENTS\\.md.*merge|AGENTS\\.md.*手動.*マージ|AGENTS\\.md.*マージ"
  ["README.codex.en.md"]="merge.*AGENTS\\.md|AGENTS\\.md.*manually|manual.*merge.*AGENTS"
)
for f in "${!MERGE_PATTERNS[@]}"; do
  [[ -f "$f" ]] || { log_fail "missing $f"; continue; }
  if grep -qiE "${MERGE_PATTERNS[$f]}" "$f"; then
    log_ok "manual merge guidance in $f"
  else
    log_fail "$f does not document the manual AGENTS.md merge step (R2)"
  fi
done
# install.sh prints the merge guidance (Task 42 ensures this; we double-check the file content here)
if [[ -f scripts/install.sh ]]; then
  if grep -qE 'Merge relevant sections into.*AGENTS\.md manually' scripts/install.sh; then
    log_ok "install.sh prints merge guidance"
  else
    log_fail "scripts/install.sh does not print the manual AGENTS.md merge guidance (R2)"
  fi
fi

echo
if (( FAIL_COUNT > 0 )); then
  echo "FAIL: $FAIL_COUNT issue(s)" >&2
  exit 1
else
  echo "All checks passed."
fi
```

**Step 2: validation (syntax check のみ)**
```bash
chmod +x scripts/validate.sh
bash -n scripts/validate.sh && echo OK
```
Expected: `OK`

(validate.sh の `--verbose` 実行は Task 44 で集約)

**Step 3: Commit**
```bash
git add scripts/validate.sh
git commit -m "feat(codex): scripts/validate.sh (dependency-free 静的検証集約) を追加"
```

### Task 44: 全 validate.sh を実行して all-pass を確認 (final gate)

**Step 1: validate.sh 実行**
```bash
bash scripts/validate.sh --verbose
```
Expected: `All checks passed.` + 末尾 exit 0

**Step 2: 失敗時の対処**
1 件でも `FAIL` が出た場合、該当 task に戻って fix → 再 commit → 再 validate。**FAIL が残る限り Maieutics 実装段階は完了とみなさない**。`SKIP` (jsonschema 不在) は OK で all-pass 扱い。

**Step 3: install.sh の dry-run smoke (最終 sanity check)**
```bash
TMP=$(mktemp -d)
bash scripts/install.sh --dry-run "$TMP" >/dev/null && echo "dry-run smoke OK"
rm -rf "$TMP"

TMP=$(mktemp -d -t 'maieutics test')
bash scripts/install.sh --dry-run "$TMP" >/dev/null && echo "dry-run smoke (with space) OK"
rm -rf "$TMP"
```
Expected: 両方 `OK`

**Step 4: Commit (このタスクが独立 commit を生むのは、validate.sh 修正等が発生した場合のみ)**
通常はファイル変更なし。発生した修正は該当 task の commit に含める。

---

## 完了後の検証

全 task 終了後に最終確認:

```bash
git log --oneline | head -50
git diff main..HEAD --stat
bash scripts/validate.sh --verbose

# install.sh dry-run smoke (Task 42/44 と同じ mktemp パターン; 先にディレクトリを作る)
TMP=$(mktemp -d); bash scripts/install.sh --dry-run "$TMP" >/dev/null && echo "smoke OK"; rm -rf "$TMP"
```

すべてが通れば maieutics-branch-closing skill へ。
