---
title: Knoppen zonder Enter, Janitor-icoon en een tab Issue op de telefoon - Plan
type: feat
date: 2026-12-26
topic: telefoon-knoppen-en-issue-tab
execution: code
verified_at: 346ec3ed21027acae2b9538ce1c63260c78c37c7
---

# Knoppen zonder Enter, Janitor-icoon en een tab Issue op de telefoon - Plan

## Doel

Vijf dingen. "Telefoon" is de webapp in `Support/Web`, op iPhone en iPad.

1. Telefoon: een tik op een knop van de commandobalk zet het commando klaar bij Claude, zonder Enter en met een spatie erachter. Een iPad heeft geen Shift-klik, dus de keuze van de Mac (klik stuurt, Shift-klik zet klaar) bestaat daar niet.
2. Telefoon: de rij Janitor in het overzicht krijgt het icoon met de bezem, in kleur als er issues open staan en grijs als er geen zijn, zoals de tegel op de Mac.
3. Telefoon: een tik op een Janitor-issue geeft het project een extra tab **Issue** met het issue-scherm. Die tab staat direct open. `/janitor <nr>` staat intussen klaar bij Claude, zonder Enter.
4. Mac en telefoon: voordat `/janitor <nr>` op de invoerregel van Claude komt, wordt die regel leeggemaakt.
5. Mac en telefoon: om tekst die HP plakt staan in het gesprek de regels `<pasted_content id="6511">` en `</pasted_content id="6511">`. Die regels gaan weg; de geplakte tekst blijft.

## Gedrag

### Knop van de commandobalk op de telefoon

- De telefoon stuurt `POST /api/send` met `text` gelijk aan het commando plus een spatie en `submit: false`. De tekst komt op de invoerregel van Claude op de Mac, niet in het veld 'Bericht aan Claude' op de telefoon.
- De regel dat een knop nooit een open keuze beantwoordt blijft: de tekst begint met `/` en telt dus als commando (`ChoiceScreen.Action(text:in:)`).
- Wat HP daarna in het veld typt en stuurt, komt achter het commando en gaat met Enter weg.
- **Stuur** met een leeg veld stuurt bij een Claude-pane zonder open keuze alleen Enter. Zo gaat een commando zonder argumenten, zoals `/clear`, weg met een tik op de knop en een tik op **Stuur**. Bij een open keuze en bij een shell doet **Stuur** met een leeg veld niets, zoals nu.
- Op de Mac verandert niets: een klik stuurt, Shift-klik zet klaar.

### Janitor-icoon in het overzicht

- De rij Janitor krijgt vooraan het icoon van 36 bij 36 pixels, met dezelfde vorm als een projecticoon (klasse `.icon`).
- Het icoon is de bezem op rood van `JanitorTile` in `Sources/Maestro/TilesBarView.swift`, als bestand `Support/Web/janitor.svg`.
- Zonder open issues: grijs en half doorzichtig (`filter: grayscale(1); opacity: .45`), en de naam in de gedempte kleur. Met open issues: in kleur.

### Tab Issue op de telefoon

- `GET /api/home` geeft per project `issue`: het nummer van het issue waarvan de Mac het issue-paneel voor dat project toont, of niets.
- Een project met `issue` krijgt op de telefoon een tab **Issue** tussen de panes en **Bestanden**. De tab heeft de route `#/p/<project>/issue`.
- Een tik op een issue in de lijst doet `POST /api/janitor/open` zoals nu en gaat daarna naar `#/p/<project>/issue` in plaats van naar de Claude-pane.
- De tab toont het issue in een `iframe` met `src="/api/janitor/issue?project=<id>"`. Dat is de html van `janitor show <nr> --html`, dezelfde die `IssuePaneView` op de Mac toont.
- De mail komt van buiten. Het antwoord van die route krijgt daarom een eigen Content-Security-Policy: `default-src 'none'; style-src 'unsafe-inline'; img-src data:; frame-ancestors 'self'; sandbox allow-popups allow-popups-to-escape-sandbox`, en `X-Frame-Options: SAMEORIGIN`. Er draait geen script in. De server zet `<base target="_blank">` in de html, zodat een link in een nieuw tabblad opent: direct na `<head>`, en zonder `<head>` na de doctype. Nooit voor de doctype, want dan verschuift de opmaak van de mail.- Kan de html niet gelezen worden, dan geeft de route een pagina met de zin "Het issue kon niet geladen worden".
- Sluit HP het issue-paneel op de Mac, dan verdwijnt `issue` uit het project. De telefoon gaat dan van de tab Issue terug naar het project.

### Invoerregel leegmaken voor een issue

- `MainWindowController.prefill(_:in:)` is de enige plek waar `/janitor <nr>` op de invoerregel komt, ook voor een tik op de telefoon. Daar gaat het leegmaken voor.
- Leegmaken is Ctrl+U (`\u{15}`), vier keer achter elkaar getypt. Daarna, na dezelfde korte wachttijd die `TerminalPaneView.submit` gebruikt (0,1 seconde), wordt de tekst geplakt. Vier keer omdat een eerder klaargezet issue twee regels beslaat (`/janitor <nr>` plus een lege regel).
- Het leegmaken geldt alleen voor het issue. Een knop van de commandobalk en een bijlage komen achter wat er al staat, zoals nu.

### Geplakte tekst in het gesprek

- Claude Code bewaart een geplakte tekst in het gespreksbestand als `<pasted_content id="6511">`, een regeleinde, de tekst, een regeleinde en `</pasted_content id="6511">`. Het id is een korte code van cijfers en letters, zoals `6511` of `991f`.
- `TranscriptLine` haalt in een bericht van HP elke regel weg die alleen uit zo'n open- of sluittag bestaat. De tekst ertussen blijft staan. Een bericht dat daarna leeg is, valt weg.
- Dit geldt voor de chat op de telefoon en voor de samenvatting op de Mac: beide lezen `TranscriptLine`.
- Een bericht van Claude blijft zoals het is, ook als het woord `pasted_content` erin staat.

## API

| Route | Vraag | Antwoord |
|---|---|---|
| `GET /api/home` | - | elk project in `running` en `active` krijgt `issue` (tekst, weggelaten zonder issue-paneel) |
| `GET /api/janitor/issue?project=<uuid>` | - | 200 `text/html` met de eigen policy hierboven; 404 als het project geen issue-paneel heeft; 400 bij een onvolledige vraag |
| `POST /api/send` | `text` mag leeg zijn | bij een lege `text` wordt niets geplakt; met `submit` volgt alleen Enter. Een lege `text` voor een shell of bij een open keuze geeft 422 |

## Units

| Unit | Wat | Test |
|---|---|---|
| U1 Geplakte tekst | `Format` in `TranscriptReader.swift` krijgt een functie die de tagregels uit een bericht van HP haalt; `TranscriptLine` roept die aan voor de `slashCommand`-stap | `TranscriptReaderTests`: een bericht met open- en sluittag om twee regels tekst geeft alleen die twee regels; een bericht met tekst voor en na het geplakte blok houdt alles behalve de tagregels; een bericht van alleen tags valt weg; een bericht van Claude met `<pasted_content id="1">` op een eigen regel blijft ongewijzigd |
| U2 Invoerregel leegmaken | `JanitorIssue.clearPrompt` (de vier Ctrl+U) in `IssueRouting.swift`; `TerminalPaneView.prefill` krijgt `clearingFirst` en slaat het plakken over bij een lege tekst; `SessionManager.prefill` geeft `clearingFirst` door; `MainWindowController.prefill(_:in:)` gebruikt het | Eerste controle van deze unit, voor de code: in een echte Claude-pane van een testrun (zie `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`) tekst van twee regels op de invoerregel zetten en vaststellen hoeveel keer Ctrl+U die leegmaakt, en dat Ctrl+U op een lege regel niets kwaads doet. Klopt vier niet, dan wordt het getal aangepast; werkt Ctrl+U niet over regels heen, dan stopt de unit en gaat de vraag naar HP. `IssueRoutingTests`: `clearPrompt` is vier keer `\u{15}`. Daarna met de hand: issue openen terwijl er tekst op de invoerregel staat geeft alleen `/janitor <nr>` |
| U3 Server voor de tab Issue | `PhoneProject.issue`; `MainWindowController` geeft het nummer van het issue-paneel van een project; `PhoneBridge.home` vult het en `PhoneBridge.issueHTML` haalt de html; `PhoneServer` krijgt de route, de eigen policy en `janitor.svg` in de lijst van webbestanden. `IssuePaneView` bewaart zijn nummer en zijn html niet: het nummer is `info.issue(id)` zolang `issuePanes[id]` bestaat, en de html komt per vraag opnieuw uit `JanitorState.html` (een aanroep van `janitor show`, tot 15 seconden), dus de route wacht daarop zoals `/api/janitor/close`. De parameter `policy` van `PhoneServer.response` vervangt alleen de Content-Security-Policy; `response` krijgt er een manier bij om ook `X-Frame-Options` te vervangen | `PhoneAPITests`: `PhoneProject` met `issue` codeert het veld en zonder laat het weg. Met de hand in een testrun: `curl '…/api/janitor/issue?project=<id>'` geeft de html met de policy in de headers en 404 voor een project zonder paneel; `curl` van `POST /api/send` met lege `text` en `submit: true` verstuurt wat op de invoerregel staat |
| U4 Webapp | `commandButton` stuurt commando plus spatie zonder Enter; `send` krijgt `submit` als argument; **Stuur** met leeg veld; het icoon in de rij Janitor; de tab Issue, de route `issue` en de `iframe`, die één keer gebouwd wordt en niet bij elke vraag naar `/api/home` opnieuw laadt; `openIssue` gaat naar de tab. `projectTop` neemt `project.issue` op in de vergelijking die bepaalt of de tabs opnieuw getekend worden. De stub in `conftest.py` krijgt een eigen antwoord voor `/api/janitor/issue` | Playwright in `Tests/Web`: een tik op een knop geeft een POST naar `/api/send` met `text` `'/hp:build '` en `submit` `false`; **Stuur** met leeg veld bij Claude geeft `text` `''` en `submit` `true`, bij een open keuze en bij een shell geen POST; de rij Janitor heeft een `img` met `janitor.svg`, met klasse `idle` bij nul issues en zonder bij één; een project met `issue` heeft een tab Issue, de route toont een `iframe` met de juiste `src`; een tik op een issue eindigt op `#/p/<id>/issue`; verdwijnt `issue`, dan gaat de route naar het project |
| U5 Documentatie | `docs/architecture.md`: de nieuwe route en het veld `issue` in de API-tabel, de eigen policy van die route bij 'The gatekeeper', de tab Issue, het icoon en het aantal webbestanden (acht) bij 'The web app', de knop zonder Enter, het leegmaken bij 'The prefill', de tagregels bij `TranscriptReader.swift` | - |

## Uitvoering

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| 01 | U1 Geplakte tekst | `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/TranscriptReaderTests.swift` | - |
| 02 | U2 Invoerregel leegmaken | `Sources/MaestroCore/IssueRouting.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/MainWindowController.swift` | - |
| 03 | U3 Server voor de tab Issue | `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/MainWindowController.swift` | 02 |
| 04 | U4 Webapp | `Support/Web/app.js`, `Support/Web/app.css`, `Support/Web/janitor.svg` (nieuw), `Tests/Web/conftest.py`, `Tests/Web/test_phone_commands.py`, `Tests/Web/test_phone_janitor.py` (nieuw) | - |
| 05 | U5 Documentatie | `docs/architecture.md` | 01, 02, 03, 04 |

01, 02 en 04 kunnen naast elkaar. Alles in één worktree; subagents committen niet. De controle op de telefoon zelf (tik op een knop, tik op een issue) kan pas na 03 en 04 samen.

## Buiten scope

- Het veld op de telefoon laten zien wat er op de invoerregel van de Mac klaarstaat. Trigger: HP stuurt een commando dubbel of weet niet meer wat er klaarstaat.
- De tab Issue op de telefoon sluiten, of het issue vanaf die tab sluiten. Trigger: HP vraagt erom.
- Plaatjes van internet in het issue op de telefoon; alleen ingesloten plaatjes (`data:`) laden. Trigger: een issue is zonder zijn plaatjes niet te lezen.
- De invoerregel leegmaken voor een knop van de commandobalk. Trigger: HP vraagt erom.
- Eén bron voor de bezem op Mac en telefoon; de tekening staat nu in `TilesBarView.swift` en in `janitor.svg`. Trigger: de tekening verandert.
