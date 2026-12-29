---
title: Alles vanaf de iPad, nooit meer 'Beantwoord op de Mac' - Plan
type: feat
date: 2026-12-29
topic: alles-vanaf-de-ipad
execution: code
verified_at: f7491c857246d0a31b97a34f2bd7a241f16db5e7
---

# Alles vanaf de iPad, nooit meer 'Beantwoord op de Mac' - Plan

## Doel

HP is soms lang niet bij zijn Mac. Alles wat een Claude-pane vraagt, moet dan vanaf de telefoon of iPad te beantwoorden zijn. "Telefoon" is hieronder de webapp in `Support/Web`, op iPhone en iPad.

Nu loopt de telefoon op drie plekken vast:

1. Een vraag van Claude (AskUserQuestion) waarbij je meerdere opties kunt aanvinken. De telefoon toont 'Beantwoord op de Mac'. Aanleiding: futuro stelde vier vragen, de vierde ("Bijsturen") was zo'n vraag.
2. De vraag of HP een map vertrouwt ('Yes, I trust this folder'). De telefoon toont 'Wacht op bevestiging op de Mac'.
3. Elk ander scherm dat `ChoiceScreen` niet herkent. Ook dat wordt 'Beantwoord op de Mac'.

Twee oplossingen, allebei (HP koos 'Allebei'):

- A. Een vraag met aanvinkopties krijgt echte vinkjes op de telefoon.
- B. Voor alles wat de telefoon niet als gewone invoerregel of herkende keuze leest, toont de telefoon de schermtekst van de pane met toetsen eronder. Zo is er altijd een weg.

Dit vervangt eerdere regel R145 (plan 007): "een pane die geen invoer neemt (nog geen session line, trust-dialoog open) toont 'Wacht op bevestiging op de Mac' en neemt geen invoer".

---

## Gedrag

### A. Vraag met aanvinkopties

Wat Claude Code doet, waargenomen met versie 2.1.319 (`docs/architecture.md`, 'Multi-select, several questions and Other'):

- Elke optie staat er als `1. [ ] Carrot` of `1. [✔] Carrot`. Onder de laatste optie (`Type something`) staat een rij `Next` zonder nummer.
- Een cijfer zet het vinkje van die optie aan of uit. De selectie (`❯`) verschuift niet, en er gaat niets naar Claude.
- In een dialoog met meerdere vragen gaat Tab naar de volgende vraag. Na de laatste vraag volgt het overzicht ('Review your answers'), dat de telefoon al kan.

Op de telefoon:

- Elke optie is een knop met een vinkje ervoor (aan of uit, zoals het scherm van de Mac het toont). Een tik stuurt `POST /api/choose` met de index, zoals nu. De server stuurt het cijfer. Het vinkje wisselt bij de volgende vraag van de telefoon aan de server (binnen 2 seconden).
- Onder de opties staat een knop **Volgende**. Die stuurt `POST /api/choose` met `next: true`. De server stuurt de toets die naar de volgende stap gaat (zie U1, eerste controle).
- De vingerafdruk van de keuze is gemaakt van de vraag en de labels zonder `[ ]` of `[✔]`. Een vinkje aanzetten verandert de vingerafdruk dus niet, en de volgende tik geeft geen 409.
- Bij een vraag met aanvinkopties laat de telefoon `step` ('Vraag 4 van 4 · Bijsturen') weg. De tab op het scherm is alleen aan zijn kleur te zien, en Maestro neemt de eerste tab met `☐`. Maar na één vinkje toont Claude Code de tab al als `☒`, dus dat nummer zou verspringen terwijl HP nog op dezelfde vraag zit.
- Een antwoord als tekst (`Type something`) bij zo'n vraag: alleen als de eerste controle van U1 laat zien dat het werkt zoals bij een gewone vraag. Anders is `freeText` false, en blijft B de weg voor een eigen antwoord.

### B. Schermtekst met toetsen

Wanneer:

- automatisch bij een Claude-pane als `ChoiceScreen.read` `.answerOnMac` of `.trustDialog` geeft, of als de pane nog geen sessie heeft (Claude start nog, of wacht op iets dat de telefoon niet kent);
- op verzoek bij een herkende keuze en bij het instellingenpaneel: onder de knoppen staat de link **Scherm en toetsen**. Daarmee kan HP altijd zelf verder, ook als Maestro een keuze verkeerd leest. Een link **Terug** brengt de gewone weergave terug.
- Niet bij een gewone invoerregel met sessie. Daar zijn de chat en het tekstveld er, en een losse Enter of Esc zou alleen kwaad doen.

Wat de telefoon toont:

- de schermtekst van de pane, de rijen van het levende scherm met spaties aan het eind eraf en lege rijen aan het eind weg (zoals bij een shell-pane), in een `pre` die binnen zijn eigen blok horizontaal scrollt;
- daaronder de toetsen ↑ ↓ ← → **Spatie** **Enter** **Esc** **Tab** en 1 tot en met 9;
- geen tekstveld en geen knoppen van de commandobalk.

Een tik op een toets stuurt `POST /api/keys` met `pane`, `paneID` en `key` (de naam van de toets). De server controleert dat de pane dezelfde is en dat het scherm geen gewone invoerregel met sessie is, en stuurt dan de bytes. Pijltjes zijn `ESC [ A`, `ESC [ B`, `ESC [ C` en `ESC [ D`, want Claude Code zet de application cursor mode niet aan (waargenomen, ook bij de vertrouwensvraag). Spatie is `" "`, Enter `"\r"`, Esc `"\u{1b}"`, Tab `"\t"`. Na de tik vraagt de telefoon het scherm direct opnieuw op.

De vertrouwensvraag heeft geen cijfers. Daar kiest HP met ↓ en Enter, zoals op de Mac.

De tekst 'Wacht op bevestiging op de Mac' en 'Beantwoord op de Mac' verdwijnen uit de webapp.

---

## API

| Route | Vraag | Antwoord |
|---|---|---|
| `GET /api/pane` | nieuwe parameter `keys=1` (optioneel) | met `keys` true in het antwoord: `screen` is de schermtekst, `chat` en `choice` ontbreken, `ready` is false. Automatisch in de gevallen van B; met `keys=1` ook bij een herkende keuze en het instellingenpaneel. Bij een gewone invoerregel met sessie negeert de server `keys=1` |
| `GET /api/pane` | - | `choice.checked`: lijst van true/false per label bij een vraag met aanvinkopties; weggelaten bij een gewone keuze |
| `POST /api/choose` | nieuw veld `next` (optioneel, standaard false) | met `next` true wordt `index` genegeerd en gaat de vraag met aanvinkopties naar de volgende stap. 409 als de vingerafdruk niet klopt of de keuze geen aanvinkopties heeft |
| `POST /api/keys` (nieuw) | `{pane, paneID, key}`, `key` uit `up`, `down`, `left`, `right`, `space`, `enter`, `esc`, `tab`, `1` t/m `9` | 200 als de toets verstuurd is; 409 als de pane veranderd is; 422 voor een shell-pane of een gewone invoerregel met sessie; 400 voor een onbekende toets |

---

## Beslissingen

- KTD1. **Toetsen als vaste namen, niet als vrije bytes.** De telefoon stuurt `up` en niet `\u{1b}[A`. Zo kan de telefoon nooit een willekeurige reeks naar Claude sturen, en zit alle kennis van bytes in MaestroCore, naast `ChoiceScreen.keys(forOption:)`.
- KTD2. **Toetsen controleren de pane, niet een vingerafdruk.** Bij B is er geen keuze die de telefoon heeft gezien, dus ook geen vingerafdruk. De controle is dezelfde `paneID` en geen gewone invoerregel met sessie. Dat is genoeg: HP ziet de schermtekst en tikt zelf.
- KTD3. **Vinkjes via de bestaande route `choose`.** Een cijfer zet een vinkje, precies wat `choose` al stuurt. Alleen **Volgende** is nieuw, als veld `next` op dezelfde route, zodat het dezelfde controle van de vingerafdruk krijgt als een gewone keuze.
- KTD4. **Noodluik ook bij herkende keuzes.** 'Scherm en toetsen' staat onder elke keuze. Leest `ChoiceScreen` een keuze verkeerd, dan loopt HP toch niet vast.
- KTD5. **De vertrouwensvraag gaat via B.** R145 hield de telefoon daar buiten. HP wil alles vanaf de iPad kunnen. De telefoon is via Tailscale alleen voor HP's eigen login bereikbaar (`PhoneRequestGuard`), dus dezelfde persoon beslist als op de Mac.

---

## Units

### U1. Kern: aanvinkvragen, toetsen en beslissingen

- **Doel:** `ChoiceScreen` leest een vraag met aanvinkopties als keuze, kent de toetsen van B, en beslist over `next` en toetsen.
- **Bestanden:** `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `docs/architecture.md` (alleen de waarneming)
- **Eerste controle, voor de code:** in een echte Claude-pane (tmux van 122 bij 42, zoals bij de eerdere waarnemingen in `docs/architecture.md`) een AskUserQuestion laten stellen met (a) één vraag met aanvinkopties en (b) twee vragen waarvan de laatste aanvinkopties heeft. Vaststellen: welke toets een losse aanvinkvraag afrondt (Tab, of ↓ naar `Next` en Enter), en wat Enter doet als `❯` op `Next` staat; wat Tab doet op de laatste vraag van een dialoog (naar het overzicht?); en of cijfer van `Type something`, plakken en Enter een eigen antwoord geven. Leg de schermen vast in `docs/architecture.md`. Is er geen toets die in beide gevallen naar de volgende stap gaat, dan krijgt de keuze de toets mee uit het scherm (zoals `freeTextKey`).
- **Aanpak:**
  1. `askUserQuestion`: opties met `[ ]` of `[✔]` maken een keuze met `checked`, in plaats van `.answerOnMac`. De labels zonder het vakje. `Type something` herkennen na het weghalen van het vakje.
  2. `PhoneChoice` krijgt `checked: [Bool]?` (nil bij een gewone keuze). De vingerafdruk komt van vraag en labels zonder vakjes.
  3. `ChoiceScreen.Action` krijgt `.next` en `.key(PhoneKey)`. Een nieuw type `PhoneKey` (in `PhoneAPI.swift` of `ChoiceScreen.swift`) met de namen uit de API-tabel en per naam de bytes.
  4. `decide`: `.key` controleert eerst de pane (anders `.conflict`) en de soort (shell is `.refuse`). Dan, vóór de controle op een sessie: een gewone invoerregel met sessie is `.refuse`, al het andere `.keys(bytes)`. `.next` alleen bij een keuze met `checked` en een kloppende vingerafdruk, anders `.conflict`.
  5. `PhonePaneView` krijgt `keys: Bool?`. `PhoneChooseRequest` krijgt `next`, met standaard false als het veld ontbreekt, en `index` krijgt standaard 0 als het veld ontbreekt (de telefoon stuurt bij `next` geen index). Dat vraagt een eigen `init(from:)`. Nieuw `PhoneKeysRequest`.
- **Patronen:** `askUserQuestion`, `review` en `panelChoice` in `ChoiceScreen.swift`; de bestaande `decide`-tests.
- **Tests:**
  - `multiQuestion` en `singleMultiSelect` (nu in de test `checkBoxesGoToTheMac`) geven een keuze met labels zonder vakje, `checked` `[false, false, false]` en `[true, false]`, en `step` nil.
  - Dezelfde vraag met een vinkje meer geeft dezelfde vingerafdruk.
  - `.choose(1)` op een aanvinkvraag geeft `.keys("2")`.
  - `.next` op een aanvinkvraag met kloppende vingerafdruk geeft de toets uit de eerste controle; met een andere vingerafdruk `.conflict`; op een gewone keuze `.conflict`.
  - `.key(.down)` bij `.trustDialog` zonder sessie geeft `.keys("\u{1b}[B")`; bij `.answerOnMac` en `.panel` ook keys; bij `.nothing` met sessie `.refuse`; bij `.nothing` zonder sessie keys; bij een andere pane `.conflict`; bij een shell `.refuse`.
  - Tekst en commando's bij `.trustDialog` en `.answerOnMac` blijven `.refuse` (de bestaande test op regel ~401 blijft gelden).
  - Elke `PhoneKey` heeft de bytes uit de tabel hierboven.
  - `PhoneAPITests`: `PhoneChoice` zonder `checked` laat het veld weg; `PhoneChooseRequest` zonder `next` decodeert met false, en met `next` maar zonder `index` decodeert ook; `PhoneKeysRequest` met een onbekende toets decodeert niet.
- **Klaar als:** alle tests in `swift test` slagen en de eerste controle staat in `docs/architecture.md`.

### U2. Server: weergave met toetsen en de route `/api/keys`

- **Doel:** de server levert de schermtekst met toetsen en verstuurt toetsen.
- **Afhankelijk van:** U1
- **Bestanden:** `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/PhoneServer.swift`
- **Aanpak:**
  1. `PhoneBridge.pane` krijgt een vlag voor `keys=1`. Bij `.answerOnMac`, `.trustDialog`, een Claude-pane zonder sessie, of met de vlag bij een keuze of paneel: `screen` is de schermtekst (dezelfde opschoning als voor een shell, nu inline in `pane`, als hulpfunctie delen), `keys` true, `ready` false, geen gesprek. De vlag wordt genegeerd bij een gewone invoerregel met sessie.
  2. `PhoneBridge.choose` geeft `next` door als `.next`.
  3. Nieuw `PhoneBridge.keys(_:)`: `decide` met `.key`, en bij `.keys(bytes)` `view.send(txt:)` zoals `choose`.
  4. `PhoneServer`: de route `POST /api/keys` in de `switch` van `handleRequest`, en `keys` uit de query van `GET /api/pane` doorgeven (zie `docs/solutions/workflow-issues/a-task-that-adds-a-phone-route-touches-phoneserver-2026-12-08.md`).
- **Tests:** de logica zit in U1. Met de hand in een testrun (zie `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`): een project in een nieuwe map geeft de vertrouwensvraag; `curl` van `/api/pane` geeft `keys` true met die schermtekst; `POST /api/keys` met `down` en daarna `enter` laat Claude starten. Een AskUserQuestion met aanvinkopties: `/api/pane` geeft `checked`, `choose` met index 0 zet het vinkje, `choose` met `next` gaat door.
- **Klaar als:** die controles in de testrun slagen.

### U3. Webapp

- **Doel:** vinkjes, **Volgende**, de weergave met toetsen en het noodluik op de telefoon.
- **Afhankelijk van:** de API-tabel hierboven (niet van de code van U1 of U2; de tests gebruiken de stub)
- **Bestanden:** `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_answer_on_mac.py` (wordt `Tests/Web/test_phone_keys.py`), `Tests/Web/test_phone_checkboxes.py` (nieuw)
- **Aanpak:**
  1. `choiceButtons`: bij `choice.checked` een vinkje voor elk label (aan of uit) en de knop **Volgende**; die doet `act('/api/choose', {..., next: true})`. De tak voor een keuze zonder labels ('Beantwoord op de Mac') gaat weg.
  2. `paneBody`: bij `view.keys` de schermtekst in een `pre.screen`. De tekst 'Wacht op bevestiging op de Mac' gaat weg.
  3. Een nieuw deel van het dock (in `paneSkeleton`, naast `choice` en `commands`) met de toetsen bij `view.keys`. Een tik doet `act('/api/keys', {pane, paneID, key})`. `act` wist na afloop de handtekeningen van `choice`, `commands` en `composer`; het nieuwe deel komt in die lijst.
  4. Onder een keuze de link **Scherm en toetsen**; die zet per pane een vlag, waarna de telefoon `/api/pane` met `keys=1` opvraagt. In die weergave staat **Terug**, die de vlag weer uitzet. De vlag geldt alleen voor die pane en gaat weg zodra de server geen `keys` meer geeft (de dialoog is dan voorbij).
  5. `conftest.py`: de stub van `/api/pane` geeft een ander antwoord bij `keys=1` in de query. De fixture `gets` legt de query al vast, en een POST naar `/api/keys` krijgt al het standaardantwoord.
- **Patronen:** `choiceButtons`, `commandButton`, `act`, `update` met handtekeningen in `app.js`; `.screen` en `.choice button` in `app.css`.
- **Tests (Playwright):**
  - Een keuze met `checked` `[true, false]` toont twee knoppen, de eerste met vinkje aan; een tik op de tweede geeft `POST /api/choose` met index 1 en zonder `next`.
  - **Volgende** geeft `POST /api/choose` met `next: true`.
  - Een keuze zonder `checked` heeft geen vinkjes en geen **Volgende**.
  - Een pane met `keys` true toont de schermtekst en de toetsen, geen tekstveld en geen commandoknoppen; nergens staat 'op de Mac'.
  - Een tik op ↓ geeft `POST /api/keys` met `key: 'down'` en de juiste `paneID`; ook voor Enter, Esc, Spatie, Tab en een cijfer.
  - Een 409 op `/api/keys` toont 'Veranderd op de Mac, niet verstuurd', zoals bij `act`.
  - **Scherm en toetsen** onder een keuze laat de telefoon `/api/pane` met `keys=1` opvragen; **Terug** vraagt weer zonder.
- **Klaar als:** alle tests in `Tests/Web` slagen.

### U4. Documentatie

- **Doel:** `docs/architecture.md` beschrijft het nieuwe gedrag.
- **Afhankelijk van:** U1, U2, U3
- **Bestanden:** `docs/architecture.md`
- **Aanpak:** de API-tabel bij 'Phone access' (`/api/keys`, `keys=1`, `checked`, `next`); de regels over 'Beantwoord op de Mac' en 'A tab with check boxes stays ...' vervangen; de webapp-alinea (vinkjes, toetsen, noodluik); bij 'Choices on screen' de waarneming uit U1.
- **Tests:** geen, het is tekst.

---

## Uitvoering

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| 01 | U1 Kern | `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `docs/architecture.md` (alleen de waarneming) | - |
| 02 | U2 Server | `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/PhoneServer.swift` | 01 |
| 03 | U3 Webapp | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_keys.py`, `Tests/Web/test_phone_checkboxes.py` | - |
| 04 | U4 Documentatie | `docs/architecture.md` | 01, 02, 03 |

01 en 03 kunnen naast elkaar. Alles in één worktree; subagents committen niet. De controle op de telefoon zelf kan pas na 02 en 03 samen. Na de bouw: publiceren, zodat het op de iPad staat.

---

## Buiten scope

- Een schermtekst die de telefoon smal herschikt; de rijen hebben de breedte van de Mac-kolom en scrollen opzij. Trigger: HP vindt het scherm met toetsen onleesbaar op de telefoon.
- De toetsen bij een gewone invoerregel, bijvoorbeeld Esc om Claude te onderbreken. Trigger: HP wil Claude vanaf de telefoon stoppen.
- Een keuze die niet op het levende scherm staat omdat HP op de Mac terug heeft gescrold. Trigger: dat gebeurt terwijl HP niet bij de Mac is.
- Het vraagnummer (`step`) bij een vraag met aanvinkopties. Trigger: HP raakt de draad kwijt in een dialoog met meerdere aanvinkvragen.
