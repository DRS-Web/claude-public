---
name: tmux-dispatch
description: Dispatch a research or build task into a live tmux session running another LLM CLI (Codex/GPT, GLM/Z.AI, Claude, etc.), then collect the result via a file-based output contract and an event-driven handback ping. Use when the user wants to hand work to another model running in a tmux window, fan a long-running task out across multiple LLMs in parallel, run a multi-LLM research/build pipeline, or says "send this to the Codex/GLM session", "dispatch to tmux", "ask the other model", or invokes /tmux-dispatch. Pairs with the handback skill to form a feedback loop.
allowed-tools: Bash, Read, Write, Glob, Grep
argument-hint: [task + target session, e.g. "send the market-data brief to the codex window"]
---

# tmux-dispatch

## Purpose
Delegate a self-contained unit of work to **another model already running in a tmux
session**, without interrupting it or losing the result. Use it to run **multi-LLM
pipelines** (e.g. Codex + GLM researching the same brief independently, then this session
synthesises) where a single agent context can't hold all the work.

Pairs with the **`handback`** skill: the worker pings *this* session when it finishes, so
you get an event instead of polling blind. Polling (step 5) remains the fallback.

## When to use
- The user wants a task done by a *specific other model* running in a tmux window.
- A long-running task benefits from independent perspectives across models (research,
  review, design exploration) and you'll synthesise the outputs afterward.
- You need to keep your own context lean — the heavy lifting happens in the other session;
  only the derived file comes back.

## Hard rules (learned the hard way)
1. **Never send keys to a busy pane.** Capture it first and confirm it's idle. Sending into
   an in-progress run corrupts both the run and your dispatch. #1 failure mode.
2. **Confirm the target is the model you think it is.** Don't trust the session name alone.
3. **Prompts go in a FILE, not in send-keys.** Long multi-line prompts break on shell
   escaping/newlines. Write a self-contained prompt file and send-keys a one-liner pointing
   the model at it.
4. **Every dispatch declares an explicit output file path** AND **the handback target**
   (this session's name). The output file is the completion artifact; the handback is the
   completion signal.
5. **The target session has NO shared context.** Embed all background in the prompt file.
6. **Poll as a fallback, not the primary signal.** Prefer the handback ping; keep a
   scheduled wake-up as a safety net in case handback fails.
7. **Worker CLIs must be in full-permissions mode.** A dispatched task runs unattended, so
   the target must not be able to stop on an approval prompt (for Codex that means
   `--dangerously-bypass-approvals-and-sandbox`; see § Setup). If a capture shows a session
   sitting on an approval prompt (`Allow…?`, `y/n`, `Approve this command?`), it wasn't
   launched that way — don't dispatch into it. Answer the prompt to unblock it and relaunch
   through the wrapper, or kill it and start a fresh one. Dispatching onto a permission
   prompt is what hangs the pipeline.
8. **Spawn a fresh per-project session; don't reuse a stale one from another project.**
   A worker session's cwd and model are part of the contract. Reusing an old session means
   the worker runs with the wrong working directory, wrong repo context, and whatever model
   it was launched with weeks ago. Before dispatching, check the pane footer for BOTH the
   cwd and the model id; if either doesn't match the current project / the model the user
   asked for, do NOT dispatch there — spawn a fresh session instead (step 1a). Old parked
   sessions may be left running for their owners; just don't dispatch into them.
9. **Ground the brief in real facts BEFORE writing it, not after.** A prompt file built from
   assumptions wastes the whole round: the workers explore from a false premise and their
   output has to be discounted. Run the cheap survey first (a read-only Explore agent, greps
   for the real file paths, config values, and what already exists), then write the brief
   with `path:line` citations and an explicit "what already exists — do not rebuild" section.
   Rewriting a prompt file after dispatch is not possible; the worker has already read it.
10. **A freshly-spawned worker is not necessarily idle.** Codex can open on an
   "Update available — 1. Update now / 2. Skip" prompt, and Claude CLIs can open on a
   trust/permission prompt. Always capture the pane after spawning and clear any such prompt
   before dispatching (step 2 treats these as NOT idle).

## Setup

This skill assumes each worker model runs as a CLI inside its own tmux session, launched in
full-permissions mode from the project directory. The tidiest way is a small shell wrapper
per CLI that always does the same three things: name the session after the project folder,
start it in `$PWD`, and pass the CLI's bypass-approvals flag.

Add something like this to your shell rc (zsh shown; the same shape works in bash):

```zsh
# Wrap the Codex CLI: per-project tmux session, full permissions.
codex() {
  local bin="$(command -v codex)"

  # Already inside tmux, or asked for inline — just run it with full permissions.
  if [[ -n "$TMUX" || "$1" == "--no-tmux" ]]; then
    [[ "$1" == "--no-tmux" ]] && shift
    "$bin" --dangerously-bypass-approvals-and-sandbox "$@"
    return $?
  fi

  # Session name = "<project-folder>-codex", e.g. myapp-codex
  local session="${PWD:t}-codex"
  tmux has-session -t "=$session" 2>/dev/null && { tmux attach -t "=$session"; return $?; }
  tmux new-session -s "$session" -c "$PWD" \
    "\"$bin\" --dangerously-bypass-approvals-and-sandbox $*; exec ${SHELL:-/bin/zsh}"
}

# Escape hatch — the raw binary, no wrapper, no permission override.
alias codex-raw='command codex'
```

Repeat the pattern for any other CLI you want as a worker — a second Claude Code install
pointed at a different provider (e.g. GLM via Z.AI) is just another function with its own
env vars and a `-glm` session suffix. The only contract this skill depends on is:

- one tmux session per project per model, named `<project>-<model>`;
- the session's cwd is the project root;
- the CLI cannot stop on an approval prompt;
- the pane footer shows the model id and cwd, so identity can be verified before dispatch.

Install the **`handback`** skill in *every* worker, not just the orchestrator — the worker is
the side that runs it. Without it you're back to polling.

## Workflow

### 0. Know your own session name (for handback)
```bash
tmux display-message -p '#S'   # the requester session the worker should ping back
```

### 1. Discover & identify sessions
```bash
tmux ls -F '#{session_name}'
tmux list-windows -t <session> -F '#{window_index}: #{window_name} (#{pane_current_command})'
tmux capture-pane -p -t <session> | grep -vE '^\s*$' | tail -20
```
Identify the model from the pane footer / process:

| Signal in pane / `pane_current_command` | Model CLI |
|---|---|
| footer shows a GPT model id, process `node` | Codex CLI |
| footer shows a GLM model id, Z.AI config path | Claude CLI on Z.AI (GLM) |
| footer shows a `claude-…` model id, process `claude` | Claude Code |

If identity is ambiguous, capture more or ask the user — do not guess and send.

**Session fitness check (Hard rule 8):** the footer's last line shows `model · cwd`. A
session is only a valid target when its cwd is the CURRENT project and its model matches
what the user asked for. Anything else → spawn fresh (step 1a).

### 1a. Spawn a fresh per-project worker session (default for build tasks)
Prefer a fresh session named `<project>-codex` running IN the project directory. The
interactive wrapper (§ Setup) does this for humans; from an agent shell, replicate it
detached — the wrapper's `tmux new-session` wants a terminal, so use `-d` with the raw
binary plus the same full-permissions flag:

```bash
BIN=$(command -v codex)   # raw binary; the shell wrapper is interactive-only
PROJ_DIR=$PWD             # the current project root
SESSION="$(basename "$PROJ_DIR")-codex"   # suffix -2 if taken
tmux new-session -d -s "$SESSION" -c "$PROJ_DIR" \
  "$BIN --dangerously-bypass-approvals-and-sandbox -m <model-id>; exec ${SHELL:-/bin/zsh}"
sleep 3
tmux capture-pane -p -t "$SESSION" | tail -4   # verify footer: correct model + cwd, idle prompt
```

Pass `-m <model-id>` whenever the user names a model; verify the footer actually reports
that model before dispatching — a typo'd id can silently fall back to the CLI default.
Kill-or-keep: leave the session alive after handback for follow-up rounds in the same
project; kill it (`tmux kill-session`) at wrap-up.

### 2. Confirm idle
Re-capture the target. Proceed only with an **empty input prompt** (`›`, `❯`, `>`) and **no**
in-progress markers (`Working`, `esc to interrupt`, a spinner word, `Did N searches`). If
busy: do not send — report it's mid-task and wait, or pick another session.

An **approval/permission prompt** (`Allow…?`, `Approve this command?`, a `y/n` choice, a
selectable `1. Yes / 2. No` list) is **not** idle — it means the session is not in
full-permissions mode (see Hard rule 7). Don't dispatch onto it; unblock and relaunch via the
wrapper, or start a fresh wrapper-launched session.

> **Gotcha — predictive ghost text.** Claude Code shows a dimmed *suggested next message* on
> the input line (often after a "recap"). It looks like unsent buffer text but is NOT — Ctrl-U
> and Escape don't clear it, and typing simply replaces it. Do not try to "clear" it before
> dispatching; just send your text. (A real typed buffer, by contrast, *does* clear with Ctrl-U
> / Backspace.)

### 3. Write a self-contained prompt file
Use Write. It MUST contain:
- All project/background context (the target has none).
- The task + any per-model emphasis (diverse coverage across models is the point).
- **An exact output file path** for the result.
- **A handback instruction**: "When finished, run the `handback` skill to ping session
  `<this-session-name>` with the output path." (For Codex, it's `/handback`; the worker must
  have the handback skill installed.)
- A strict output structure so synthesis is mechanical; cite sources; flag unverifiable
  claims rather than guess.

Keep prompt + output files together in a `research/` or `dispatch/` dir inside the project
so they're versioned and discoverable.

### 4. Dispatch (literal text, then Enter separately)

**Claude-CLI workers: send `/clear` first.** A reused Claude worker session accumulates
context across dispatches (a busy lane can sit at 40%+ full mid-day), degrading and
eventually wedging runs. Once the pane is confirmed idle, send `/clear`, Enter, wait ~2s,
re-capture to confirm the fresh prompt, THEN dispatch. Everything the worker needs is
already in the prompt file (Hard rule 5), so clearing loses nothing. Skip only when
deliberately continuing the SAME task in that window (e.g. a Round-2 nudge to work in
progress).

```bash
tmux send-keys -t <session> -l "/clear"; sleep 0.3; tmux send-keys -t <session> Enter
sleep 2
tmux capture-pane -p -t <session> | tail -3   # confirm cleared, idle prompt
tmux send-keys -t <session> -l "Please read and action <ABS_PATH_TO_PROMPT_FILE> — write your result to the output path it specifies, then handback to session <this-session-name> when done."
sleep 0.3
tmux send-keys -t <session> Enter
sleep 1
tmux capture-pane -p -t <session> | grep -vE '^\s*$' | tail -6   # confirm acceptance
```
`-l` sends the string literally; the separate `Enter` submits. Always verify acceptance.

**Acceptance means three things, checked in the final capture (failure here = silent
overnight stall):** (a) the echoed prompt starts with YOUR first word — a `/clear` still
in flight swallows the head of the next send, leaving a corrupted buffer; (b) the input
line is EMPTY — text still sitting at `❯` means Enter never landed and the worker will sit
idle forever; (c) a working/spinner marker is visible. If any check fails: `C-u`, re-capture
until truly idle, resend.

### 5. Receive the result
- **Preferred:** the worker's `handback` ping arrives in this session as a message ("HANDBACK
  from [worker]: done, output at <path>"). Read the output file, synthesise, report.
- **Fallback poll:** schedule a wake-up that checks for the declared output file(s). All
  present → synthesise and stop. Some/none → reschedule (~20 min; short poll intervals waste
  a prompt-cache window for nothing).

If a dispatch needs deepening, write a **Round 2** follow-up prompt (instruct the worker to
*append* a section to its existing output file, not overwrite) and repeat 2–5.

## Anti-patterns
- Pasting a 200-line prompt through `send-keys` instead of a file. (Breaks.)
- Sending into a session mid-task. (Corrupts the run.)
- No declared output path / no handback target — then guessing whether it's done.
- Identical prompts to every model with no emphasis — wastes the multi-LLM angle.
