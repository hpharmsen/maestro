import Testing
@testable import MaestroCore

// Screens as observed with Claude Code 2.1.319 (docs/architecture.md, 'Choices on screen'), 122 columns wide.

private func rows(_ text: String) -> [String] { text.components(separatedBy: "\n") }
private func rule(_ count: Int, _ char: Character = "─") -> String { String(repeating: char, count: count) }

private let trustDialog = rows("""
     Accessing workspace:

     /private/tmp/demo-garden

     Quick safety check: Is this a project you created or one you trust? (Like your own code, a well-known open source
     project, or work from your team). If not, take a moment to review what's in this folder first.

     Claude Code'll be able to read, edit, and execute files here.

     Security guide

     ❯ No, exit
       Yes, I trust this folder

     Enter to confirm · Esc to cancel
    """)

private func askColor(_ question: String = "Welke kleur moet het tuinhek krijgen?") -> [String] {
    rows("""
     > Vraag me welke kleur het hek moet krijgen

      ☐ Hekkleur

    \(question)

    ❯ 1. Red
         Het tuinhek wordt rood.
      2. Green
         Het tuinhek wordt groen.
      3. Blue
         Het tuinhek wordt blauw.
      4. Type something.
    \(rule(122))
      5. Chat about this

    Enter to select · ↑/↓ to navigate · Esc to cancel
    """)
}

/// The same question 30 columns wide: question and footer wrap.
private let askColorNarrow = rows("""
     ☐ Hekkleur

    Welke kleur moet het tuinhek
    krijgen?

    ❯ 1. Red
         Het tuinhek wordt rood.
      2. Green
         Het tuinhek wordt groen.
      3. Blue
         Het tuinhek wordt blauw.
      4. Type something.
    \(rule(30))
      5. Chat about this

    Enter to select · ↑/↓ to
    navigate · Esc to cancel
    """)

/// Plan approval; `width` is the width of the box, 120 in a pane of 122 columns.
private let planApproval = rows("""
       Ready to code?

       Here is Claude's plan:
      \(rule(118, "╌"))
       Plan: NOTES.md toevoegen
       1. Maak NOTES.md aan
       2. Zet er vijf planten in
      \(rule(118, "╌"))

      \(rule(118))
       Claude has written up a plan and is ready to execute. Would you like to proceed?

       ❯ 1. Yes, and switch to BYPASS PERMISSIONS (no further prompts) for this session
         2. Yes, manually approve edits
         3. Tell Claude what to change
            shift+tab to approve with this feedback

       ctrl+g to edit in Vim · ~/.claude/plans/demo-plan.md
    """)

/// The same approval 60 columns wide: question, first label and description wrap.
private let planApprovalNarrow = rows("""
       Ready to code?

       Here is Claude's plan:
      \(rule(58, "╌"))
       Plan: NOTES.md toevoegen
       1. Maak NOTES.md aan
      \(rule(58, "╌"))

      \(rule(58))
       Claude has written up a plan and is ready to execute.
       Would you like to proceed?

       ❯ 1. Yes, and switch to BYPASS PERMISSIONS (no further
            prompts) for this session
         2. Yes, manually approve edits
         3. Tell Claude what to change
            shift+tab to approve with this feedback and some
            more words

       ctrl+g to edit in Vim · ~/.claude/plans/demo-plan.md
    """)

private let multiQuestion = rows("""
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
    \(rule(122))
      5. Chat about this

    Enter to select · Tab/Arrow keys to navigate · Esc to cancel
    """)

private let singleMultiSelect = rows("""
     ☐ Groenten

    Welke groenten moeten er gezaaid worden?

    ❯ 1. [✔] Carrot
             Wortels zaaien.
      2. [ ] Leek
             Prei zaaien.
      3. [ ] Type something
         Next
    \(rule(122))
      4. Chat about this

    Enter to select · ↑/↓ to navigate · Esc to cancel
    """)

private let reviewAnswers = rows("""
    ←  ☒ Groenten  ☒ Pad  ✔ Submit  →

    Review your answers

     ● Welke groenten moeten er gezaaid worden?
       → Carrot, Kale
     ● Van welk materiaal moet het tuinpad worden?
       → Brick

    Ready to submit your answers?

    ❯ 1. Submit answers
      2. Cancel
    """)

private let prompt = rows("""
     > Maak een lijst van planten
     ⏺ Klaar: NOTES.md heeft vijf planten.

    \(rule(122))
    ❯
    \(rule(122))
      ⏵⏵ bypass permissions on (shift+tab to cycle)
    """)

/// HP scrolled Claude on the Mac one step: the footer is replaced.
private let askScrolled = Array(askColor().dropLast()) + ["Jump to bottom (click) ↓"]

private func choice(_ reading: ChoiceScreen.Reading) -> (PhoneChoice, String)? {
    if case let .choice(choice, key) = reading { (choice, key) } else { nil }
}

// MARK: - Read

@Test func askUserQuestionGivesTheQuestionAndItsRealOptionsInOrder() throws {
    let (found, key) = try #require(choice(ChoiceScreen.read(askColor())))
    #expect(found.question == "Welke kleur moet het tuinhek krijgen?")
    #expect(found.labels == ["Red", "Green", "Blue"])
    #expect(key == "4")
}

@Test func planApprovalGivesTwoButtonsAndTheFreeTextKey() throws {
    let (found, key) = try #require(choice(ChoiceScreen.read(planApproval)))
    #expect(found.question == "Claude has written up a plan and is ready to execute. Would you like to proceed?")
    #expect(found.labels == ["Yes, and switch to BYPASS PERMISSIONS (no further prompts) for this session", "Yes, manually approve edits"])
    #expect(key == "3")
}

@Test func theTrustDialogIsNeverAChoice() {
    #expect(ChoiceScreen.read(trustDialog) == .trustDialog)
}

@Test func aPlainPromptGivesNothing() {
    #expect(ChoiceScreen.read(prompt) == .nothing)
    #expect(ChoiceScreen.read([]) == .nothing)
    #expect(ChoiceScreen.read(["", "   "]) == .nothing)
}

@Test(arguments: [(askColor(), askColorNarrow), (planApproval, planApprovalNarrow)])
func aNarrowerPaneGivesTheSameLabelsAndFingerprint(wide: [String], narrow: [String]) throws {
    let (a, _) = try #require(choice(ChoiceScreen.read(wide)))
    let (b, _) = try #require(choice(ChoiceScreen.read(narrow)))
    #expect(a == b)
}

@Test func sameLabelsWithAnotherQuestionGiveAnotherFingerprint() throws {
    let (a, _) = try #require(choice(ChoiceScreen.read(askColor())))
    let (b, _) = try #require(choice(ChoiceScreen.read(askColor("Welke kleur moet de schuur krijgen?"))))
    #expect(a.labels == b.labels)
    #expect(a.fingerprint != b.fingerprint)
    #expect(a.fingerprint == ChoiceScreen.fingerprint(question: a.question, labels: a.labels))
}

@Test(arguments: [multiQuestion, singleMultiSelect, reviewAnswers])
func severalAnswersOrQuestionsGoToTheMac(screen: [String]) {
    #expect(ChoiceScreen.read(screen) == .answerOnMac)
}

@Test func aScrolledBackPaneShowsNoChoice() {
    #expect(ChoiceScreen.read(askScrolled) == .nothing)
}

@Test func aPastedFreeTextAnswerIsNoLongerAChoice() {
    let typing = askColor().map { $0 == "  4. Type something." ? "❯ 4. A small apple tree" : $0.replacingOccurrences(of: "❯ 1.", with: "  1.") }
    #expect(ChoiceScreen.read(typing) == .answerOnMac)
}

@Test func keysForAnOptionAreItsDigit() {
    #expect(ChoiceScreen.keys(forOption: 0) == "1")
    #expect(ChoiceScreen.keys(forOption: 2) == "3")
}

// MARK: - Decide

private let pane = PaneID("pane-1")
private let shown = choice(ChoiceScreen.read(askColor()))!.0
private let plan = ChoiceScreen.read(planApproval)
private let planShown = choice(plan)!.0

private func decide(
    now: PaneID? = pane, shown: String? = nil, screen: ChoiceScreen.Reading = .nothing,
    session: Bool = true, kind: PaneKind = .claude, _ action: ChoiceScreen.Action
) -> ChoiceScreen.Decision {
    ChoiceScreen.decide(paneThen: pane, paneNow: now, fingerprintThen: shown, screen: screen, hasSession: session, kind: kind, action: action)
}

@Test func aChoiceOnTheSameScreenSendsItsDigit() {
    #expect(decide(shown: shown.fingerprint, screen: ChoiceScreen.read(askColor()), .choose(1)) == .keys("2"))
}

@Test func aChoiceOutOfRangeIsRefused() {
    #expect(decide(shown: shown.fingerprint, screen: ChoiceScreen.read(askColor()), .choose(3)) == .refuse)
    #expect(decide(shown: shown.fingerprint, screen: ChoiceScreen.read(askColor()), .choose(-1)) == .refuse)
}

@Test func aChoiceForAnotherScreenIsAConflict() {
    let other = ChoiceScreen.read(askColor("Welke kleur moet de schuur krijgen?"))
    #expect(decide(shown: shown.fingerprint, screen: other, .choose(1)) == .conflict)
}

@Test(arguments: [ChoiceScreen.Action.text, .command, .choose(0)])
func anActionOnAPaneThatMovedIsAConflict(action: ChoiceScreen.Action) {
    #expect(decide(now: PaneID("pane-2"), action) == .conflict)
    #expect(decide(now: nil, action) == .conflict)
    #expect(decide(now: nil, kind: .shell, action) == .conflict)
}

@Test func textOnAShownPlanApprovalGoesToTheFreeTextField() {
    #expect(decide(shown: planShown.fingerprint, screen: plan, .text) == .freeText(key: "3"))
    #expect(decide(shown: planShown.fingerprint, screen: plan, .command) == .conflict)
}

@Test func textWithoutAShownChoiceWhileOneIsOpenIsAConflict() {
    #expect(decide(screen: plan, .text) == .conflict)
}

@Test func aChoiceThatClosedIsAConflict() {
    #expect(decide(shown: shown.fingerprint, .text) == .conflict)
    #expect(decide(.choose(0)) == .conflict)
}

@Test(arguments: [ChoiceScreen.Action.text, .command])
func textOrCommandOnAPlainPromptIsSent(action: ChoiceScreen.Action) {
    #expect(decide(action) == .send)
}

@Test(arguments: [ChoiceScreen.Action.text, .command, .choose(0)])
func aPaneThatTakesNoInputRefuses(action: ChoiceScreen.Action) {
    #expect(decide(session: false, action) == .refuse)
    #expect(decide(screen: .trustDialog, action) == .refuse)
    #expect(decide(screen: .answerOnMac, action) == .refuse)
}

@Test(arguments: [ChoiceScreen.Reading.nothing, .trustDialog, .answerOnMac, ChoiceScreen.read(askColor())])
func aShellTakesTextWhateverTheScreen(screen: ChoiceScreen.Reading) {
    #expect(decide(screen: screen, session: false, kind: .shell, .text) == .send)
    #expect(decide(screen: screen, kind: .shell, .command) == .refuse)
    #expect(decide(screen: screen, kind: .shell, .choose(0)) == .refuse)
}

@Test func aSlashIsACommandOnlyForClaude() {
    #expect(ChoiceScreen.Action(text: "/clear", in: .claude) == .command)
    #expect(ChoiceScreen.Action(text: "/usr/bin/true", in: .shell) == .text)
    #expect(ChoiceScreen.Action(text: "ja", in: .claude) == .text)
}
