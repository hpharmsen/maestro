---
title: Time a process in Swift Testing with a thread of its own, not around an await
date: 2026-12-30
category: workflow-issues
module: testing
problem_type: workflow_issue
component: testing_framework
severity: medium
applies_when:
  - "A Swift test asserts an upper bound on how long something takes (a timeout, a cancellation)"
  - "A test passes alone but fails now and then in the full `swift test` run"
tags: [swift-testing, flaky, timing, cooperative-pool, gcd, subprocess]
---

# Time a process in Swift Testing with a thread of its own, not around an await

## Context

`aTimeoutThrowsWithinASecondAndEndsTheProcess` in `Tests/MaestroCoreTests/SubprocessTests.swift` failed in about half of the full runs on `outcome.seconds < 1`, and never alone (0.54 seconds). The hook that guards merging runs `swift test`, so it blocked a release.

Two separate causes were behind it:

1. **A real bug.** `Subprocess` put its timeout timer on the same concurrent queue as the blocking reads on the pipes. GCD gives such a queue a limited number of threads (about 64). With 50 calls at once (100 blocked reads) a timeout of 0.5 seconds fired after 2.7 seconds. The timer now has a serial queue of its own, which gets its own thread.
2. **The test measured the wrong time.** Swift Testing starts all 900 tests at once on the cooperative pool (8 threads on this Mac). A test that resumes after an `await` waits in that queue. A plain `Task.sleep(for: .milliseconds(100))` in the full run took up to 4.4 seconds. Nothing blocked the pool; it was just full.

## What did not find it

- A busy processor: 16 `yes > /dev/null` processes beside the single test changed nothing (0.54 seconds).
- Fixing cause 1 alone: the old test kept failing, 4 out of 6 runs.

What did: a probe `Task.sleep(100 ms)` before and after the call, printed in the full run. A slow probe means the time is lost in the test runner, not in the code.

## Guidance

- Measure the moment the thing under test happens on a thread outside the cooperative pool. `EndWatch` in `SubprocessTests.swift` reads the pid file the shell writes, and polls `kill(pid, 0)` on `Thread.detachNewThread` every 5 ms. The test then asserts on that time.
- A lower bound around an `await` is safe (the wait only adds time); an upper bound is not.
- To separate the two kinds of slowness, run the probe above first. A slow probe points at the test runner; a fast probe with a slow call points at the code.
- A queue that runs blocking reads must not also run timers or anything else that has to happen on time.
