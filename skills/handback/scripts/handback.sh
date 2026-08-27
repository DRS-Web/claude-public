#!/usr/bin/env bash
# handback.sh — ping the requesting tmux session that this worker's task is done.
# Usage: handback.sh <requester-session> [message]
#   <requester-session>  tmux session name that dispatched the work
#   [message]            short status, e.g. "done, output at /abs/path.md"
set -euo pipefail

REQ="${1:-}"
if [ -z "$REQ" ]; then
  echo "usage: handback.sh <requester-session> [message]" >&2
  exit 2
fi
shift || true
MSG="${*:-done}"

# This worker's own session name (we are running inside a tmux pane).
SELF="$(tmux display-message -p '#S' 2>/dev/null || echo unknown)"

if ! tmux has-session -t "$REQ" 2>/dev/null; then
  echo "handback: requester session '$REQ' not found. Active sessions:" >&2
  tmux ls -F '#{session_name}' >&2 || true
  exit 1
fi

LINE="HANDBACK from [$SELF]: $MSG"

# Send the line literally, then submit with a separate Enter.
tmux send-keys -t "$REQ" -l "$LINE"
sleep 0.3
tmux send-keys -t "$REQ" Enter

echo "handback sent to '$REQ': $LINE"
