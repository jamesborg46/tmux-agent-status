# agent-status — design

A minimal tmux indicator for AI coding-agent status, plus automatic window
naming. Designed to be agent-agnostic so Codex (or any other agent) can be
wired in later without touching the tmux side.

## Key idea

The agent's hook writes state **directly into a tmux per-window user option**
(`@agent_status`), and tmux renders it natively in `window-status-format`.

```
agent event ──▶ hook runs `agent-status <state>` ──▶ tmux set -w @agent_status …
                                                              │
                                  window-status-format reads #{@agent_status}
```

No state files, no keying problem, and **no script runs on every status
refresh** — tmux stores the state, the hook writes it, the bar reads a variable.

## States

| State       | Icon | Colour | Fired by (Claude event) |
|-------------|------|--------|--------------------------|
| `working`   | `~`  | yellow | `UserPromptSubmit`       |
| `done`      | `✓`  | green  | `Stop`, `SessionStart`   |
| `attention` | `!`  | red    | `Notification`           |
| `idle`      | —    | clear  | `SessionEnd`             |

`Stop` = finished a turn, nothing needed. `Notification` = blocked on you
(permission prompt / idle input). `SessionEnd` = no agent here anymore.

## Components

1. `bin/agent-status <state>` — maps state → icon/colour, sets the window
   options. Single source of truth for iconography. No-ops outside tmux.
2. `bin/agent-window-name` — sets a default window name `repo/branch` at
   session start.
3. `agent-status.tmux` — appends the indicator to the existing
   `window-status-format` (preserves the theme). Idempotent. Loaded via TPM
   (`set -g @plugin 'jamesborg46/tmux-agent-status'`) declared **after** the
   theme plugin, or via `run-shell` for a non-TPM install. See README.md.
4. Claude hooks in `~/.claude/settings.json` — call `agent-status` on each
   lifecycle event and set the default name at `SessionStart`.
5. A rule in `~/.claude/CLAUDE.md` — Claude refines the window name to a short
   task slug once the task is clear (the "hybrid" naming approach).

## Extending to another agent (e.g. Codex)

- Point its equivalent hooks at `bin/agent-status working|done|attention|idle`.
- Add the same "rename the tmux window" instruction to its config.
- No changes to the tmux side.
