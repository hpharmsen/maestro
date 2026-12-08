# Context: telefoontoegang

Plan: `docs/plans/2026-12-08-007-feature-telefoontoegang-plan.md`. De waarnemingen van de spike staan in `docs/architecture.md`, secties "Choices on screen, as observed with Claude Code 2.1.319" en "Phone access, as observed with Tailscale 1.106.3". Lees die voor je aan U6 of U8 begint; ze gaan voor op het plan waar ze verschillen.

## Beslissingen onderweg (staan niet in het plan)

- **Kiezen gaat met een cijfertoets** (AskUserQuestion en plan-goedkeuring kiezen meteen, zonder Enter). De pijltjesroute en de applicatiecursor-invoer uit KTD6/U3 zijn vervallen. `ChoiceScreen.keys(forOption:)` geeft het cijfer.
- **Plakken plus Enter in een open plan-goedkeuring keurt het plan goed en zet bypass aan.** Tekst bij een open keuze gaat dus altijd via `ChoiceScreen.Decision.freeText(key:)`: eerst die toets, dan plakken, dan Enter na 100 ms. Gebruik bij elke Enter de `unless:`-controle van `SessionManager.send` (U10) met een nieuwe `ChoiceScreen.read`.
- **Scrollt HP een Claude-pane terug op de Mac**, dan staat de vraag niet meer op het levende scherm; `ChoiceScreen.read` geeft dan geen keuze en `decide` 409. Zo laten.
- **`tailscale serve` laat een `Host` van de client ongewijzigd door.** Alleen `Tailscale-User-Login` (door Tailscale vervangen) bewijst dat een verzoek via Tailscale kwam. `PhoneRequestGuard` controleert beide; laat dat zo. HP is hierover ingelicht.
- **Dubbele typen opgeruimd:** `PanePlace` is `PhonePaneRef` geworden, `PhonePushSubscription` is `PushSubscription` (uit `WebPush.swift`). Nog over: `ChatMessage` (TranscriptReader, U2) en `PhoneChatMessage` (PhoneAPI, U5) zijn bijna gelijk. Voeg ze in taak 01 samen (maak `ChatMessage` `Codable` met een ISO 8601-tijd en laat `PhoneChatMessage` vallen, of omgekeerd); kies één.
- **`PhoneChatMessage.time`** gebruikt nu de standaard `Date`-codering van `JSONEncoder`; de web-app heeft ISO 8601 nodig. Regel dat in de server of bij het samenvoegen.
- **U10-API's die de brug gebruikt:** `SessionManager.pane(at:in:)`, `conversation(of:)`, `screen(of:)` (regels plus applicationCursor), `type(_:inShell:)`, `send(_:to:submit:takeFocus:unless:)`; `MainWindowController.select(_:alertWhenFolderGone:) -> Bool`, `openIssue(_:alertWhenFolderGone:) -> IssueOpening` (`.opened(PaneRef)`, `.busy`, `.unknown(String)`, `.folderGone`), `closing: Set<Project.ID>`.
- **Core-API's:** `ChatCache` (actor) en `TranscriptReader.chat(projectPath:session:)`; `PhoneHome.init(projects:status:waiting:issues:commands:entry:)`; `PhoneRequestGuard.check(...)` en `ownLogin(fromStatus:)`; `WebPush(supportFolder:send:retryDelay:)`, `WebPush.topic(for: PhonePaneRef)`, `PushSubscriptions.add/load/remove`; `PushThrottle` (`phoneAsked()`, `shouldNotify(_:)`).

## Doodlopende wegen

- **Drie subagents in één worktree** werkt niet in dit pakket (één testtarget). Per parallelle unit een eigen `git worktree add --detach`, zie `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`. Taken 01 en 02 zijn file-disjunct en kunnen zo naast elkaar.
- **`swift test` onder parallelle builds:** `aTimeoutThrowsWithinASecondAndEndsTheProcess` faalt dan (1,75 s in plaats van < 1 s). Geen regressie; draai met `--skip aTimeoutThrowsWithinASecond` of los.
- **MagicDNS lost de `.ts.net`-naam niet op op de Mac zelf.** Testen via Tailscale vanaf de Mac: `curl --resolve <naam>:443:<tailscale-ip-van-de-mac> https://<naam>/`.
- **Een modale `NSAlert` is niet te bedienen vanuit een debug-haak** (de timer vuurt niet in modal mode). Bewijs het alert-pad met `sample <pid>` (main thread in `runModal`), zoals U10 deed.

## Draaien en testen

- Testrun altijd met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` (stub) en, na taak 01, `MAESTRO_PORT`; nooit `./runlocal.sh` of `open`, HP's eigen Maestro draait. Zie `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`.
- Een echte Claude-sessie in een scratch-folder laat een map in `~/.claude/projects/`, een trust-regel in `~/.claude.json` en soms een plan in `~/.claude/plans/` achter. Ruim alle drie op (naar de Prullenbak, `~/.claude.json` JSON-bewust en daarna weer mode 600).

## Openstaande vragen aan HP

- Geen. U8 heeft HP nodig voor één echte melding op de iPhone en voor het bestand `push-contact`.
