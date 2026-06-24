#!/bin/sh
# agent-status.tmux — wire the per-window agent indicator into the status bar.
#
# Non-destructive: appends our indicator segment to whatever window-status
# format is already set (e.g. by the Dracula theme), so it must be loaded
# *after* the theme/plugins. Idempotent — safe to re-source.

# Render the icon (coloured by state) only when @agent_status is set.
seg='#{?@agent_status, #[fg=#{@agent_status_fg}]#{@agent_status}#[default],}'

for opt in window-status-format window-status-current-format; do
  cur=$(tmux show-option -gv "$opt" 2>/dev/null)
  case "$cur" in
    *'@agent_status'*) : ;;                       # already wired in — skip
    *) tmux set-option -g "$opt" "$cur$seg" ;;
  esac
done
