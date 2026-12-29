---
title: A Swift red commit that does not compile proves nothing; switch the behaviour off instead
date: 2026-12-29
category: workflow-issues
module: testing
problem_type: workflow_issue
component: testing_framework
severity: low
applies_when:
  - "A TDD unit in Swift adds tests that use types, cases or fields that do not exist yet"
  - "/verify step 1b asks for evidence that each new test fails without the production change"
tags: [tdd, red-green, swift-test, verify, mutation, evidence]
---

# A Swift red commit that does not compile proves nothing; switch the behaviour off instead

## Context

In feat/alles-vanaf-de-ipad the new tests in `Tests/MaestroCoreTests/ChoiceScreenTests.swift` and `PhoneAPITests.swift` used `PhoneChoice.checked`, `ChoiceScreen.Action.next`, `.key(PhoneKey)` and `PhoneKeysRequest`. Committed red before the implementation, `swift build --build-tests` only said `value of type 'PhoneChoice' has no member 'checked'`. That is the Swift version of an `ImportError`: it shows the API is missing, not that any assertion guards the behaviour. The reconstruction that `/verify` describes does not help either: `git stash push -- <source files>` removes the types again, so the tests fail on the same compile error.

## Guidance

Keep the new types and switch off only the behaviour, then run the tests:

1. Make small edits that undo what the change does but leave every new name compiling. In this branch: `if case .key = action { return .refuse }`, `.next` always `.conflict`, a question with check boxes back to `.answerOnMac`, one `PhoneKey` returning its raw value instead of its bytes, and `index` required again when decoding `PhoneChooseRequest`.
2. `swift test`: every new test must fail with `Expectation failed` or a decoding error on its own assertion. Here that was 15 issues across all new tests.
3. `git checkout -- <those source files>` (they were committed, so nothing is lost) and run `swift test` again: green.

Report it as the red evidence instead of the compile failure. A new test that stays green under these edits guards nothing and must be rewritten.

## When to Apply

Whenever a Swift test needs new API to compile. When the test only uses existing API, the normal red commit against unchanged main is real evidence and this is not needed.
