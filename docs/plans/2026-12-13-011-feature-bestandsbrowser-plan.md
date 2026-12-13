---
title: Bestandsbrowser op telefoon en iPad - Plan
type: feat
date: 2026-12-13
topic: bestandsbrowser
origin: docs/brainstorms/2026-12-13-bestandsbrowser-requirements.md
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
execution: code
verified_at: 4a0d879e4f30aa79b87baf7afa046dd9328bca8d
---

# Bestandsbrowser op telefoon en iPad - Plan

## Goal Capsule

- **Doel:** HP leest en verbetert de bestanden van een project vanaf zijn iPhone of iPad, zonder achter de Mac te zitten.
- **Middel:** een tab 'Bestanden' in het projectscherm van de telefoon-webapp, gevoed door nieuwe routes van `PhoneServer` die alleen binnen de projectfolder lezen en schrijven (KTD1, KTD2).
- **Autoriteit:** de Product Contract hieronder (overgenomen uit de origin) wint op gedrag; de KTD's winnen op mechanisme; een unit overschrijft geen van beide.
- **Stopcondities:** stop en vraag HP als CoreGraphics in MaestroCore geen PDF-pagina kan renderen (U2, eerste check), of als een PDF-pagina op de iPhone niet als afbeelding te tonen is.
- **Uitvoering:** `/hp:build`, TDD: elke unit met testbare logica (U1 tot en met U8, de API-typen van U5 inbegrepen) begint met de rode test. Parallelle units elk in een eigen worktree (zie `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`).

---

## Product Contract

Product Contract overgenomen uit de origin, betekenis en ID's ongewijzigd.

### Summary

In het projectscherm staat na de pane-tabs een tab 'Bestanden'. Die toont de projectfolder: mappen eerst, dan bestanden, zonder wat git negeert en zonder verborgen bestanden. Markdown opent opgemaakt, andere tekst als platte tekst, PDF en afbeeldingen als weergave. Tekst en Markdown zijn te bewerken en op te slaan, met een vraag bij een conflict. Paden in de Claude-chat openen het bestand. Op de iPad staan lijst en bestand naast elkaar.

### Problem Frame

Claude schrijft plannen en notities als bestanden. Op de telefoon ziet HP alleen de chat, niet het bestand zelf, en een kleine correctie kan alleen via een opdracht aan Claude of achter de Mac.

### Key Decisions

- **Alleen telefoon en iPad, niet de Mac.** (session-settled: user-approved, gekozen boven ook een browser in de Mac-app: op de Mac zijn Finder en een editor er al.) Bewuste uitzondering op de regel dat Maestro-wijzigingen in beide versies komen. Governs R170.
- **Bekijken plus tekst bewerken, geen bestandsbeheer.** (session-settled: user-approved, gekozen boven alleen bekijken en boven aanmaken/hernoemen/verwijderen.) Governs R180, R181, R182, R183.
- **Toon wat git niet negeert.** (session-settled: user-approved, gekozen boven alles behalve .git en boven een schakelaar: overzichtelijk en geen geheimen op het scherm.) Governs R172, R173.
- **Afbeeldingen tonen, binaire bestanden niet.** (session-settled: user-approved, gekozen boven alleen tekst en PDF en boven doorgeven aan iOS.) Governs R177, R178.
- **Ingang is een extra tab na de panes.** (session-settled: user-approved, gekozen boven een knop in de projectkop of op de startpagina.) Governs R170.
- **Conflict bij opslaan: vragen, overschrijven of herladen.** (session-settled: user-directed, gekozen boven weigeren en boven stil overschrijven.) Governs R181.
- **Paden in de chat zijn links.** (session-settled: user-approved, gekozen boven alleen via de tab.) Governs R184.
- **iPad: lijst en bestand naast elkaar.** (session-settled: user-directed, gekozen boven dezelfde indeling als de telefoon.) Governs R185.

### Requirements

**Ingang en navigatie**

- R170. Het projectscherm van de web-app heeft na de pane-tabs een tab 'Bestanden'. De Mac-app krijgt geen bestandsbrowser.
- R171. De tab opent op de hoofdmap van het project. Mappen eerst, dan bestanden, elk alfabetisch (hoofdletterongevoelig). Een tik op een map opent die map; een broodkruimelpad bovenaan gaat terug naar elke bovenliggende map.
- R172. In een git-repo staat niet in de lijst wat git negeert, en ook `.git` zelf niet.
- R173. Verborgen bestanden en mappen (naam begint met `.`) staan nooit in de lijst, ook niet in een project zonder git.
- R174. De browser komt nooit buiten de projectfolder, ook niet via `..` of een symlink die naar buiten wijst. Een genegeerd of verborgen bestand is ook niet op te vragen als iemand het pad zelf intypt.

**Bekijken**

- R175. Een Markdown-bestand (`.md`, `.markdown`) opent opgemaakt, met dezelfde opmaak als Claude's teksten in de chat.
- R176. Een ander tekstbestand opent als platte tekst in een vast-brede letter, met behoud van regels.
- R177. Een PDF opent als leesbare weergave waarin HP door alle pagina's kan scrollen. PNG, JPG, GIF, WebP en SVG openen als afbeelding.
- R178. Een bestand dat geen tekst, PDF of afbeelding is, staat in de lijst maar is grijs en opent niet.
- R179. Een bestand dat te groot is om prettig te tonen, opent niet en zegt dat het te groot is (grens: KTD5).

**Bewerken**

- R180. Een tekst- of Markdown-bestand heeft een knop Bewerken: de ruwe tekst in een tekstveld met Opslaan en Annuleren. Opslaan schrijft weg en toont daarna weer de weergave.
- R181. Is het bestand gewijzigd sinds HP het opende, dan schrijft Opslaan niets weg maar vraagt: overschrijven of herladen. Overschrijven schrijft HP's tekst weg; herladen haalt de nieuwe versie op en gooit HP's wijzigingen weg.
- R182. Annuleren of weggaan met niet-opgeslagen wijzigingen vraagt eerst of HP die wil weggooien.
- R183. Een opgeslagen bestand houdt zijn regeleindes en zijn slotregeleinde, zodat `git diff` alleen HP's wijziging toont.

**Chat**

- R184. Een pad in een Claude-bericht dat naar een bestaand, zichtbaar bestand in het project wijst, is een link die het bestand opent in de tab Bestanden. Een pad dat niet bestaat blijft gewone tekst.

**iPad**

- R185. Op een breed scherm staan de lijst links en het geopende bestand rechts. Op een smal scherm is het lijst, tik, bestand schermvullend, terug.

### Acceptance Examples

- AE1 (R184, R175). Claude schrijft "Plan staat in `docs/plans/2026-12-13-011-feature-bestandsbrowser-plan.md`". HP tikt op het pad en leest het plan opgemaakt.
- AE2 (R180, R183). HP opent `README.md`, tikt Bewerken, verbetert een typo en slaat op. Op de Mac toont `git diff` precies die ene regel.
- AE3 (R181). HP bewerkt een plan; intussen past Claude hetzelfde bestand aan. Opslaan vraagt overschrijven of herladen; herladen toont Claude's versie.
- AE4 (R172, R173, R174). In de lijst staan geen `.git`, `.venv`, `node_modules` of `.env`. Een verzoek om `../` of om `.env` geeft geen inhoud.
- AE5 (R177). HP opent een PDF van twaalf pagina's en scrollt naar de laatste.
- AE6 (R185). Op de iPad in liggende stand staat de mappenlijst links; een tik op een bestand toont het rechts, de lijst blijft staan.

### Scope Boundaries

- Geen bestandsbrowser in de Mac-app.
- Geen bestanden aanmaken, hernoemen, verplaatsen of verwijderen; geen mappen aanmaken; geen uploaden via de browser.
- Geen schakelaar om genegeerde of verborgen bestanden toch te tonen.
- Geen syntax highlighting, zoeken in bestanden of op bestandsnaam.
- PDF's en afbeeldingen zijn niet te bewerken of te annoteren. Tekst in een PDF is niet te selecteren (gevolg van KTD4).

### Deferred to Follow-Up Work

- Een cache van gerenderde PDF-pagina's. Trigger: een PDF van meer dan 20 pagina's scrollt merkbaar traag.
- Bewerken van een bestand met gemengde regeleindes. Trigger: HP komt zo'n bestand tegen dat hij wil bewerken.
- Tekstbestanden in een andere codering dan UTF-8. Trigger: HP mist een bestand dat grijs staat.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Alle bestandslogica in MaestroCore, de server leest en schrijft buiten de main actor.** Een nieuw type `ProjectFiles` in `Sources/MaestroCore/` doet pad-controle, zichtbaarheid, lijst, soort, lezen en opslaan. De bridge geeft alleen `project.path` terug in één `MainActor.run`; daarna doet de server de IO, zoals bij `ChatCache` en `PhoneUpload`. Zo is alles met Swift Testing te testen: `PhoneServer` en `PhoneBridge` zitten in de executable target en hebben geen tests.
- KTD2. **Pad-controle op het opgeloste pad, en zichtbaarheid bij elk verzoek.** Een gevraagd pad is altijd relatief aan de projectfolder. De server lost het op inclusief symlinks en weigert alles wat dan niet onder de opgeloste projectfolder ligt. Daarna moet geen enkel deel van het opgeloste pad, relatief aan de opgeloste projectfolder, met `.` beginnen en mag git dat opgeloste pad niet negeren; een symlink naar `.env` of naar een genegeerd bestand valt zo ook af. Dat geldt voor lijst, lezen, afbeelding, PDF-pagina en opslaan (R174). Een verboden pad geeft 404, net als een pad dat niet bestaat, zodat de telefoon niet kan zien wat er verborgen staat.
- KTD3. **Wat git negeert via `git check-ignore -z --stdin`, met de repo-vraag apart.** Of de projectfolder in een repo ligt, bepaalt eerst `/usr/bin/git -C <project> rev-parse --is-inside-work-tree`: lukt dat niet, dan is er geen repo en geldt alleen de punt-regel. In een repo gaan alle opgeloste paden van een verzoek in één keer, NUL-gescheiden, naar `/usr/bin/git -C <project> check-ignore -z --stdin` (mappen met een `/` erachter), en wordt de uitvoer op NUL gesplitst; zonder `-z` zet git een naam als `café.log` tussen aanhalingstekens en klopt de vergelijking niet. Beide via de geïnjecteerde `ProcessRunner` (in productie `Subprocess.run`) met een timeout van 10 seconden, zoals `GitState.fetch`. Een exitcode anders dan 0 komt binnen als `SubprocessError.failed(exitCode:output:)`; de foutmelding van git gaat verloren, want `Subprocess.run` gooit stderr weg. Exitcode 1 betekent dat niets genegeerd wordt. Elk ander falen binnen een repo, ook 128, sluit dicht: een lijst wordt leeg met `error`, lezen, afbeelding, PDF en opslaan geven 404. Bekende tracked bestanden die toch in `.gitignore` passen, toont git niet als genegeerd; dat is goed.
- KTD4. **PDF als afbeeldingen per pagina, gerenderd op de Mac.** iOS toont een PDF in een `iframe` of `embed` alleen op de eerste pagina, en navigeren naar een PDF in een beginscherm-app laat HP vastzitten zonder terugknop (WebKit-bugs 253671 en 290847). De CSP `frame-ancestors 'none'` blokkeert een frame bovendien ook binnen dezelfde origin. Daarom rendert MaestroCore met CoreGraphics (`CGPDFDocument`) en ImageIO elke pagina als PNG van 1200 pixels breed; de webapp toont ze als `<img loading="lazy">` onder elkaar. Gekozen boven pdf.js meeleveren: geen dependency van ruim een megabyte, geen worker en geen CSP-wijziging.
- KTD5. **Grenzen.** Tekst en Markdown openen tot 1 MB. Een afbeelding tot 20 MB. Een PDF tot 50 MB. De opslaanroute neemt een JSON-body tot 2 MB, een eigen uitzondering in `PhoneRequestGuard` zoals de 20 MB van `/api/upload`.
- KTD6. **Soort van een bestand: extensie voor PDF en afbeeldingen, inhoud voor tekst.** `.pdf` is pdf; `.png .jpg .jpeg .gif .webp .svg` is image; `.md .markdown` die tekst zijn is markdown. Elk ander bestand is text als de eerste 8 KB geldige UTF-8 zijn zonder NUL-byte, anders other; een onvolledig teken van hooguit 3 bytes aan het eind van die 8 KB telt niet als ongeldig. Alleen een markdown-, text-, image- of pdf-bestand boven zijn grens van KTD5 krijgt soort large; een other-bestand blijft other, hoe groot ook. De lijst leest per bestand dus hooguit 8 KB.
- KTD7. **Versie is een SHA-256 van de bytes, alleen voor markdown en text.** Lezen geeft de versie mee; opslaan stuurt de versie terug. Klopt die niet meer, dan 409 met `changed: true` en zonder schrijven. Met `force: true` schrijft de server toch. Gekozen boven wijzigingstijd plus grootte: een snelle schrijfactie van Claude binnen dezelfde seconde met dezelfde grootte valt dan niet weg. Schrijven gaat atomisch (`Data.write(options: .atomic)`).
- KTD8. **Regeleindes herstelt de server.** Een tekstveld geeft altijd LF terug. Bij lezen bepaalt `ProjectFiles` of het bestand alleen CRLF, alleen LF of gemengd heeft. Bij opslaan van een CRLF-bestand zet de server LF terug naar CRLF. Een gemengd bestand krijgt `editable: false` en de webapp toont dan geen knop Bewerken maar 'Gemengde regeleindes, bewerk op de Mac'. Het slotregeleinde blijft vanzelf staan, want de webapp zet de waarde van het tekstveld met JavaScript en stuurt die ongewijzigd terug.
- KTD9. **SVG alleen via `<img>`, met een eigen CSP op het antwoord.** De afbeeldingsroute stuurt een SVG als `image/svg+xml` met `Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; sandbox`. In een `<img>` draait een SVG geen script; de header dekt het geval dat iemand de URL rechtstreeks opent.
- KTD10. **Chatlinks berekent de server.** Bij het antwoord van `GET /api/pane` voor een Claude-pane stuurt de server `links` mee: een lijst van tekens zoals ze in de chat staan, elk met het relatieve pad van een bestaand zichtbaar bestand. `ChatPaths` in MaestroCore zoekt kandidaten in de berichten van Claude: inline code en losse woorden met een `/` of een bestandsextensie, relatief of absoluut binnen de projectfolder, met een `:regelnummer` erachter weggehaald. De server rekent dit alleen opnieuw uit als de chat veranderd is. `text` is het woord zonder leestekens aan het eind (`.,;:!?)`); de webapp splitst losse woorden op witruimte, haalt dezelfde leestekens eraf en maakt van een code-span of woord waarvan de tekst dan in `links` staat een link naar het bestand, met de leestekens erachter als gewone tekst; de Markdown-renderer blijft alleen met `textContent` werken.
- KTD12. **De Markdown-renderer krijgt tabellen, frontmatter, citaten, `####` en horizontale lijnen.** Plannen en brainstorms staan daar vol mee; zonder deze uitbreiding staan ze als ruwe tekst in beeld. De uitbreiding zit in de gedeelde `markdown()`, dus de chat krijgt ze ook en R175 (dezelfde opmaak als de chat) blijft waar. Frontmatter (een `---`-blok op regel 1) wordt een blok in kleine vaste-breedteletter, geen tabel. Een tabel is een kopregel, een scheidingsregel met `-` en `|`, en rijen; cellen gaan door `inline()`. Een brede tabel scrollt horizontaal binnen zijn eigen blok, niet de pagina. Alles blijft `textContent`. (session-settled: user-directed, gekozen boven alleen de chat-subset: plannen moeten op de telefoon leesbaar zijn.)
- KTD11. **Geen polling op de bestandsschermen.** Lijst en bestand laden bij openen en bij `visibilitychange`; `refresh()` plant voor de files-route geen volgende vraag. Tijdens bewerken laadt niets opnieuw, zodat het tekstveld nooit vervangen wordt. Het scherm gebruikt de vaste kop van `paneSkeleton` met de pane-tabs (uit `/api/home`, eenmalig bij openen) en 'Bestanden' als huidige tab, zonder dock; zo is elke Claude-pane met één tik terug te bereiken. De route-sleutel is `files/<project>`, zodat een ander pad de delen ververst zonder de pagina opnieuw op te bouwen.

### High-Level Technical Design

```mermaid
flowchart LR
  W[Webapp tab Bestanden] -->|GET /api/files, /api/file, /api/image, /api/pdf| S[PhoneServer]
  W -->|POST /api/file/save| S
  S -->|1x MainActor.run: project.path| B[PhoneBridge]
  S -->|buiten main actor| F[ProjectFiles]
  S --> P[PdfPages]
  S --> C[ChatPaths]
  F -->|check-ignore --stdin| G[/usr/bin/git/]
  C --> F
```

Toestanden van een geopend tekstbestand in de webapp:

```mermaid
stateDiagram-v2
  [*] --> Bekijken
  Bekijken --> Bewerken: Bewerken (alleen editable)
  Bewerken --> Bekijken: Annuleren, geen wijziging
  Bewerken --> Weggooien: Annuleren of weggaan met wijziging
  Weggooien --> Bekijken: Weggooien na Annuleren
  Weggooien --> [*]: Weggooien na weggaan, de gekozen bestemming opent
  Weggooien --> Bewerken: Doorgaan
  Bewerken --> Opslaan: Opslaan
  Opslaan --> Bekijken: 200, nieuwe versie
  Opslaan --> Conflict: 409 changed
  Opslaan --> Bewerken: andere fout, melding, tekst blijft
  Conflict --> Opslaan: Overschrijven (force)
  Conflict --> Bekijken: Herladen
```

### API

Alle routes gaan door `PhoneRequestGuard.check`. `project` is de UUID, `path` is relatief aan de projectfolder en URL-gecodeerd; leeg is de hoofdmap.

| Route | Antwoord |
|---|---|
| `GET /api/files?project=&path=` | `{path, entries: [{name, kind, size}], error?}` met `kind` uit `dir markdown text pdf image other large`, mappen eerst, dan hoofdletterongevoelig alfabetisch; `error` alleen als git faalde (KTD3) |
| `GET /api/file?project=&path=` | markdown of text: `{path, kind, text, version, editable}`. pdf: `{path, kind, pages}`. image: `{path, kind}`. map: `{path, kind: "dir"}`. other: 422. large: 413 |
| `GET /api/image?project=&path=` | de bytes met het juiste mediatype; SVG met de CSP van KTD9; alleen soort image |
| `GET /api/pdf?project=&path=&page=` | PNG van pagina `page` (vanaf 1); 404 buiten het bereik |
| `POST /api/file/save` | body `{project, path, text, version, force}`. 200 `{version}`; 409 `{error, changed: true}`; 422 voor niet-tekst of gemengde regeleindes |

Onbekend project, verboden pad en niet-bestaand pad zijn 404 (KTD2). `GET /api/pane` voor een Claude-pane krijgt `links: [{text, path}]` erbij (KTD10).

Hash-routes in de webapp: `#/p/<id>/files` (hoofdmap), `#/p/<id>/files/<pad>` (map of bestand; elk deel apart URL-gecodeerd). `route()` in `app.js` herkent `files` vóór de bestaande terugval naar het projectscherm. Bij openen van een hash vraagt de webapp eerst `/api/file`; bij `kind: "dir"` toont het de lijst via `/api/files`.

### Assumptions

- Een project is in de web-app alleen te openen door erop te tikken, wat het start als het niet draait; de tab Bestanden hoeft voor een niet-draaiend project niets bijzonders te doen.
- `git check-ignore` meldt ook een bestand binnen een genegeerde map als genegeerd (exit 0), niets genegeerd is exit 1, geen repo exit 128; `.git` zelf meldt het nooit, daarom houdt de punt-regel die weg. Vastgesteld met git 2.54 en 2.56.
- CoreGraphics rendert PDF-pagina's zonder AppKit, dus `PdfPages` kan in MaestroCore. U2 controleert dit als eerste test.
- Een UTF-8 BOM gaat ongewijzigd heen en terug. U1 test dit; lukt het niet, dan krijgt zo'n bestand `editable: false`.
- Testdata gebruikt verzonnen namen; de repo is publiek.

---

## Implementation Units

### Uitvoeringstabel

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | `ProjectFiles`: pad-controle, zichtbaarheid, lijst, soort, lezen, opslaan | `Sources/MaestroCore/ProjectFiles.swift` (nieuw), `Tests/MaestroCoreTests/ProjectFilesTests.swift` (nieuw) | - |
| U2 | `PdfPages`: aantal pagina's en PNG per pagina | `Sources/MaestroCore/PdfPages.swift` (nieuw), `Tests/MaestroCoreTests/PdfPagesTests.swift` (nieuw) | - |
| U3 | Gatekeeper: 2 MB voor opslaan | `Sources/MaestroCore/PhoneRequestGuard.swift`, `Tests/MaestroCoreTests/PhoneRequestGuardTests.swift` | - |
| U4 | `ChatPaths`: paden in de chat | `Sources/MaestroCore/ChatPaths.swift` (nieuw), `Tests/MaestroCoreTests/ChatPathsTests.swift` (nieuw) | U1 |
| U5 | Routes, bridge en API-typen | `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift` | U1, U2, U3, U4 |
| U6 | Webapp: tab, lijst, weergave, iPad | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_files.py` (nieuw) | - |
| U7 | Webapp: bewerken, conflict, weggooien | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_edit.py` (nieuw) | U6 |
| U8 | Webapp: links in de chat | `Support/Web/app.js`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_chatlinks.py` (nieuw) | U7 |
| U9 | Documentatie | `docs/architecture.md`, `docs/doel.md` | U5, U8 |

U1, U2, U3 en U6 kunnen tegelijk, elk in een eigen worktree. U6 werkt tegen de gestubde API uit de tabel hierboven en hangt dus niet van de Swift-kant af. U7 en U8 volgen op U6, achter elkaar, want ze delen `app.js`.

### U1. ProjectFiles

- **Goal:** één type dat een relatief pad veilig oplost binnen een projectfolder en daar lijst, leest en opslaat.
- **Requirements:** R171, R172, R173, R174, R176, R178, R179, R181, R183; KTD1, KTD2, KTD3, KTD5, KTD6, KTD7, KTD8.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/ProjectFiles.swift`, `Tests/MaestroCoreTests/ProjectFilesTests.swift`.
- **Approach:**
  1. Neemt de projectfolder als `String` (`Project.path`) en een `ProcessRunner`, zoals `ProjectInfoStore`.
  2. Lost het pad op met symlinks en vergelijkt per padcomponent met de opgeloste projectfolder, niet als tekst-prefix (anders zou `/proj/maestro2` onder `/proj/maestro` vallen).
  3. Lijst, lezen, opslaan en de controle voor afbeelding en PDF lopen allemaal via dezelfde zichtbaarheidscontrole van KTD2.
  4. Opslaan schrijft alleen naar een bestaand bestand van soort text of markdown.
- **Execution note:** begin met de scenario's over verboden paden (AE4); die bewaken R174.
- **Patterns to follow:** `GitStateTests.swift` voor echte git-repo's in een tijdelijke map; `PhoneUploadTests.swift` voor `withFolder`; `Subprocess.run` en `SubprocessError` in `Sources/MaestroCore/Subprocess.swift`.
- **Test scenarios:**
  - Een repo met `.gitignore` met `node_modules/` en `*.log`: de lijst van de hoofdmap toont `docs` en `README.md`, niet `node_modules`, `app.log`, `.git`, `.env` of `.venv`. Covers AE4.
  - `node_modules/pakket/index.js` opvragen geeft niet-gevonden, ook al bestaat het.
  - `.env` en `docs/.geheim.md` opvragen geeft niet-gevonden.
  - `../ander/bestand.txt` en een absoluut pad geven niet-gevonden.
  - Een symlink `link` naar een map buiten het project geeft niet-gevonden; een symlink naar een zichtbaar bestand binnen het project werkt.
  - Een symlink `docs/env` naar `.env` en een symlink `docs/link` naar het genegeerde `node_modules` geven niet-gevonden, voor lezen en voor de lijst van `docs`.
  - Een genegeerd bestand `café.log` staat niet in de lijst.
  - Faalt `check-ignore` in een repo met 128 (gesimuleerd met een runner), dan is de lijst leeg met `error` en geeft lezen niet-gevonden.
  - Een buurmap `/tmp/x/proj2` naast projectfolder `/tmp/x/proj` is niet bereikbaar.
  - Een map zonder git: dot-entries verborgen, de rest zichtbaar.
  - Volgorde: mappen `b`, `A` en bestanden `c.txt`, `B.md` geven `A`, `b`, `B.md`, `c.txt`.
  - Soort: `x.md` is markdown, `x.swift` text, `x.pdf` pdf, `x.SVG` image, een bestand met een NUL-byte other, een tekstbestand van 1,5 MB large, een bestand van 2 MB met een NUL-byte other.
  - Een tekstbestand met een `é` over byte 8192 heen is text.
  - Lezen van een pdf of afbeelding geeft geen versie.
  - Lezen geeft tekst plus een versie die verandert als één byte verandert.
  - Opslaan met de juiste versie schrijft en geeft de nieuwe versie terug.
  - Opslaan met een oude versie schrijft niets en meldt een conflict; met `force` schrijft het toch.
  - Een CRLF-bestand: lezen geeft tekst met LF, opslaan van tekst met LF schrijft CRLF terug; `git diff` toont één regel na het wijzigen van één regel. Covers AE2.
  - Een gemengd bestand is niet editable en opslaan wordt geweigerd.
  - Een bestand zonder slotregeleinde blijft zonder slotregeleinde na opslaan van ongewijzigde tekst; een bestand met blijft met.
  - Een bestand met UTF-8 BOM gaat ongewijzigd heen en terug.
  - Opslaan naar een pdf, een map of een niet-bestaand bestand wordt geweigerd.
- **Verification:** alle scenario's groen in `swift test`.

### U2. PdfPages

- **Goal:** van een PDF het aantal pagina's geven en één pagina als PNG van 1200 pixels breed.
- **Requirements:** R177; KTD4.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/PdfPages.swift`, `Tests/MaestroCoreTests/PdfPagesTests.swift`.
- **Approach:** `CGPDFDocument` voor aantal en pagina, tekenen in een bitmap-context met witte achtergrond, coderen met ImageIO als PNG. Houdt rekening met de rotatie van een pagina. Geen AppKit.
- **Execution note:** de test maakt zelf een PDF van drie pagina's met een CoreGraphics PDF-context; als eerste controleren dat dit in MaestroCore zonder AppKit bouwt.
- **Patterns to follow:** `PhoneUploadTests.swift` voor een tijdelijke map.
- **Test scenarios:**
  - Een PDF van drie pagina's geeft aantal 3.
  - Pagina 2 geeft PNG-bytes (begint met de PNG-signatuur) van 1200 pixels breed, hoogte volgens de verhouding van de pagina.
  - Een liggende pagina geeft een afbeelding breder dan hoog.
  - Pagina 0 en pagina 4 geven niets.
  - Een bestand dat geen PDF is, geeft niets.
- **Verification:** alle scenario's groen in `swift test`.

### U3. Gatekeeper voor opslaan

- **Goal:** `POST /api/file/save` mag een JSON-body tot 2 MB hebben; de rest blijft zoals het is.
- **Requirements:** R180; KTD5.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/PhoneRequestGuard.swift`, `Tests/MaestroCoreTests/PhoneRequestGuardTests.swift`.
- **Approach:** `bodyLimit(method:path:)` krijgt een derde geval naast `isUpload`. Het mediatype blijft `application/json`.
- **Patterns to follow:** de bestaande `isUpload`-regel en de `check(...)`-helper in `PhoneRequestGuardTests.swift`.
- **Test scenarios:**
  - Opslaan met 1,5 MB JSON is toegestaan.
  - Opslaan met 2,5 MB is 413.
  - Opslaan als `application/octet-stream` is 415.
  - Een andere JSON-route met 100 KB blijft 413.
  - Upload met 5 MB octet-stream blijft toegestaan.
- **Verification:** alle scenario's groen in `swift test`.

### U4. ChatPaths

- **Goal:** uit de teksten van Claude de stukken halen die naar een zichtbaar bestand in het project wijzen.
- **Requirements:** R184; KTD10.
- **Dependencies:** U1.
- **Files:** `Sources/MaestroCore/ChatPaths.swift`, `Tests/MaestroCoreTests/ChatPathsTests.swift`.
- **Approach:**
  1. Kandidaten zijn de inhoud van inline code en losse woorden met een `/` of een extensie, zonder leestekens aan het eind.
  2. Een absoluut pad binnen de projectfolder wordt relatief; een `:12` of `:12:3` erachter valt weg voor het opzoeken, maar `text` blijft de oorspronkelijke tekens.
  3. Elke kandidaat gaat door de zichtbaarheidscontrole van `ProjectFiles`; alleen bestaande bestanden (geen mappen) blijven over.
  4. Alleen berichten van Claude, niet die van HP.
- **Patterns to follow:** `TranscriptReader.swift` voor de vorm van de chatberichten.
- **Test scenarios:**
  - "Plan staat in `docs/plans/a-plan.md`" met dat bestand aanwezig geeft `{text: "docs/plans/a-plan.md", path: "docs/plans/a-plan.md"}`. Covers AE1.
  - Een los woord `README.md,` met komma geeft `README.md`.
  - `<projectfolder>/Sources/App.swift:42` geeft path `Sources/App.swift` met de oorspronkelijke text.
  - Een pad dat niet bestaat, geeft niets.
  - `.env` en een pad in een genegeerde map geven niets.
  - Een map `docs/` geeft niets.
  - Een pad in een bericht van HP geeft niets.
  - Een URL `https://example.com/a.md` geeft niets.
- **Verification:** alle scenario's groen in `swift test`.

### U5. Routes, bridge en API-typen

- **Goal:** de routes uit de API-tabel en `links` bij een Claude-pane, op de server.
- **Requirements:** R171 tot en met R184; KTD1, KTD2, KTD4, KTD5, KTD7, KTD9, KTD10.
- **Dependencies:** U1, U2, U3, U4.
- **Files:** `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`.
- **Approach:**
  1. De nieuwe GET-gevallen komen in `handleRequest` vóór de terugval naar de webbestanden.
  2. De bridge krijgt één methode die voor een project-id het pad geeft (of 404); verder gaat alles buiten de main actor via `ProjectFiles` en `PdfPages`.
  3. De afbeeldings- en PDF-routes zetten zelf het mediatype; de SVG krijgt de CSP van KTD9 in plaats van de standaard-CSP.
  4. Opslaan decodeert de body buiten de main actor zoals `act` (dat zelf niet past, want het eindigt in de bridge), haalt dan het pad via de bridge en schrijft daarna buiten de main actor, zoals de route `/api/janitor/close` zelf decodeert.
  5. `links` wordt berekend waar de server de chat al leest, en alleen opnieuw als de chat veranderd is.
- **Execution note:** de JSON-vormen eerst als `Encodable`-typen in `PhoneAPI.swift` met een coderingstest; de routes zelf worden met de hand gecontroleerd in een testrun.
- **Patterns to follow:** `PhoneServer.upload` (IO buiten main, dan bridge); `PhoneReply.error`; `docs/solutions/workflow-issues/a-task-that-adds-a-phone-route-touches-phoneserver-2026-12-08.md`; `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`.
- **Test scenarios:**
  - `PhoneAPITests`: een lijst codeert naar `{path, entries: [{name, kind, size}]}` met `kind` als tekst, en met `error` als die gezet is.
  - Een tekstbestand codeert met `version` en `editable`; een pdf met `pages` en zonder `version`; een map als `{path, kind: "dir"}`.
  - Een pane-antwoord met links codeert `links: [{text, path}]`.
- **Verification:** in een testrun met `MAESTRO_SUPPORT` en `MAESTRO_PORT`:
  - `curl` op `/api/files` toont de hoofdmap zonder `.git` en genegeerde mappen;
  - `/api/file` op `.env`, op `..%2F` en op een symlink naar `.env` geeft 404;
  - `/api/file` op `docs` geeft `kind: "dir"`;
  - `/api/pdf?page=1` geeft een PNG;
  - een SVG via `/api/image` heeft de sandbox-CSP;
  - opslaan met een oude versie geeft 409 en daarna met `force` 200;
  - `git diff` in het testproject toont alleen de gewijzigde regel.

### U6. Webapp: tab, lijst, weergave, iPad

- **Goal:** de tab Bestanden met mappen, broodkruimelpad en de weergave van elke soort, ook naast elkaar op een breed scherm.
- **Requirements:** R170, R171, R175, R176, R177, R178, R179, R185; KTD4, KTD11, KTD12.
- **Dependencies:** geen (werkt tegen de stub).
- **Files:** `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_files.py`.
- **Approach:**
  1. `route()` krijgt een `files`-tak vóór de terugval; `renderPane` en het projectscherm tonen de tab Bestanden als laatste tab. Schermopbouw, route-sleutel en het uitzetten van polling volgen KTD11.
  2. `markdown()` en `inline()` worden uitgebreid volgens KTD12; de bestandsweergave krijgt eigen typografie, want de chatstijlen hangen aan `.msg`. Markdown gaat door `markdown()`; tekst in een `pre`; afbeelding als `img` naar `/api/image`; PDF als een `img loading="lazy"` per pagina naar `/api/pdf`.
  3. Een grijs bestand (other) is geen link; large toont 'Te groot om te tonen'.
  4. Toestanden: 'Laden...' zolang een lijst of bestand laadt; 'Lege map' bij een lege lijst; de `error` van de lijst in plaats daarvan als die er is; 'Bestand bestaat niet meer' met een link naar de bovenliggende map bij een 404; bij een netwerkfout de bestaande melding 'Mac niet bereikbaar'.
  5. Op een breed scherm (media query, ongeveer vanaf 900 px) twee kolommen: de map van het geopende bestand links, het bestand rechts, elk met een eigen scroll onder de vaste kop. Het geopende bestand is in de lijst gemarkeerd; zolang er geen bestand gekozen is staat rechts 'Kies een bestand'. `main` mag dan breder dan 760 px.
  6. Lange namen en kruimels breken af in plaats van de pagina te verbreden.
  7. Alle data via `textContent` en de eigen renderer, nooit `innerHTML`.
- **Patterns to follow:** `test_phone_attach.py`, `serve` in `conftest.py` (die krijgt een tak voor `/api/files` en `/api/file`); `update(part, data, render)` en `paneSkeleton` in `app.js`. Draai eerst de skill modern-web-guidance (CLAUDE.md).
- **Test scenarios:**
  - In een project staat na de pane-tabs een tab 'Bestanden'; een tik toont de hoofdmap.
  - De lijst toont mappen voor bestanden in de volgorde van de stub; een tik op `docs` toont `docs` met broodkruimel `Project / docs`; een tik op de kruimel van het project gaat terug.
  - Een markdown-bestand met `## Kop` en `**vet**` toont een kop en een `strong`. Covers AE1 (weergave).
  - Een markdown-bestand met frontmatter toont die als één blok bovenaan, niet als alinea of kop.
  - Een tabel met kopregel, scheidingsregel en twee rijen wordt een `table` met twee `th` en vier `td`; `**vet**` in een cel wordt een `strong`.
  - Een tabel van tien kolommen bij 390 px breed verbreedt de pagina niet.
  - `> citaat` wordt een `blockquote`, `#### Kop` een kop, `---` midden in de tekst een `hr`.
  - Een `|` in een gewone zin maakt geen tabel.
  - `<b>x</b>` in een tabelcel staat letterlijk in beeld.
  - Een Claude-bericht in de chat met een tabel toont ook een `table`.
  - Een tekstbestand toont een `pre` met de regels intact.
  - Een pdf met `pages: 12` toont twaalf `img` met `page=1` tot `page=12`. Covers AE5.
  - Een afbeelding toont een `img` naar `/api/image` met het pad.
  - Een other-bestand is grijs en een tik doet niets; een large-bestand toont 'Te groot om te tonen'.
  - `<b>x</b>` in een tekstbestand staat letterlijk in beeld.
  - Een pad met spatie en `#` in een naam gaat goed heen en terug in de hash.
  - Bij een viewport van 1180x820 staan lijst en bestand naast elkaar; een tik op een ander bestand laat de lijst staan. Covers AE6.
  - Bij 390x700 vervangt het bestand de lijst.
  - Een lege map toont 'Lege map'; een lijst met `error` toont die tekst.
  - Een bestand dat 404 geeft, toont 'Bestand bestaat niet meer' met een link naar de map.
  - Herladen op de hash van een map toont de lijst; op de hash van een bestand het bestand.
  - Vanuit een bestand opent een tik op de tab 'Claude 1' de chat.
  - Na 4 seconden op een bestand is er geen nieuwe vraag naar `/api/file` of `/api/files` gedaan.
- **Verification:** `uv run --with pytest --with playwright pytest Tests/Web` groen.

### U7. Webapp: bewerken, conflict, weggooien

- **Goal:** tekst en Markdown bewerken en opslaan, met de vraag bij een conflict en bij weggaan.
- **Requirements:** R180, R181, R182, R183; KTD7, KTD8, KTD11.
- **Dependencies:** U6.
- **Files:** `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_edit.py`.
- **Approach:**
  1. Bewerken alleen bij `editable`; anders de tekst 'Gemengde regeleindes, bewerk op de Mac'.
  2. Het tekstveld heeft `spellcheck`, `autocorrect` en `autocapitalize` uit en een letter van minstens 16 px, zodat iOS niet inzoomt.
  3. Opslaan en Annuleren staan in de vaste kop, zodat het toetsenbord ze niet verbergt; het tekstveld vult de rest van de hoogte. Tijdens een opslaanverzoek zijn beide knoppen uitgeschakeld.
  4. Opslaan stuurt `version` mee. Bij 409 met `changed` verschijnen in de pagina twee knoppen, Overschrijven en Herladen, geen `confirm()`.
  5. Weggaan met wijzigingen: de controle staat bovenaan de bestaande `hashchange`-listener, vóór `page = null`. Die zet de hash terug met `location.replace` en vraagt in de pagina Weggooien of Doorgaan. Weggooien opent daarna de gekozen bestemming; Weggooien na Annuleren gaat terug naar de weergave. `beforeunload` voor sluiten.
  6. Bij een andere fout blijft de tekst in het veld en verschijnt een melding via `flash()`.
- **Patterns to follow:** `act()` en `flash()` in `app.js`; `REPLIES` met `monkeypatch.setitem` in `conftest.py`.
- **Test scenarios:**
  - Bewerken toont een `textarea` met de ruwe tekst; Opslaan stuurt `{project, path, text, version, force: false}` en toont daarna de weergave met de nieuwe tekst.
  - Een 409 met `changed` toont Overschrijven en Herladen. Overschrijven stuurt dezelfde tekst met `force: true`; Herladen haalt `/api/file` opnieuw op en toont die tekst. Covers AE3.
  - Een 500 houdt de tekst in het veld en toont een melding.
  - Annuleren zonder wijziging gaat direct terug; met wijziging vraagt het eerst. Weggooien gaat terug, Doorgaan houdt de tekst.
  - Een tik op een andere tab met wijzigingen vraagt eerst en blijft op het bestand; Weggooien opent daarna die tab.
  - Na 4 seconden in het tekstveld is het nog hetzelfde element met de getypte tekst.
  - Een dubbele tik op Opslaan stuurt één verzoek.
  - Een niet-editable bestand toont geen knop Bewerken maar de melding over regeleindes.
  - De tekst met een slotregeleinde wordt ongewijzigd verstuurd.
- **Verification:** `uv run --with pytest --with playwright pytest Tests/Web` groen.

### U8. Webapp: links in de chat

- **Goal:** paden in de berichten van Claude openen het bestand.
- **Requirements:** R184; KTD10.
- **Dependencies:** U7.
- **Files:** `Support/Web/app.js`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_chatlinks.py`.
- **Approach:** `markdown()` en `inline()` krijgen de `links` van de pane mee en maken links volgens KTD10, als `a` naar `#/p/<id>/files/<path>`, zonder `target=_blank`.
- **Patterns to follow:** de `INLINE`-regex en `message(item)` in `app.js`; `test_phone_markdown.py`.
- **Test scenarios:**
  - Een Claude-bericht met `` `docs/plan.md` `` en `links: [{text: "docs/plan.md", path: "docs/plan.md"}]` toont een link; een tik opent het bestand in de tab Bestanden. Covers AE1.
  - Een los woord `README.md` in `links` wordt een link; hetzelfde woord zonder entry in `links` blijft tekst.
  - `README.md,` met komma wordt een link op `README.md` met de komma als tekst erachter.
  - `Sources/App.swift:42` linkt naar `Sources/App.swift`.
  - Een bericht van HP met hetzelfde pad krijgt geen link.
  - Bestaande http-links blijven werken.
- **Verification:** `uv run --with pytest --with playwright pytest Tests/Web` groen.

### U9. Documentatie

- **Goal:** architectuur en doel beschrijven de bestandsbrowser.
- **Requirements:** alle; KTD1 tot en met KTD12.
- **Dependencies:** U5, U8.
- **Files:** `docs/architecture.md`, `docs/doel.md`.
- **Approach:**
  1. `docs/architecture.md`: de uitgebreide Markdown-renderer (KTD12) in 'The web app'-bullet, de routes in de API-tabel van 'Phone access', `links` bij `/api/pane`, `ProjectFiles`, `PdfPages` en `ChatPaths` in de tabel van MaestroCore, de 2 MB in de alinea over de gatekeeper, de SVG-CSP bij de headers (beide in de bullet 'The gatekeeper'), de hash-routes in de bullet 'The web app' en het ontbreken van polling op de bestandsschermen in de bullet 'Polling, no SSE or WebSocket'.
  2. `docs/doel.md`: in 'Op de telefoon' een alinea over de tab Bestanden in gewone taal, met de vermelding dat de Mac hem niet heeft.
- **Test expectation:** none -- alleen documentatie.
- **Verification:** de beschrijving klopt met de code van U5 en U8.

---

## Verification Contract

| Wat | Hoe | Wanneer |
|---|---|---|
| Swift-logica | `swift test` | U1 tot en met U5 |
| Webapp | `uv run --with pytest --with playwright pytest Tests/Web` | U6 tot en met U8 |
| Routes end-to-end | testrun met `MAESTRO_SUPPORT` en `MAESTRO_PORT`, `curl` zoals bij U5 | U5 |
| iPhone en iPad | `./runlocal.sh`, dan via Tailscale op de iPhone: AE1, AE2, AE5; op de iPad: AE6 | na U8, door HP |

---

## Definition of Done

- Alle scenario's van U1 tot en met U8 bestaan als tests en zijn groen; elke unit met testbare logica begon met een rode test. U9 is gecontroleerd door de tekst naast de code te lezen.
- `swift test` en de webtests zijn groen op de samengevoegde branch.
- De curl-controles van U5 zijn gedaan en geven de verwachte statuscodes.
- AE4 is aantoonbaar: geen `.git`, genegeerde mappen of `.env` in de lijst of op te vragen.
- `docs/architecture.md` en `docs/doel.md` zijn bijgewerkt.
- Geen code van verlaten pogingen in de diff.
