---
name: handback
description: Ping the tmux session that dispatched work to you, signalling your task is finished and where the output is. Use when you were given a task by another model/session via tmux-dispatch and have just finished it, when a prompt file tells you to "handback to session X when done", or when the user says "tell the requester I'm done" / "handback" / invokes /handback. Closes the multi-LLM feedback loop.
allowed-tools: Bash
argument-hint: <requester-session> [short status + output path]
---

# handback

## Purpose
The worker-side half of the multi-LLM loop. After finishing a task dispatched into your tmux
session (see the `tmux-dispatch` skill on the requester side), notify the requesting session
so it can act immediately instead of polling. Closes the feedback loop.

## When to use
- A prompt file or dispatch message said: "handback to session `<name>` when done."
- You've finished the dispatched work and written the agreed output file.

## How
1. Confirm the output file you were asked to produce actually exists and is non-empty.
2. Run, with the requester session name and a short status that **includes the output path**:

```bash
<path-to-this-skill>/scripts/handback.sh <requester-session> "done — output at <ABS_OUTPUT_PATH>"
```

The script auto-detects your own session name, verifies the requester session exists, then
sends a single line `HANDBACK from [you]: done — output at …` and submits it. The requester
receives it as an incoming message and picks up the result.

## Rules
- Only handback **after** the output file is written — the ping means "go read it".
- Keep the message one line; always include the absolute output path.
- If the script reports the requester session is gone, the requester closed/renamed — report
  that to the user rather than retrying blindly.
- Don't spam: one handback per completed dispatch (or one per Round-N append).

## Install
This skill belongs in every **worker** CLI, not just the orchestrator — the worker is the
side that runs it. Copy the folder into each CLI's skills directory (for Claude Code that's
`~/.claude/skills/handback/`; other CLIs have their own equivalent) and make sure
`scripts/handback.sh` is executable:

```bash
chmod +x handback/scripts/handback.sh
```
