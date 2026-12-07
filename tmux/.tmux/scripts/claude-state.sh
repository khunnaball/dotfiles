#!/usr/bin/env bash
# Called by Claude Code hooks (see ~/.claude/settings.json) to tag the tmux pane
# running Claude with its state; the window flag in the status bar (@claude_flag) aggregates panes.
#   running  - UserPromptSubmit: Claude is working
#   waiting  - Notification (permission prompt / question): needs you
#   done     - Stop: finished its turn
# On waiting/done it also flashes a tmux message and, if you're not looking at
# that pane (or the terminal isn't the frontmost app), a macOS notification.
state="${1:-}"
cat >/dev/null 2>&1 # drain hook JSON on stdin
[ -n "${TMUX_PANE:-}" ] || exit 0

tmux set -p -t "$TMUX_PANE" @claude_state "$state" 2>/dev/null || exit 0

case "$state" in
  done)    msg="finished" ;;
  waiting) msg="needs your input" ;;
  *)       exit 0 ;;
esac

where=$(tmux display -p -t "$TMUX_PANE" '#S:#I.#P #W')
visible=$(tmux display -p -t "$TMUX_PANE" '#{&&:#{session_attached},#{&&:#{window_active},#{pane_active}}}')
term_front=0
lsappinfo info -only name "$(lsappinfo front)" 2>/dev/null | grep -qE 'Ghostty|iTerm|Terminal|WezTerm' && term_front=1

if [ "$visible" != 1 ]; then
  tmux display-message -d 4000 "Claude $msg in $where"
fi

if [ "$visible" != 1 ] || [ "$term_front" != 1 ]; then
  sound="Glass"; [ "$state" = waiting ] && sound="Ping"
  osascript -e "display notification \"$msg in $where\" with title \"Claude Code\" sound name \"$sound\"" >/dev/null 2>&1 &
fi
exit 0
