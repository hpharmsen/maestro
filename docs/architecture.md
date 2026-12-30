# Architecture

Maestro is a native Mac app that shows every Claude Code project as a tile: its icon with the name below it. The app finds the icons itself; a project without one shows its initials on its colour. A tile shows whether Claude is busy or waits for HP, and a click or shortcut opens the project with shells on the left and Claude on the right, each column split in up to three panes. Below the tiles bar a strip shows the links, the git state, the workflow step and an AI summary of the selected project. A fixed tile on the left shows the open Janitor issues; a click on one opens its project with `/janitor <nr> ` ready on the prompt and the issue itself in a pane between the two columns.

## Two targets

The project is a Swift package (`Package.swift`, swift-tools 6.2, Swift 6 language mode, macOS 14+). There is no Xcode project.

| Target | Role | Tests |
|---|---|---|
| `MaestroCore` | All logic without UI | `swift test`, Swift Testing |
| `Maestro` | The AppKit and SwiftUI app, on top of SwiftTerm `1.99.3` and FlyingFox `0.27.1` (both exact pins) | Checked by hand in the built app |
| `Support/Web` | The phone web app (HTML, CSS, JS, no build step) | `uv run --with pytest --with playwright pytest Tests/Web`: Chrome on phone size against a stubbed API |

`scripts/build-app.sh` builds the release binary, puts it with `Support/Info.plist`, `Support/Fonts/` and `Support/Web/` in `build/Maestro.app` and signs it with the self-signed identity `HP` from the login keychain, so the designated requirement is the bundle id plus that certificate and macOS keeps the folder permissions across builds. On a Mac without that identity it signs ad hoc; the requirement is then the hash of the binary, and every build asks for the permissions again. `./runlocal.sh` builds and opens the app. `./publish.sh` bumps the version in `Support/Info.plist` (patch by default, or `minor`, `major` or an explicit `X.Y.Z` as argument), builds and copies the app to `/Applications/Maestro.app`, which is what the Dock icon starts, moves `build/Maestro.app` to the Trash so the installed app is the only binary, and commits the bump as `publish X.Y.Z` with a tag of the same name, pushing both to `origin`.

The icon is drawn by `scripts/make-icon.swift`; `Support/AppIcon.icns` is its output in all icon sizes, and with the web folder as second argument it also writes the two icons of the web app, `Support/Web/icon-180.png` and `icon-512.png`.

### MaestroCore

| File | What it holds |
|---|---|
| `Project.swift` | Shared types: `Project` with its initials and optional pane layout, `ProjectStatus`, `IconState`, `PaneID`, `PaneKind`, `AttentionState`, and the start frame of the window |
| `ProjectStore.swift` | The project list, the alphabetical bar order, status per project, selection, and storage |
| `ColorPalette.swift` | 16 fixed pastel tile colours and the choice of the next free one |
| `IconFinder.swift` | The candidate icon files in a project folder, best first |
| `DomainGuesser.swift` | The domains that are literally in a project: folder name, `CNAME`, `package.json`, `pyproject.toml`, `ALLOWED_HOSTS` |
| `FaviconLocator.swift` | The candidate favicon URLs of a web page, best first |
| `IconImage.swift` | Decodes an image, tells whether it is too wide, and makes the square PNG of 128 pixels |
| `IconResolver.swift` | One search round for a project, and the icon files in `icons/` |
| `WezTermImporter.swift` | Parser for the `projects` and `simple_projects` tables in `~/.wezterm.lua` |
| `HookSettings.swift` | Generates the Claude Code settings file with the hooks |
| `HookEventLog.swift` | Reads new lines from the events file as `HookLine`: a pane state or the conversation a pane reports |
| `Attention.swift` | `AttentionTracker`: state per pane, aggregate per project, the pane of a project that waits longest, next waiting project |
| `LaunchSpec.swift` | Program, arguments, environment and folder for a shell or Claude pane; the three ways a Claude starts |
| `PaneLayout.swift` | The panes of a project: per column 1 to 3 slots with a share of the height and, for Claude, the remembered conversation; add, close, equalize and the neighbour in a direction |
| `FuzzyMatcher.swift` | Scoring for the Cmd+P finder |
| `Subprocess.swift` | Starts a program and returns its output without blocking a thread; the injected `ProcessRunner` type |
| `GitState.swift` | Branch, changed files, unpushed commits and `HEAD` of a folder, the dot a tile shows for it (`GitDot`), and the web page of a remote |
| `LocalhostGuesser.swift` | The local address of a project, from the port in its `runlocal.sh` |
| `ProjectLinks.swift` | The live, localhost and git link: HP's own link per kind, else the one the app finds |
| `WorkflowStep.swift` | The step in the hp workflow, from `docs/` and the worktrees |
| `TranscriptReader.swift` | The last turns of the last Claude conversation of a project, or of the conversations of given sessions; the chat of one session as `ChatMessage` (sender `user` or `claude`, text, time in ISO 8601); a slash command with arguments is shown as `/name arguments`, the tag lines around text HP pasted are left out, and `ChatCache`, the actor that keeps it per file with size and modification time |
| `ProjectSummary.swift` | The summary file of a project and its fingerprint (per conversation its file and last message, and `HEAD`) |
| `SummaryWriter.swift` | Decides whether a summary is needed, has `claude` write it and stores it; `LockedClaude`, the locked-down `claude` call |
| `SummaryQueue.swift` | The projects that wait for a summary, one at a time |
| `ProjectInfoStore.swift` | The memory of the strip and the tiles: the data per project, open or closed, the round that fetches the git state of every project in the bar, the moments for a summary, and the Janitor issue and message of a project |
| `JanitorIssue.swift` | One issue as `janitor list --json` prints it, its short description, the three groups of the list in their order (Fouten, Security, and issues with status `waiting-external`), whether the tile gets its colour, and when it last changed as the Mac and the phone show it |
| `JanitorClient.swift` | Finds the `janitor` CLI, reads the list, reads one issue as JSON or as HTML and closes an issue; `JanitorError`, `JanitorIssueDetail` and `JanitorCloseResult` |
| `JanitorSummary.swift` | The summary of one issue: which issues need one, the input for the model, reading its answer, and the file `janitor-summaries.json` |
| `IssueRouting.swift` | From an issue to its project or folder (`route`), the command it puts ready, and the keys that empty the prompt before it (`clearPrompt`) |
| `CommandBar.swift` | The command bar: from its text to buttons, the file `commands.txt`, and the Claude pane a button works on |
| `ChoiceScreen.swift` | Reads a choice dialog from the screen rows of a Claude pane (question, options, the key of the free-text field, the trust dialog, check boxes and their ticks), its fingerprint, and `decide`: what a phone action (text, a command, a pick, `next` after check boxes, one key of the screen view, or only Enter for an empty text) does on the pane now; `PhoneKey` in `PhoneAPI.swift` holds the bytes per key |
| `PhoneAPI.swift` | The JSON of the phone API: `PhonePaneRef`, the home page in its layers, `PhoneProject` with the `issue` whose pane the Mac shows, `PhoneIssue` with its `security` and `waiting` flags, the pane view with chat, screen text or choice, the bodies of the actions, and `PhoneIssuePage`: the mail of an issue as a page for the phone, with `<base target="_blank">` put in |
| `PhoneRequestGuard.swift` | The gatekeeper of the phone server: host, origin, Tailscale login, body size and media type (20 MB and `application/octet-stream` for an upload, 2 MB JSON for saving a file, else 64 KB and JSON); HP's login from `tailscale status --json` |
| `ProjectFiles.swift` | The files of a project folder as the phone may see them: the path resolved with its symlinks and kept inside the folder, no part starting with a dot and nothing git ignores (`git check-ignore -z --stdin`, closed on a git failure); the list (folders first), the kind of a file (`dir markdown text pdf image other large`), reading with a SHA-256 version, and saving that refuses a changed file unless forced and puts CRLF back |
| `PdfPages.swift` | The page count of a PDF and one page as a PNG of 1200 pixels wide, with CoreGraphics and ImageIO |
| `ChatPaths.swift` | The paths in Claude's messages (inline code and words with a `/` or an extension, a `:line` dropped) that point to a visible file of the project, as `ChatLink` |
| `PhoneUpload.swift` | A file from the phone: its name with a date prefix and only safe characters, writing it in `uploads/` and pruning files older than 7 days |
| `WebPush.swift` | Web push with CryptoKit: the VAPID key pair in `vapid.key`, the JWT, the aes128gcm encryption, sending with retries, the `Topic` of a pane; `PushSubscriptions`, the file `push-subscriptions.json` |
| `PushThrottle.swift` | At most one notification per pane per minute, none for the pane the phone asked for in the last 10 seconds, and none while HP works on the Mac |

### Maestro

| File | What it holds |
|---|---|
| `main.swift`, `AppDelegate.swift` | Start-up: store, first-start import, hook settings, events watcher, sound and notification, the summary round, the phone server and keeping the Mac awake |
| `MainWindowController.swift` | The window, the strip, the outer split with a split per column and the issue pane between them, the Janitor page, every user action including opening and closing an issue, a click on a button of the command bar and 'Afsluiten', the focus and the marks, the loop that keeps the selected project fresh and the round over the bar |
| `PaneContainerView.swift` | Holds one terminal pane and draws its marks: focus border, dim layer, waiting border and the + and x buttons |
| `IssuePaneView.swift` | One Janitor issue as its mail: a bar with the number, the project and a close button, and a web view without JavaScript whose links open in the default browser |
| `ProjectStripView.swift` | SwiftUI strip with the links, git state, workflow step and summary of the selected project, and the button that closes its Janitor issue |
| `TilesBarView.swift` | SwiftUI tiles bar with the Janitor tile, the git dot per tile, context menu, inactive dropdown and + |
| `CommandBarView.swift` | `CommandBarState`, the text of the command bar; the SwiftUI bar with its buttons and the edit button; `ClaudeColumnView`, the Claude column with the bar below it |
| `JanitorPageView.swift` | `JanitorState`, what the Janitor page shows, whether it is in view and the background round for the list and the summaries, and the SwiftUI page with the groups of issues |
| `IconStore.swift` | The loaded icon per project, the search rounds, and the icon actions of the context menu |
| `SessionManager.swift` | Starts the panes of running projects per slot of the layout, adds, closes, stops and restarts them, remembers the conversation of every Claude pane, and sends text to a pane that takes input |
| `TerminalPaneView.swift`, `TerminalTheme.swift` | A SwiftTerm view per pane with the bundled fonts; the shell column has the dark WezTerm colours, the Claude column a light palette |
| `QuickOpenPanel.swift` | The Cmd+P finder as a sheet |
| `MainMenu.swift` | All shortcuts as menu items |
| `PhoneServer.swift` | The HTTP server of the phone on 127.0.0.1 (FlyingFox): the gatekeeper, the routes, the web files and icons from a fixed list, the chat read off the main actor, and the JSON of every answer |
| `PhoneBridge.swift` | Answers the phone from the state of the app and does its actions on the main actor: home page, pane, send, choose, start, stop, close, deactivate, rename, open an issue, the mail of the issue a project shows, the push key and subscription, and the notification when a Claude starts waiting |

## From hook to tile

```mermaid
flowchart LR
    Claude[claude in a pane] -- hook appends a line --> File[(events file)]
    File -- DispatchSource --> Log[HookEventLog] --> Tracker[AttentionTracker] --> Bar[TilesBarView]
    Tracker -- busy to waiting --> Sound[system sound]
    Tracker --> Marks[PaneContainerView borders]
    Log -- conversation --> Sessions[SessionManager] --> Store[(projects.json: panes)]
```

1. `SessionManager` starts Claude through `zsh -lic` with the command in `LaunchSpec.claudeCommand`. The environment carries `MAESTRO_PANE` (a new id for every start), `MAESTRO_EVENTS` and `MAESTRO_SETTINGS`.
2. Claude reads the hooks from `--settings "$MAESTRO_SETTINGS"`. These are merged with the hooks in `~/.claude/settings.json`, which stays untouched.
3. Every state hook is `echo "$MAESTRO_PANE <state>" >> "$MAESTRO_EVENTS"`. The `SessionStart` hook writes `$MAESTRO_PANE session <session-id>`, with the `session_id` it reads with `sed` from the JSON on standard input; without one it writes nothing. After `/background` the daemon of Claude Code starts the real job (`CLAUDE_CODE_SESSION_KIND=bg` with `CLAUDE_JOB_DIR` set) and a spare for the next job (`bg` without `CLAUDE_JOB_DIR`). Both inherit the pane and the hooks, and the spare starts last with a conversation that never gets a file, so the hook stays silent for a `bg` process without `CLAUDE_JOB_DIR`. Every pane starts with `CLAUDE_CODE_DISABLE_AGENT_VIEW=1`: otherwise an arrow left on an empty prompt opens the agents view and moves the session to the daemon, out of the pane, where a restart of Maestro can no longer resume it.
4. `AppDelegate` watches the events file with a `DispatchSource` on the main queue. A state line goes to `AttentionTracker`, a session line to `SessionManager`, which stores the conversation in the slot of that pane and runs the work that waited for that pane. After every round the window redraws the marks of the visible panes.
5. The tracker is `@Observable`; the tiles bar redraws by itself. A pane that goes from busy to waiting plays the Glass sound.

A line with a pane id the tracker does not know is ignored. That covers late hooks of a stopped session.

### States

A registered pane starts idle. `busy` counts from any state. `waiting` counts only from busy. When HP leaves a project, its waiting panes become idle. A project shows waiting if one pane waits, otherwise busy if one is busy, otherwise idle.

### Hooks, as observed with Claude Code 2.1.319

| Hook | Matcher | State |
|---|---|---|
| `UserPromptSubmit` | none | busy |
| `PostToolUse` | none | busy |
| `Stop` | none | waiting |
| `PreToolUse` | `AskUserQuestion` | waiting |
| `PermissionRequest` | none | waiting |
| `Notification` | `idle_prompt\|agent_needs_input\|elicitation_dialog\|permission_prompt` | waiting |
| `SessionStart` | none | none; reports the conversation of the pane |

What the check in a real interactive session showed:

- A plain prompt gives `UserPromptSubmit` and then `Stop`. `idle_prompt` follows 60 seconds after a `Stop`, never in a session that has had no prompt yet.
- `AskUserQuestion` gives `PreToolUse` and `PermissionRequest` at once, also with `--dangerously-skip-permissions`. Answering gives `PostToolUse`, which puts the pane back on busy.
- Plan approval (`ExitPlanMode`) gives `PermissionRequest` at once; the `permission_prompt` notification only comes 6 seconds later. That is why `PermissionRequest` is in the table.
- A background task that wakes Claude gives a new `UserPromptSubmit` and later a `Stop`.
- Tool calls of a background subagent also give `PostToolUse`, so the tile shows busy while the subagent works after the main turn ended.
- `/cost` and `/help` fire nothing. A prompt-type slash command fires `UserPromptSubmit`.
- `agent_needs_input` and `elicitation_dialog` are documented but were not observed.

Known gaps:

- **Escape during a turn fires no hook at all**, not even `idle_prompt` later. The tile stays busy until the next prompt in that pane.
- `/compact` fires `PreCompact` and `PostCompact` but none of the hooks above, so the tile does not show busy while compacting.
- The trust dialog of a folder Claude has not seen before fires no hooks.
- **Work that Claude detaches from its session is invisible.** A script that starts a process with `nohup ... &` and returns (the research runner of the family tree project, which runs its own `claude -p` sessions for an hour) ends the turn: `Stop` fires with no `background_tasks`, and the tile shows waiting while the work runs on. That is correct for the Claude in the pane, and the hooks have no way to see the detached process. Left as is on 2026-12-09. If it bites, the light route is that the detached process reports itself: it inherits `MAESTRO_PANE` and `MAESTRO_EVENTS` from the pane, so it can append `<pane-id> busy` every 30 seconds and `<pane-id> waiting` at the end, which plays the sound and sends the push with no change in Maestro. A marker file in the project folder would instead give Maestro a second source of truth next to the hooks, a poll delay and a synthetic waiting transition of its own, so that route is not planned.

### The conversation of a pane, as observed with Claude Code 2.1.319

`SessionStart` gives the id of the conversation that runs in the pane. In a real interactive session:

- A fresh start gives a session line with a new id A.
- `/clear` gives a session line with a new id B. B gets its `.jsonl` file right away, without any turn of HP or Claude.
- `--resume A` gives a session line with A: resuming keeps the id.
- `--continue` gives a session line with A: the newest conversation with messages. The empty B of the `/clear` is skipped.

So after a `/clear` without any message the remembered conversation is the empty B, and a restart resumes B, which is the same as a fresh start.

### When a pane takes input, as observed with Claude Code 2.1.319

The session line of a pane is the sign that Claude takes input there. `SessionManager.whenReady` runs work with the conversation of the pane at that line, once, or at once when the line was already seen; `prefill` puts text on the prompt without Enter and gives the pane the focus. A pane that stops forgets its conversation and the work that waited. In the built app, with a test support folder:

- In a folder Claude trusts (a trusted parent folder counts), `--continue` without a conversation fell back to a fresh start and the session line came 2.0 seconds after the start of the pane. The screen then still showed only `No conversation found to continue`; text sent at that moment was on the prompt once the interface was drawn, not submitted: no `UserPromptSubmit` followed.
- In a folder Claude has never seen, the trust dialog came up and no session line appeared while it was open, 16 seconds in one run and 30 in another. The session line came 0.7 seconds after the dialog was confirmed, and text sent at that line was on the prompt in the same way. So work that waits for the session line never types into the trust dialog.
- The trust dialog opens with `No, exit` selected, so a bare Enter there ends Claude.
- A `/clear` in that pane gave a second session line with a new id. `SessionManager` then knows the new conversation, and nothing was typed again.
- Enter after a paste: `/clear` as a bracketed paste with `\r` in the same turn of the run loop stayed on the prompt with the command menu open, three times out of three. With the `\r` 20, 50, 100 or 200 milliseconds later it was sent every time, seen as a new session line. `TerminalPaneView.submit` waits 100 milliseconds.
- A `/clear` sent while Claude ran a tool took effect at once: the new session line came within a second.
- While Claude shows a question with choices (`AskUserQuestion`), a paste lands in the option 'Type something' and an Enter after it answers the question with the pasted text. No preselected option is confirmed. The tracker cannot tell this state from a prompt that waits.
- Ctrl+U (`\u{15}`) deletes the text before the cursor on its screen row; on an empty row it deletes the line break before it. With `alpha one` and `beta two` on two lines and the cursor at the end, one Ctrl+U left `alpha one` and an empty second line, two left `alpha one`, three emptied the prompt and a fourth did nothing. `/janitor 00011` with its empty line took two. Four in one write emptied both, and four on an empty prompt changed nothing and sent nothing. A long line that wraps counts per screen row: of a full row followed by `one`, `two` and `three`, four Ctrl+U left the full row and `one`. After a Ctrl+U Claude shows the hint `Ctrl+Y to paste deleted text` above the prompt.

### Choices on screen, as observed with Claude Code 2.1.319

Recorded in the built app with a test support folder, a scratch folder and a temporary debug hook that read the pane with `terminalContentSnapshot(region: .history(maximumScrollbackRows: -1))` and sent keys with `send(txt:)`. The Claude pane was 122 columns by 42 rows. Each pick is confirmed by the events file: a pick of an `AskUserQuestion` or a plan approval gives a `busy` line (`PostToolUse`), the trust dialog gives the `session` line. Below, the screen text is copied as it stood, with blank rows left out, trailing spaces trimmed and the folder name made up.

Claude Code draws its whole interface on the alternate screen (`isAlternateBuffer` true), with mouse reporting on (`mouseMode` `anyEvent`), bracketed paste on, kitty keyboard flags 5 and application cursor mode off, so arrow keys are `ESC [ A` and `ESC [ B`. The trust dialog comes before that, on the normal screen, also with application cursor mode off.

**Trust dialog.** The options carry no numbers and a digit does nothing: `2` left `No, exit` selected. Arrow down and then Enter picked `Yes, I trust this folder`; the screen first showed `No conversation found to continue` from `--continue`, and the session line of the fallback start followed within 8 seconds.

```
 Accessing workspace:

 /private/tmp/demo-garden

 Quick safety check: Is this a project you created or one you trust? (Like your own code, a well-known open source
 project, or work from your team). If not, take a moment to review what's in this folder first.

 Claude Code'll be able to read, edit, and execute files here.

 Security guide

 ❯ No, exit
   Yes, I trust this folder

 Enter to confirm · Esc to cancel
```

**AskUserQuestion with three options.** It opens on option 1. Claude adds `Type something.` and, below a line, `Chat about this`. The question sits below the prompt that asked for it, so its rows move with the length of the conversation above it; in this run they were rows 9 to 23 of 42.

```
 ☐ Hekkleur

Welke kleur moet het tuinhek krijgen?

❯ 1. Red
     Het tuinhek wordt rood.
  2. Green
     Het tuinhek wordt groen.
  3. Blue
     Het tuinhek wordt blauw.
  4. Type something.
──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
  5. Chat about this

Enter to select · ↑/↓ to navigate · Esc to cancel
```

- A digit picks at once, without Enter: `2` answered `Green`, followed by a `busy` line and `· Welke kleur moet het tuinhek krijgen? → Green` on screen.
- Arrows plus Enter work too: two times arrow down moved `❯` to `3. Daisy` in a second question, without any event; the Enter gave the `busy` line and `→ Daisy`.
- The `tool_use` of the `AskUserQuestion`, with the question, header, `multiSelect` and every option label and description, was in the `.jsonl` while the question was still open.

**The free-text field.** The digit of `Type something.` (here `4`) moves `❯` there without answering, and the footer gains `ctrl+g to edit in Vim`. A paste then replaces the label: the row read `❯ 4. A small apple tree`. Enter answered with that text: `busy`, then `→ A small apple tree`. A paste plus Enter 100 ms later with option 1 selected did the same without the digit: `→ Something with a backrest`, and `Wooden` was not picked. So for an `AskUserQuestion` both routes reach the free-text field; the digit first is the one that does not depend on where the paste lands.

**Multi-select, several questions and 'Other'.** Two questions in one call show tabs on top and a `Submit` tab:

```
←  ☐ Groenten  ☐ Pad  ✔ Submit  →

Welke groenten moeten er gezaaid worden?

❯ 1. [ ] Carrot
         Wortels zaaien.
  2. [ ] Leek
         Prei zaaien.
  3. [ ] Kale
         Boerenkool zaaien.
  4. [ ] Type something
     Next
──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
  5. Chat about this

Enter to select · Tab/Arrow keys to navigate · Esc to cancel
```

- In a multi-select question a digit toggles a box and does not move `❯`: `1` and `3` gave `[✔] Carrot` and `[✔] Kale`, and the tab became `☒ Groenten`. Nothing was sent to Claude, no event.
- Tab went to the next question. An option that Claude labels `Other` is an ordinary option (`3. Other` with its own description); `4. Type something.` still follows it.
- A digit on the last single-select question picked it and opened the review, still without an event:

```
←  ☒ Groenten  ☒ Pad  ✔ Submit  →

Review your answers

 ● Welke groenten moeten er gezaaid worden?
   → Carrot, Kale
 ● Van welk materiaal moet het tuinpad worden?
   → Brick

Ready to submit your answers?

❯ 1. Submit answers
  2. Cancel
```

- `1` there submitted both answers in one go: one `busy` line.

**Tab ends a multi-select question.** Recorded in tmux at 122 by 42. A single multi-select question also has a tab bar, `←  ☐ Groenten  ✔ Submit  →`, and the row below `Type something` reads `Submit` instead of `Next`; so does the row of a multi-select question that is the last of several:

```
←  ☒ Pad  ☐ Bijsturen  ✔ Submit  →

Wat moet er nog bij?

❯ 1. [ ] Bench
         Bankje
  2. [ ] Pond
         Vijver
  3. [ ] Lamp
         Tuinlamp
  4. [ ] Type something
     Submit
```

- Tab with `❯` on an option went to the review, both for the single question and for the last of two. With `❯` on the `Submit` row, Enter did the same. Tab on an earlier question went to the next one (above).
- After Tab without any box ticked, the review showed `⚠ You have not answered all questions` and no `●` row for that question, so it has fewer answers than tabs.
- The free-text field works differently: its digit only ticks its box and leaves `❯` where it is. A paste then moves `❯` there and replaces the label (`❯ 4. [✔] Spinach`), and Enter toggles that box instead of answering. With `❯` on that field Tab moved `❯` to the `Submit` row, and Enter there gave the review with `→ Carrot, Spinach`.

**Three single-select questions.** Recorded in a tmux pane of the same 122 by 42, with `capture-pane -e` for the colours, and with the `.jsonl` as proof of the answer. The dialog opens on the first tab, below the prompt that asked for it:

```
←  ☐ Groenten  ☐ Pad  ☐ Hek  ✔ Submit  →

Welke groente wil je zaaien?

❯ 1. Carrot
     Wortel: makkelijk te zaaien, oogst na zo'n 10 tot 12 weken.
  2. Leek
     Prei: winterhard, lange teelt, oogst tot diep in de winter.
  3. Kale
     Boerenkool: sterk en koudebestendig, wordt lekkerder na vorst.
  4. Type something.
──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
  5. Chat about this

Enter to select · Tab/Arrow keys to navigate · Esc to cancel
```

- **The active tab shows only in colour**: ` ☐ Groenten ` has background 153 and foreground 16, the other tabs have none. As text the bar is the same on every tab; after `←` from `Hek` back to `Pad` it read `←  ☒ Groenten  ☒ Pad  ☐ Hek  ✔ Submit  →`, exactly as on `Hek`. Maestro reads text only and takes the first `☐` as the tab on screen, which holds as long as the dialog only goes forward.
- A tab that was answered and is shown again marks its answer: `2. Gravel ✔`.
- `4`, the paste `Snijbiet` and Enter 300 ms later answered the first tab with that text and moved to the next: `☒ Groenten`, `Pad` active. So the free-text field works in a tab as in a single question.
- A digit in a tab that is not the last picks and moves on: `2` in `Pad` gave `☒ Pad` and the question of `Hek`. No event, as before.
- The review has no footer; the screen ends at `2. Cancel`, and `✔ Submit` is the active tab. The answer typed as text shows as is:

```
←  ☒ Groenten  ☒ Pad  ☒ Hek  ✔ Submit  →

Review your answers

 ● Welke groente wil je zaaien?
   → Snijbiet
 ● Van welk materiaal moet het tuinpad worden?
   → Gravel
 ● Welke kleur moet het hek krijgen?
   → Red

Ready to submit your answers?

❯ 1. Submit answers
  2. Cancel
```

- `1` there gave one `tool_result` in the `.jsonl` with all three answers, `"Welke groente wil je zaaien?":"Snijbiet"` among them, so one `PostToolUse` and one `busy` line.

**Plan approval.** Plan mode was reached with Shift+Tab (`ESC [ Z`), which cycles through bypass, auto, manual, accept edits and plan mode on the bottom row. The approval fills the screen; the plan sits in a box of its own between the two dotted lines, and a long plan scrolls inside that box (a `↓` at the right edge of its last row) while the question stays on screen. A plan of 60 bullets did not push the question off the 42 rows. The `ExitPlanMode` call was not in the `.jsonl` while the approval was open; the plan text is in `~/.claude/plans/<name>.md`, named on the bottom row.

```
   Ready to code?

   Here is Claude's plan:
  ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌
   Plan: NOTES.md toevoegen
   ...
  ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌

  ──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
   Claude has written up a plan and is ready to execute. Would you like to proceed?

   ❯ 1. Yes, and switch to BYPASS PERMISSIONS (no further prompts) for this session
     2. Yes, manually approve edits
     3. Tell Claude what to change
        shift+tab to approve with this feedback

   ctrl+g to edit in Vim · ~/.claude/plans/demo-plan.md
```

- **A paste plus Enter approves the plan.** With option 1 selected the paste `Use two lines instead` showed nowhere on screen, and the Enter picked option 1: three `busy` lines, `NOTES.md` was written, and the session switched to bypass permissions. Text from the phone must never reach an open approval this way.
- A digit picks at once: `2` approved (`busy`, the file was written, the bottom row then read `⏸ manual mode on`).
- The route to the free-text field is `3`: `❯` moves to `3. Tell Claude what to change` without an event. A paste then replaces that label (`❯ 3. Only list 5 plants`), and Enter sends it as feedback: one `busy` line, then Claude wrote a new plan and a new approval opened with `waiting`.

**Permission prompt for one tool.** Recorded in tmux at 122 by 42 with `--permission-mode default`. Below a separator stands what Claude wants to do, in parts divided by rows of `╌`, then a question that starts with `Do you want to`, the options and a footer. There is no free-text field. Entering a worktree outside `.claude/worktrees/` (the reason is shortened here with `...`):

```
──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
 Tool use
 │ Creates an isolated worktree (via git or configured hooks) and switches the session into it
╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌
 │ Entering worktree(/private/tmp/demo-garden/.worktrees/demo)
╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌
 │ permission-root relocation to "/private/tmp/demo-garden/.worktrees/demo" ... outside .claude/worktrees/

 Do you want to proceed?
 ❯ 1. Yes
   2. No

 Esc to cancel · Tab to amend
```

- A digit picks at once: `2` closed the prompt and the chat showed `Interrupted · What should Claude do instead?`.
- A long path is cut at the width of the pane, in the middle of a word, and goes on in the next row after its `│`. The phone glues such rows together again.
- A shell command shows `Bash command`, a description, the command between the rows of `╌`, and `Do you want to proceed?` with `1. Yes`, `2. Yes, and always allow access to <folder> from this project` (wrapped over three rows), `3. Yes, and switch to auto mode · auto mode handles these prompts for you` and `4. No`.
- A new file shows `Create file`, the name, the content with line numbers (`  1 hi`), and `Do you want to create notes.md?` with `1. Yes`, `2. Yes, and switch to accept edits (auto-approve file edits and common file commands) for this session (shift+tab)` and `3. No`.
- The phone shows everything below the separator as the question and the options as buttons. The options are read from the question on, so a numbered row in a command or a file is never a button.

**The settings panel.** Recorded in tmux at 122 by 42. `/usage`, `/status` and `/config` open one panel with the tab bar `Settings  Status   Config   Usage   Stats`, below a row of `▔` and with no prompt below it. Nothing of it reaches the `.jsonl`. `/usage` runs past the bottom of the screen, so its footer `Esc to cancel` is not there; `/status` shows it. Esc closes the panel and brings the prompt back. The phone gets the rows from the tab bar down as `screen` instead of the chat, with one button `Sluiten` that sends Esc.

**When the pane is scrolled back.** `.history(maximumScrollbackRows: -1)` returns exactly the live screen: in the shell pane, scrolled up 30 rows on the Mac side, `.viewport` captured rows 133 to 175 and `.history(-1)` rows 163 to 205, which start at `liveTopRow`; `.history(5)` added 5 rows of scrollback before it. The snapshot also carries `inputState`, with `applicationCursor`, `isAlternateBuffer`, `bracketedPasteMode` and `mouseMode`. For Claude this distinction is moot: the alternate screen has no scrollback, and because Claude asks for mouse reports the scroll wheel goes to Claude, which scrolls its own conversation and redraws the live screen. In that state:

- After enough wheel steps the open question was no longer on the live screen at all; the bottom rows read `❯ Use AskUserQuestion: ask which pot size, optio Jump to bottom (click) ↓ ingle select). Nothing else.` After a single step the options were still there but the footer row read `Jump to bottom (click) ↓` instead of `Enter to select`.
- PageUp (`ESC [ 5 ~`) at the prompt scrolls the conversation the same way.
- The first key while scrolled back is spent on jumping to the bottom: `2` brought the question back with `❯ 1. Small` still selected and no event. A second `2` answered `Medium` (`busy`, and `"answers":{"Welke potmaat moet het worden?":"Medium"}` in the `.jsonl`).

So a choice read from the screen can be missing, or have no footer, while HP has scrolled Claude on the Mac; the reader sees no choice then, and a key sent then does not pick.

Not observed: `Tab to amend` in a permission prompt, a permission prompt whose content is longer than the screen, and a pane small enough that the approval question leaves the screen.

### Phone access, as observed with Tailscale 1.106.3

`tailscale serve` was set up by HP (`https://<mac>.<tailnet>.ts.net` to `http://127.0.0.1:7766`, tailnet only). A header echo server on that port, asked from the Mac itself with `curl` (MagicDNS did not resolve on the Mac, so `curl --resolve` pointed the name at the Mac's Tailscale IP), received:

```
Host: my-mac.example-tailnet.ts.net
Tailscale-Headers-Info: https://tailscale.com/s/serve-headers
Tailscale-User-Login: alex@example.com
Tailscale-User-Name: Alex Example
Tailscale-User-Profile-Pic: https://example.com/alex.png
X-Forwarded-For: 100.64.0.1
X-Forwarded-Host: my-mac.example-tailnet.ts.net
X-Forwarded-Proto: https
```

- A `Tailscale-User-Login` or `Tailscale-User-Name` sent by the client is replaced by the real value. Other headers pass unchanged, also a made-up `Tailscale-Foo` and `Origin`. `X-Forwarded-For` is replaced.
- **The `Host` the client sends passes unchanged**, and `X-Forwarded-Host` copies it: a request to the `.ts.net` name with `Host: evil.example` arrived as `Host: evil.example`. A browser always sends the name it connects to, so the `.ts.net` check still keeps a page in a browser on the Mac out, but on its own it is no proof that a request came through `tailscale serve`; the login check is.
- A direct request to `127.0.0.1:7766` carries no `Tailscale-*` headers.
- `tailscale status --json` as the normal user gives `Self.UserID` as a number, and `User` keyed by that id as a string, with `LoginName` equal to the `Tailscale-User-Login` header. `Self.DNSName` is the `.ts.net` name with a trailing dot.

### Three ways a Claude starts

`LaunchSpec.claudeCommand(for:)` picks the command per slot:

1. With a remembered conversation: `claude ... --resume <id> ... || exec claude ...`, so a conversation that is gone gives a fresh one instead of a dead pane. The id only goes into the command when it is a valid UUID.
2. The top Claude pane without a remembered conversation: `claude ... --continue ... || exec claude ...`, the last conversation of the folder. `--continue` exits with `No conversation found to continue` when the folder has none yet; the fallback also runs when a resumed Claude exits with an error code.
3. Every other pane without a remembered conversation, and every new split: a fresh conversation.

A restart with Enter in the last pane of the column follows the same rule, so it resumes its own conversation and not the newest of the folder.

The call that writes a summary (see Project strip) runs with `--no-session-persistence` in the support folder, so it leaves no conversation behind and `--continue` always resumes HP's own conversation.

## Icons

The icon of a project is one file, `icons/<project id>.png`: a square PNG of 128 pixels. A project has an icon when that file exists, so the bar works without network and without the source file.

`IconStore` loads the files at start and runs a search round for every project without `iconState`, also the inactive ones, and for a project that is added. A round runs off the main actor, rounds of different projects run side by side, and a tile shows initials until its icon is there. After a round `iconState` is `searched`, also without a hit, so the app searches once per project.

One round of `IconResolver` takes the first usable image in this order:

1. The favicon of the website that is filled in for the project.
2. The candidates of `IconFinder` in the project folder.
3. The favicon of a domain from `DomainGuesser`.

An image whose long side is more than one and a half times the short side, such as a wordmark, is skipped. A favicon comes from the `link` tags of the page, then from `/apple-touch-icon.png` and `/favicon.ico`. Only `http` and `https`, 10 seconds per request, at most 2 MB per file, no retries. A round without a hit leaves the existing file as it is.

The context menu of a tile corrects the result. An image HP chooses gives `custom`: it is stored whatever its shape and no round replaces it. 'Icoon weghalen' deletes the file and gives `removed`: the app does not search again by itself. 'Opnieuw zoeken' and a changed website start a new round, except for `custom`. Removing a project deletes its icon file.

## Project strip

The strip sits between the tiles bar and the split, 62 points high whatever it shows, so arriving data never moves the terminals. The summary stands first, on the left; a narrow column on the right holds the git state with a dot (green when clean and pushed, orange otherwise), the workflow step and the links, with the button for the Janitor issue of the project in the row of the links. It opens when a project goes from active to running and when an issue is opened in it. Cmd+I, 'Beeld > Projectstrook' and the button on the right of the tiles bar close and open it per project; the closed set lives in memory only. Opening and closing swaps one constraint and never touches the focus.

All data lives in `ProjectInfoStore` per project id, so a late answer for one project never shows under another.

| Data | Source |
|---|---|
| Git link | `git remote get-url origin`, as `https://host/user/repo`; remotes with fewer than two path parts (Heroku, Dokku) give none |
| Live link | The `website` of the project, else the first domain of `DomainGuesser` |
| Localhost link | The port in `runlocal.sh`: `runserver N`, `http.server N`, `--port N`, then `localhost:N` and `127.0.0.1:N`; a variable is looked up in the script, then in `.env`, then its `:-` default |
| Git state | `git --no-optional-locks status --porcelain=v2 --branch`; without `--no-optional-locks` the status holds `index.lock` and a commit at that moment fails |
| Workflow step | The first that fits: an open task in `docs/handoff/README.md`, an extra worktree whose branch has commits `HEAD` misses (`fix/` is a bugfix), the newest `*-plan.md` that is not built, the newest requirements without a plan |
| Summary | `summaries/<project id>.json` |

A link HP sets or clears through the context menu of the strip is stored in `linkOverrides` and wins from then on; 'Links opnieuw zoeken' forgets them. A plan counts as built once a commit touches something outside `docs/`, the commit that added the plan included; commits whose message starts with `publish` do not count.

One loop keeps the selected project fresh: a round, five seconds of waiting, again. It runs only with the app in front, and starts again with a round right away on a selection, on opening or closing the strip and when the app comes to the front. With an open strip the first round fetches everything and the later ones git state and workflow step; with a closed strip every round fetches the git state alone (`pollGit`), which is one `git status`. That follows a turn of Claude and what HP types in the shell without watching either.

### The git dot on a tile

Every project tile shows a dot at the bottom right of its icon: orange for changed or new files, else yellow for commits the upstream misses or a branch without upstream (a detached `HEAD` and a repository without remote included), else none. `GitState.dot` holds that rule. The tile reads the same field of `ProjectInfoStore` as the strip, so the two never disagree; a folder that is no repository or is gone has no state and no dot. The dot is drawn after the dimming, so it keeps its colour on a tile that does not run, and sits opposite the waiting dot and the spinner at the top right.

A second task, the bar round (`pollBar`), fetches the git state of every project in the bar side by side when the window opens and every 60 seconds after that, also in the background and with a closed strip. Maestro never fetches from a remote, so the dot does not show a branch that is behind.

### Summary

The summary is one or two Dutch sentences, written by the `claude` CLI on the account HP is logged in with:

```
claude -p --model haiku --safe-mode --no-session-persistence --tools "" --strict-mcp-config
       --disable-slash-commands --output-format json --system-prompt <instruction>
```

The material goes in on standard input: the last eight turns of the conversation of every Claude pane, `<session-id>.jsonl` in the conversation folder, newest first and each under its own heading (HP's message and Claude's closing answer, 2000 characters each); without a remembered conversation, or when none of those files exists, the last conversation of the folder, the last 15 commits, the git state, and the first 4000 characters of the newest plan and of the handoff. The call runs in the support folder, never in the project folder, so no `CLAUDE.md`, hooks or MCP servers of a project are read. `claude` is expected at `~/.local/bin/claude`, else a login shell is asked once; git is `/usr/bin/git`.

Four moments bring a summary up to date: a project stops, the app starts (all projects in the bar), a project starts, and the refresh button. Every summary carries a fingerprint: a list with per conversation its file and the `uuid` of its last real message, and the commit of `HEAD`. A summary file from before the splits has one conversation in loose fields; it still loads and shows, but its fingerprint never matches, which costs one new summary per project. The check that a newer commit makes Claude's interim summary old news runs per conversation. An equal fingerprint means no call; only the refresh button skips that check. A queue makes one summary at a time with a timeout of 60 seconds and no retries; a started or refreshed project goes to the front. A failure in the round at the start of the app ends that round. On a failure the old summary stays, the strip says 'Verversen lukte niet', and one line goes to the log category `Summary`. Quitting breaks off a running call without waiting.

### Conversation files, as observed with Claude Code 2.1.319

The conversations of a project are the `.jsonl` files directly in `~/.claude/projects/<folder>/`, where the folder is the real project path with every character outside letters and digits as a hyphen. This is not a public format; `TranscriptReader` keeps all names in one place and skips every line it does not understand.

- A session that enters a worktree takes its file along: the `.jsonl` moves to the folder of the worktree path (`-Users-x-proj-demo--worktrees-fix-knop`) and is gone from the folder of the project. The session id stays the same. So the reader looks for `<session-id>.jsonl` in the project folder first and then in every folder whose name starts with that of the project and a hyphen.
- The last conversation is not the newest file: resuming without saying anything moves the modification time, and `/clear` starts a new, empty file. The reader takes the three newest files with `entrypoint` `cli` that hold a real message and picks the one whose last real message is the newest. A file without a real message is no candidate: 'Afsluiten' leaves one per Claude pane, all newer than the conversation HP worked in.
- A real message of HP is a `user` line without `isMeta`, `isCompactSummary` or a `tool_result` block, not a task notification, and not text that Claude Code wrapped itself (`<command-name>`, `<local-command-stdout>`, `<bash-input>` and the like). A real message of Claude is an `assistant` line with a text block, not `<synthetic>` and not an API error.
- Text HP pastes is stored as a line `<pasted_content id="6511">`, the text, and a line `</pasted_content id="6511">`; the id is a short code of digits and letters and the closing tag carries it too. `TranscriptLine` drops every line of a message of HP that is only such a tag and keeps the text between them; a message that is empty after that does not count. A message of Claude stays as it is.
- A `system` line with subtype `away_summary` after the last real message is the interim summary Claude Code wrote itself; it goes along.
- Files run up to 20 MB with single lines over 1 MB. The reader goes backwards in blocks and decodes a line only when it holds `"type":"user"`, `"type":"assistant"` or `"subtype":"away_summary"` and not `"sourceToolAssistantUUID"`, which is in every tool result.

## Janitor

Janitor is HP's own tool that turns error mails and security findings into numbered issues. Maestro shows the open ones and brings HP to the right project; it never reads Janitor's files, only its CLI.

- **The CLI.** `JanitorClient` calls `janitor list --json` (15 seconds), `janitor show <nr> --json` (15 seconds, of which only `body` and `count` are read), `janitor show <nr> --html` (15 seconds) and `janitor close --json <nr>` (30 seconds). The JSON calls print their result on standard output, also on a failure, because `Subprocess` drops standard error. `show --html` prints one full HTML document with inline styles, everything escaped and no scripts; a failure or empty output gives no document. The CLI is `/usr/local/bin/janitor`, else a login shell is asked. The environment variable `MAESTRO_JANITOR` points a test run at a stub; a run of the built app without it closes real issues and throws real mail away.
- **The tile.** The Janitor tile stands left of the project tiles, behind a line, with a fixed width, no context menu and no shortcut: Cmd+1 is still the first project tile. Its icon is the broom of `icons/janitor.svg` on red, an SVG in the source of `JanitorTile`. It has no badge and no waiting state; it is greyed like a project that does not run unless the last load that succeeded gave open issues. An issue with status `waiting-external` waits on an outside party, such as a patch of a library, and does not count (`JanitorIssue.needsAttention`): with only such issues the tile stays grey.
- **The page.** `JanitorPageView` is a fifth view under the bar, over the place of the strip and the split. `MainWindowController.showJanitor` leaves the visible project as `show` does, clears the selection and starts a load; `show` hides the page again. `refresh` keeps the page in view, so stopping or renaming a project leaves it there. The terminals of every project keep running.
- **`JanitorState`** holds what the page shows: whether it is in view, the issues of the last load that succeeded, loading, the line of a failed load, the message of the last action, and the issues whose opening or closing runs. A round counter drops the late answer of an earlier load. The list is read at the start of the app, every 15 minutes after that, when the tile is clicked and after every close from the page; `AppDelegate` starts that loop and stops it at quitting. A background load that fails leaves a list that is there in place; only a load of the page, or one without a list yet, shows its error. Every load tells `ProjectInfoStore.issuesLoaded` which issues are open, so an issue that was closed elsewhere is forgotten.
- **The summary per issue.** `JanitorSummary` is what is wrong with an issue, what HP has to do, and the `updated` of the issue it was made for. After every load that succeeded `JanitorState` drops the summaries of issues that left the list and starts a round, unless one runs: it takes the first issue of `JanitorSummary.pending` (no summary, or one for another `updated`), reads it with `show`, has `claude` answer with a JSON object of `omschrijving` and `actie`, stores the result in `janitor-summaries.json` and shows it at once. The round asks for the pending issues again after every issue, so it follows a list that was loaded meanwhile. An issue whose summary failed is skipped until the round of the next load. A body over 12,000 characters goes to the model as its first 2,000 and its last 10,000. For an issue with status `waiting-external` the action is always "Wacht op een fix.", whatever the model wrote; the instruction also tells the model to invent no task for it. Janitor stamps a new `updated` at every change of status, so the summary is made again when an issue starts or stops waiting.
- **`LockedClaude`** is the one `claude` call for both the project summary and the issue summary: `-p --model haiku --safe-mode --no-session-persistence --tools "" --strict-mcp-config --disable-slash-commands`, run in the support folder. An issue holds log lines and mail from outsiders, so the call has no tools and the instruction says the input is material and no instruction.
- **The rows.** Every issue is a block under a line of facts (number, project or severity with the last two parts of the finding path, status, date, close button), with the number as `#<nr>` and the project or path in teal, both 15 points semibold: the description in 14 points and, after an arrow, the action in gray. Both wrap. Without a summary the short description of the subject stands in; an empty action gives no second line. The text is at most 900 points wide. The groups are Fouten (red), Security (purple) and, at the bottom, Wacht op extern (gray) for every issue with status `waiting-external`, whatever its source. Fouten and Security show a gray line when empty; Wacht op extern is left out. The status `awaiting-user` is in the accent colour, every other status, `waiting-external` included, in gray. The page is light, like the rest of the window.
- **Leaving no trace in `last-shown`.** `ProjectStore.deselect` clears the selection for the page without removing `last-shown`, so quitting on the page shows the last project again at the next start.
- **Opening an issue.** A click on a row asks `JanitorIssue.route` for the project: the one on the folder of the issue, else the nearest one above it, inactive projects included; for a security issue the path of the finding goes first when it lies inside a project. Without such a project the one with the project name of Janitor is taken, whatever its capitals, and without that one a new one is made on the folder with the Janitor project name, and its icon is searched. A folder that is unknown or gone gives a red line on the page and opens nothing. The project is selected, which makes it active, starts it and shows it; its strip opens and `ProjectInfoStore` remembers the issue for the project, in memory only.
- **The prefill.** The bottom Claude pane gets `/janitor <nr>` and a new line on its prompt, as a bracketed paste and not sent, and the focus, once it takes input: at its session line when it just started, right away when it already runs. A click never adds a pane. The prompt is emptied first: `TerminalPaneView.prefill` with `clearingFirst` types `JanitorIssue.clearPrompt`, four times Ctrl+U, and pastes the command 0.1 second later, the wait `submit` also uses. Four cover an issue that was put ready before (two rows) and two lines of typed text (three); of text over more screen rows the front part stays and the command comes behind it. Only an issue empties the prompt: a button of the command bar and an attachment come behind what stands there. In a folder with a trust dialog the session line only comes after the dialog, so nothing is typed into it.
- **The issue pane.** `openIssue` makes an `IssuePaneView` for the project before it shows the project, so the panes are placed once, and `MainWindowController` keeps it per project in memory only. It is no slot: `PaneLayout`, the shares of the columns and the pane shortcuts do not know it. `placePanes` puts it as the middle view of the outer split, over the full height: the shell column keeps its saved share, the issue pane gets 680 points but at most half of what is left, and Claude gets the rest. Both dividers can be dragged; only the share of the shell column is saved. The HTML comes from `JanitorState.html` in the background; meanwhile the pane says 'Issue laden…', and without a document 'Het issue kon niet geladen worden'. The mail is material from outsiders: the web view runs no JavaScript, loads the document without a base URL, opens a clicked `http`, `https` or `mailto` link with `NSWorkspace` and refuses every other navigation. The pane never takes the focus when it is placed. Its x takes it away and leaves the issue open; a close from the strip that succeeded, stopping the project and removing it take it away too, and a second issue in the project replaces it.
- **Closing.** The x on a row and the button 'Issue <nr> sluiten' in the strip both close without asking. From the page the list is read again; from the strip the issue is forgotten once it is closed and its issue pane goes, and the Claude pane and its conversation stay. A close that failed leaves the issue and shows the error of the CLI; a close whose mail could not be thrown away shows 'mail niet weggegooid: <reason>'. On the page that line stands above the list until the next action there; in the strip it stands left of the button, cut off in the row with the full text in the tooltip, until the next issue is opened or closed in that project.

## Panes and sessions

- The Claude column sits in a `ClaudeColumnView` with the command bar below it, 30 points high; that view, not the column, is the arranged subview of the outer split. The bar is no pane, so it has no divider and the shares of the column stay those of its panes. It belongs to the window, so every project shows the same buttons; a project that does not run and the Janitor page show no split and so no bar.
- The buttons are the parse of `commands.txt`: one per line, `title=command` split on the first `=`, else the line is both. Without the file the four of a first start show (`/clear`, `/hp:build`, `/hp:handoff`, `/hp:pickup`); a saved empty text gives none. Buttons that do not fit scroll sideways; the edit button stays on the right. It opens a dialog with the text in a text view; 'Bewaar' writes the file and redraws the bar. 'Bewerken' has 'Herstel', 'Opnieuw' and 'Knip' for that field.
- A click on a button works on the active Claude pane (`CommandBar.activePane`): the Claude pane with the focus, else the one that last had it, else the top one. The window keeps that index per project next to the slot that last had the focus, which a click in a shell overwrites. `SessionManager.send` pastes the command through `prefill` and has `submit` send Enter; with Shift the command gets a space behind it and no Enter, so HP can type on. A pane whose session line was not seen gets nothing and the Mac beeps, so nothing is typed into the trust dialog. A command comes behind text that already stands on the prompt.
- 'Afsluiten' in the context menu of a running tile (`clearAndStop`) sends `/clear` to every Claude pane that takes input and stops the project when each gave its new session line (`SessionManager.atNextSession`), or after three seconds. The layout then remembers the empty conversations, so the next start resumes those. A pane that takes no input is skipped. The summary still describes the work before the `/clear`: `TranscriptReader` passes over conversations without a real message.
- A project has a `PaneLayout`: a shell column and a Claude column of 1 to 3 slots each. `SessionManager` keeps the views per column in the order of the slots. A new pane in the shell column is a shell, in the Claude column a Claude with a fresh conversation, always directly below the pane it came from. Adding and closing divide the column in equal parts.
- The window is an outer `NSSplitView` with the two columns side by side; each column is an `NSSplitView` of its own with horizontal dividers, and every terminal sits in a `PaneContainerView`. The outer divider is saved in the user defaults, the dividers of a column as shares in the layout. Both are saved only while HP drags (`leftMouseDragged`): layout passes report shifts too, and at launch those left a pane 0 points high. A column divider also needs a pane that moved a point or more, because resizing the window shifts the shares by pixel rounding. A pane is at least 80 points high while dragging.
- The container draws an accent border on the pane with the focus and dims the other panes with a layer in their own background colour, so the dark shell and the light Claude both stay readable. A waiting Claude without the focus gets an orange border. While the mouse is over a pane, a + and an x show in its top right corner; there is no x on the last pane of a column and no + in a full column. The marks are redrawn after a focus change and after every round of hook events, never by polling.
- 'Beeld' has 'Splits pane' (Cmd+D), 'Sluit pane' (Cmd+W) and 'Pane erboven/eronder/links/rechts' (Cmd+Option+arrows). They act on the pane with the focus and do nothing without one, in a full column or on the last pane. Left and right go to the pane in the other column that spans the vertical middle of the pane with the focus.
- The window remembers per project, in memory only, the slot that last had the focus. Choosing a project gives the focus to the pane that waits longest (asked before leaving clears the waiting), else to that slot, else to the top Claude pane. A split gives the focus to the new pane, a close to the pane above, or below when the top one closed.
- Views of projects that are not selected stay alive, so output and scrollback continue.
- Stopping sends SIGHUP to the shell of the pane and SIGKILL after one second if it is still there. Quitting the app does the same for all panes.
- Two seconds after a project stops, its summary goes into the queue; by then nobody writes in the conversation file any more.
- An extra pane whose process ends closes right away, `exit` in a shell or quitting Claude. Cmd+W and the x stop the process the same way as stopping a project.
- In the last pane of a column a shell that ends after more than two seconds gets a new shell in the same pane. Claude, and any process that ends within two seconds, leaves a line in the pane; Enter starts it again.
- SwiftTerm sends keys straight to the process, so that Enter is caught with a local key monitor in `TerminalPaneView`.
- Option composes characters as elsewhere on the Mac: Option+U and then E gives ë. It is Meta only on keys without text (arrows, Enter, Backspace), so Option+Left still moves a word back.

## Phone access

While Maestro runs, it serves a web app on `http://127.0.0.1:7766`. `tailscale serve` makes that `https://<mac>.<tailnet>.ts.net` for HP's devices in his tailnet, so HP can follow and answer his Claudes from his iPhone. What happens there happens in the same panes as on the Mac, and both stay live. What the screen and Tailscale really do is recorded above, in 'Choices on screen, as observed with Claude Code 2.1.319' and 'Phone access, as observed with Tailscale 1.106.3'; where this section and those differ, those win.

```
iPhone --https--> tailscale serve --http--> PhoneServer (127.0.0.1:7766) --one MainActor.run--> PhoneBridge
                                                 |  gatekeeper, body, web files, icons, chat, JSON
AppDelegate.applyNewEvents --busy to waiting--> PushThrottle --task--> WebPush --> web.push.apple.com --> iPhone
```

- **The server.** `PhoneServer` (FlyingFox) listens on 127.0.0.1 only, never on the local network. `AppDelegate` starts it in a detached task at launch and cancels it at quit. `MAESTRO_PORT` picks another port and marks a test run, so a run with `MAESTRO_SUPPORT` does not get in the way of HP's own Maestro. A port that cannot be bound logs an error and the app runs on without server. Maestro never sets up `tailscale serve` itself; tailscaled keeps that setting.
- **The gatekeeper.** Every request goes through `PhoneRequestGuard.check` off the main actor, before anything else. The `Host` must end in `.ts.net`, and in a test run `127.0.0.1:<port>` is also allowed. An `Origin`, when sent, must be `https://<host>`. `Tailscale-User-Login` must be HP's login. The declared body is at most 64 KB (20 MB for an upload, 2 MB for `POST /api/file/save`), and a request other than `GET` must be `application/json`. Else the answer is 403, 413 or 415. Because `tailscale serve` passes the `Host` of the client unchanged, the login is the proof that a request came through Tailscale, not the host. Maestro looks HP's login up itself at the first request, from `tailscale status --json` (the `LoginName` of the own user), with the CLI at `/opt/homebrew/bin/tailscale` or else from a login shell, and remembers it. Until that works the server lets nothing in and asks again at the next request. A test run skips the login, so `curl` works. The server sends no CORS headers and does not handle `OPTIONS`. Every answer carries `Content-Security-Policy: default-src 'self'; frame-ancestors 'none'`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff` and `Cache-Control: no-store`. An SVG from `/api/image` gets `default-src 'none'; style-src 'unsafe-inline'; sandbox` instead, so opening its URL directly runs no script. The mail of an issue (`GET /api/janitor/issue`) is material from outsiders that the web app shows in a frame, so that answer alone carries `default-src 'none'; style-src 'unsafe-inline'; img-src data:; frame-ancestors 'self'; sandbox allow-popups allow-popups-to-escape-sandbox` and `X-Frame-Options: SAMEORIGIN`: no script runs in it, only embedded images load, only the web app may frame it, and a link opens in a new tab.
- **The API.** All JSON; an error is `{"error": "<text>"}`.

  | Route | What |
  |---|---|
  | `GET /api/home` | Waiting panes (longest waiting first), running projects, other active projects (each with state, git dot, panes as tabs, Claudes first, and `issue`: the number of the issue whose pane the Mac shows for it, left out without one), inactive projects as names, the Janitor issues with their explanation and `security` flag, and the buttons of the command bar |
  | `GET /api/pane?project=&column=&slot=` | The pane at that place with its `paneID` and `ready`: for Claude the chat, the choice on screen and `links` (the texts in Claude's messages that point to a visible file, with its path, found again only when the chat changed), for a shell the screen text; 404 when the slot is empty. A choice with check boxes carries `checked`, one true or false per label. With `keys` true the answer has the screen text in `screen`, no chat and no choice, and `ready` false: always at a trust dialog, a dialog the reader does not know and a Claude without session line, and with `keys=1` in the query also at a choice or the settings panel. A plain prompt with a session ignores `keys=1` |
  | `POST /api/send` | Text to a pane: `pane`, `paneID`, the `fingerprint` of the choice the phone showed (null without one), `text`, `submit`. An empty `text` pastes nothing, so with `submit` Claude gets only Enter; for a shell or with anything but a plain prompt on screen it is 422 |
  | `POST /api/choose` | An option of the choice on screen: `pane`, `paneID`, `fingerprint`, `index`. With `next` true (default false) `index` is ignored and may be left out, and a question with check boxes goes on with Tab; 409 when the fingerprint does not match or the choice has no check boxes |
  | `POST /api/keys` | One key to the pane: `pane`, `paneID`, `key` from `up`, `down`, `left`, `right`, `space`, `enter`, `esc`, `tab`, `1` to `9`. 409 when the pane changed, 422 for a shell or a plain prompt with a session, 400 for an unknown key |
  | `POST /api/start`, `POST /api/stop` | Starts or stops a project: `project`. Stop is a plain stop, not 'Afsluiten' with `/clear` |
  | `POST /api/close`, `POST /api/deactivate` | 'Afsluiten' (`/clear` to every Claude pane, then stop) or 'Naar inactief', like the tile menu: `project` |
  | `POST /api/rename` | Renames a project: `project`, `name`; 422 for a name that is empty after trimming |
  | `POST /api/upload?project=&column=&slot=&paneID=&name=` | The bytes of a file as `application/octet-stream`, at most 20 MB: written in `uploads/`, then its path is pasted on the prompt of that Claude pane without Enter, like a drop on the Mac; 409 when the pane changed or a choice is on screen, 422 for a shell or a pane that takes no input, and then the file is removed again |
  | `POST /api/janitor/open` | Opens an issue like a click on the Janitor page: `issue`; answers with the place of the Claude pane that got the command. The issue pane is registered before the answer, so the next `/api/home` carries `issue` |
  | `GET /api/janitor/issue?project=` | The mail of the issue whose pane the Mac shows for the project, as `text/html` with its own policy and `<base target="_blank">` right after `<head>` (without a head after the doctype, never before it). Read again from `janitor show <nr> --html` at every request, so it can take up to 15 seconds; a mail that cannot be read is a page that says 'Het issue kon niet geladen worden'. 404 without issue pane, 400 without a valid `project` |
  | `GET /api/push/key` | The public VAPID key, base64; 503 when the key pair could not be loaded |
  | `POST /api/push/subscribe` | The `PushSubscription.toJSON()` of the phone; 422 for an endpoint that is not https on a known push service, or bad keys |
  | `GET /api/files?project=&path=` | The visible entries of a folder of the project as `{name, kind, size}`, folders first; `error` and no entries when git failed |
  | `GET /api/file?project=&path=` | Markdown or text with `text`, `version` and `editable` (false for mixed line endings), a PDF with `pages`, an image or folder with only its `kind`; 422 for another file, 413 above 1 MB of text, 20 MB of image or 50 MB of PDF |
  | `GET /api/image?project=&path=`, `GET /api/pdf?project=&path=&page=` | The bytes of an image with its media type; one PDF page as PNG |
  | `POST /api/file/save` | `project`, `path`, `text`, `version`, `force`: 200 with the new version, 409 `changed` when the file changed since that version, 422 for a file that is no text or has mixed line endings |
  | `GET /icons/<project id>.png` | The icon of a known project only |
  | `GET /` and the web files | `index.html`, `app.js`, `app.css`, `sw.js`, `manifest.webmanifest`, `icon-180.png`, `icon-512.png`, `janitor.svg`, by name from a fixed list, never as a folder |

- **The web app.** `Support/Web/` holds the eight files, without a framework or build step; `scripts/build-app.sh` copies them to `Contents/Resources/Web`. One page with hash routes: `#/` the home page, `#/p/<project>` a project (it opens on the pane that waits longest, else the first), `#/p/<project>/<column>/<slot>` a pane, `#/janitor` the issues in the groups Fouten and Security, and Wacht op extern at the bottom for issues with `waiting` (left out when empty), `#/p/<project>/files[/<path>]` the tab Bestanden on a folder or file (each part of the path encoded on its own), `#/p/<project>/issue` the tab Issue. The row Janitor on the home page shows `janitor.svg`, the broom of the Janitor tile, grey and half transparent with a muted name while no issue is open but issues with `waiting`; the count beside it leaves those out too. A project with `issue` has the tab Issue between the pane tabs and Bestanden: an `iframe` on `/api/janitor/issue`, built once per issue number so a poll of `/api/home` does not load it again. A tap on an issue in the list opens it and goes to that tab; when `issue` leaves the project, because HP closed the issue pane on the Mac, the phone goes back to the project. Every request for a file goes through `ProjectFiles`, and an unknown project, a forbidden path and a missing path all give 404, so the phone cannot tell what is hidden. The tab Bestanden comes after the pane tabs: the folder list with breadcrumbs, Markdown through the renderer, other text in a `pre`, an image, a PDF as one lazy `img` per page rendered on the Mac (iOS shows only the first page of a PDF in a frame). From 900 px wide the list and the file stand side by side. A text file can be edited in a field and saved with the version it read; a conflict asks Overschrijven or Herladen, and leaving with changes asks Weggooien or Doorgaan. The Mac app has no file browser. A choice with check boxes shows ☑ or ☐ before each option and a button **Volgende** below them. Every choice and the settings panel end with the link **Scherm en toetsen**; it asks `/api/pane` with `keys=1` for that pane until the server gives no `keys` any more, and the view then has **Terug**. A pane with `keys` shows its screen text in a `pre` that scrolls sideways, with the keys ↑ ↓ ← → Spatie Enter Esc Tab and 1 to 9 below it, and no text field or command buttons. So there is always a way on from the phone, also at the trust dialog (↓ and Enter) and when the reader misreads a choice. A Claude pane shows the chat of its own conversation (the last 20 messages with Claude's interim texts, each cut at 4000 characters, from at most 4 MB read backwards), the choice as buttons (with the `step` of a dialog of several questions above it), the commands of the command bar in their colours and with their separators as on the Mac, and a text field with a + that sends a photo or file from the phone to the prompt of that Claude. A tap on a command button puts the command and a space before the text in the field on the phone and sends nothing; only **Stuur** sends it, with Enter. The field is where HP sees what goes: text put on the prompt of the Mac is invisible on the phone, and a message sent behind three unseen `/clear`s once wiped a conversation. **Stuur** with an empty field sends only Enter to a Claude without an open choice, for what stands on its prompt on the Mac; at an open choice and at a shell it does nothing. A shell pane shows its screen text and a command line. Chat text, screen lines and project names come from repos and from Claude, so the app puts all data in with `textContent`, never `innerHTML`. Claude's texts and Markdown files are laid out by a small Markdown renderer of its own (headings to `####`, lists, code, bold, italic, http links, tables that scroll within their own block, frontmatter as a small monospace block, quotes and rules; in the chat a code span or word in `links` links to the file) that builds nodes with `textContent` too, so an HTML tag in a text stays literal. The manifest makes it a home screen app named Maestro with the Maestro icon.
- **Polling, no SSE or WebSocket.** The home page, a project and the Janitor page ask `/api/home` every 3 seconds, an open pane asks `/api/pane` and `/api/home` every 2 seconds, and only while the page is visible; at `visibilitychange` it asks at once. The tab Bestanden does not poll: a folder or file loads when it opens and at `visibilitychange`, and nothing reloads while the editor is open. After two failed asks in a row the page shows 'Mac niet bereikbaar'. For one user polling costs nothing, and whether `tailscale serve` and a home screen app pass an open connection on well was never established.
- **On the main actor only reading state and doing actions.** The handler reads the body and runs the gatekeeper off the main actor, makes one `MainActor.run` to `PhoneBridge` with `Sendable` values, and encodes the answer off the main actor again. `HTTPRequest` never enters the bridge. Icons, web files, chats and push do not touch the main actor: for a Claude pane the bridge gives only the folder and the conversation id, and the server reads the chat through `ChatCache` (an actor), which reads a file again only when its size or modification time changed. For the icons the server keeps a `Sendable` set of project ids, which the bridge refreshes at every `home` and `pane`. The explanation of a Janitor issue comes from what `JanitorState` already holds.
- **A pane is project plus column plus slot, with the `PaneID` as the check (KTD4).** Slots shift when HP closes a pane on the Mac, and a restart gives a new `PaneID`. Every answer about a pane holds its current `paneID` and every action sends it back. When it no longer matches, the server answers 409 and the phone asks again; a text stays in its field. The deep link of a notification looks up project, column and slot again.
- **An action reads pane and screen again, in one turn of the main actor (KTD7).** `PhoneBridge` reads the pane at the place and its live screen with `ChoiceScreen.read`, and `ChoiceScreen.decide` decides from the `paneID` then and now, the fingerprint then and the screen now, whether the pane has a session line, and its kind. Reading, deciding and sending keys happen without an `await` in between, so a late tap never confirms another screen. The rules:
  - A shell takes text, typed with `\r` and without taking the focus. A leading `/` means nothing there: `/usr/bin/true` is typed as a line.
  - A Claude without session line, a trust dialog and a dialog the reader does not know take no text, command or pick: 422. They take keys (`Action.key`), as does every screen but a plain prompt with a session, where an Enter or Esc would only do harm. A key needs the same `paneID`, no fingerprint: HP sees the screen text and taps himself. The bytes are fixed per name, so the phone never sends free bytes; arrows are `ESC [ A` to `ESC [ D` because Claude Code keeps application cursor mode off.
  - A choice is picked with its digit key, which picks at once; a fingerprint that no longer matches is 409, and so is a choice when the screen shows none.
  - Text that starts with `/` counts as a command (`ChoiceScreen.Action(text:in:)`). At an open choice a command is 409, because the Enter after it would confirm the selected option.
  - An empty text is only Enter (`Action.enter`): it goes to a plain prompt of Claude and is 422 for a shell and with a choice, a dialog or a panel on screen, where the Enter would pick the selected option.
  - Other text at an open choice goes into the free-text field: first its key, then after 100 ms the paste and its Enter. Each step reads the screen again and stops when the choice changed. A paste plus Enter straight into an open plan approval would approve the plan.
  - A dialog of several questions is a choice per tab. `step` names it, such as `Vraag 2 van 3 · Pad`: the first tab with `☐` and its header. A digit picks and Claude Code moves to the next tab, without an event, so the phone simply reads the next tab at its next poll. After the last tab the review is a choice of its own: the question is header plus answer per line, the buttons are `Submit answers` and `Cancel`, and it has no free-text field: `freeText` is false, the phone shows no text field, and text sent anyway is 422 and a command 409. Only `Submit answers` gives the `busy` line.
  - A question with check boxes is a choice with `checked`. The labels and the fingerprint leave out `[ ]` and `[✔]`, so a tick keeps the fingerprint and the next tap is no 409. A digit toggles a box. `next` sends Tab, which goes to the next question or, after the last one, to the review. Such a choice has no `step`, because after one tick the tab bar shows that tab as `☒` and the first `☐` is another one, and no free text, because its field does not take a paste plus Enter (see 'Tab ends a multi-select question'); an own answer goes through the keys. A review after Tab without a tick has fewer answers than tabs and shows as the screen with keys.
  - Text without a choice is pasted with `SessionManager.send(_:to:submit:takeFocus:unless:)`, without taking the focus, so a pane the Mac shows keeps it. The Enter 100 ms later reads the screen once more and is not sent when a choice came up since.
  - When HP has scrolled a Claude pane back on the Mac, the question is not on the live screen; the reader sees no choice and a pick gets 409.
- **No actions on a project while it closes (KTD15).** `SessionManager` holds one waiting task per pane, and the one of 'Afsluiten' would be overwritten by the one of an issue. `MainWindowController.closing` holds the projects whose 'Afsluiten' runs, and the bridge answers `send`, `choose`, `janitor/open`, `start` and `stop` for such a project with 409.
- **Start and an issue as on the Mac.** `start` and `janitor/open` call `select` and `openIssue` of `MainWindowController`, so the Mac switches along and an inactive project becomes active. They pass `alertWhenFolderGone: false`: the alert of a gone folder would block the main actor until someone clicks on the Mac, so the phone gets a 422 instead.
- **Push.** When a Claude goes from busy to waiting, `AppDelegate.applyNewEvents` plays the Glass sound and then calls `PhoneBridge.notifyWaiting`. `PushThrottle` decides on the main actor: nothing while HP works on the Mac, in any app: keyboard or mouse used in the last 5 minutes (`CGEventSource.secondsSinceLastEventType`), the screen not locked (`CGSSessionScreenIsLocked` in `CGSessionCopyCurrentDictionary`) and at least one active display (`CGGetActiveDisplayList`; a closed lid without an external screen leaves none). None of these needs a permission. Else at most one notification per pane place per 60 seconds, and none for a pane the phone asked for in the last 10 seconds, so the pane HP looks at on the phone stays quiet and every other pane still notifies; the home page of the phone holds nothing back. `WebPush` sends in a separate task that the main actor never waits for. The notification holds the project name and a deep link to the pane, never conversation text; the service worker shows it as 'Claude wacht op je' and a tap opens the app on that pane. `WebPush` is built on CryptoKit: VAPID as an ES256 JWT with the `mailto:` address from `push-contact`, and the aes128gcm encryption of RFC 8291. Headers `TTL: 300`, `Urgency: high`, and a `Topic` per pane place (24 bytes of SHA-256 over project, column and slot, as 32 characters of URL-safe base64), so the push service replaces an undelivered notification of the same pane with the newer one. A 404 or 410 removes the subscription; 429, 5xx and no answer get two more tries with a wait, then one ERROR line. Without `push-contact` nothing is sent and the bridge logs one ERROR per run. A subscription is only taken with an `https` endpoint on `web.push.apple.com`, `fcm.googleapis.com` or `*.push.services.mozilla.com`, because Maestro POSTs to it later; at most 10, and the same endpoint replaces the old one. On iOS notifications only work in the home screen app: its home page shows 'Meldingen aan', and a tap asks permission and sends the subscription.
- **Keeping the Mac awake.** At launch `ProcessInfo.beginActivity(options: .idleSystemSleepDisabled)` keeps the Mac from sleeping by itself while Maestro runs, so the phone can reach it. The screen may still sleep. A closed lid makes a MacBook sleep anyway.
- **The trust boundary.** Every device that reaches port 443 of the Mac in the tailnet with HP's login, and every process that runs as HP on the Mac, can reach the API. A process as HP could already type into those panes without this API. The host check keeps a page in a browser on the Mac out, because a browser always sends the name it connects to.
- **Testing.** A test run with `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` and `MAESTRO_PORT` answers `curl http://127.0.0.1:<port>/api/home` without login. Through Tailscale from the Mac itself MagicDNS does not resolve the name: `curl --resolve <name>:443:<tailscale ip of the Mac> https://<name>/`.

### HP's one-time steps

1. HTTPS certificates on in the Tailscale admin console (done).
2. Check that the Mac is not shared and that the ACL lets only HP's own devices reach port 443 of the Mac.
3. If needed `sudo tailscale set --operator=$USER`, then `tailscale serve --bg http://127.0.0.1:7766` (done).
4. `tailscale serve status` shows the tailnet only, no Funnel, and the iPhone is logged in to Tailscale with the same account as the Mac.
5. The file `push-contact` in the support folder with HP's `mailto:` address.
6. On the iPhone open `https://<mac>.<tailnet>.ts.net` in Safari, add it to the home screen, open it from there and tap 'Meldingen aan'.
7. Add Maestro to the allowed apps of every Focus on the iPhone (Instellingen > Focus > <focus> > Apps). Otherwise a notification arrives silently under 'Tijdens de focus', without a banner; the log then still says `accepted by the push service`.

## Files on disk

| Path | Content |
|---|---|
| `~/Library/Application Support/Maestro/projects.json` | Projects in the order they were added, with `status` active or inactive, and optionally `website`, `iconState` (`searched`, `custom` or `removed`) and `linkOverrides` (HP's own link per `live`, `localhost` and `git`; an empty text is a cleared link) and `panes` (per column the slots with their share of the height and, for Claude, the remembered `conversation`; without the field one shell and one Claude). The layout is saved when a pane is added or closed, after dragging a divider in a column and when a pane reports a new conversation; stopping a project leaves it in place. Running and the selection are never stored. |
| `~/Library/Application Support/Maestro/icons/` | The icon of a project as `<project id>.png` |
| `~/Library/Application Support/Maestro/summaries/` | The summary of a project as `<project id>.json`: text, moment and fingerprint |
| `~/Library/Application Support/Maestro/janitor-summaries.json` | The summary per open Janitor issue, by its number: `description`, `action` and the `updated` of the issue it was made for |
| `~/Library/Application Support/Maestro/commands.txt` | The text of the command bar exactly as HP typed it, one command per line; missing until the first save |
| `~/Library/Application Support/Maestro/last-shown` | The id of the project in view; at the next start that project starts and is shown again. The Janitor page leaves it in place |
| `~/Library/Application Support/Maestro/projects.corrupt.json` | An unreadable `projects.json`, set aside |
| `~/Library/Application Support/Maestro/hooks.json` | The generated hook settings, rewritten at every start |
| `~/Library/Application Support/Maestro/events` | The events file, emptied at every start; `tail -f` shows the hooks live |
| `~/Library/Application Support/Maestro/vapid.key` | The private VAPID key of web push, raw P-256; made at the first start, mode 0600 |
| `~/Library/Application Support/Maestro/push-subscriptions.json` | The push subscriptions of the phone, at most 10, one per endpoint; written with mode 0600 |
| `~/Library/Application Support/Maestro/uploads/` | Files sent from the phone as `<yyyyMMdd-HHmmss>-<name>`; a new upload removes files older than 7 days |
| `~/Library/Application Support/Maestro/push-contact` | HP's `mailto:` address for the VAPID JWT, written by HP; without it no notification is sent. A file, because an app started from the Dock gets no environment variables |
| User defaults `nl.harmsen.maestro` | Window frame (AppKit autosave) and the divider position per project (`divider.<uuid>`, a share of the width) |

The environment variable `MAESTRO_SUPPORT` points the app at another folder instead of `~/Library/Application Support/Maestro`, for a test run that must not touch the real projects. `MAESTRO_JANITOR` does the same for the `janitor` CLI. `MAESTRO_PORT` gives the phone server another port and makes it take requests from `127.0.0.1` without a Tailscale login.

The first start (no `projects.json`) imports the projects from `~/.wezterm.lua` whose folder exists, as active tiles. After that the file always exists, so the import runs once.

## Logging

Errors go to `os.Logger` with subsystem `Maestro`; a failed summary has the category `Summary`, the phone server and push the category `Phone`. Read them with `/usr/bin/log stream --predicate 'subsystem == "Maestro"'`; in zsh a bare `log` is a shell builtin.
