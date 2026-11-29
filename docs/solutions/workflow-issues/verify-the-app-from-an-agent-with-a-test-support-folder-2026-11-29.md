---
title: Verify the app from an agent session with a test support folder and process-level checks
date: 2026-11-29
category: workflow-issues
module: build workflow
problem_type: workflow_issue
component: development_workflow
severity: medium
applies_when:
  - "An agent must check pane or session behaviour in the built app, not only in unit tests"
  - "HP's own Maestro is running on the same machine"
  - "The session has no screen recording or assistive access"
tags: [verification, maestro-support, gui, test-instance, runlocal, process-level]
---

# Verify the app from an agent session with a test support folder and process-level checks

## Context

The pane-splits feature had manual verification points for `SessionManager` and the window (start per slot, close on exit, restart of the last pane, resume per conversation). The obvious route, `./runlocal.sh` and then clicking around, does not work from an agent session on this machine:

- `screencapture` fails with `could not create image from display` (no screen recording right).
- `osascript` to System Events fails with `osascript is not allowed assistive access (-1719)`, so no keystrokes or menu clicks.
- `./runlocal.sh` ends in `open build/Maestro.app`. A second Maestro with the default support folder calls `eventLog.reset()` at launch (`AppDelegate.applicationDidFinishLaunching`), which empties the `events` file HP's running Maestro reads, and it starts the last shown project a second time.

## Guidance

1. Build without opening: `scripts/build-app.sh`.
2. Make a test support folder with a hand-written `projects.json` (and optionally `last-shown` with a project uuid) that points at scratch project folders. Use a `panes` layout that exercises what you want to check, for example two shells and two Claudes with remembered conversation ids.
3. Start the binary directly, in the background, with the test folder:

   ```
   MAESTRO_SUPPORT=<test folder> nohup build/Maestro.app/Contents/MacOS/Maestro > <log> 2>&1 &
   ```

   Running the binary instead of `open` starts a second process next to HP's app instead of activating it.
4. Check at process level:
   - `pgrep -P <app pid> -lf .` lists every pane process with its full command line, so you see `--resume <id>`, `--continue` or a fresh start per Claude pane.
   - `kill -HUP <pane child pid>` ends a pane the same way `exit` or `/exit` does and drives `processTerminated`.
   - Read `projects.json` back to see the layout and conversations change, and the `events` file to see `session` lines.
5. Stop the test app with `kill -TERM` and then HUP its remaining children; confirm with `pgrep -f "<test folder>/hooks.json"` that no test Claude is left.

What stays manual for HP: anything that needs eyes or keys (borders, dimming, buttons, shortcuts, divider drags).

## Why This Matters

Without the test folder, a verification run silently breaks the waiting status of HP's real Maestro until it restarts. Without the process-level route, an agent either skips the lifecycle checks or reports them as done from reading code only.

## When to Apply

- Any change to `SessionManager`, `LaunchSpec`, hooks or the stored layout that needs proof in the running app.
- Not needed for pure `MaestroCore` logic; `swift test` covers that.

Side effects to know: the test instance shares the app's user defaults (window frame autosave, `divider.<uuid>` keys), and a real Claude session in a scratch folder adds a conversation folder under `~/.claude/projects/` and a trust entry in `~/.claude.json`. Clean both up afterwards.

## Related

- `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`
- `docs/architecture.md`, section on `SessionStart` observations, recorded with the same scratch-folder approach in tmux.
