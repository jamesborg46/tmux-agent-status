# tmux-agent-status

A minimal tmux plugin that shows the status of an AI coding agent (Claude Code,
Codex, …) per window in your status bar, using simple iconography:

| Icon | State       | Meaning                                              |
|------|-------------|-----------------------------------------------------|
| `~`  | `working`   | the agent is processing your request (yellow)       |
| `✓`  | `done`      | finished / ready, waiting for your next prompt (green) |
| `!`  | `attention` | blocked on **you** — permission prompt or idle (red) |
|      | `idle`      | no agent here (indicator cleared)                    |

It also auto-names each window `repo/branch`, which your agent can refine to a
short task name.

The plugin is **agent-agnostic**: agents only report a *state keyword*; all
iconography lives in one script. Wiring up another agent is just pointing its
hooks at the same command.

## How it works

The agent's lifecycle hooks call `bin/agent-status <state>`, which writes the
state into a per-window tmux user option (`@agent_status`). The status bar reads
that option natively — so there is **no state file and no script runs on every
status refresh**. tmux stores the state; the hook writes it; the bar reads it.

```
agent event ──▶ hook runs `agent-status <state>` ──▶ tmux set -w @agent_status …
                                                              │
                                  window-status-format reads #{@agent_status}
```

## Install

### With TPM (recommended)

Add to `~/.tmux.conf`, **after any theme plugins** (e.g. Dracula) so the
indicator appends to the theme's window format instead of being overwritten:

```tmux
set -g @plugin 'dracula/tmux'            # your theme (if any) first
set -g @plugin 'jamesborg46/tmux-agent-status'
```

Then press `prefix + I` to install. TPM clones it to
`~/.tmux/plugins/tmux-agent-status/`.

### Without TPM

Clone it anywhere and load its `.tmux` file at the **end** of `~/.tmux.conf`
(after your theme):

```tmux
run-shell '~/path/to/tmux-agent-status/agent-status.tmux'
```

The indicator is appended non-destructively and idempotently, so it is safe to
reload your config.

## Hook setup

The plugin renders state; your **agent** must report it via hooks. Point the
hooks at this plugin's `bin/` directory. With a default TPM install that is:

```
~/.tmux/plugins/tmux-agent-status/bin/agent-status
~/.tmux/plugins/tmux-agent-status/bin/agent-window-name
```

> **Tip:** the easiest way to set this up correctly is to open your agent in a
> terminal and ask it to do it for you, e.g.:
> *"Read `~/.tmux/plugins/tmux-agent-status/README.md` and add the hooks to my
> config, using the correct absolute path to this plugin's `bin/` directory."*
> Adjust the path if you installed the plugin somewhere else.

### Claude Code

Add to `~/.claude/settings.json` under `"hooks"` (merge with any existing
hooks rather than replacing them):

```json
{
  "hooks": {
    "SessionStart": [
      { "hooks": [
        { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-window-name" },
        { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status done" }
      ] }
    ],
    "UserPromptSubmit": [
      { "hooks": [ { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status working" } ] }
    ],
    "Stop": [
      { "hooks": [ { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status done" } ] }
    ],
    "Notification": [
      { "hooks": [ { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status attention" } ] }
    ],
    "SessionEnd": [
      { "hooks": [ { "type": "command", "command": "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status idle" } ] }
    ]
  }
}
```

| Event              | State       |
|--------------------|-------------|
| `SessionStart`     | `done` (+ sets default window name) |
| `UserPromptSubmit` | `working`   |
| `Stop`             | `done`      |
| `Notification`     | `attention` |
| `SessionEnd`       | `idle`      |

> Note: Claude's `Stop` does not fire when you interrupt with `Esc`, so a window
> may stay on `~` after an interrupt until your next prompt resets it.

### Codex (or any other agent)

Point the equivalent lifecycle hooks at the same commands. Map the agent's
events onto `working` / `done` / `attention` / `idle`:

```toml
# ~/.codex/config.toml (illustrative — use your agent's actual hook syntax)
[hooks]
on_turn_start = "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status working"
on_turn_end   = "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status done"
on_waiting    = "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status attention"
on_exit       = "$HOME/.tmux/plugins/tmux-agent-status/bin/agent-status idle"
```

No changes to the tmux side are needed — the plugin doesn't care which agent
reports the state.

## Window naming

`bin/agent-window-name` (run from `SessionStart`) seeds each window with a
`repo/branch` name (or the directory basename outside a repo). To have the agent
refine that into a short task name, add a rule to its instructions, e.g. in
`~/.claude/CLAUDE.md`:

> When running inside tmux (the `$TMUX` env var is set), once the task is clear,
> run `tmux rename-window '<slug>'` with a short kebab-case task name
> (≤15 chars, e.g. `fix-auth`). Do this once, early.

## Customising icons

All icons and colours live in one place — `bin/agent-status`. Edit the `case`
statement there to change symbols, colours, or add new states.

## Requirements

- tmux 3.0+ (uses user options and the `#{?...}` format conditional)
- A POSIX `/bin/sh`
