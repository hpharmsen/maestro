---
title: Leesbare commando's en een bijlage vanaf de telefoon - Plan
type: feat
date: 2026-12-08
topic: telefoon-bijlage
execution: code
---

# Leesbare commando's en een bijlage vanaf de telefoon - Plan

## Doel

Twee dingen op de iPhone:

1. Een slash-commando met argumenten, zoals de knop **build**, staat nu als rauwe `<command-message>` en `<command-name>` tags in de chat. Het moet er staan als `/hp:build` met de argumenten erachter.
2. Links van het tekstveld onder een Claude-pane komt een **+**. Een tik opent de iOS-kiezer (fotobibliotheek, camera, bestanden). Het gekozen bestand gaat naar de Mac en komt op de prompt van die Claude te staan, zoals een bestand dat op de Mac op de pane wordt gesleept. Daarna typt HP zijn bericht en stuurt het; Claude ziet dan de afbeelding plus de tekst.
3. De teksten van Claude in de chat staan nu als rauwe Markdown in beeld, met `**` en `#` erin. Ze krijgen opmaak.
4. De knoppen van de commandobalk onder een Claude-pane zijn op de telefoon allemaal grijs en staan zonder scheiders naast elkaar. Ze krijgen de kleur en de verticale scheiders van de balk op de Mac.

## Gedrag

### Commando's in de chat

- Een bericht van HP dat begint met `<command-message>` wordt getoond als de inhoud van `<command-name>`, een spatie, en de inhoud van `<command-args>`. Zonder argumenten alleen de naam: `/publish`.
- Een bericht dat begint met `<command-name>` blijft ruis en blijft weg, zoals `/clear` nu. Dat is de vorm van ingebouwde commando's zonder argumenten.
- Dit geldt voor de chat op de telefoon en voor de turns die de samenvatting op de Mac leest: beide komen uit `TranscriptLine`.

### Een bijlage sturen

- De **+** staat alleen bij een Claude-pane die invoer neemt (`ready`) en geen keuze op het scherm heeft. Bij een shell en bij een open keuze is er geen **+**.
- Na het kiezen stuurt de telefoon het bestand meteen. Tijdens het sturen staan de knoppen uit (`pending`) en staat onder het veld "Bestand sturen...". Lukt het, dan staat er "Staat klaar bij Claude"; het bericht typt HP daarna in het veld en stuurt het met **Stuur**. Mislukt het, dan staat de fouttekst eronder, zoals bij een bericht dat niet ging.
- Op de Mac komt het pad op de prompt van de pane, zonder Enter en zonder de focus te nemen, precies als een drop op de pane. Claude Code maakt van een geplakt pad naar een afbeelding `[Image #1]`.
- De Mac bewaart het bestand in `~/Library/Application Support/Maestro/uploads/` als `<jjjjMMdd-HHmmss>-<naam>`. De naam is de bestandsnaam van de telefoon, zonder map, met alles buiten letters, cijfers, punt, streepje en laag streepje vervangen door een streepje, hooguit 80 tekens, en `bestand` als er niets overblijft. Bij elke upload gaan bestanden in die map die ouder zijn dan 7 dagen weg.
- De grens is 20 MB. Een groter bestand geeft 413 en de telefoon toont "Te groot".

### Markdown in de chat

- Alleen de berichten van Claude worden opgemaakt. De berichten van HP blijven platte tekst, zoals nu.
- De webapp zet data alleen met `textContent` in de pagina, nooit met `innerHTML` (KTD13), en de CSP laat geen script van buiten toe. De opmaak is daarom een eigen kleine renderer in `app.js` die DOM-knopen bouwt met `el`; elke tekst gaat erin als `textContent`. Een `<b>` in de tekst van Claude blijft letterlijk zichtbaar. Geen bibliotheek.
- Wat de renderer kent, per regel: koppen `#` tot `###` (als `h3` tot `h5`, zodat ze onder de paginakop blijven), opsommingen met `-`, `*` of `1.` (als `ul` en `ol`, één niveau), een codeblok tussen ``` regels (als `pre`), een lege regel als alineascheiding. In een regel: `**vet**`, `*cursief*` of `_cursief_`, `` `code` ``, en `[tekst](url)` als link, alleen voor een `http`- of `https`-url; die opent in een nieuw tabblad met `rel="noopener"`.
- Alles wat de renderer niet kent, staat er als tekst, met regeleinden behouden. Een enkele regelbreuk binnen een alinea blijft een regelbreuk, zoals nu.
- `.msg.claude` verliest `white-space: pre-wrap`; de alinea's, lijsten en codeblokken regelen hun eigen ruimte. `.msg.hp` houdt het.

### Kleuren en scheiders van de commandobalk

- `GET /api/home` stuurt per knop al `color` (`#RRGGBB` of weggelaten) en `separated` mee; `CommandButton` is `Codable`. De Mac is leidend: `CommandBarView` tekent een knop in zijn kleur met zwarte of witte tekst naar `CommandBar.isLight`, en een verticale lijn voor een knop met `separated`.
- De telefoon doet hetzelfde: een knop met `color` krijgt die als achtergrond en zwarte of witte tekst met dezelfde formule (relatieve luminantie met sRGB-gewichten, grens 140), geport naar `app.js`. Een knop zonder kleur blijft zoals nu.
- Voor een knop met `separated` komt een verticale lijn van 16 pixels hoog, in de kleur van `--line`, zoals op de Mac.
- De kleur gaat in als `style.background` op de knop, nooit als HTML. De waarde komt uit `commands.txt` op de Mac en is al door `CommandBar.parse` gecontroleerd op `#` plus zes hexcijfers.

### Aannames die op de telefoon te controleren zijn

- iOS Safari zet een HEIC-foto uit de bibliotheek om naar JPEG bij een `<input type="file">`. Blijkt dat niet zo, dan zet de Mac het bestand om met ImageIO (`IconImage` decodeert al). Trigger: een foto uit de bibliotheek komt als `.heic` aan en Claude Code toont geen `[Image #1]`.
- Claude Code neemt een geplakt pad als afbeelding aan, ook als de tekst van HP daarna als aparte paste met Enter komt. Op de Mac werkt een drop gevolgd door typen al zo.

## API

| Route | Body | Doet op de Mac |
|---|---|---|
| `POST /api/upload?project=&column=&slot=&paneID=&name=` | de bytes van het bestand, `Content-Type: application/octet-stream`, hooguit 20 MB | schrijft het bestand in `uploads/`, dan in één beurt van de main actor: leest de pane en het scherm opnieuw en plakt het pad op de prompt zonder Enter |

Antwoorden: 200 `{"ok": true}`; 400 bij een onvolledige query; 409 `.changed` als de `paneID` niet meer klopt of als er een keuze op het scherm staat; 409 `.closing` als het project wordt afgesloten; 422 als de pane geen invoer neemt (geen sessieregel, trust dialog, 'Beantwoord op de Mac') of als het een shell is; 413 bij meer dan 20 MB; 415 bij een ander mediatype dan `application/octet-stream`; 500 als het bestand niet geschreven kan worden. Bij 409 en 422 wordt het geschreven bestand weer verwijderd.

De beslissing loopt via `ChoiceScreen.decide` met actie `.text` en fingerprint `nil`, niet via `Action(text:in:)`: een pad begint met `/` en zou anders als commando tellen. Daarmee is een open keuze `.conflict` (409) en geen sessie `.refuse` (422), dezelfde regels als een bericht zonder keuze.

### Gatekeeper

`PhoneRequestGuard.check` krijgt het pad van de request erbij. Voor `POST /api/upload` is de grens 20 MB en het verplichte mediatype `application/octet-stream`; voor elke andere route blijft het 64 KB en `application/json`. `PhoneServer` gebruikt dezelfde grens na het lezen van de body (`PhoneRequestGuard.bodyLimit(method:path:)`), zodat de twee controles niet uit elkaar lopen. FlyingFox leest de body in zijn geheel met `bodyData`; het stelt zelf geen grens.

## Units

| Unit | Bestanden | Test |
|---|---|---|
| U1 Commando's leesbaar | `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/TranscriptReaderTests.swift` | `slashCommandWithArgumentsCounts` verwacht `/hp:plan maak de knop blauw`; een nieuwe test voor de chat met `/hp:build` plus argumenten en een met `/publish` zonder argumenten; `/clear` blijft weg |
| U2 Gatekeeper en bestand | `Sources/MaestroCore/PhoneRequestGuard.swift`, `Sources/MaestroCore/PhoneUpload.swift` (nieuw), `Tests/MaestroCoreTests/PhoneRequestGuardTests.swift`, `Tests/MaestroCoreTests/PhoneUploadTests.swift` (nieuw) | upload van 5 MB met octet-stream is `.allow`, 25 MB is 413, upload als JSON is 415, een JSON-route van 5 MB is 413; `PhoneUpload.store` schrijft onder de opgeschoonde naam met datumvoorvoegsel, een pad in de naam verliest zijn map, een lege naam wordt `bestand`, een bestand van 8 dagen oud verdwijnt en een van 6 dagen blijft |
| U3 Route en actie | `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift` | met de hand in een testrun (`MAESTRO_SUPPORT`, `MAESTRO_PORT`): `curl --data-binary @foto.png -H 'Content-Type: application/octet-stream' '…/api/upload?…'`, daarna `[Image #1]` op de prompt van de pane en het bestand in `uploads/` |
| U4 De + in de webapp | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_attach.py` (nieuw) | Playwright: bij een Claude-pane staat er een `+` met een `input[type=file]`; bij een shell niet; `set_input_files` geeft een POST naar `/api/upload` met de paneplaats en de naam in de query en de bytes als body; na een 200 staat "Staat klaar bij Claude" onder het veld; na een 413 staat "Te groot" |
| U5 Markdown in de chat | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_markdown.py` (nieuw) | Playwright met een Claude-pane waarvan de stub een chat geeft: `**vet**` wordt een `strong`, `` `code` `` een `code`, `- punt` een `li` in een `ul`, `1. stap` een `li` in een `ol`, `## Kop` een `h4`, een ``` blok een `pre`, `[site](https://example.com)` een `a` met die `href`, `[x](javascript:1)` blijft tekst; `<b>x</b>` in de tekst staat letterlijk in beeld en de pagina heeft geen `b`; een bericht van HP met `**vet**` blijft platte tekst |

| U6 Kleuren en scheiders | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_commands.py` (nieuw) | Playwright met een `commands`-stub van drie knoppen: een zonder kleur, een met `#3355AA` (witte tekst) en een met `#FFDD88` en `separated` (zwarte tekst): de achtergrondkleur en tekstkleur per knop kloppen, voor de derde knop staat een scheider, voor de eerste twee niet |

In `conftest.py` krijgt het projectstub een Claude-pane naast de shell, de `PANE`-stub voor die pane geeft een `chat` in plaats van een `screen`, en een POST met een ander mediatype dan JSON wordt vastgelegd als `(pad, bytes)` in plaats van `(pad, json)`.

In `app.js` neemt `api(path, body)` een `Blob` als body aan en stuurt die dan als `application/octet-stream`; `act` wordt verder niet aangepast. De `+` is een `<label class="attach">` met een verborgen `<input type="file">` erin, zonder `accept`, zodat iOS fotobibliotheek, camera en bestanden alle drie aanbiedt.

Uitvoering: U1, U2 en U4 kunnen naast elkaar. U3 na U2; U5 en U6 na U4, op volgorde (zelfde bestanden). Alles in één worktree, door één sessie; subagents committen niet.

## Documentatie

`docs/architecture.md`: de nieuwe route in de API-tabel, `PhoneUpload.swift` in de tabel van MaestroCore, de map `uploads/` in 'Files on disk', één regel bij `TranscriptReader.swift` over hoe een commando getoond wordt, en in 'The web app' dat de chat van Claude met een eigen renderer wordt opgemaakt die alleen `textContent` gebruikt.

## Buiten scope

- Een voorbeeld van de bijlage in de chat op de telefoon. Het pad staat alleen op de prompt van de Mac, niet in het gespreksbestand, dus de chat kan het niet tonen. Trigger: HP mist het overzicht van wat er klaarstaat.
- **Stuur** met een leeg veld, om alleen de bijlage te sturen. Trigger: HP wil een foto zonder tekst sturen.
- Meerdere bestanden in één keer. Trigger: HP vraagt erom.
- Een bijlage bij een open keuze, in het vrije-tekstveld. Trigger: HP vraagt erom.
- Tabellen, geneste lijsten, afbeeldingen, doorhalen en horizontale lijnen in de Markdown. Die staan als tekst. Trigger: een tabel van Claude is op de telefoon onleesbaar.
- Opmaak in de berichten van HP. Trigger: HP vraagt erom.
