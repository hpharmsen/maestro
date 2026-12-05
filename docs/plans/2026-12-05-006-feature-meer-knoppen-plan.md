---
title: Git-stip op de tiles, commandobalk onder Claude en Afsluiten - Plan
type: feat
date: 2026-12-05
topic: meer-knoppen
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
origin: docs/brainstorms/2026-12-05-meer-knoppen-requirements.md
execution: code
---

# Git-stip op de tiles, commandobalk onder Claude en Afsluiten - Plan

## Goal Capsule

- **Doel:** HP ziet in de tiles bar welke projecten nog werk hebben dat niet gecommit of niet gepusht is, start zijn vaste slash-commando's in Claude met één klik, en sluit een project af met lege gesprekken.
- **Middel:** een stip rechtsonder het icoon van elke tile, gevoed door één git-stand per project in `ProjectInfoStore` (KTD2), en een balk onder de Claude-kolom waarvan de knoppen uit één tekstbestand komen (KTD6), en een menu-optie die `/clear` stuurt voordat het project stopt (KTD11).
- **Autoriteit:** de eisen R110 tot en met R123 gaan voor op de KTD's, de KTD's op de units. HP beslist over productgedrag.
- **Stop en vraag HP:** als Enter na een geplakt commando in de gebouwde app niet verstuurt, ook niet met de terugval uit KTD8. En als een eis alleen te halen is door `PaneLayout` of het opslaan van de pane-aandelen te veranderen.
- **Uitvoering:** `/hp:build`. U1, U2 en U4 kunnen naast elkaar, elk in een eigen worktree. HP publiceert zelf.

---

## Product Contract

Product Contract overgenomen uit `docs/brainstorms/2026-12-05-meer-knoppen-requirements.md`, met R123 en AE9 erbij.

### Summary

Elke projecttile krijgt rechtsonder het icoon een stip: oranje bij ongecommit werk, geel bij commits die niet gepusht zijn, geen stip als alles op de remote staat. Dat geldt ook voor projecten die niet draaien. Onder de Claude-kolom komt een balk met knoppen voor slash-commando's. Een klik verstuurt het commando in de actieve Claude-pane, een shift-klik zet het alleen klaar op de prompt. Rechts in de balk staat een knop die een tekstveld opent met de commando's, één per regel, waarin `titel=commando` een knop een eigen titel geeft. Het contextmenu van een draaiende tile krijgt 'Afsluiten': eerst `/clear` in Claude, dan stoppen.

### Problem Frame

De git-stand staat nu alleen in de projectstrook, en dus alleen van het gekozen project. Werk dat in een ander project is blijven liggen, valt pas op als HP die tile aanklikt. De vaste commando's van de hp-workflow typt HP elke keer opnieuw. En een gestopt project gaat bij de volgende start verder in het oude gesprek, ook als HP daar klaar mee was.

### Key Decisions

- **Oranje wint van geel.** Een project met ongecommit werk en ongepushte commits toont oranje. Governs R111.
- **Een branch zonder upstream telt als niet gepusht.** (session-settled: user-approved, gekozen boven 'geen stip' en 'geel alleen als de repo een remote heeft'.) Een project zonder remote houdt daardoor een gele stip. Governs R111.
- **Een klik verstuurt, een shift-klik zet klaar.** (session-settled: user-approved, gekozen boven klaarzetten met een nieuwe regel zoals bij `/janitor`.) Governs R116, R117.
- **Eén lijst met knoppen voor alle projecten.** (session-settled: user-approved, gekozen boven een lijst per project en een gedeelde lijst met extra knoppen per project.) Governs R119, R120.
- **Eén balk onder de hele Claude-kolom, niet één per pane.** De balk werkt op de actieve Claude-pane. Governs R115, R118.

### Requirements

**Git-stip op de tile**

- R110. Elke projecttile in de tiles bar toont rechtsonder zijn icoon een stip voor de git-stand, ook als het project niet draait. De Janitor-tile en de + hebben er geen.
- R111. De stip is oranje als de werkmap gewijzigde of nieuwe bestanden heeft. Anders is hij geel als de branch commits heeft die de upstream mist, of geen upstream heeft. Anders is er geen stip.
- R112. Een project waarvan de folder geen git-repository is of niet meer bestaat, heeft geen stip.
- R113. De stip van het gekozen project volgt de git-stand even snel als de projectstrook. De stip van elk ander project in de balk klopt bij het starten van de app en loopt daarna hooguit een minuut achter, ook als de strook dicht is.
- R114. De stip zit niet in de weg van de markeringen voor wachten en bezig rechtsboven het icoon en blijft zichtbaar op een gedimde tile.

**Commandobalk**

- R115. Onder de Claude-kolom van een draaiend project staat één balk met knoppen, over de breedte van die kolom en onder alle Claude-panes. De shell-kolom, het issue-pane en de Janitor-pagina hebben geen balk.
- R116. Een klik op een knop zet het commando op de prompt van de actieve Claude-pane en verstuurt het. De pane krijgt de focus.
- R117. Een shift-klik zet het commando op de prompt zonder het te versturen, met de focus in die pane, zodat HP er iets achter kan typen.
- R118. De actieve Claude-pane is de Claude-pane met de focus. Staat de focus in een shell, dan is het de Claude-pane die het laatst de focus had, en anders de bovenste.
- R119. De eerste keer staan er vier knoppen: `/clear`, `/hp:build`, `/hp:handoff` en `/hp:pickup`.
- R120. Rechts in de balk staat een knop die een meerregelig tekstveld opent met de commando's, één per regel. Opslaan vervangt de knoppen meteen, in alle projecten, en de lijst blijft bewaard na een herstart.
- R121. Een regel met een `=` splitst op de eerste `=`: links de titel van de knop, rechts het commando. Een regel zonder `=` is titel en commando tegelijk. Spaties om titel en commando vervallen, lege regels geven geen knop.
- R122. Passen de knoppen niet in de balk, dan blijft de bewerkknop rechts staan en zijn de overige knoppen te bereiken zonder dat de balk hoger wordt.

**Afsluiten**

- R123. Het contextmenu van een draaiende projecttile heeft tussen 'Stoppen' en 'Naar inactief' de optie 'Afsluiten'. Die verstuurt `/clear` in elke Claude-pane van het project en stopt het project daarna zoals 'Stoppen' dat doet. Bij de volgende start begint elke Claude-pane met een leeg gesprek.

### Acceptance Examples

- AE1 (R111). Een project met twee gewijzigde bestanden en drie ongepushte commits toont een oranje stip. Na een commit wordt hij geel, na een push verdwijnt hij.
- AE2 (R110, R113). HP commit in project A, kiest project B en werkt daar verder. De tile van A toont een gele stip, ook nadat A gestopt is.
- AE3 (R111). Een project met een repository zonder remote en zonder gewijzigde bestanden toont een gele stip.
- AE4 (R116). HP klikt op `/clear` terwijl de focus in de tweede Claude-pane staat. Die pane begint een leeg gesprek; de andere Claude-panes merken er niets van.
- AE5 (R117). HP shift-klikt op `/hp:build`. Op de prompt staat `/hp:build`, niet verstuurd, en de cursor staat erachter.
- AE6 (R118). HP typt in de shell en klikt op `/hp:pickup`. Het commando gaat naar de Claude-pane waarin hij het laatst werkte.
- AE7 (R121). De regel `commit en publish=/commit en draai daarna publish.sh` geeft een knop met de titel 'commit en publish' die `/commit en draai daarna publish.sh` verstuurt.
- AE8 (R120). HP voegt in project A een regel toe en slaat op. De nieuwe knop staat ook in project B, en na een herstart van Maestro nog steeds.

- AE9 (R123). HP kiest 'Afsluiten' op een project met twee Claude-panes. Het project stopt. HP start het opnieuw: beide panes tonen een leeg gesprek, niet het gesprek van voor het afsluiten.

### Assumptions

- De input noemt `/handoff` en `/pickup`. De skills heten `/hp:handoff` en `/hp:pickup`, dus zo staan ze in de eerste lijst. HP past ze aan in het tekstveld als hij het anders wil.
- De stip in de projectstrook houdt zijn eigen kleuren: groen bij schoon en gepusht, oranje anders.
- Een klik op een knop terwijl er al tekst op de prompt staat, zet het commando erachter, zoals de prefill van `/janitor` doet. Bij een gewone klik gaat die tekst dus mee met het versturen.
- Een klik terwijl Claude bezig is, doet wat typen op dat moment ook doet: Claude Code zet het bericht in zijn eigen wachtrij.
- 'Gesloten projecten' in de input zijn projecten met status active: in de balk, maar niet draaiend. Inactive projecten staan niet in de balk en hebben dus geen stip.

### Scope Boundaries

- Geen knoppen voor de shell-kolom.
- Geen eigen lijst per project. Trigger om dat alsnog te doen: HP zet een commando in de lijst dat maar in één project zin heeft.
- Geen sneltoetsen per knop.
- Geen invulvelden of variabelen in een commando.
- De stip toont niet of de branch achterloopt op de remote, en Maestro doet zelf geen `git fetch`.
- De stip is geen knop: klikken erop kiest gewoon de tile.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **De kleur van de stip is één afgeleide waarde op `GitState`, in `MaestroCore`.** De tile tekent alleen wat die waarde zegt, zodat de regel uit R111 op één plek staat en getest is. `unpushed == nil` betekent 'geen upstream' en geeft geel; dat geldt ook voor een losse HEAD en voor een repo zonder commits.
- KTD2. **De git-stand van elke tile staat in `ProjectInfoStore`, in hetzelfde veld dat de strook leest.** Er komt geen tweede opslag: de strook en de tile kunnen elkaar dan niet tegenspreken. Een project zonder repo of met een verdwenen map heeft daar al `nil` en dus geen stip (R112).
- KTD3. **Een balkronde haalt van elk project in de balk alleen de git-stand op, naast elkaar.** Dat is één `git status` per project en niet de workflow-stap, die meerdere git-aanroepen kost. De ronde loopt bij het openen van het venster en daarna elke 60 seconden, ook als Maestro op de achtergrond staat, zoals de lus van Janitor (R113). Het sommetje: bij 30 projecten 30 korte processen per minuut, elk met de bestaande timeout van 10 seconden.
- KTD4. **De lus van vijf seconden loopt ook met een dichte strook, en haalt dan alleen de git-stand op.** Zo volgt de stip van het gekozen project de strook (R113) zonder dat een dichte strook de workflow-stap blijft opvragen. Met een open strook verandert er niets.
- KTD5. **De balk zit in een omhullende view om de Claude-kolom, niet in de kolom zelf.** De omhullende view is de arranged subview van de buitenste split; daarbinnen staat de kolom boven en de balk met een vaste hoogte onder. Als arranged subview van de kolom zou de balk een versleepbare divider krijgen en het opslaan van de aandelen stilleggen, omdat `PaneLayout.setShares` een afwijkend aantal weigert.
- KTD6. **De lijst is één tekstbestand, `commands.txt` in de supportmap, met de tekst precies zoals HP hem typte.** Het bewerkveld toont dat bestand en de knoppen zijn de ontleding ervan, dus er is geen omzetting heen en terug. Zonder bestand gelden de vier knoppen van R119; een leeg bestand geeft een balk zonder knoppen. Het venster heeft één balk voor alle projecten, wat 'in alle projecten meteen' (R120) vanzelf geeft.
- KTD7. **Welke Claude-pane actief is, beslist een pure functie in `MaestroCore`.** Het venster onthoudt per project de index van de Claude-pane die het laatst de focus had, naast het bestaande `lastFocus`, dat door een klik in een shell wordt overschreven. Een index die niet meer bestaat valt terug op de bovenste pane.
- KTD8. **Een commando gaat erin als plakactie, via de bestaande `prefill`; een klik stuurt daarna Enter als aparte schrijfactie.** Shift-klik en klik delen zo één pad en verschillen alleen in die Enter (R116, R117). Een pane krijgt alleen iets als zijn sessieregel gezien is: zolang de trust-dialoog openstaat is dat niet zo, en een Enter daar beëindigt Claude. In een pane die nog niet klaar is of niet draait doet de knop niets, met een systeempiep.
- KTD9. **Het bewerkveld is een `NSAlert` met een meerregelig tekstveld, zoals `ask` dat met één regel doet.** Het menu Bewerken krijgt Knip, Herstel en Opnieuw erbij, want zonder die items werken Cmd+X en Cmd+Z niet in het veld.
- KTD10. **Knoppen die niet passen, schuiven horizontaal.** De knoppen staan in een horizontale scroll zonder schuifbalk; de bewerkknop staat erbuiten, rechts (R122). Een overloopmenu vraagt meetwerk dat deze balk niet nodig heeft.

- KTD11. **Afsluiten stuurt `/clear` langs het pad van de balk en wacht op de nieuwe sessieregel.** Elke Claude-pane die invoer aanneemt (KTD8) krijgt `/clear` met Enter. Het lege gesprek is pas onthouden als de sessieregel van die `/clear` binnen is, dus het venster wacht daarop, per pane, en stopt het project als ze er allemaal zijn of na 3 seconden. Een pane die geen invoer aanneemt wordt overgeslagen. Tijdens het wachten blijft het venster bruikbaar; een project dat intussen al gestopt is, wordt niet nog eens gestopt.

### Opbouw

De git-stand komt uit twee lussen en gaat naar twee plekken:

```mermaid
flowchart TB
    L5[lus van 5 s: gekozen project, app vooraan] --> S[(ProjectInfoStore: git per project)]
    L60[balkronde: bij start en elke 60 s] --> S
    S --> Strook[ProjectStripView: groen of oranje]
    S --> D[GitState.dot] --> Tile[TileView: oranje, geel of niets]
```

De balk in het venster:

```mermaid
flowchart TB
    Split[buitenste split] --> Shell[shell-kolom]
    Split --> Issue[issue-pane, als er een is]
    Split --> Wrap[omhullende view]
    Wrap --> Col[Claude-kolom: 1 tot 3 panes]
    Wrap --> Bar[commandobalk, vaste hoogte]
```

Een klik op een knop:

```mermaid
flowchart TB
    K[klik op knop] --> A{actieve Claude-pane, KTD7}
    A --> R{sessieregel gezien en proces draait?}
    R -->|nee| P[piep, verder niets]
    R -->|ja| F[prefill: plakken en focus]
    F --> Sh{shift ingedrukt?}
    Sh -->|ja| Klaar[staat klaar op de prompt]
    Sh -->|nee| E[Enter als aparte schrijfactie]
```

### Aannames

- Een losse HEAD en een repo zonder commits tonen een gele stip, omdat ze geen upstream hebben (R111 letterlijk).
- Een projectmap die zelf geen repo is maar in een bovenliggende repo ligt, toont de stand van die repo. De strook doet dat nu ook.
- Een regel `=commando` geeft een knop met het commando als titel. Een regel `titel=` geeft geen knop.
- Een commando waarin zelf een `=` staat en dat geen titel heeft, wordt op die `=` gesplitst (R121). HP zet er dan een titel voor.
- Een opgeslagen lege lijst blijft leeg; de vier eerste knoppen komen niet vanzelf terug.
- De balk heeft de lichte kleuren van de Claude-kolom.
- Afsluiten terwijl er tekst op de prompt staat, plakt `/clear` erachter. Dat is dan geen commando: de tekst wordt als bericht verstuurd, er komt geen sessieregel, en het project stopt na 3 seconden met zijn oude gesprek.
- Afsluiten terwijl Claude bezig is, zet `/clear` in de wachtrij van Claude Code. Komt de sessieregel niet binnen 3 seconden, dan stopt het project met zijn oude gesprek.
- De samenvatting na het afsluiten beschrijft het werk van voor de `/clear`: een gesprek zonder echt bericht slaat `TranscriptReader` over.

### Risico's

| Risico | Wat het plan ermee doet |
|---|---|
| Enter direct na een bracketed paste is in deze repo nooit bewezen. Claude Code kan de Enter als deel van de plakactie zien en er een nieuwe regel van maken. | U5 bewijst dit als eerste in de gebouwde app, met een echte Claude-sessie. Terugval: de Enter na een korte wachttijd sturen. Werkt ook dat niet, dan stopt de bouw en beslist HP. |
| De lus van 5 seconden en de balkronde schrijven voor het gekozen project hetzelfde veld. Een ouder antwoord kan een nieuwer overschrijven. | De volgende ronde van 5 seconden zet het recht. Geen rondeteller. |
| De tiles bar leest nu bij elke ronde uit `ProjectInfoStore` en tekent dus elke 5 seconden opnieuw. | Het tekenen is goedkoop. Blijkt het in de gebouwde app te haperen, dan schrijft de store alleen nog een veranderde stand. |
| Een klik terwijl de actieve pane een vraag van Claude toont (`AskUserQuestion`, goedkeuring van een plan) plakt het commando in die dialoog en bevestigt met Enter de gekozen optie. De tracker kent voor 'klaar' en 'dialoog open' dezelfde toestand, wachtend. | U5 legt in de gebouwde app vast wat er dan gebeurt. Dit plan bouwt geen blokkade; HP beslist op die waarneming of er een moet komen (zie Uitgesteld). |
| Na Afsluiten onthoudt elke Claude-pane een leeg gesprek. Vindt de samenvatting daardoor geen materiaal, dan beschrijft de strook van een afgesloten project niets meer. | U7 controleert in de gebouwde app dat de samenvatting na Afsluiten het werk van voor de `/clear` beschrijft. Zo niet, dan stopt de bouw en beslist HP. |
| Een tweede Maestro op de echte supportmap leegt het `events`-bestand van HP's draaiende app. | Verificatie volgt `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`: eigen `MAESTRO_SUPPORT`, stub voor `MAESTRO_JANITOR`. |

### Bronnen

- `Sources/MaestroCore/GitState.swift`: de velden `changedFiles` en `unpushed`, en `fetch` met `--no-optional-locks`.
- `Sources/MaestroCore/ProjectInfoStore.swift`: `poll`, `isCurrent` en `loopMayRun`.
- `Sources/Maestro/MainWindowController.swift`: `restartLoop`, `placePanes`, `focusChanged`, `lastFocus`, `ask`, `appCameToFront`, en `prefill` voor een issue.
- `Sources/Maestro/TilesBarView.swift`: `TileView` en `IconArea`, met het dimmen vóór de overlays.
- `Sources/Maestro/IssuePaneView.swift`: een view met een vaste balk die zijn frames zet in `setFrameSize`.
- `Sources/Maestro/ProjectStripView.swift`: `PassiveHostingView`, waarvan een klik de first responder in de terminal laat.
- `Sources/MaestroCore/JanitorSummary.swift`: één klein bestand in de supportmap lezen en schrijven.
- `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`: een worktree per parallelle unit.

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | De kleur van de stip in `MaestroCore` | `Sources/MaestroCore/GitState.swift`, `Tests/MaestroCoreTests/GitStateTests.swift` | - |
| U2 | De git-stand van alle tiles: balkronde en lus bij dichte strook | `Sources/MaestroCore/ProjectInfoStore.swift`, `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift`, `Sources/Maestro/MainWindowController.swift` | - |
| U3 | De stip op de tile | `Sources/Maestro/TilesBarView.swift` | U1, U2 |
| U4 | De commandolijst en de actieve pane in `MaestroCore` | `Sources/MaestroCore/CommandBar.swift`, `Tests/MaestroCoreTests/CommandBarTests.swift` | - |
| U5 | De balk onder de Claude-kolom en het versturen | `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift` | U2, U4 |
| U6 | De lijst bewerken | `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/MainMenu.swift` | U5 |
| U7 | Afsluiten in het contextmenu | `Sources/Maestro/TilesBarView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/SessionManager.swift` | U3, U6 |
| U8 | Documentatie | `docs/architecture.md`, `docs/doel.md` | U7 |

U1, U2 en U4 delen geen bestanden en kunnen naast elkaar, elk in een eigen worktree. U5 volgt op U2 omdat beide `MainWindowController.swift` schrijven, en op U4 omdat het de typen van U4 gebruikt. U3 kan naast U5 lopen: ze delen geen bestanden. U7 volgt op U3 en U6 omdat het hun bestanden schrijft.

### U1. De kleur van de stip in `MaestroCore`

- **Goal:** `GitState` zegt zelf welke stip erbij hoort.
- **Requirements:** R111, AE1, AE3, KTD1.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/GitState.swift`, `Tests/MaestroCoreTests/GitStateTests.swift`.
- **Approach:** een klein type met twee waarden (ongecommit, ongepusht) en een afgeleide eigenschap op `GitState` die er één van geeft of niets. De volgorde van R111 staat alleen hier.
- **Execution note:** test-first.
- **Patterns to follow:** de parsertests en `makeRepo` in `GitStateTests.swift`.
- **Test scenarios:**
  - Covers AE1. Twee gewijzigde bestanden en drie ongepushte commits geven ongecommit.
  - Covers AE1. Geen gewijzigde bestanden en drie ongepushte commits geven ongepusht.
  - Covers AE1. Geen gewijzigde bestanden en nul ongepushte commits geven niets.
  - Covers AE3. Geen gewijzigde bestanden en geen upstream (`unpushed` is nil) geven ongepusht.
  - Eén nieuw, niet gevolgd bestand en geen upstream geven ongecommit.
  - Een losse HEAD zonder wijzigingen geeft ongepusht.
  - Integratie: een echte repo met een bare origin geeft na een wijziging ongecommit, na de commit ongepusht en na de push niets.
- **Verification:** `swift test` is groen en de nieuwe tests falen zonder de eigenschap.

### U2. De git-stand van alle tiles: balkronde en lus bij dichte strook

- **Goal:** `ProjectInfoStore` kent de git-stand van elk project in de balk, en die van het gekozen project blijft ook met een dichte strook vers.
- **Requirements:** R110, R112, R113, AE2, KTD2, KTD3, KTD4.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/ProjectInfoStore.swift`, `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift`, `Sources/Maestro/MainWindowController.swift`.
- **Approach:**
  1. `ProjectInfoStore` krijgt een aanroep die van één project alleen de git-stand ophaalt, en een balkronde die dat voor alle `store.barProjects` naast elkaar doet. Beide bewaken het resultaat met `isCurrent`, zoals `poll`.
  2. `loopMayRun` hangt niet meer af van de strook: een gekozen project en de app vooraan zijn genoeg.
  3. `restartLoop` kiest per ronde: met een open strook wat het nu doet, met een dichte strook alleen de git-stand. Het openen van de strook herstart de lus al, dus de eerste ronde daarna is weer een volledige.
  4. Het venster start naast de bestaande lus een tweede taak voor de balkronde (KTD3), die niet afhangt van de selectie, de strook of de voorgrond.
- **Execution note:** test-first voor de store; de twee lussen in het venster worden in de gebouwde app gecontroleerd.
- **Patterns to follow:** `poll` en `summariseBar` in `ProjectInfoStore.swift`; de `Fixture` met stub-runner in `ProjectInfoStoreTests.swift`; de lus in `JanitorState` voor een taak met `Task.sleep`.
- **Test scenarios:**
  - Een balkronde met twee actieve projecten en één inactief project vraagt de git-stand van de twee actieve en niet van het inactieve.
  - Covers AE2. Na een balkronde heeft een project dat niet draait en niet gekozen is een git-stand.
  - Een balkronde roept voor geen enkel project de aanroepen van `WorkflowStep` aan: de stub ziet per project alleen `status`.
  - Een project waarvan de runner faalt (geen repo, map weg) heeft na de ronde geen git-stand, en de andere projecten wel.
  - Een project dat tijdens de ronde verwijderd wordt, krijgt geen vermelding in de store.
  - Een geannuleerde ronde schrijft niets.
  - De aanroep voor één project laat de workflow-stap en de links van dat project ongemoeid.
  - `loopMayRun`: gekozen en vooraan geeft ja; zonder selectie of op de achtergrond geeft nee. De bestaande test met de strook wordt hierop aangepast.
- **Verification:** `swift test` is groen. In de gebouwde app, met een testmap: kort na de start heeft elk balkproject een stand, en een commit in een project dat niet gekozen is, is binnen een minuut verwerkt, ook met de test-app op de achtergrond (zichtbaar zodra U3 er is). De lus van 5 seconden staat stil zolang de app niet vooraan staat, dus HP controleert zelf dat een commit in het gekozen project met een dichte strook de stip binnen een paar seconden kleurt.

### U3. De stip op de tile

- **Goal:** elke projecttile toont de stip van zijn git-stand.
- **Requirements:** R110, R111, R112, R114, AE1, AE2, AE3.
- **Dependencies:** U1, U2.
- **Files:** `Sources/Maestro/TilesBarView.swift`.
- **Approach:** `TileView` krijgt de stip van zijn project als losse waarde, zoals `attention`, uit `info.info(project.id).git`. De stip is een overlay rechtsonder op `IconArea`, in de keten ná het dimmen, zodat hij op een gedimde tile zijn kleur houdt (R114). Maat en plek: een cirkel van ongeveer 9 punten met een witte rand, een paar punten over de hoek, zonder de naam eronder te raken. Oranje is het oranje van de strook (`#BC4C00`); geel moet daar op deze maat duidelijk van verschillen, bijvoorbeeld `#D4A72C`. `JanitorTile` en de + zijn eigen views en blijven zoals ze zijn.
- **Patterns to follow:** de overlay rechtsboven met `WaitingDot` en `BusySpinner` in `TileView`.
- **Test scenarios:** Test expectation: none -- het target `Maestro` heeft geen tests; de regel zelf is getest in U1.
- **Verification:** in de gebouwde app met een testmap en vier scratch-repo's (schoon en gepusht, gewijzigd, ongepusht, zonder remote) plus een map zonder repo: de tiles tonen niets, oranje, geel, geel en niets. Een tile die niet draait toont zijn stip in kleur. Een wachtend project toont de rode markering rechtsboven en de stip rechtsonder naast elkaar. HP beoordeelt de twee kleuren op het oog.

### U4. De commandolijst en de actieve pane in `MaestroCore`

- **Goal:** van tekst naar knoppen, het bestand met de lijst, en de keuze van de actieve Claude-pane, alles getest.
- **Requirements:** R118, R119, R120, R121, AE6, AE7, AE8, KTD6, KTD7.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/CommandBar.swift`, `Tests/MaestroCoreTests/CommandBarTests.swift`.
- **Approach:** één bestand met drie dingen: de ontleding van de tekst in knoppen met een titel en een commando (R121), het lezen en schrijven van `commands.txt` in een supportmap met de tekst van R119 als er geen bestand is, en de functie die uit de pane met de focus, de laatst gebruikte Claude-index en het aantal Claude-panes de actieve index geeft (R118). Indexen tellen vanaf 0: 0 is de bovenste Claude-pane.
- **Execution note:** test-first.
- **Patterns to follow:** `read` en `write` in `Sources/MaestroCore/JanitorSummary.swift`, met een `os.Logger`-regel bij een onleesbaar bestand; `makeTempDir()` uit `Tests/MaestroCoreTests/HookEventLogTests.swift`.
- **Test scenarios:**
  - Covers AE7. `commit en publish=/commit en draai daarna publish.sh` geeft de titel `commit en publish` en het commando `/commit en draai daarna publish.sh`.
  - `/clear` geeft een knop met `/clear` als titel en als commando.
  - `  bouw  =  /hp:build  ` geeft de titel `bouw` en het commando `/hp:build`.
  - `a=b=c` geeft de titel `a` en het commando `b=c`.
  - Lege regels en regels met alleen spaties geven geen knop; de volgorde van de overige regels blijft.
  - `=/clear` geeft een knop met `/clear` als titel; `titel=` geeft geen knop.
  - Lege tekst geeft geen knoppen.
  - Een supportmap zonder `commands.txt` geeft de vier regels van R119, in die volgorde.
  - Covers AE8. Schrijven en daarna lezen geeft dezelfde tekst terug, ook in een supportmap die nog niet bestaat.
  - Een geschreven lege tekst leest terug als leeg, niet als de vier eerste knoppen.
  - Actieve pane: de focus in de tweede van drie Claude-panes (index 1) geeft 1, wat de laatst gebruikte index ook is.
  - Covers AE6. Actieve pane: de focus in een shell, laatst gebruikt index 2 en drie panes geeft 2.
  - Actieve pane: de focus in een shell en nooit een Claude-pane gebruikt geeft 0.
  - Actieve pane: laatst gebruikt index 2 terwijl er nog maar twee panes zijn geeft 0.
  - Actieve pane: nul Claude-panes geeft niets.
- **Verification:** `swift test` is groen.

### U5. De balk onder de Claude-kolom en het versturen

- **Goal:** de balk staat onder de Claude-kolom en een klik of shift-klik brengt het commando naar de actieve Claude-pane.
- **Requirements:** R115, R116, R117, R118, R119, R122, AE4, AE5, AE6, KTD5, KTD7, KTD8, KTD10.
- **Dependencies:** U2, U4.
- **Files:** `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift`.
- **Approach:**
  1. Bewijs eerst KTD8 in de gebouwde app: plak een commando in een echte Claude-sessie en stuur Enter erachteraan. Leg vast wat werkt (direct of met een korte wachttijd) voordat de rest gebouwd wordt.
  2. `CommandBarView.swift` bevat de waarneembare lijst met knoppen, de SwiftUI-balk (knoppen in een horizontale scroll, de bewerkknop rechts erbuiten, elke knop met zijn commando als tooltip) en de omhullende view die de Claude-kolom boven en de balk onder zet met frames in `setFrameSize`.
  3. `buildLayout` zet de omhullende view in de buitenste split op de plek van de Claude-kolom. `columns` blijft de twee kolomsplits bevatten, zodat `placePanes`, het opslaan van de aandelen en `containers` niet veranderen.
  4. Het venster onthoudt per project de laatst gebruikte Claude-index in `focusChanged` en in `onPanesChanged`, en vraagt U4 welke pane actief is. De balk leest de pane met de focus op het moment van de klik; de knoppen nemen zelf de focus niet.
  5. `SessionManager` zegt of een pane invoer aanneemt (sessieregel gezien, proces draait). `TerminalPaneView` krijgt naast `prefill` een manier om Enter te sturen. Shift komt uit `NSApp.currentEvent`.
  6. De lijst wordt bij de start gelezen uit de supportmap die `AppDelegate` al bepaalt, zodat `MAESTRO_SUPPORT` ook hier geldt.
- **Execution note:** begin met stap 1; faalt die ook met de terugval, stop dan en leg het aan HP voor.
- **Patterns to follow:** `IssuePaneView.setFrameSize` voor de vaste balk; `PassiveHostingView` met `sizingOptions = []` en `.focusable(false)` voor knoppen die de focus niet pakken; `MainWindowController.prefill` voor een issue en `SessionManager.whenReady` voor het moment waarop een pane invoer aanneemt.
- **Test scenarios:** Test expectation: none -- het target `Maestro` heeft geen tests; de lijst en de keuze van de pane zijn getest in U4.
- **Verification:** in de gebouwde app.
  - De balk staat onder de Claude-kolom, even breed, ook met drie Claude-panes en met een issue-pane ernaast. De shell-kolom, het issue-pane, de Janitor-pagina en een project dat niet draait hebben geen balk.
  - Een divider in de Claude-kolom verslepen bewaart de aandelen nog; na een herstart staan de panes zoals HP ze liet. Splitsen en sluiten werken als voorheen.
  - Covers AE4. Klik op `/clear` met de focus in de tweede Claude-pane: alleen die pane begint een leeg gesprek.
  - Covers AE5. Shift-klik op `/hp:build`: het commando staat op de prompt, niet verstuurd, cursor erachter, focus in de pane.
  - Covers AE6. Typen in de shell en dan klikken: het commando gaat naar de laatst gebruikte Claude-pane.
  - Een klik terwijl de trust-dialoog van een nieuwe map openstaat doet niets, en Claude blijft draaien.
  - Een klik en een shift-klik terwijl Claude een vraag met keuzes toont: wat er gebeurt is waargenomen en aan HP gemeld.
  - Met twintig knoppen in `commands.txt` blijft de balk even hoog, staat de bewerkknop rechts en zijn alle knoppen met schuiven te bereiken.
  - Echte klikken, shift-klikken en de focus op het scherm controleert HP zelf; een directe aanroep vanuit een debug-hook telt niet als klik.

### U6. De lijst bewerken

- **Goal:** de knop rechts in de balk opent het tekstveld, en opslaan vervangt de knoppen meteen.
- **Requirements:** R120, R121, AE7, AE8, KTD6, KTD9.
- **Dependencies:** U5.
- **Files:** `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/MainMenu.swift`.
- **Approach:** de bewerkknop roept het venster aan, dat een dialoog toont met een meerregelig tekstveld in een scrollview, gevuld met de tekst uit `commands.txt` (of de vier regels van R119), en de knoppen 'Bewaar' en 'Annuleer'. Enter geeft in het veld een nieuwe regel. Bewaren schrijft het bestand en zet de waarneembare lijst, waarna de balk zichzelf opnieuw tekent. Het menu Bewerken krijgt Knip, Herstel en Opnieuw; het tekstveld staat undo toe.
- **Patterns to follow:** `ask` in `MainWindowController.swift`; `item(...)` in `MainMenu.swift`.
- **Test scenarios:** Test expectation: none -- het target `Maestro` heeft geen tests; ontleden, lezen en schrijven zijn getest in U4.
- **Verification:** in de gebouwde app.
  - Covers AE7. De regel `commit en publish=/commit en draai daarna publish.sh` toevoegen en bewaren geeft meteen een knop 'commit en publish'.
  - Covers AE8. De nieuwe knop staat ook in een ander project, en na een herstart nog steeds.
  - Enter in het veld geeft een nieuwe regel en sluit de dialoog niet.
  - Annuleren laat het bestand en de knoppen zoals ze waren.
  - Cmd+X, Cmd+C, Cmd+V, Cmd+A en Cmd+Z werken in het veld. In een terminal-pane doen Cmd+Z en Cmd+X niets anders dan voorheen.
  - Na het sluiten van de dialoog staat de focus weer in de pane waar hij stond.

### U7. Afsluiten in het contextmenu

- **Goal:** 'Afsluiten' stuurt `/clear` naar elke Claude-pane en stopt het project daarna.
- **Requirements:** R123, AE9, KTD8, KTD11.
- **Dependencies:** U3, U6.
- **Files:** `Sources/Maestro/TilesBarView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/SessionManager.swift`.
- **Approach:** het contextmenu krijgt 'Afsluiten' tussen 'Stoppen' en 'Naar inactief', alleen bij een draaiend project. `SessionManager` krijgt een manier om werk te laten wachten op de volgende sessieregel van een pane, naast `whenReady`, dat alleen op de eerste wacht. Het venster stuurt `/clear` met Enter naar elke Claude-pane die invoer aanneemt, via wat U5 daarvoor bouwde, en roept `stop` aan als elke pane zijn sessieregel gaf of na 3 seconden. Voor het stoppen controleert het dat het project nog draait.
- **Patterns to follow:** `whenReady` en `remember(conversation:of:)` in `SessionManager.swift`; `stop` in `MainWindowController.swift`.
- **Test scenarios:** Test expectation: none -- het target `Maestro` heeft geen tests.
- **Verification:** in de gebouwde app, met een testmap.
  - Covers AE9. Afsluiten op een project met twee Claude-panes: het `events`-bestand krijgt per pane een nieuwe sessieregel, `projects.json` onthoudt per pane het nieuwe gesprek, en het project staat op active. Na een nieuwe start draait elke pane met `--resume` op dat lege gesprek.
  - Afsluiten terwijl de trust-dialoog openstaat: het project stopt zonder dat er iets in de dialoog getypt is.
  - Afsluiten op een project waarvan Claude bezig is: het project stopt na hooguit 3 seconden.
  - De samenvatting in de strook beschrijft na Afsluiten het werk van voor de `/clear`.
  - 'Stoppen' doet wat het deed: geen `/clear`, de volgende start hervat het gesprek.
  - Het menu toont 'Afsluiten' alleen bij een draaiend project, tussen 'Stoppen' en 'Naar inactief'; dat controleert HP zelf.

### U8. Documentatie

- **Goal:** `docs/architecture.md` en `docs/doel.md` beschrijven de stip, de balk en Afsluiten.
- **Requirements:** R110 tot en met R123.
- **Dependencies:** U7.
- **Files:** `docs/architecture.md`, `docs/doel.md`.
- **Approach:** in `docs/architecture.md` de nieuwe bestanden in de twee tabellen, `commands.txt` in 'Files on disk', de balkronde en de lus bij een dichte strook onder 'Project strip', de omhullende view en de balk onder 'Panes and sessions', Afsluiten en het wachten op de sessieregel onder 'Panes and sessions', en onder 'When a pane takes input' wat er in de gebouwde app is waargenomen over Enter na een plakactie, met de versie van Claude Code. In `docs/doel.md` de stip bij de tiles, de balk onder de Claude-kolom en Afsluiten, in gewone taal.
- **Test scenarios:** Test expectation: none -- alleen documentatie.
- **Verification:** elk nieuw bestand en elk nieuw gedrag uit U1 tot en met U7 is terug te vinden; er staat niets in dat de code niet doet.

---

## Verification Contract

| Wat | Hoe | Geldt voor |
|---|---|---|
| Tests van `MaestroCore` | `swift test` is groen | U1, U2, U4, en als regressie na elke unit |
| De app bouwt | `scripts/build-app.sh` slaagt | U2, U3, U5, U6, U7 |
| Gedrag in het venster, door een agent | De binary direct gestart met een eigen `MAESTRO_SUPPORT` en een stub voor `MAESTRO_JANITOR`, een `projects.json` die naar scratch-repo's wijst, en controles op procesniveau, volgens `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md` | U2, U3, U5, U6, U7 |
| Gedrag in het venster, door HP | `./runlocal.sh`, met de punten onder Verification van U2, U3, U5, U6 en U7: de stip van het gekozen project bij een dichte strook, de kleuren, echte klikken en shift-klikken, focus, dividers slepen, het contextmenu | U2, U3, U5, U6, U7 |

Fixtures gebruiken verzonnen namen; de repo is publiek. Een echte Claude-sessie in een scratchmap laat een gespreksmap in `~/.claude/projects/` en een trust-vermelding in `~/.claude.json` achter; die worden na afloop opgeruimd.

## Definition of Done

- Alle eisen R110 tot en met R123 zijn waar in de gebouwde app, en AE1 tot en met AE9 zijn stuk voor stuk nagelopen.
- `swift test` is groen, met de nieuwe tests van U1, U2 en U4.
- Wat er over Enter na een plakactie is waargenomen, staat in `docs/architecture.md`.
- Het opslaan van de pane-aandelen, splitsen, sluiten en het issue-pane werken als voorheen.
- Er staat geen debug-hook, proefcode of verlaten poging in de diff.
- `docs/architecture.md` en `docs/doel.md` zijn bijgewerkt.

## Uitgesteld

- Een eigen lijst per project. Trigger: HP zet een commando in de lijst dat maar in één project zin heeft.
- De store schrijft alleen een veranderde git-stand. Trigger: de tiles bar hapert zichtbaar bij het verversen.
- Een klik doet niets zolang de pane een vraag van Claude toont. Dat vraagt een eigen toestand voor 'dialoog open' in de hooks en de tracker. Trigger: de waarneming in U5 laat zien dat een klik een keuze bevestigt, en HP wil dat niet.
- De balkronde pauzeert als Maestro op de achtergrond staat. Trigger: de ronde is terug te zien in het energieverbruik van de Mac.
- De balkronde beperkt het aantal `git status`-processen naast elkaar. Trigger: de ronde duurt met HP's projecten langer dan 10 seconden of is merkbaar in de terminals.
