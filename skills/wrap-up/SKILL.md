---
name: wrap-up
description: Use when user says "wrap up", "close session", "end session", "wrap things up", "close out this task", or invokes /wrap-up — runs end-of-session checklist for shipping, memory, and self-improvement
---

# Session Wrap-Up

Run five phases in order.
Each phase is conversational and inline — no separate documents.
All phases auto-apply without asking; present a consolidated report at the end.
Do not begin unrelated fixes, refactors, skills, hooks, or automation during wrap-up — scope is closing out, not new work.

**Task write path (used by Phases 3 & 5):** use whatever task tracker the project already has — a tracker CLI/MCP if one is configured, otherwise a plain markdown backlog file (`TODO.md`, `BACKLOG.md`, or `.claude/tasks.md`; create it if missing), one line per task:
`- [ ] <title> — <why it matters> (area: <name>, priority: high|medium|low)`
Never hand-edit files that a tracker generates as read-only mirrors.

## Project profile (resolve first)

Before Phase 1, resolve a small profile — it governs how much the wrap-up automates (commits) and how the handover prompt is shaped. Priority order:

1. **`.claude/wrap-up.json`** in the project root, if present — explicit override:
   ```json
   {
     "work_style": "code | design | config | docs | mixed",
     "tdd": "auto | always | never",
     "test_command": "npm test",
     "commit_policy": "auto | approve | manual"
   }
   ```
2. **Auto-detect** any omitted field (or when there is no file):
   - `work_style` — infer from what the session touched: mostly `.test/.spec`, `src/`, framework code → `code`; images/SCSS/design assets → `design`; dotfiles, JSON/YAML config, skills/agents → `config`; `.md`/docs only → `docs`; a spread → `mixed`.
   - `tdd` — `always`/`never` from the file wins. `auto` (the default) resolves to **true only if a test surface exists**: a test dir/glob (`test/`, `tests/`, `__tests__/`, `*.test.*`, `*.spec.*`) or a runnable test script in `package.json`/`Makefile`/`pyproject`. No test surface → non-TDD.
   - `test_command` — from the file, else the detected script (e.g. `npm test`, `pytest`), else omit.
   - `commit_policy` — default **`approve`**. Only `.claude/wrap-up.json` may set `auto` or `manual`; never assume `auto` for an unprofiled project.

**`commit_policy` levels:**
- **`auto`** — fully automated: commit and push without asking.
- **`approve`** — commit locally with a descriptive message, then ask before pushing.
- **`manual`** — never commit automatically: leave changes uncommitted, show a diff summary, user commits by hand.

State the resolved profile in one line in the report (e.g. `Profile: design / tdd=never / commit=manual`).

## Phase 1: Ship It

**Commit** (governed by `commit_policy` from the project profile):
1. Run `git status` in each repo directory that was touched during the session
2. If uncommitted changes exist, act per `commit_policy`:
   - `auto` → commit with a descriptive message, then push to remote
   - `approve` → commit with a descriptive message, then ask before pushing (do not push unprompted)
   - `manual` → do NOT commit; show a short diff summary and leave the changes for the user to commit by hand

**File placement check:**
3. Verify any files created this session are correctly named and located per project structure. Auto-fix violations (rename/move). Move stray document files (.md, .docx, etc.) out of code directories if they belong elsewhere.

**Deploy:**
4. If the project has a deploy skill or script, run it. Otherwise skip — do not ask.

**Task cleanup:**
5. Check the task list for in-progress or stale items
6. Mark completed tasks as done, flag orphaned ones

## Phase 2: Remember It

Review what was learned during the session. Store knowledge in the right place — both Claude's memory system AND the project's own documentation.

**Storage targets (two categories):**

### A. Claude memory hierarchy
- **Auto memory** — Debugging insights, patterns discovered, project quirks
- **CLAUDE.md** — Permanent project rules, conventions, architecture decisions for all future sessions
- **`.claude/rules/`** — Topic-specific instructions scoped to file types via `paths:` frontmatter
- **`CLAUDE.local.md`** — Personal WIP context, local URLs, sandbox credentials, current focus
- **`@import` references** — When CLAUDE.md should reference rather than duplicate

### B. Project documentation
- **Planning docs** (`docs/planning/`, `.planning/`, or wherever the project keeps them) — Update plans, roadmaps, phase docs to reflect current state. Mark completed items, update statuses, add discoveries
- **`docs/`** — Update READMEs, architecture docs, API docs if the session changed anything they describe
- **Improvement trackers / TODO files** — Update any project-specific tracking docs (e.g., `IMPROVEMENTS.md`, `TODO.md`, backlog files)
- **`CHANGELOG.md`** — Add entries for user-facing changes if the project maintains one

### Decision framework
- Changes project status, roadmap, or completed work? → planning docs and/or `docs/`
- Permanent project convention? → CLAUDE.md or `.claude/rules/`
- Scoped to specific file types? → `.claude/rules/` with `paths:` frontmatter
- Pattern or insight Claude discovered? → Auto memory
- Personal/ephemeral context? → `CLAUDE.local.md`
- Duplicating content from another file? → Use `@import` instead
- User-facing change worth logging? → `CHANGELOG.md`

Apply all updates, then summarize what was stored and where.

## Phase 3: Record Tasks

Capture every piece of open work this session surfaced so nothing lives only in this conversation. Scan for:
- **Tangents** — problems noticed or ideas raised mid-session that were deliberately not pursued
- **Follow-ups** — "later", "pending", "TODO" items from the session's own work
- **Leftovers** — in-progress or unstarted items on the session task list
- **Completions** — existing tracked tasks this session actually finished

Then, via the task write path (see top):
1. List the project's open tasks first — don't create duplicates; if an existing task matches, append a note to it instead.
2. Create one task per genuinely new item. **Always include the why** — one sentence of context so a future session understands the necessity without this conversation.
3. Mark completed tasks done.

Skip silently only if the session genuinely produced no open work. Report a one-line tally: `Tasks: N created, M updated, K closed`.

## Phase 4: Review & Apply

Analyze the conversation for self-improvement findings. If the session was short or routine with nothing notable, say "Nothing to improve" and proceed to Phase 5.

**Auto-apply all actionable findings immediately** — do not ask for approval on each one. Apply the changes, commit them, then present a summary of what was done.

**Finding categories:**
- **Skill gap** — Things we struggled with, got wrong, or needed multiple attempts
- **Friction** — Repeated manual steps, things user had to ask for explicitly that should have been automatic
- **Knowledge** — Facts about projects, preferences, or setup that we didn't know but should have
- **Automation** — Repetitive patterns that could become skills, hooks, or scripts

**Action types:**
- **Project docs** — Update planning docs, `docs/`, or tracking files
- **Auto memory** — Save an insight for future sessions
- **CLAUDE.md** — Edit the relevant project CLAUDE.md
- **Rules** — Create or update a `.claude/rules/` file
- **Skill / Hook** — Propose a new skill or hook spec for implementation

Present a summary after applying, in two sections — applied items first, then no-action items:

Findings (applied):

1. ✅ Skill gap: Cost estimates were wrong multiple times → [CLAUDE.md] Added token counting reference table

2. ✅ Knowledge: Worker crashes on 429/400 instead of retrying → [Rules] Added error-handling rules for worker

3. ✅ Automation: Checking service health after deploy is manual → [Skill] Created post-deploy health check skill spec

---
No action needed:

4. Knowledge: Discovered X works this way
   Already documented in CLAUDE.md

## Phase 5: Hand It Over

Prepare a continuation handover so the next session can pick up seamlessly with maximum parallelism.

**Step 1 — Anchor to the plan, then identify next tasks:**
1. Load the overarching context FIRST, before looking at what this session did:
   - The active plan / roadmap, the current phase's goal and exit criteria, and the open task list (now current after Phase 3)
   - If the project has no plan docs, fall back to the project documentation updated in Phase 2
2. Assemble the candidate list from BOTH sources: the open plan/phase tasks AND this session's follow-ups (Phase 3). **The current phase's goal frames the prompt; session tail-work slots underneath it.** A next-session prompt must never consist solely of residue from this session unless that residue blocks the phase — the default direction is forward along the plan, not deeper into the last session's rabbit hole. When choosing what leads the prompt, prefer in order: (1) remove a phase blocker, (2) meet the nearest phase exit criterion, (3) advance the next planned milestone, (4) session follow-ups.
3. Classify each as:
   - **Ready** — no blockers, can start immediately
   - **Blocked** — depends on another task or external factor
   - **Deferred** — low priority or not yet needed
4. Group the Ready tasks by independence — which can run concurrently vs which must be sequential

**Step 2 — Generate next-session prompt:**

Produce a ready-to-paste prompt under a `## Next Session Prompt` heading, shaped by the project profile resolved up front (§ Project profile — `work_style`, `tdd`, `test_command`, `commit_policy`). The prompt must be:
- **Delegation-framed** — always opens with the fixed delegation block below, verbatim, before any project context. This pins orchestrator-only behaviour for the next session's model
- **Self-contained** — references specific file paths for context, not inline details
- **Concise** — brief project context line, then actionable instructions
- **Parallel-first** — launches concurrent agent teams for all non-blocking Ready tasks
- **Verification-shaped by profile**:
  - `tdd` true → each agent writes failing tests first, then implements until they pass, then runs `test_command`.
  - `tdd` false → drop the TDD scaffolding entirely. Each agent instead states how its work is verified for that `work_style` — e.g. `design`: render/preview the asset and eyeball against the brief; `config`: apply and confirm the tool/plugin loads or the setting takes effect; `docs`: proofread and confirm links/paths resolve. Never instruct agents to "write failing tests" when no test surface exists.
- **Commit line from `commit_policy`**:
  - `auto` → agents may commit & push per Phase 1 conventions.
  - `approve` → agents may commit locally but must pause for my approval before pushing.
  - `manual` → end with "Don't commit — I'll review and commit by hand."

**Prompt structure** (reproduce the delegation block exactly; fill the bracketed parts; the TDD lines below appear only when `tdd` is true):

```
Follow the delegation policy at the top of CLAUDE.md.

Agents need prove their work; data outranks the brief.
- Check agents' claims — ensure they are correct. Report only counts and ids you derived yourself.
- When a brief's specifics (ids, line numbers, counts) conflict with source data or the live API, the data wins: verify against the source, act on that, and report the discrepancy.
- Agents never use: git stash / git reset / any working-tree-discarding command in a shared checkout. Use isolation: "worktree" for parallel code work.

This session:
We're continuing [project]. Context is in [doc paths].
Current phase: [phase name] — [one-line phase goal]. This session should move that phase forward.

Please read [specific docs] and spawn agents to work through tasks consecutively, for non-blocking tasks spawn in parallel.
[if tdd] Use TDD — write tests first, then implement until they pass.

Each agent should:
1. Read its assigned doc/section from [path]
[if tdd]
2. Write failing tests for the feature
3. Implement until tests pass
4. Run the full test suite ([test_command]) to verify no regressions
[else]
2. Do the work
3. Verify it: [profile-appropriate check — e.g. render & eyeball the design,
   confirm the config/plugin loads, proofread the doc & check paths resolve]

Launch concurrently:
- **[Task name]**: [1-line description]
- **[Task name]**: [1-line description]
...

Deferred (blocked or low priority): [list items briefly]

Key context:
- [Critical project-specific details — db, env, ports, conventions]
- [Any learnings saved in Phase 2/4 that affect next work]
- [commit line per commit_policy: auto → "commit & push per conventions" | approve → "commit locally, wait for my approval before pushing" | manual → "Don't commit — I'll review and commit by hand"]
```

**Step 3 — Export the prompt:** in addition to printing it, save it to `<git-root>/.claude/prompts/YYYY-MM-DD_-_<short-title>.md` with a short header (`title` / `project` / `date` / `status: draft`). Suffix `-2`, `-3` on same-day collisions; never overwrite; don't git-commit it.

**Important:**
- Only include tasks that genuinely exist in the plan/tasks/documentation — don't invent work
- Name tracked task ids in the prompt body where tasks exist, so the next session can advance/close the same records
- Reference the actual documentation file paths so the next session reads them directly
- Include learnings from Phase 2 (Remember It) and Phase 4 (Review & Apply) that are relevant to upcoming work
- Keep the body under ~30 lines (excluding the fixed delegation block) — link to docs rather than duplicating content
- The delegation block is fixed boilerplate — always include it verbatim, even for a light handover; only skip the whole prompt if there are no remaining tasks
- The `[if tdd]` / `[else]` / `[commit line per commit_policy]` markers are directives for you — resolve them against the project profile and emit only the chosen branch. Never leave the markers in the pasted prompt
- If there are no remaining tasks, say "All tasks complete — nothing to hand over" and skip the prompt
