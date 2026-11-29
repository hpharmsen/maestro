---
title: Gesplitste panes - Plan
type: feat
date: 2026-11-29
topic: pane-splits
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
origin: docs/brainstorms/2026-11-29-pane-splits-requirements.md
execution: code
---

# Gesplitste panes - Plan

## Goal Capsule

**Doel:** HP draait binnen één project naast elkaar meerdere shells en meerdere Claude-sessies, zonder Maestro te verlaten, en vindt die indeling terug na een herstart.

**Middel:** de shellkolom en de Claudekolom zijn elk op te splitsen in maximaal drie panes boven elkaar. Maestro onthoudt per project de indeling en per Claude-pane het gesprek.

**Product-autoriteit:** HP, enige gebruiker. `docs/doel.md` plus dit document.

**Open blockers:** geen.

## Product Contract

**Product Contract preservation:** restructured, no scope change. De requirements krijgen nieuwe nummers omdat het projectstrook-plan R47 tot en met R65 en AE19 tot en met AE27 al gebruikt: R47 tot en met R62 uit het origin zijn hier R66 tot en met R81, AE20 tot en met AE23 zijn AE28 tot en met AE31.

### Summary

De linkerkolom (shells) en de rechterkolom (Claude) zijn elk los van elkaar te splitsen, tot drie panes boven elkaar. Een split in de linkerkolom geeft altijd een shell, rechts altijd een Claude-sessie. Toevoegen gaat met een sneltoets, een menu-item of een knopje in de pane; sluiten ook, of door de sessie in die pane te beëindigen. Elke kolom houdt minimaal één pane. De scheidingen zijn versleepbaar. Het aantal panes, hun hoogtes en het gesprek van elke Claude-pane komen terug als het project opnieuw start.

### Problem Frame

Een project heeft nu precies één shell en één Claude. Een tweede shell voor `./runlocal.sh` of een logtail kan niet, net zo min als een tweede Claude die iets onderzoekt of reviewt terwijl de eerste bouwt. HP mist beide even vaak. Bij de opzet van versie 1 is dit als eerste uitbreiding vastgelegd (R28).

### Key Decisions

- **Beide kolommen zijn los te splitsen.** (session-settled: user-directed, HP mist een extra shell en een extra Claude even vaak.) Governs R66.
- **Links blijft shells, rechts blijft Claude.** Toevoegen vraagt dus niet om een keuze, en het donkere en lichte kleurschema blijven per kolom kloppen. (session-settled: user-approved, gekozen boven 'vrij per split'.) Governs R67.
- **Toevoegen en sluiten via sneltoets, menu en knopje in de pane; sluiten ook door de sessie te beëindigen.** (session-settled: user-directed, gekozen boven alleen sneltoets en menu.) Governs R70, R71, R72.
- **Elke kolom houdt minimaal één pane, met het huidige gedrag.** (session-settled: user-approved, gekozen boven een kolom die mag verdwijnen.) Governs R73.
- **Maximaal drie per kolom, versleepbaar.** (session-settled: user-approved, gekozen boven 'altijd gelijk' en 'onbeperkt'.) Governs R68, R69.
- **De indeling komt terug na stoppen en herstarten.** (session-settled: user-directed, gekozen boven 'altijd één shell en één Claude'.) Governs R78.
- **Elke Claude-pane heeft zijn eigen gesprek, ook na een herstart.** Twee panes die allebei het laatste gesprek hervatten zouden in hetzelfde gesprek schrijven. (session-settled: user-approved, gekozen boven 'alleen de bovenste hervat'.) Governs R79, R80.
- **Wisselen met Cmd+Option+pijltjes, focus zichtbaar met een accentrand.** (session-settled: user-approved, gekozen boven Cmd+[ en Cmd+] en alleen klikken.) Governs R74, R75.
- **De focus springt naar de wachtende Claude.** (session-settled: user-approved, gekozen boven 'alleen de tile'.) Governs R76, R77.
- **De samenvatting leest alle gesprekken van het project, niet alleen het laatste.** (session-settled: user-directed, gekozen boven 'laatst actieve gesprek'.) Governs R81.

### Requirements

**Indeling**

- R66. De shellkolom en de Claudekolom zijn elk los van elkaar verticaal te splitsen in panes boven elkaar.
- R67. Een nieuwe pane in de shellkolom is altijd een zsh-shell, een nieuwe pane in de Claudekolom altijd een Claude-sessie. Beide starten in de projectfolder, met dezelfde vlaggen, kleuren en lettertypes als de bestaande pane in die kolom.
- R68. Een kolom heeft minimaal één en maximaal drie panes. Een nieuwe pane verdeelt de kolom in gelijke delen (1/2 of 1/3).
- R69. De scheidingen tussen panes in een kolom zijn versleepbaar, net als de lijn tussen de kolommen. Elke pane houdt een minimale hoogte.

**Toevoegen en sluiten**

- R70. Cmd+D voegt een pane toe in de kolom met focus, direct onder de pane met focus. De nieuwe pane krijgt de focus. Het menu heeft een item met dezelfde werking. Zit de kolom al op drie, dan gebeurt er niets.
- R71. Cmd+W sluit de pane met focus. Het menu heeft een item met dezelfde werking. Elke pane die gesloten kan worden heeft daarnaast een klein knopje om te sluiten, en elke kolom onder de drie heeft een knopje om een pane toe te voegen.
- R72. Een extra pane sluit ook vanzelf als zijn sessie eindigt: `exit` in een shell of het afsluiten van Claude. Na het sluiten verdelen de overgebleven panes de ruimte en gaat de focus naar de pane erboven, of eronder als er geen pane boven zat.
- R73. De laatste pane van een kolom is niet te sluiten: hij heeft geen sluitknopje en Cmd+W doet er niets. Daar blijft het huidige gedrag: een shell die eindigt krijgt een nieuwe shell, en een gestopte Claude laat een regel achter waarna Enter hem opnieuw start (R30).

**Focus en aandacht**

- R74. Cmd+Option+pijltjes verplaatsen de focus naar de pane erboven, eronder, links of rechts. Links en rechts gaan naar de pane in de andere kolom die het dichtst bij dezelfde hoogte zit.
- R75. De pane met focus heeft een subtiele accentrand; de andere panes zijn iets gedimd.
- R76. De tile toont 'wacht op HP' zodra één Claude-pane van het project wacht, zoals nu (R12). Klikken op die tile of 'Spring naar wachtend project' zet de focus op de wachtende Claude-pane. Wachten er meerdere, dan gaat de focus naar de pane die het langst wacht.
- R77. Een wachtende Claude-pane zonder focus heeft een gekleurde rand, zodat HP ziet welke Claude op hem wacht.

**Onthouden en gesprekken**

- R78. Maestro onthoudt per project hoeveel panes elke kolom heeft en hoe hoog ze zijn. Start het project opnieuw, ook na een herstart van Maestro, dan komt die indeling terug met verse shells in de projectfolder.
- R79. Een nieuwe Claude-pane uit een split begint met een leeg gesprek.
- R80. Maestro onthoudt per Claude-pane welk gesprek daar liep. Bij een herstart hervat elke Claude-pane zijn eigen gesprek. Zonder onthouden gesprek, bijvoorbeeld bij de eerste start van een project met deze versie, hervat de bovenste Claude-pane het laatste gesprek van de folder zoals nu (R7). Een gesloten pane wordt vergeten, samen met zijn gesprek.
- R81. De samenvatting in de projectstrook neemt de laatste beurten mee van het gesprek van elke Claude-pane van het project, in plaats van alleen het laatste gesprek.

**Wat hiermee verandert aan eerdere requirements**

- R3: een kolom kan nu uit meerdere panes bestaan. De verdeling links 1/3, rechts 2/3 blijft.
- R7: geldt nu alleen voor de bovenste Claude-pane zonder onthouden gesprek. R79 en R80 gelden voor de rest.
- R30: geldt nu alleen voor de laatste Claude-pane in de kolom. Een extra Claude-pane sluit (R72).
- R56 (de samenvatting leunt op het laatste gesprek): R81 breidt dat uit naar alle gesprekken van de panes.

### Acceptance Examples

- AE28. **Covers R70, R72.** HP heeft focus in de shell en drukt Cmd+D. Onder de shell verschijnt een tweede shell op halve hoogte, met focus. HP start daar `./runlocal.sh`. Later typt HP `exit` in die shell: de pane verdwijnt en de eerste shell neemt de hele hoogte weer in.
- AE29. **Covers R78, R80.** HP heeft twee Claude-panes met elk een eigen gesprek en stopt het project. De volgende dag start HP het project opnieuw. Rechts staan weer twee Claude-panes op de hoogtes van gisteren, elk met het gesprek dat er gisteren liep.
- AE30. **Covers R76, R77.** HP werkt in project A. In project B rondt de onderste van twee Claudes zijn beurt af. Tile B toont 'wacht op HP'. HP drukt 'Spring naar wachtend project': project B staat voor, met de focus in de onderste Claude-pane.
- AE31. **Covers R73.** De Claudekolom heeft één pane. HP drukt Cmd+W met focus in die pane: er gebeurt niets. HP typt `/exit`: de pane meldt dat Claude gestopt is, en Enter start hem opnieuw.

### Scope Boundaries

- Geen shells in de Claudekolom of Claude in de shellkolom.
- Geen horizontaal splitsen binnen een kolom, geen derde kolom.
- Geen Claude-pane in een eigen git-worktree; alle Claude-panes werken in de projectfolder.
- Een kolom verbergen of één pane maximaliseren valt buiten deze versie.

---

## Planning Contract

### Key Technical Decisions

**Het model**

- KTD1. **De indeling is een waarde in `MaestroCore`: `PaneLayout`, met per kolom een lijst slots.** Een slot heeft een aandeel in de hoogte van de kolom (de aandelen tellen op tot 1) en, voor de Claudekolom, het onthouden gesprek. Toevoegen, sluiten, gelijk verdelen, de grenzen van één en drie en de buur in een richting zijn pure functies met tests. De app houdt de views op dezelfde volgorde als de slots. Governs R66, R68, R73, R74.
- KTD2. **De indeling staat in `projects.json`, als optioneel veld `panes` van `Project`.** Ontbreekt het veld, dan is de indeling één shell en één Claude, zonder onthouden gesprek: een bestaand `projects.json` laadt zonder handwerk. Het veld hoort bij het project, dus verwijderen van een project ruimt het op. Opslaan gebeurt bij elke wijziging: een pane erbij of eraf, het loslaten van een versleepte scheiding en een nieuw gesprek. Stoppen laat de indeling staan; daar is ze voor. De breedte van de kolommen blijft in de user defaults (`divider.<uuid>`), zoals nu. Governs R78.
- KTD3. **De buur links of rechts is de pane in de andere kolom waarvan de hoogte het midden van de pane met focus bevat.** Op en neer blijven binnen de kolom en stoppen aan de rand, zonder rondgaan. Governs R74.

**Gesprekken**

- KTD4. **Het gesprek van een pane komt uit een `SessionStart`-hook.** De hook schrijft `<pane-id> session <session-id>` in het events-bestand, met de `session_id` uit de JSON op standaardinvoer (gelezen met `sed`, zoals de Stop-hook al `grep` gebruikt). `SessionStart` vuurt bij starten, hervatten, `/clear` en compacten, dus het onthouden gesprek volgt ook een `/clear`. `--session-id` bij het starten is afgewezen: na een `/clear` loopt de pane in een ander gesprek en zou de herstart het oude hervatten. Governs R80.
- KTD5. **Een Claude-pane start op één van drie manieren.** Met onthouden gesprek: `claude ... --resume <id> --settings ... || exec claude ... --settings ...`, zodat een verdwenen gesprek een leeg gesprek geeft in plaats van een dode pane. De bovenste pane zonder onthouden gesprek: het huidige `--continue`-commando. Elke andere pane zonder onthouden gesprek, en elke nieuwe split: een leeg gesprek. Een session-id gaat alleen het commando in als het een geldige UUID is. Een herstart met Enter in de laatste pane (R73) volgt dezelfde regel, zodat hij zijn eigen gesprek hervat en niet het nieuwste van de folder. Governs R73, R79, R80.
- KTD6. **De samenvatting leest de gesprekken van de onthouden sessies: het bestand `<session-id>.jsonl` in de gespreksmap van het project.** Elk gesprek levert zijn laatste acht beurten, het nieuwste gesprek eerst, elk onder een eigen kop. Bestaat geen enkel van die bestanden, of is er geen gesprek onthouden, dan geldt het huidige gedrag (het laatste gesprek van de folder). De vingerafdruk dekt alle gelezen gesprekken; een bestaand samenvattingsbestand laadt nog, alleen klopt zijn vingerafdruk niet meer, wat één nieuwe samenvatting per project kost. De controle 'nieuwere commit maakt de tussenstand oud' geldt per gesprek. Governs R81.

**Het window**

- KTD7. **Elke kolom is een eigen `NSSplitView` met horizontale scheidingen, in de twee slots van de bestaande split.** Een versleepte scheiding wordt alleen bewaard bij `leftMouseDragged`, met dezelfde reden als bij de buitenste scheiding: layout-rondes melden ook verschuivingen, en bij de start lieten die een pane 0 punten hoog. Een pane is minimaal 80 punten hoog. Toevoegen en sluiten verdelen de kolom gelijk. Governs R68, R69.
- KTD8. **Elke terminal zit in een `PaneContainerView` die de markeringen tekent.** De container heeft een accentrand bij focus, een dunne laag die de andere panes dimt, een gekleurde rand voor een wachtende Claude zonder focus, en rechtsboven twee knopjes (+ en x) die verschijnen als de muis boven de pane is. Op de laatste pane van een kolom staat geen x, op een volle kolom geen +. De knopjes verschijnen alleen bij aanwijzen, omdat ze anders de bovenste regel van de terminal bedekken. De markeringen worden expliciet bijgewerkt: na een focuswissel (`becomeFirstResponder` en `resignFirstResponder` van `TerminalPaneView`) en na elke ronde hook-events. Governs R71, R73, R75, R77.
- KTD9. **De sneltoetsen staan in het menu 'Beeld': 'Splits pane' Cmd+D, 'Sluit pane' Cmd+W, en vier keer 'Pane erboven/eronder/links/rechts' met Cmd+Option+pijltjes.** Cmd+D, Cmd+W en Cmd+Option+pijltjes zijn vrij in `MainMenu.swift`; er is geen menu-item voor `performClose`, dus Cmd+W sluit nu niets. Menu-items werken ook vanuit een terminal-pane. Governs R70, R71, R74.
- KTD10. **Een extra pane die eindigt, sluit direct.** De regel van twee seconden en de Enter-regel gelden alleen voor de laatste pane van een kolom. Cmd+W en het x-knopje stoppen het proces zoals `stop` nu doet: SIGHUP, en na een seconde SIGKILL. `SessionManager` meldt een gesloten pane aan het window, dat de kolom opnieuw opbouwt en de focus naar de pane erboven zet, of eronder als er geen pane boven zat. Governs R72, R73.
- KTD11. **Het window onthoudt in het geheugen per project welke pane het laatst focus had.** Kiest HP een project, dan krijgt de pane die het langst wacht de focus, anders de pane van de vorige keer, anders de bovenste Claude-pane. De wachtende pane wordt bepaald vóór `tracker.leave`, want die zet het wachten op rustig. `AttentionTracker` bewaart daarvoor het moment waarop een pane ging wachten. Governs R76.

### Opbouw

```mermaid
flowchart LR
    Hook[SessionStart-hook] -- "pane session id" --> File[(events)]
    File --> Log[HookEventLog]
    Log -- toestand --> Tracker[AttentionTracker] --> Marks[PaneContainerView-randen]
    Log -- gesprek --> Sessions[SessionManager] --> Store[(projects.json: panes)]
    Store --> Start[start: shells + Claudes per slot]
    Store --> Summary[SummaryWriter: alle gesprekken]
```

### Aannames

- `SessionStart` vuurt ook bij `--resume` en `--continue` en na `/clear`, met de `session_id` die op dat moment geldt. U2 controleert dit in een echte sessie met Claude Code 2.1.319 en legt het vast in `docs/architecture.md`, naast de bestaande waarnemingen bij de hooks. Geeft `--resume` een nieuw session-id, dan is dat geen probleem: de hook meldt het nieuwe.
- Een extra Claude-pane die eindigt sluit altijd, ook als Claude direct bij het starten met een fout stopt. De foutmelding is dan niet te lezen.
- Een herstarte shell begint in de projectfolder; de map waar HP in stond wordt niet onthouden.
- Drie gesprekken van acht beurten van maximaal 2000 tekens per bericht passen ruim in één aanroep van Haiku.

### Risico's

- **De hook-payload verandert van vorm.** `sed` zoekt `"session_id"` met willekeurige spaties rond de dubbele punt. Vindt hij niets, dan schrijft de hook niets en blijft het oude gesprek onthouden.
- **Dimmen verandert het beeld ook zonder splits.** Met één shell en één Claude is de kolom zonder focus nu ook gedimd. Dat volgt uit R75; U5 kiest een sterkte die de tekst goed leesbaar laat.
- **Een terminal krijgt bij elke split een nieuwe hoogte.** Claude tekent zijn scherm dan opnieuw, zoals bij het openen van de strook.

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Het model van de indeling, en opslaan per project | `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/Project.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift`, `Tests/MaestroCoreTests/ProjectTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift` | - |
| U2 | Gesprekken melden, Claude starten per gesprek, en het langst wachten | `Sources/MaestroCore/HookSettings.swift`, `Sources/MaestroCore/HookEventLog.swift`, `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/Attention.swift`, `Tests/MaestroCoreTests/HookSettingsTests.swift`, `Tests/MaestroCoreTests/HookEventLogTests.swift`, `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/AttentionTests.swift` | - |
| U3 | De samenvatting over alle gesprekken | `Sources/MaestroCore/TranscriptReader.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Sources/MaestroCore/ProjectSummary.swift`, `Tests/MaestroCoreTests/TranscriptReaderTests.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift`, `Tests/MaestroCoreTests/ProjectSummaryTests.swift` | U1 |
| U4 | Sessies per slot: starten, sluiten en onthouden | `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift` | U1, U2 |
| U5 | Het window: kolommen, markeringen, sneltoetsen en focus | `Sources/Maestro/PaneContainerView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/MainMenu.swift`, `docs/architecture.md`, `docs/doel.md` | U3, U4 |

U1 en U2 delen geen bestanden en kunnen parallel, elk in een eigen worktree (zie `docs/solutions/workflow-issues/`). Daarna kunnen U3 en U4 parallel. U5 komt als laatste, omdat het window de sessies van U4 nodig heeft en de documentatie ook U3 beschrijft.

### U1. Het model van de indeling, en opslaan per project

**Goal:** een project draagt een indeling van panes die toe te voegen, te sluiten, te verdelen en te bewaren is.

**Requirements:** R66, R68, R73, R74, R78. Covers AE29 (het bewaren).

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/PaneLayout.swift` (nieuw), `Sources/MaestroCore/Project.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift` (nieuw), `Tests/MaestroCoreTests/ProjectTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift`

**Approach:**

- `PaneLayout` volgens KTD1: per `PaneKind` een lijst slots met aandeel en optioneel gesprek, en een standaardwaarde van één slot per kolom. Functies: een slot toevoegen na een index (weigert boven drie, verdeelt gelijk, het nieuwe slot heeft geen gesprek), een slot sluiten (weigert de laatste, verdeelt gelijk), de aandelen zetten, het gesprek van een slot zetten, en de buur van een slot in een richting volgens KTD3.
- `Project` krijgt `panes: PaneLayout?` (KTD2), naar het patroon van `linkOverrides`.
- `ProjectStore` krijgt een functie om de indeling van een project te zetten en op te slaan, naar het patroon van `setIconState`.

**Execution note:** test-first; pure logica en tijdelijke mappen.

**Test scenarios:**

- De standaardindeling heeft één shell en één Claude, elk met aandeel 1 en zonder gesprek.
- Toevoegen na index 0 in een kolom van één geeft twee slots van 1/2; het nieuwe staat op index 1.
- Toevoegen in een kolom van twee geeft drie slots van 1/3, ook als de aandelen eerst ongelijk waren.
- Toevoegen in een kolom van drie wordt geweigerd en verandert niets.
- Toevoegen in de ene kolom laat de andere kolom ongemoeid.
- Sluiten van het middelste van drie geeft twee slots van 1/2 met de gesprekken van de andere twee op volgorde.
- Sluiten van het enige slot wordt geweigerd.
- Sluiten met een index buiten de lijst wordt geweigerd.
- Buur omhoog van het bovenste slot en omlaag van het onderste is er niet; omhoog van index 1 is index 0.
- Buur rechts van een shell op het midden van de kolom, met Claudes van 1/3, is het middelste Claude-slot. Met Claudes van 1/2 en een shell met aandeel 0,7 bovenaan is het het bovenste Claude-slot.
- Buur links van een Claude met één shell is altijd die shell; buur rechts van een Claude en links van een shell is er niet.
- Een `Project` met `panes` gaat via JSON heen en terug zonder verlies.
- JSON zonder `panes` (het huidige formaat) laadt, met het veld leeg.
- De indeling zetten bewaart haar; na opnieuw laden van de store is ze er nog. De andere velden van het project blijven.
- De indeling zetten voor een onbekend project verandert niets.

**Verification:** alle scenario's slagen in `swift test`; de bestaande tests van `ProjectStore` blijven groen.

### U2. Gesprekken melden, Claude starten per gesprek, en het langst wachten

**Goal:** een Claude-pane meldt welk gesprek hij voert, start op de juiste manier, en de tracker weet welke pane het langst wacht.

**Requirements:** R73, R76, R79, R80.

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/HookSettings.swift`, `Sources/MaestroCore/HookEventLog.swift`, `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/Attention.swift`, en de vier bijbehorende testbestanden.

**Approach:**

- `HookSettings` krijgt een zevende hook, `SessionStart` zonder matcher, die volgens KTD4 `<pane-id> session <session-id>` schrijft. Zonder `session_id` in de invoer schrijft hij niets.
- `HookEventLog` leest naast `<pane-id> <toestand>` ook `<pane-id> session <id>`. Hoe het resultaat eruitziet (een enum met twee gevallen, of een extra veld) kiest de bouwer; de tracker krijgt alleen toestanden.
- `LaunchSpec` krijgt voor Claude de drie manieren van KTD5. Een ongeldig session-id valt terug op een leeg gesprek.
- `AttentionTracker` bewaart per pane het moment van gaan wachten en krijgt een functie die van een project de pane geeft die het langst wacht.

**Execution note:** test-first. Daarna één keer met de hand in een echte sessie (zie Verification).

**Test scenarios:**

- De instellingen bevatten precies zeven hook-events; `SessionStart` heeft geen matcher.
- De `SessionStart`-hook, uitgevoerd via `sh` met `{"session_id": "<uuid>", "source": "startup"}` op invoer, schrijft `<pane> session <uuid>`; ook met `"session_id":"<uuid>"` zonder spaties.
- Met een payload zonder `session_id` schrijft de hook niets.
- `HookEventLog` leest `<pane> session <uuid>` als gesprek en `<pane> busy` nog steeds als toestand; `<pane> session` zonder id is geen regel.
- Het Claude-commando met een onthouden gesprek bevat `--resume <id>` en de terugval naar een leeg gesprek; zonder `--continue`.
- Het commando voor de bovenste pane zonder gesprek is gelijk aan het huidige `claudeCommand`.
- Het commando voor een leeg gesprek bevat `--continue` noch `--resume`, wel `--settings`.
- Een session-id dat geen UUID is (bijvoorbeeld met `;` of een spatie) geeft het commando voor een leeg gesprek.
- Het shell-commando verandert niet.
- Twee panes die na elkaar gaan wachten: de eerste is de langst wachtende. Wordt de eerste weer bezig, dan is het de tweede.
- Een project zonder wachtende pane geeft geen langst wachtende; een uitgeschreven pane telt niet mee.

**Verification:**

- Alle scenario's slagen in `swift test`.
- In een echte sessie met de gegenereerde instellingen en `tail -f` op het events-bestand: een nieuwe start, `--resume <id>`, `--continue` en `/clear` geven elk een `session`-regel, en `/clear` geeft een ander id. Wat er gebeurt staat in `docs/architecture.md` bij de waarnemingen (U5 schrijft het daar op; de bouwer van U2 noteert het in het commitbericht).

### U3. De samenvatting over alle gesprekken

**Goal:** de samenvatting van een project gaat over de gesprekken van al zijn Claude-panes.

**Requirements:** R81.

**Dependencies:** U1 (`Project.panes`).

**Files:** `Sources/MaestroCore/TranscriptReader.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Sources/MaestroCore/ProjectSummary.swift`, en de drie bijbehorende testbestanden.

**Approach:**

- `TranscriptReader` krijgt een functie die voor een lijst session-id's het bestand `<id>.jsonl` in de gespreksmap van het project leest, met dezelfde scan als nu. Een ontbrekend bestand slaat hij over.
- `SummaryWriter.update` neemt de gesprekken uit de Claude-slots van `project.panes` en valt terug op het huidige laatste gesprek volgens KTD6. De invoer krijgt per gesprek een kop, het nieuwste eerst; met één gesprek blijft de invoer zoals nu.
- `SummaryFingerprint` dekt alle gelezen gesprekken (bestand en laatste bericht per gesprek). Een samenvattingsbestand in het oude formaat blijft leesbaar.

**Execution note:** test-first, met gespreksbestanden in een tijdelijke map zoals de bestaande tests van `TranscriptReader`, en een vaste `run` voor `claude`.

**Test scenarios:**

- Twee session-id's met elk een bestand geven twee transcripts, elk met hun eigen beurten.
- Een session-id zonder bestand wordt overgeslagen; de andere komt wel terug.
- Een project zonder `panes` gebruikt het laatste gesprek van de folder, zoals nu.
- Een project waarvan geen enkel onthouden gesprek een bestand heeft, gebruikt ook het laatste gesprek van de folder.
- De invoer voor het model bevat met twee gesprekken twee koppen, het gesprek met het nieuwste bericht eerst, en de beurten van beide.
- De vingerafdruk verandert als in één van twee gesprekken een nieuw bericht komt; met niets nieuw is ze gelijk en volgt er geen aanroep.
- Een samenvattingsbestand in het oude formaat laadt met zijn tekst; zijn vingerafdruk is ongelijk aan een nieuwe.
- Een tussenstand in een gesprek valt weg als er na het laatste bericht van dat gesprek een commit is, en blijft in het andere gesprek staan.

**Verification:** alle scenario's slagen in `swift test`; de bestaande tests van `SummaryWriter` en `TranscriptReader` blijven groen.

### U4. Sessies per slot: starten, sluiten en onthouden

**Goal:** `SessionManager` start een project volgens zijn indeling, voegt panes toe en sluit ze, en houdt de indeling met de gesprekken bij in de store.

**Requirements:** R67, R72, R73, R78, R79, R80.

**Dependencies:** U1, U2.

**Files:** `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift`

**Approach:**

- `SessionManager` houdt per project per kolom de views op de volgorde van de slots. `start` maakt per slot een pane, met de manier van starten uit KTD5. `panes(of:)` blijft bestaan voor de bestaande aanroepen; het window krijgt de views per kolom.
- Nieuw: een pane toevoegen onder een gegeven pane, en een pane sluiten. Beide werken de indeling bij via de store en weigeren wat `PaneLayout` weigert. Sluiten stopt het proces zoals `stop` nu (KTD10).
- `processTerminated`: een pane die niet de laatste van zijn kolom is, sluit (KTD10); de laatste houdt het huidige gedrag, met de herstart volgens KTD5.
- Een closure of delegate meldt het window dat de panes van een project veranderd zijn, en welke pane de focus moet krijgen.
- Een `session`-regel uit het events-bestand gaat via `AppDelegate.applyNewEvents` naar `SessionManager`, die het gesprek in het slot van die pane zet en opslaat. Een onbekende pane wordt genegeerd, net als bij de tracker. Na elke ronde events vraagt `AppDelegate` het window de markeringen bij te werken (U5 levert die functie; tot dan is het een lege functie).
- `TerminalPaneView` meldt focuswissels (`becomeFirstResponder`, `resignFirstResponder`) via een closure, zodat U5 de randen kan bijwerken.
- `shellPane` van een Claude-pane wijst naar de bovenste shell.

**Execution note:** geen unit-tests mogelijk in dit target; de logica die te testen is zit in U1 en U2. Controle met de hand in de gebouwde app, met `MAESTRO_SUPPORT` naar een testmap.

**Verification:**

- Een project zonder `panes` start met één shell en één Claude die het laatste gesprek hervat, zoals nu.
- Een `projects.json` met twee shells en twee Claudes met elk een gesprek start vier panes; elke Claude hervat zijn eigen gesprek.
- Na `/clear` in een Claude-pane staat het nieuwe gesprek in `projects.json`.
- `exit` in een extra shell sluit de pane en haalt het slot uit `projects.json`; `exit` in de enige shell geeft een nieuwe shell.
- `/exit` in de enige Claude-pane laat de regel staan; Enter hervat het eigen gesprek.

### U5. Het window: kolommen, markeringen, sneltoetsen en focus

**Goal:** HP splitst, sluit en wisselt van pane met muis en toetsenbord, ziet waar de focus is en welke Claude wacht.

**Requirements:** R66, R68, R69, R70, R71, R72, R74, R75, R76, R77. Covers AE28, AE29, AE30, AE31.

**Dependencies:** U3 (voor de documentatie), U4.

**Files:** `Sources/Maestro/PaneContainerView.swift` (nieuw), `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/MainMenu.swift`, `docs/architecture.md`, `docs/doel.md`

**Approach:**

- `refresh()` bouwt per kolom een `NSSplitView` met horizontale scheidingen (KTD7), met de panes in een `PaneContainerView` (KTD8), en zet de scheidingen op de aandelen uit de indeling. Het plaatsen van de panes en het kiezen van de focus worden twee stappen, zodat een split of een gesloten pane de focus kan zetten zonder de regel 'bovenste Claude'.
- De delegate onderscheidt de buitenste split (breedte, zoals nu) van de kolom-splits (aandelen naar de indeling, alleen bij slepen, met een minimale hoogte van 80 punten).
- Acties voor 'Splits pane', 'Sluit pane' en de vier richtingen, op de pane met focus (de `firstResponder` als `TerminalPaneView`). De knopjes van de container roepen dezelfde acties aan voor hun eigen pane. Zonder pane met focus doen de acties niets.
- Focus bij het kiezen van een project volgens KTD11, ook voor `jumpToWaiting` en een klik op de tile.
- Een functie die de markeringen van alle zichtbare containers bijwerkt, aangeroepen na focuswissels en door `AppDelegate` na elke ronde events.
- `MainMenu` krijgt de zes items van KTD9 in 'Beeld'.
- `docs/architecture.md`: de indeling in `projects.json`, de `SessionStart`-hook met wat U2 waarnam, de drie manieren van starten, de samenvatting over meerdere gesprekken, en de bestanden `PaneLayout.swift` en `PaneContainerView.swift` in de tabellen. `docs/doel.md`: het splitsen in één alinea onder 'Interface'.

**Execution note:** controle met de hand in de gebouwde app.

**Verification:**

- AE28: Cmd+D in de shell, `./runlocal.sh` in de nieuwe pane, `exit`: de eerste shell heeft weer de hele hoogte.
- Cmd+D in een kolom van drie doet niets; het +-knopje staat niet op die panes.
- Cmd+W in een extra pane sluit hem en de focus gaat naar de pane erboven; in de bovenste van twee gaat ze naar de pane eronder.
- AE31: Cmd+W in de enige Claude-pane doet niets en er is geen x-knopje; `/exit` en Enter starten hem opnieuw.
- Een scheiding in een kolom verslepen, het project stoppen en starten: de hoogtes zijn terug. Na een herstart van Maestro ook.
- AE29: twee Claudes met elk een eigen gesprek, project stoppen, Maestro herstarten, project starten: twee panes op de oude hoogtes, elk met zijn eigen gesprek.
- Cmd+Option+pijltjes lopen door alle panes; links en rechts komen uit op de pane op dezelfde hoogte.
- De pane met focus heeft een accentrand, de andere zijn gedimd en goed leesbaar.
- AE30: in project B wacht de onderste van twee Claudes; 'Spring naar wachtend project' vanuit A zet de focus in die pane. Zonder focus heeft een wachtende Claude een gekleurde rand.
- Terug naar een project zonder wachtende pane: de focus staat in de pane van de vorige keer.
- Een project zonder splits ziet er uit en werkt als voorheen, op de dimming na.
- De bestaande sneltoetsen (Cmd+cijfer, Cmd+P, Cmd+I, de spring-sneltoets) werken vanuit elke pane.

---

## Verification Contract

- `swift build` slaagt zonder waarschuwingen in eigen code.
- `swift test` slaagt, zonder netwerk en zonder een echte aanroep van `claude`. Alle nieuwe logica in `MaestroCore` heeft tests.
- `./runlocal.sh` bouwt en opent `build/Maestro.app`.
- De Verification-lijsten van U4 en U5 zijn met de hand doorlopen in de gebouwde app, met `MAESTRO_SUPPORT` naar een testmap voor de proeven met `projects.json`. Ze dekken AE28 tot en met AE31.
- De echte sessie uit de Verification van U2 is gedaan en de uitkomst staat in `docs/architecture.md`.

## Definition of Done

- Elke requirement R66 tot en met R81 is terug te vinden in een geslaagde test of een afgevinkt verificatiepunt.
- Een bestaand `projects.json` laadt zonder handwerk, en een bestaand samenvattingsbestand blijft zichtbaar tot de nieuwe er is.
- `docs/architecture.md` en `docs/doel.md` beschrijven de splits.
- Fixtures en documentatie bevatten geen echte klantnamen en geen tekst uit echte gesprekken.
- Er is niets gepusht.

## Uitgesteld

- Een Claude-pane in een eigen git-worktree. Trigger: twee Claudes in hetzelfde project zitten elkaar in dezelfde bestanden in de weg.
- Een extra Claude-pane die bij een fout direct na het starten blijft staan met een regel, zoals de laatste pane. Trigger: HP mist een foutmelding van een pane die meteen verdween.
- De map van een shell onthouden bij een herstart. Trigger: HP typt na het starten van een project geregeld eerst een `cd` in een extra shell.
- Een kolom verbergen of één pane maximaliseren. Trigger: HP sleept geregeld een scheiding helemaal naar de rand om één pane groot te krijgen.
