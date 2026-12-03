# Omarchy OpenCode Sessions

A compact, theme-aware Omarchy bar widget showing one status icon for every
running top-level OpenCode TUI.

## States

- **Idle**: dim outlined circle
- **Busy**: rotating accent spinner, including automatic retries and running
  background shell, subagent, or image jobs
- **Attention**: urgent exclamation circle for questions, permission requests,
  and blocking errors

Hover an icon to see its session title, or click it to focus that session. The
searchable session menu is available over IPC and sorts by the most recent
state change. Enter focuses the first filtered session; clicking a row focuses
that session directly. Child and subagent sessions are excluded.

The searchable menu remains available through
`omarchy-shell nicolasdorier.opencode-sessions toggle`. For passive keyboard
switching, install and enable `nicolasdorier.window-switcher`, then load both
controllers from Hyprland:

```lua
local plugins = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/omarchy/plugins/"
local switcher = dofile(plugins .. "nicolasdorier.window-switcher/hypr/window-switcher.lua")
switcher.setup() -- Normal Alt-Tab
local sessions = dofile(plugins .. "nicolasdorier.opencode-sessions/hypr/session-switcher.lua")
sessions.setup(switcher)
```

Hold either Super and press A to preview sessions in focus-MRU order; Shift+A
cycles backward. Releasing both Super keys commits. Setup replaces existing
Super+A / Super+Shift+A bindings; pass `backward_fallback` as a callback to
preserve the latter's normal action while the switcher is closed. The overlay shares Alt-Tab's
visuals and is keyboard- and mouse-passive: no search or Escape cancellation.
Physical `QWERTSDFZXCV` letter jumps work while open (A is reserved for cycling).
Order and letters stay frozen; closed processes disappear and new ones wait
until the next switch. From another app, switching starts at the most recent
session, even if it is the only one.

For parked floating terminals, pass the same
`{ prepare_focus = floating_terminal.prepare_focus }` to both setup calls.
Each entry remains one running, focusable TUI process, not a saved or delegated
session. Multiple processes sharing a terminal retain separate rows, but focus
can only activate their shared window, not select an internal terminal tab.

Session activation uses `_G.omarchy_focus_window(window)` when that optional
Hyprland Lua hook exists, falling back to direct window focus otherwise. The
hook can restore application-specific hidden windows before focusing them.

## Requirements

- Omarchy with the Quickshell bar plugin system
- OpenCode 2.0 or newer
- Hyprland, `jq`, and standard Linux `/proc`

## Install

```bash
omarchy plugin add https://github.com/nicolasdorier/omarchy-opencode-sessions.git --enable
~/.config/omarchy/plugins/nicolasdorier.opencode-sessions/scripts/install-opencode-hook
omarchy bar move nicolasdorier.opencode-sessions --before omarchy.agents
```

Restart every running OpenCode TUI once after installing the CLI plugin. New
sessions load it automatically. The plugin writes transient, per-process JSON records to
`$XDG_RUNTIME_DIR/omarchy-opencode-sessions/`; no session content is persisted.

## Uninstall

```bash
~/.config/omarchy/plugins/nicolasdorier.opencode-sessions/scripts/uninstall-opencode-hook
omarchy plugin remove nicolasdorier.opencode-sessions
```

## Test

```bash
./tests/run
```

See [docs/architecture.md](docs/architecture.md) for the integration design,
state transitions, runtime record format, reload behavior, and troubleshooting.

## License

MIT
