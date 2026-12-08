---
title: A task that adds a phone API route also touches PhoneServer.swift
date: 2026-12-08
category: workflow-issues
module: phone access
problem_type: workflow_issue
component: development_workflow
severity: low
applies_when:
  - A plan or handoff task adds an endpoint under /api/ for the phone
  - The task lists its files under Raakt and subagents must stay inside them
tags: [handoff, raakt, phone-server, routing, subagents]
---

# A task that adds a phone API route also touches PhoneServer.swift

## Context

During the pickup of telefoontoegang, task 03 (push notifications) listed `AppDelegate.swift`, `PhoneBridge.swift`, `app.js` and `sw.js` under **Raakt**. It needed two new routes, `GET /api/push/key` and `POST /api/push/subscribe`. The subagent stopped before writing code, because without them the acceptance curl could not pass. That was the right call. HP then widened Raakt to `PhoneServer.swift`, limited to those two routes. One round trip was lost.

## Guidance

All HTTP routing of the phone server is one `switch (method, request.path)` in `PhoneServer.handleRequest` (`Sources/Maestro/PhoneServer.swift`). There is no generic hook that `PhoneBridge` can use instead: an unknown `POST` falls through to 404, and an unknown `GET` goes to the static file lookup, which also returns 404. So a new endpoint always takes a `case` in that switch, next to the bridge method that does the work.

When you write a plan unit or handoff task that adds a phone endpoint, put `Sources/Maestro/PhoneServer.swift` in its Raakt list, scoped to the new routes. The route is a one-line `case` that calls `act(body) { ... }` or `MainActor.run { bridge.... }`, so the scope stays small.

## When to Apply

- Every new or renamed `/api/...` route for the phone.
- Not for a change that only alters the answer of an existing route: that stays in `PhoneBridge.swift`.

## Examples

```swift
case ("GET", "/api/push/key"): return reply(await MainActor.run { [bridge] in bridge.pushKey() })
```

## Related

- `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`
- In HP's shell `cp` asks before it overwrites. When copying files between worktrees from an agent, use `/bin/cp -f`, or the command hangs on the prompt.
