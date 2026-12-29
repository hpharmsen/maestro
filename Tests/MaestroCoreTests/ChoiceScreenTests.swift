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

/// A single multi-select question as Claude Code 2.1.319 shows it: a tab bar and a `Submit` row.
private let singleMultiSelect = rows("""
    ←  ☒ Groenten  ✔ Submit  →

    Welke groenten moeten er gezaaid worden?

    ❯ 1. [✔] Carrot
             Wortels zaaien.
      2. [ ] Leek
             Prei zaaien.
      3. [ ] Type something
         Submit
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

/// Three single-select questions; `bar` is the tab bar, the first `☐` is the tab on screen.
private func gardenTab(_ bar: String, _ question: String, _ options: [(String, String)]) -> [String] {
    rows("""
     > Stel drie vragen over de tuin
    \(rule(122))
    \(bar)

    \(question)

    ❯ 1. \(options[0].0)
         \(options[0].1)
      2. \(options[1].0)
         \(options[1].1)
      3. \(options[2].0)
         \(options[2].1)
      4. Type something.
    \(rule(122))
      5. Chat about this

    Enter to select · Tab/Arrow keys to navigate · Esc to cancel
    """)
}

private let gardenFirst = gardenTab("←  ☐ Groenten  ☐ Pad  ☐ Hek  ✔ Submit  →", "Welke groente wil je zaaien?", [
    ("Carrot", "Wortel: makkelijk te zaaien, oogst na zo'n 10 tot 12 weken."),
    ("Leek", "Prei: winterhard, lange teelt, oogst tot diep in de winter."),
    ("Kale", "Boerenkool: sterk en koudebestendig, wordt lekkerder na vorst."),
])

private let gardenSecond = gardenTab("←  ☒ Groenten  ☐ Pad  ☐ Hek  ✔ Submit  →", "Van welk materiaal moet het tuinpad worden?", [
    ("Brick", "Baksteen: duurzaam en klassiek, wel meer werk om te leggen."),
    ("Gravel", "Grind: goedkoop, snel aan te leggen en waterdoorlatend."),
    ("Wood", "Hout: warme, natuurlijke uitstraling, vraagt wat onderhoud."),
])

private let gardenReview = rows("""
     > Stel drie vragen over de tuin
    \(rule(122))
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

private func choice(_ reading: ChoiceScreen.Reading) -> (PhoneChoice, String?)? {
    if case let .choice(choice, key) = reading { (choice, key) } else { nil }
}

// MARK: - Read

@Test func askUserQuestionGivesTheQuestionAndItsRealOptionsInOrder() throws {
    let (found, key) = try #require(choice(ChoiceScreen.read(askColor())))
    #expect(found.question == "Welke kleur moet het tuinhek krijgen?")
    #expect(found.labels == ["Red", "Green", "Blue"])
    #expect(found.step == nil)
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

@Test func aTabOfSeveralQuestionsIsAChoiceWithItsStep() throws {
    let (first, key) = try #require(choice(ChoiceScreen.read(gardenFirst)))
    #expect(first.question == "Welke groente wil je zaaien?")
    #expect(first.labels == ["Carrot", "Leek", "Kale"])
    #expect(first.step == "Vraag 1 van 3 · Groenten")
    #expect(first.freeText)
    #expect(first.fingerprint == ChoiceScreen.fingerprint(question: first.question, labels: first.labels))
    #expect(key == "4")
    let (second, _) = try #require(choice(ChoiceScreen.read(gardenSecond)))
    #expect(second.step == "Vraag 2 van 3 · Pad")
    #expect(second.fingerprint != first.fingerprint)
}

@Test func theReviewIsAChoiceWithTheAnswersAndNoFreeText() throws {
    let (review, key) = try #require(choice(ChoiceScreen.read(gardenReview)))
    #expect(review.question == "Groenten: Snijbiet\nPad: Gravel\nHek: Red")
    #expect(review.labels == ["Submit answers", "Cancel"])
    #expect(key == nil)
    #expect(!review.freeText)
    let (older, _) = try #require(choice(ChoiceScreen.read(reviewAnswers)))
    #expect(older.question == "Groenten: Carrot, Kale\nPad: Brick")
}

@Test func aReviewRowAboveALiveQuestionOrInTheChatIsNoReview() throws {
    let (found, _) = try #require(choice(ChoiceScreen.read(Array(gardenReview.dropLast(2)) + askColor())))
    #expect(found.question == "Welke kleur moet het tuinhek krijgen?")
    #expect(ChoiceScreen.read([" ⏺ Het scherm heet zo:", "", "   Review your answers", ""] + prompt) == .nothing)
}

@Test func onTheReviewTextIsRefusedACommandConflictsAndADigitSubmits() throws {
    let screen = ChoiceScreen.read(gardenReview)
    let (review, _) = try #require(choice(screen))
    #expect(decide(shown: review.fingerprint, screen: screen, .text) == .refuse)
    #expect(decide(shown: review.fingerprint, screen: screen, .command) == .conflict)
    #expect(decide(shown: review.fingerprint, screen: screen, .choose(0)) == .keys("1"))
}

@Test func textInATabGoesToItsFreeTextField() throws {
    let screen = ChoiceScreen.read(gardenSecond)
    let (tab, _) = try #require(choice(screen))
    #expect(decide(shown: tab.fingerprint, screen: screen, .text) == .freeText(key: "4"))
}

@Test(arguments: [(multiQuestion, ["Carrot", "Leek", "Kale"], [false, false, false]), (singleMultiSelect, ["Carrot", "Leek"], [true, false])])
func checkBoxesAreAChoiceWithTheirTicks(screen: [String], labels: [String], checked: [Bool]) throws {
    let (found, key) = try #require(choice(ChoiceScreen.read(screen)))
    #expect(found.question == "Welke groenten moeten er gezaaid worden?")
    #expect(found.labels == labels)
    #expect(found.checked == checked)
    #expect(found.step == nil)
    #expect(!found.freeText)
    #expect(key == nil)
}

@Test func anotherTickKeepsTheFingerprint() throws {
    let (before, _) = try #require(choice(ChoiceScreen.read(multiQuestion)))
    let ticked = multiQuestion.map { $0.replacingOccurrences(of: "[ ] Leek", with: "[✔] Leek") }
    let (after, _) = try #require(choice(ChoiceScreen.read(ticked)))
    #expect(after.checked == [false, true, false])
    #expect(after.fingerprint == before.fingerprint)
}

@Test func aPlainChoiceHasNoTicks() throws {
    #expect(try #require(choice(ChoiceScreen.read(askColor()))).0.checked == nil)
}

@Test func aDigitTicksABoxAndNextIsTab() throws {
    let screen = ChoiceScreen.read(multiQuestion)
    let (boxes, _) = try #require(choice(screen))
    #expect(decide(shown: boxes.fingerprint, screen: screen, .choose(1)) == .keys("2"))
    #expect(decide(shown: boxes.fingerprint, screen: screen, .next) == .keys("\t"))
    #expect(decide(shown: shown.fingerprint, screen: screen, .next) == .conflict)
    #expect(decide(shown: shown.fingerprint, screen: ChoiceScreen.read(askColor()), .next) == .conflict)
    #expect(decide(.next) == .conflict)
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

// MARK: - Keys

@Test(arguments: [ChoiceScreen.Reading.trustDialog, .answerOnMac, .panel("Usage"), .nothing, ChoiceScreen.read(askColor())])
func aKeyGoesToAnythingButAPlainPrompt(screen: ChoiceScreen.Reading) {
    #expect(decide(screen: screen, session: false, .key(.down)) == .keys("\u{1b}[B"))
    if screen != .nothing { #expect(decide(screen: screen, .key(.enter)) == .keys("\r")) }
}

@Test func aKeyOnAPlainPromptWithSessionIsRefused() {
    #expect(decide(.key(.esc)) == .refuse)
}

@Test func aKeyOnAnotherPaneConflictsAndOnAShellIsRefused() {
    #expect(decide(now: PaneID("pane-2"), screen: .trustDialog, session: false, .key(.down)) == .conflict)
    #expect(decide(screen: .trustDialog, kind: .shell, .key(.down)) == .refuse)
}

@Test func eachKeyHasItsBytes() {
    let bytes: [PhoneKey: String] = [
        .up: "\u{1b}[A", .down: "\u{1b}[B", .right: "\u{1b}[C", .left: "\u{1b}[D",
        .space: " ", .enter: "\r", .esc: "\u{1b}", .tab: "\t",
    ]
    for (key, sent) in bytes { #expect(key.bytes == sent) }
    for digit in 1...9 { #expect(PhoneKey(rawValue: String(digit))?.bytes == String(digit)) }
    #expect(PhoneKey.allCases.count == 17)
}

@Test func anEmptyTextIsOnlyEnter() {
    #expect(ChoiceScreen.Action(text: "", in: .claude) == .enter)
    #expect(ChoiceScreen.Action(text: "", in: .shell) == .enter)
}

@Test func onlyEnterGoesToAPlainPromptOfClaude() {
    #expect(decide(.enter) == .send)
    #expect(decide(session: false, .enter) == .refuse)
}

@Test func onlyEnterIsRefusedByAShellAndAtAnOpenChoice() {
    #expect(decide(kind: .shell, .enter) == .refuse)
    #expect(decide(shown: shown.fingerprint, screen: ChoiceScreen.read(askColor()), .enter) == .refuse)
    #expect(decide(screen: plan, .enter) == .refuse)
    #expect(decide(shown: ChoiceScreen.panelChoice.fingerprint, screen: .panel("Usage"), .enter) == .refuse)
}

@Test func aSlashIsACommandOnlyForClaude() {
    #expect(ChoiceScreen.Action(text: "/clear", in: .claude) == .command)
    #expect(ChoiceScreen.Action(text: "/usr/bin/true", in: .shell) == .text)
    #expect(ChoiceScreen.Action(text: "ja", in: .claude) == .text)
}

// MARK: - Settings panel

// `/usage` as observed: the panel runs past the bottom of the screen, so its footer `Esc to cancel` is not there.
private let usagePanel = rows("""
     ▝▝   ▝▝   /private/tmp/demo-garden

    \(rule(98, "▔")) You've used 92% of your 5-hour limit · resets 2:10pm (Europe/Madrid) ▔
       Settings  Status   Config   Usage   Stats

       Session

       Total cost:            $0.0000

       Current session
       ██████████████████████████████████████████████▌    93% used
       Resets 2:09pm (Europe/Madrid)

    """)

// `/status` opens the same panel on another tab, with its footer.
private let statusPanel = rows("""
    ❯ /status
    \(rule(98, "▔")) ◐ medium · /effort ▔
       Settings  Status   Config   Usage   Stats

       Version:           2.1.319
       Model:             opus (claude-opus-5-5)

       Esc to cancel
    """)

@Test func theUsagePanelIsShownAsScreenText() {
    #expect(ChoiceScreen.read(usagePanel) == .panel("""
        Settings  Status   Config   Usage   Stats

        Session

        Total cost:            $0.0000

        Current session
        ███████████████████   93% used
        Resets 2:09pm (Europe/Madrid)
        """))
}

@Test(arguments: [("████████████████████                               40% used", "████████              40% used"),
                  ("                                                   0% used", "                      0% used"),
                  ("██████████████████████████████████████████████████ 100% used", "████████████████████  100% used")])
func aUsageBarIsShortEnoughForAPhone(row: String, short: String) {
    #expect(ChoiceScreen.read(["   Settings  Status   Config   Usage   Stats", "", "   " + row]) == .panel("Settings  Status   Config   Usage   Stats\n\n" + short))
}

@Test func theStatusPanelIsShownWithItsFooter() {
    guard case .panel(let text) = ChoiceScreen.read(statusPanel) else { Issue.record("no panel"); return }
    #expect(text.hasPrefix("Settings  Status"))
    #expect(text.hasSuffix("Esc to cancel"))
}

@Test func aTabBarAboveThePromptIsNoPanel() {
    #expect(ChoiceScreen.read(statusPanel + [rule(122), "❯ ", rule(122)]) == .nothing)
}

@Test func closingThePanelSendsEscape() {
    let close = ChoiceScreen.panelChoice
    #expect(close.labels == ["Sluiten"] && !close.freeText)
    #expect(decide(shown: close.fingerprint, screen: ChoiceScreen.read(usagePanel), .choose(0)) == .keys("\u{1b}"))
}

@Test(arguments: [ChoiceScreen.Action.text, .command, .choose(1)])
func anythingElseOnThePanelIsAConflict(action: ChoiceScreen.Action) {
    #expect(decide(shown: ChoiceScreen.panelChoice.fingerprint, screen: ChoiceScreen.read(usagePanel), action) == .conflict)
    #expect(decide(screen: ChoiceScreen.read(usagePanel), action) == .conflict)
}

// MARK: - Permission prompt

private let worktree = "/private/tmp/demo-garden/vegetable-beds/north-side/raised-bed-with-carrots-and-leeks/.worktrees/toekomstbeeld-fase-1"

/// Text in the box of a permission prompt: a `│` in front, cut at the width of the pane.
private func boxed(_ text: String, width: Int = 122) -> [String] {
    stride(from: 0, to: text.count, by: width - 3).map { " │ " + text.dropFirst($0).prefix(width - 3) }
}

/// The permission prompt for entering a worktree outside `.claude/worktrees/`.
private let worktreePermission = rows("""
    ⏺ Entering worktree(demo)

    \(rule(122))
     Tool use
     │ Creates an isolated worktree (via git or configured hooks) and switches the session into it
    \(rule(122, "╌"))
    """) + boxed("Entering worktree(\(worktree))") + [rule(122, "╌")]
    + boxed("permission-root relocation to \"\(worktree)\" — a model-supplied worktree outside .claude/worktrees/") + rows("""

     Do you want to proceed?
     ❯ 1. Yes
       2. No

     Esc to cancel · Tab to amend
    """)

/// The permission prompt for a shell command: the second label wraps over three rows.
private let bashPermission = rows("""
    \(rule(122))
     Bash command
     Maak leeg bestand hello.txt aan
    \(rule(122, "╌"))
     touch hello.txt
     1. dit is geen optie
    \(rule(122, "╌"))
     Do you want to proceed?
     ❯ 1. Yes
       2. Yes, and always allow access to
          /private/tmp/demo-garden/vegetable-beds/north-side/raised-bed-with-carrots-and-leeks-and-kale-and-beans from this
          project
       3. No

     Esc to cancel · Tab to amend
    """)

@Test func aPermissionPromptIsAChoiceWithWhatIsAskedAndNoFreeText() throws {
    let (found, key) = try #require(choice(ChoiceScreen.read(worktreePermission)))
    #expect(found.question == """
        Tool use
        Creates an isolated worktree (via git or configured hooks) and switches the session into it
        Entering worktree(\(worktree))
        permission-root relocation to "\(worktree)" — a model-supplied worktree outside .claude/worktrees/
        Do you want to proceed?
        """)
    #expect(found.labels == ["Yes", "No"])
    #expect(!found.freeText)
    #expect(key == nil)
}

@Test func aNumberedRowInTheCommandOfAPermissionPromptIsNoOption() throws {
    let (found, _) = try #require(choice(ChoiceScreen.read(bashPermission)))
    #expect(found.question == "Bash command\nMaak leeg bestand hello.txt aan\ntouch hello.txt\n1. dit is geen optie\nDo you want to proceed?")
    #expect(found.labels == [
        "Yes",
        "Yes, and always allow access to /private/tmp/demo-garden/vegetable-beds/north-side/raised-bed-with-carrots-and-leeks-and-kale-and-beans from this project",
        "No",
    ])
}

@Test func onAPermissionPromptADigitPicksAndTextIsRefused() throws {
    let screen = ChoiceScreen.read(worktreePermission)
    let shown = try #require(choice(screen)).0.fingerprint
    #expect(decide(shown: shown, screen: screen, .choose(1)) == .keys("2"))
    #expect(decide(shown: shown, screen: screen, .text) == .refuse)
    #expect(decide(screen: screen, .text) == .conflict)
}
