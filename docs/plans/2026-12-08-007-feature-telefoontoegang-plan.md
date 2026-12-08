---
title: Maestro op de telefoon via Tailscale - Plan
type: feat
date: 2026-12-08
topic: telefoontoegang
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
origin: docs/brainstorms/2026-12-07-telefoontoegang-requirements.md
execution: code
deepened: 2026-12-08
---

# Maestro op de telefoon via Tailscale - Plan

## Goal Capsule

- **Doel:** HP beantwoordt een wachtende Claude, stuurt commando's, bedient een shell en start of stopt projecten vanaf zijn iPhone zolang zijn Mac aan staat, en hoort het via een pushmelding als een Claude op hem wacht.
- **Middel:** Maestro serveert zelf een web-app op `127.0.0.1`, die `tailscale serve` als HTTPS op het `*.ts.net`-adres van de Mac zet (KTD1, KTD2). De telefoon vraagt elke paar seconden de stand op (KTD3) en werkt op dezelfde panes als het Mac-venster.
- **Autoriteit:** de eisen R130 tot en met R162 gaan voor op de KTD's, de KTD's op de units. HP beslist over productgedrag.
- **Stop en vraag HP:** als de spike (U1) laat zien dat een optie in een keuzedialoog van Claude niet betrouwbaar met toetsen te kiezen is. Als `tailscale serve` ook na een eenmalige `sudo tailscale set --operator` niet in te stellen is. En als `tailscale serve` de oorspronkelijke `.ts.net`-`Host` niet doorgeeft; dan verandert `PhoneRequestGuard` niet zonder HP.
- **Uitvoering:** `/hp:build`. U1, U2, U4, U5 en U10 kunnen naast elkaar, elk in een eigen worktree. HP doet de eenmalige Tailscale-instelling (U9) en publiceert zelf.

---

## Product Contract

Product Contract aangevuld, geen scopewijziging: R148, R153, R154, R158 en R162 zijn nieuw (R153 door HP bevestigd) en leggen gedrag vast dat de requirements open lieten. R137 en R140 zijn verduidelijkt (inactief project wordt actief en de Mac wisselt mee; ook tussentijdse teksten); de overige eisen zijn ongewijzigd.

### Summary

Maestro start bij het opstarten een kleine webserver op het loopback-adres. `tailscale serve` maakt die als HTTPS bereikbaar voor HP's apparaten in zijn tailnet. De startpagina toont eerst de wachtende panes, dan de projecten waarin Claude draait, dan de overige actieve projecten en onderaan de inactieve als tekst. Een project toont zijn panes als tabs. Een Claude-pane is een chat met een invoerveld, de commandoknoppen en knoppen voor keuzes. Een shell-pane is schermtekst met een commandoregel. De Janitor-lijst staat er ook. Wacht een Claude, dan komt er een pushmelding, en zolang Maestro draait gaat de Mac niet vanzelf slapen.

### Problem Frame

Een Claude die halverwege een taak op een antwoord wacht, blijft wachten tot HP achter zijn Mac zit. De terminals zijn PTY's binnen het Maestro-proces, dus een losse terminal-server kan niet bij die sessies.

### Key Decisions

- **Maestro serveert de web-app zelf.** De panes leven in het Maestro-proces. Governs R130, R133.
- **Tailscale is de beveiliging.** (session-settled: user-approved, gekozen boven een extra pincode: alleen HP's eigen apparaten zitten in de tailnet.) Governs R130, R131.
- **Chatweergave voor Claude.** (session-settled: user-approved, gekozen boven een gespiegelde terminal: de PTY heeft de breedte van de Mac-kolom en is op een telefoon onleesbaar.) Governs R140 tot en met R145.
- **Shell als schermtekst plus commandoregel.** (session-settled: user-approved, gekozen boven een gespiegelde terminal: interactieve programma's vallen buiten scope.) Governs R146, R147.
- **Keuzes als knoppen.** (session-settled: user-approved, gekozen boven alleen vrije tekst: met alleen tekst gaat plan-goedkeuring niet.) Governs R143, R144, R148.
- **Altijd aan.** (session-settled: user-directed, gekozen boven een schakelaar in het menu.) Governs R130, R160.
- **Pushmeldingen op de iPhone.** (session-settled: user-approved, gekozen boven zelf kijken.) Governs R150 tot en met R153.
- **Rem op meldingen.** (session-settled: user-approved, gekozen boven een melding bij elke overgang naar wachten: hooguit één per pane per minuut, geen als de web-app open is.) Governs R153.
- **Mac wakker houden.** (session-settled: user-approved, gekozen boven het zelf regelen.) Governs R160.
- **Startpagina in vier lagen.** (session-settled: user-directed, gekozen boven een inbox van alleen wachtende panes.) Governs R134 tot en met R136.
- **De Mac wisselt mee.** (session-settled: user-directed, gekozen boven starten op de achtergrond: een tik op de telefoon doet hetzelfde als een klik op de tile, ook al wist dat het wachten van het project dat de Mac toonde.) Governs R137, R156.

### Requirements

**Server en toegang**

- R130. Zolang Maestro draait, serveert het een web-app die via HTTPS op het `*.ts.net`-adres van de Mac bereikbaar is voor HP's apparaten in zijn tailnet.
- R131. De web-app is niet bereikbaar via het lokale netwerk of internet buiten Tailscale.
- R132. De web-app is als app aan het beginscherm van de iPhone toe te voegen, met de naam Maestro en het Maestro-icoon.
- R133. Wat HP op de telefoon doet, gebeurt in dezelfde panes als op de Mac. Beide blijven live en zien elkaars invoer.

**Startpagina**

- R134. Bovenaan staan de panes die op HP wachten, met project en pane, langst wachtend eerst.
- R135. Daaronder de projecten met een draaiende Claude, dan de overige actieve projecten, elk met icoon, naam, wacht- of bezig-markering en git-stip zoals de tile.
- R136. Onderaan staan de inactieve projecten als tekstregels, zonder icoon.
- R137. Een tik op een project dat niet draait, start het, zoals een klik op de tile: een inactief project wordt actief en de Mac toont het project daarna ook.
- R138. De pagina werkt zichzelf bij zonder verversen.

**Project en panes**

- R139. Een project toont zijn panes als tabs (Claude 1, Claude 2, Shell 1 ...), in de volgorde van de layout. Een draaiend project is te stoppen.
- R140. Een Claude-pane toont de laatste beurten van zijn eigen gesprek als chat: HP's berichten en Claude's teksten, ook die tussendoor.
- R141. Een invoerveld stuurt tekst naar die pane en verstuurt hem, zoals typen plus Enter op de Mac.
- R142. De commandoknoppen uit `commands.txt` staan onder de chat. Een tik verstuurt het commando in die pane.
- R143. Stelt Claude een vraag met keuzes (AskUserQuestion), dan staan de opties als knoppen in beeld. Een tik kiest die optie in de pane.
- R144. Vraagt Claude in een dialoog om goedkeuring van een plan of een andere keuze, dan staan die keuzes ook als knoppen. De trust-dialoog van een nieuwe folder hoort daar niet bij.
- R145. Een pane die geen invoer neemt (nog geen session line, trust-dialoog open) toont 'Wacht op bevestiging op de Mac' en neemt geen invoer.
- R146. Een shell-pane toont de schermtekst als platte tekst, bijgewerkt terwijl de shell draait.
- R147. Een commandoregel onder de shell stuurt de getypte tekst met Enter naar de shell.
- R148. Staat er een keuze in beeld, dan heet het invoerveld 'Antwoord als tekst', want een getypt antwoord beantwoordt dan de vraag.
- R154. Is de pane of het keuzescherm veranderd tussen tonen en tikken, dan gebeurt er niets en ververst de telefoon de pane.
- R158. Een pane zonder bericht in zijn gesprek toont 'Nieuw gesprek'.
- R162. Lezen op de telefoon laat een pane wachtend. Invoer sturen maakt hem bezig, zoals typen op de Mac.

**Meldingen**

- R150. Gaat een Claude-pane van bezig naar wachten, dan krijgt de iPhone een pushmelding met de projectnaam.
- R151. Een tik op de melding opent dat project op die pane.
- R152. De melding bevat geen inhoud van het gesprek.
- R153. Een pane geeft hooguit één melding per minuut, en er gaat geen melding uit terwijl de web-app op de telefoon open is.

**Janitor**

- R155. De web-app toont de openstaande Janitor-issues in dezelfde twee groepen en met dezelfde uitleg als de Janitor-pagina.
- R156. Een tik op een issue opent het project zoals op de Mac, met `/janitor <nr> ` klaar in de Claude-pane, en toont die pane op de telefoon.

**Mac wakker houden**

- R160. Zolang Maestro draait, voorkomt het dat de Mac vanzelf in slaap valt. Het scherm mag uit.

### Acceptance Examples

- AE1. Covers R134, R150, R141. Claude in project A stopt met een vraag. De iPhone geeft een melding. HP tikt erop, leest het antwoord, typt een reactie en verstuurt. Op de Mac staat die reactie in dezelfde pane en Claude gaat verder.
- AE2. Covers R143. Claude stelt een AskUserQuestion met drie opties. Op de telefoon staan drie knoppen. HP tikt de tweede en Claude gaat verder met die keuze.
- AE3. Covers R147. HP typt `git status` in de commandoregel van Shell 1 en ziet de uitvoer in de schermtekst.
- AE4. Covers R137. HP tikt op een actief project dat niet draait. Het start, en de Mac toont het ook.
- AE5. Covers R131. Vanaf een ander apparaat op hetzelfde wifi, zonder Tailscale, is de web-app niet bereikbaar.
- AE6. Covers R154. HP sluit op de Mac Claude 2 terwijl de telefoon Claude 3 toont, en tikt op de telefoon een commando. Er wordt niets verstuurd en de telefoon toont de pane die nu op die plek staat.
- AE7. Covers R153. Drie panes gaan binnen tien seconden wachten terwijl de web-app dicht is. HP krijgt drie meldingen. Gaat dezelfde pane een halve minuut later weer wachten, dan komt er geen vierde.

### Scope Boundaries

- Geen gespiegelde terminal en geen interactieve programma's in de shell.
- Panes splitsen en sluiten, de projectstrook en de samenvatting zitten niet in de web-app.
- Geen extra inlog bovenop Tailscale.
- Geen toegang als de Mac slaapt, uit staat of Maestro niet draait.

### Deferred to Follow-Up Work

- Een knop voor Ctrl-C en `q` bij een shell die in vim, less of een pager hangt. Trigger: HP zit een keer vast op de telefoon.
- Meldingen samenvoegen tot 'drie projecten wachten'. Trigger: HP vindt de losse meldingen te veel.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **FlyingFox 0.27.1 als HTTP-server, exact vastgepind.** Het pakket heeft geen eigen dependencies, draait in Swift 6-modus en kan statische bestanden en JSON serveren. Een zelfgeschreven HTTP/1.1-parser op `NWListener` is meer code met meer randgevallen. Hummingbird trekt ongeveer vijftien pakketten mee. FlyingFox komt alleen in het `Maestro`-target; `MaestroCore` blijft zonder dependencies. Governs R130.
- KTD2. **Luisteren op `127.0.0.1:7766`, met een poortwachter tegen de browser op de Mac.** Loopback houdt het lokale netwerk buiten, maar een webpagina in een browser op de Mac kan zelf een POST naar `127.0.0.1:7766` sturen, en een pagina in Safari op de iPhone een POST naar de `ts.net`-naam. Omdat de panes `claude --dangerously-skip-permissions` en zsh draaien, is zo'n POST code uitvoeren als HP. De poortwachter (`PhoneRequestGuard`, een pure functie in `MaestroCore`) laat een verzoek alleen door als:
  1. de `Host` op `.ts.net` eindigt (niemand kan een `ts.net`-naam naar 127.0.0.1 laten wijzen), of `127.0.0.1:<poort>` is terwijl `MAESTRO_PORT` gezet is (alleen in een testrun);
  2. een `Origin`-header, als die er is, de eigen origin is; `curl` stuurt er geen;
  3. een POST als mediatype precies `application/json` heeft, parameters weggelaten; `text/plain; x=application/json` is een eenvoudig verzoek zonder preflight en moet dus geweigerd worden;
  4. de body hooguit 64 KB is;
  5. de header `Tailscale-User-Login` precies HP's eigen Tailscale-login is. `tailscale serve` zet die header en haalt een meegestuurde versie weg; apparaten met een tag sturen hem niet. Zo komt een gedeeld apparaat of een te ruime ACL er niet in.
  Anders 403, 415 of 413. In een testrun (`MAESTRO_PORT` gezet) vervalt punt 5, zodat `curl` werkt. De server stuurt geen CORS-headers en behandelt `OPTIONS` niet. HP's login zoekt Maestro zelf op bij het eerste verzoek van de telefoon, uit `tailscale status --json` (de `LoginName` van de eigen gebruiker), en onthoudt hem. De CLI is `/opt/homebrew/bin/tailscale`, anders vraagt Maestro een login-shell, zoals bij `janitor`. Lukt opzoeken niet, dan laat de server niets door en probeert hij het bij het volgende verzoek opnieuw. (session-settled: user-directed, gekozen boven geen login-controle en boven de login in een bestand: geen handwerk, en het vangt een later gedeeld apparaat of een ACL op 'alles mag' op.) Een proces dat als HP op de Mac draait, kan de API wel bereiken; dat kon het zonder deze API ook al. `tailscale serve --bg` bewaart zijn instelling in tailscaled, dus Maestro stelt het niet zelf in; HP doet dat één keer (U9). `MAESTRO_PORT` kiest een andere poort, zodat een testrun met `MAESTRO_SUPPORT` de draaiende app van HP niet in de weg zit. Lukt binden niet, dan logt Maestro een fout en draait het verder zonder server. Governs R130, R131.
- KTD3. **De telefoon vraagt op, geen SSE of WebSocket.** De startpagina vraagt elke 3 seconden de stand op, een open pane elke 2 seconden, en alleen als de pagina zichtbaar is. Bij terugkeer (`visibilitychange`) vraagt hij meteen. Of `tailscale serve` en een iOS-app op het beginscherm een open verbinding goed doorgeven is niet vastgesteld, en voor één gebruiker kost opvragen niets. Na twee mislukte vragen toont de pagina 'Mac niet bereikbaar'. Governs R138.
- KTD4. **Een pane heet project + kolom + plek, met de `PaneID` als controle.** Plekken schuiven op als HP op de Mac een pane sluit, en een herstart geeft een nieuwe `PaneID`. Elk antwoord over een pane bevat zijn huidige `PaneID`, en elke actie stuurt die terug. Klopt hij niet meer, dan antwoordt de server 409 en ververst de telefoon. Een deep link uit een melding zoekt project + kolom + plek opnieuw op. Governs R154, R151.
- KTD5. **De chat komt uit het eigen gesprek van de pane, gelezen buiten de main actor.** `SessionManager` geeft de conversation id van een pane; `TranscriptReader` leest `<id>.jsonl` en geeft de laatste 20 berichten, met Claude's tussentijdse teksten, elk afgekapt op 4000 tekens, en leest per keer hooguit 4 MB achteruit. Nooit het nieuwste bestand van de folder, anders toont Claude 2 het gesprek van Claude 1. De uitkomst wordt bewaard per pad met grootte en wijzigtijd, in een `actor` (op macOS 14 is `Mutex` er niet), zodat een vraag om de 2 seconden niets leest als er niets veranderde. Terwijl Claude werkt, verandert het bestand tussen twee vragen en mist de cache; daarom leest de brug alleen het pad op de main actor en leest hij het bestand daarbuiten. Governs R140, R158.
- KTD6. **Keuzes komen van het scherm van de pane, niet uit het gesprek.** Plan-goedkeuring en andere dialogen staan niet als `tool_use` in de `.jsonl`; ze staan alleen op het scherm. Eén lezer (`ChoiceScreen`) haalt de vraag en de genummerde opties uit de schermregels van SwiftTerm en dekt zo AskUserQuestion en dialogen tegelijk. De trust-dialoog herkent hij en geeft hij nooit als keuze. Hoe een optie gekozen wordt (cijfertoets, of pijltjes plus Enter) en hoe de schermtekst er precies uitziet, legt U1 vast in de gebouwde app. Een dialoog die hij wel herkent maar niet als losse keuzes kan tonen (meerdere antwoorden, meerdere vragen tegelijk), geeft 'Beantwoord op de Mac' zonder knoppen. Het scherm komt uit `terminalContentSnapshot(region: .history(maximumScrollbackRows: -1))`: het levende scherm, goedkoop en veilig vanaf de main actor. Dat leest de buffer van het scherm, niet de viewport: de viewport toont oude regels als HP op de Mac terugscrolt, de buffer niet. U1 bevestigt dat. Governs R143, R144.
- KTD7. **Een actie op een pane controleert pane en scherm opnieuw, in één beurt van de main actor.** De telefoon stuurt bij elke actie de `paneID` en de vingerafdruk van de keuze die hij toonde (vraag plus labels, leeg als er geen was). `ChoiceScreen.decide` beslist uit `paneID` toen en nu, vingerafdruk toen en het scherm nu, of de pane een session line heeft, en de soort pane: sturen, 409, weigeren, of tekst via het vrije-tekstveld. Scherm lezen, beslissen en toetsen sturen gebeuren zonder `await` ertussen, anders bevestigt een verlate tik alsnog een ander scherm. De Enter die 100 ms na een plakbeurt volgt, leest het scherm nog één keer: staat er dan een keuze die er bij het plakken niet was, dan gaat de Enter niet. Een route met meerdere toetsen die tussendoor moet tekenen (U1), krijgt dezelfde wachttijd en dezelfde controle per stap. Governs R154, R148.
- KTD8. **Tekst naar Claude gaat via plakken plus Enter na 100 ms, zonder focus te pakken.** Dat is de route die `SessionManager.send` al heeft (architecture: 'Enter after a paste'). Er komt een variant van `prefill` zonder `makeFirstResponder`, want een pane die de Mac toont mag zijn focus niet verliezen door een bericht van de telefoon. Een issue openen pakt wel de focus, omdat de Mac dan meewisselt (KTD9). Een pane zonder session line krijgt niets (R145). Een shell krijgt de tekst plus `\r` rechtstreeks via `send(txt:)`, want `send` weigert shells. In een open dialoog bevestigt de Enter na een plakbeurt waarschijnlijk de geselecteerde optie, bij plan-goedkeuring dus 'goedkeuren'. Daarom gaat tekst bij een open keuze alleen via de route naar het vrije-tekstveld die U1 vastlegde, en krijgt een commandoknop dan 409 (KTD7). Governs R141, R142, R147, R148.
- KTD9. **Starten en een issue openen vanaf de telefoon gaan via `select` en `openIssue`, zonder alert.** Dat zijn de acties van de Mac, dus de Mac wisselt mee en een inactief project wordt actief. `show` wist via `tracker.leave` het wachten van het vorige project; dat hoort bij meewisselen. Alleen de `NSAlert` bij een verdwenen folder past niet: hij zit in `SessionManager.start` en blokkeert de main actor tot iemand op de Mac klikt. De folder-controle komt daarom uit `start`: `start` geeft 'gestart' of 'folder weg' terug. `select` en `openIssue` krijgen een parameter 'alert bij folder weg', standaard aan voor de Mac en uit voor de brug, en geven hun uitkomst terug. `openIssue` meldt 'geopend' met de `PaneRef` van de onderste Claude-pane, of 'niet geopend' met de reden (bezig, onbekende folder, folder weg). `PhoneBridge` maakt van 'folder weg' en 'niet geopend' een fout als JSON, en toont na 'geopend' die pane. Governs R137, R156.
- KTD10. **Web push zelf gebouwd met CryptoKit.** VAPID (ES256-JWT) en de aes128gcm-versleuteling van RFC 8291 zijn met `P256`, `HKDF` en `AES.GCM` ongeveer 150 regels, testbaar met de testvector uit RFC 8291. Het pakket swift-webpush trekt NIO, AsyncHTTPClient en service-lifecycle mee voor één gebruiker. Het sleutelpaar staat in `vapid.key`, de abonnementen in `push-subscriptions.json`, beide in de support-folder en beide aangemaakt met mode 0600, niet achteraf ge-chmod. Een abonnement wordt alleen aangenomen met een `https`-endpoint op een bekende pushdienst (`web.push.apple.com`, `fcm.googleapis.com`, `*.push.services.mozilla.com`), want Maestro POST er later naartoe; hooguit 10, dubbele endpoints vervangen. Een 404 of 410 wist het abonnement, 429 en 5xx krijgen twee nieuwe pogingen met wachttijd, daarna één logregel op ERROR. Headers: `TTL: 300`, `Urgency: high`, en `Topic` per pane: de URL-veilige Base64 zonder opvulling van de eerste 24 bytes van een SHA-256 over project, kolom en plek, dus 32 tekens (RFC 8030 staat er niet meer toe). Het `mailto:`-adres voor de JWT staat in het bestand `push-contact` in de support-folder; een app die vanuit het Dock start, krijgt geen omgevingsvariabelen. Zonder dat bestand logt `WebPush` één keer op ERROR en verstuurt niets. Governs R150, R152.
- KTD11. **Melden bij de overgang van bezig naar wachten, met een rem.** De haak is de plek waar nu het Glass-geluid speelt (`AppDelegate.applyNewEvents`), na het geluid. De beslissing van `PushThrottle` valt op de main actor; het versturen gebeurt in een losse taak, nooit afgewacht op de main actor. `PushThrottle` laat per pane hooguit één melding per 60 seconden door, en geen enkele als de telefoon in de laatste 10 seconden iets opvroeg, voor welke pane ook. Het geluid speelt gewoon. De melding bevat de projectnaam en een deep link naar project + kolom + plek. Governs R150, R151, R153.
- KTD12. **Wakker houden met `ProcessInfo.beginActivity(.idleSystemSleepDisabled)`.** Het token leeft zolang de app draait. Zonder `idleDisplaySleepDisabled`, dus het scherm mag uit. Een dichte klep laat de MacBook toch slapen; daar kan geen app iets aan doen. Governs R160.
- KTD13. **De web-app is statische bestanden plus een service worker, zonder build-stap, en toont data alleen als tekst.** `Support/Web/` bevat `index.html`, `app.js`, `app.css`, `sw.js`, `manifest.webmanifest` en twee iconen (180 en 512 pixels, gemaakt door `scripts/make-icon.swift`). `scripts/build-app.sh` kopieert de map naar `Contents/Resources/Web`, zoals de fonts. De server serveert precies die zeven namen uit een vaste lijst, geen map, en projecticonen alleen voor een id dat een bekend project is, uit `IconResolver.iconURL(for:)`. Chattekst, schermregels en projectnamen komen uit repo's en uit Claude; in `innerHTML` geeft dat script op de eigen origin, en daar helpt geen poortwachter tegen. Daarom alleen `textContent`, en HTML-antwoorden krijgen `Content-Security-Policy: default-src 'self'; frame-ancestors 'none'` en `X-Frame-Options: DENY`: geen inline script, en geen andere pagina die de app in een onzichtbaar frame zet om HP een keuzeknop te laten tikken (`frame-ancestors` valt niet terug op `default-src`). Governs R132, R131.
- KTD14. **Op de main actor alleen stand lezen en acties doen.** De handler van FlyingFox leest de body en draait de poortwachter buiten de main actor, doet één `MainActor.run` naar de brug met `Sendable` argumenten, en codeert het antwoord daarna weer buiten de main actor. `HTTPRequest` gaat nooit de brug in. Iconen, webbestanden, transcripten en push raken de main actor niet. Voor de iconen houdt de server een `Sendable` set van project-id's bij, die de brug bij elk antwoord op `home` en `pane` ververst. Per verzoek hooguit ongeveer 2 ms op de main actor: geen bestand groter dan 64 KB, geen netwerk, geen JSON-codering. De uitleg bij Janitor-issues komt uit wat `JanitorState` al heeft, nooit uit een nieuwe aanroep. Governs R133, R138.
- KTD15. **Tijdens Afsluiten geen acties op dat project.** `SessionManager` heeft per pane één wachtende taak; `whenReady` (issue) en `atNextSession` (Afsluiten) overschrijven elkaar. `MainWindowController` houdt bij welke projecten aan het afsluiten zijn, en de brug antwoordt dan op `send`, `choose`, `janitor/open`, `start` en `stop` voor dat project met 409. Governs R154.

### High-Level Technical Design

Wie wat aanroept, met wat op de main actor draait:

```mermaid
flowchart LR
    Phone[iPhone web-app] -- HTTPS ts.net --> TS[tailscale serve]
    TS -- http 127.0.0.1:7766 --> Server[PhoneServer, FlyingFox]
    Server -- poortwachter, body, codering --> Guard[PhoneRequestGuard]
    Server -- vaste lijst --> Files[Web en icons]
    Server -- één MainActor.run --> Bridge[PhoneBridge, main actor]
    Bridge --> Store[ProjectStore / ProjectInfoStore]
    Bridge --> Tracker[AttentionTracker]
    Bridge --> Sessions[SessionManager]
    Bridge --> Window[MainWindowController: select, stop, openIssue]
    Bridge --> Janitor[JanitorState]
    Bridge --> Choice[ChoiceScreen: keuzes en decide]
    Server -- pad uit de brug, buiten main --> Transcript[TranscriptReader: chat]
    Hook[AppDelegate.applyNewEvents] -- bezig naar wachten --> Throttle[PushThrottle] -- losse taak --> Push[WebPush] -- web.push.apple.com --> Phone
```

Een actie op een pane:

```mermaid
sequenceDiagram
    participant P as Telefoon
    participant S as PhoneServer
    participant B as PhoneBridge (main actor)
    P->>S: GET pane (project, kolom, plek)
    S->>B: paneID, pad gesprek, schermregels
    S->>S: gesprek lezen buiten main
    S-->>P: paneID, chat, keuzes + vingerafdruk
    P->>S: POST actie (paneID, vingerafdruk, tekst of index)
    S->>S: poortwachter
    S->>B: één beurt zonder await
    B->>B: scherm opnieuw lezen, ChoiceScreen.decide
    alt veranderd of afsluiten loopt
        B-->>P: 409, telefoon ververst
    else klopt
        B->>B: toetsen of tekst naar de pane
        B-->>P: 200
    end
```

De API, als richting en niet als vaste specificatie:

| Methode en pad | Doel |
|---|---|
| `GET /api/home` | Wachtende panes, projecten in drie lagen, Janitor-issues met uitleg, commandoknoppen |
| `GET /api/pane?project=&column=&slot=` | `paneID`, gereed of niet, chat of schermtekst, keuzes met vingerafdruk |
| `POST /api/send` | Tekst naar een pane, met `paneID`, de vingerafdruk van de getoonde keuze en `submit` |
| `POST /api/choose` | Optie kiezen, met `paneID`, vingerafdruk en index |
| `POST /api/start`, `POST /api/stop` | Project starten of stoppen |
| `POST /api/janitor/open` | Issue openen zoals de Janitor-pagina |
| `GET /api/push/key`, `POST /api/push/subscribe` | VAPID-sleutel en abonnement |
| `GET /icons/<id>.png`, `/` | Projecticonen en de statische web-app |

### System-Wide Impact

- **Main actor en typen op de Mac.** Ongeveer één verzoek per seconde. De vertraging zit niet in het aantal, maar in traag werk dat op de main actor belandt; KTD14 begrenst dat. U6 controleert het door in een Mac-pane te typen terwijl de telefoon een werkende Claude met een grote `.jsonl` opvraagt.
- **Afsluiten.** De enige plek waar telefoon en Mac dezelfde wachtende taak van een pane kunnen raken; KTD15.
- **Focus.** Een bericht van de telefoon pakt de focus niet (KTD8); een gestart project of geopend issue wel, omdat de Mac meewisselt (KTD9).
- **Events-bestand.** De server schrijft er niet in. Een bericht van de telefoon geeft de gewone `UserPromptSubmit` via de hooks.
- **Geluid en melding.** Beide hangen aan dezelfde overgang; het geluid speelt altijd, de melding volgt KTD11.
- **App afsluiten.** `applicationWillTerminate` kan niet wachten op `server.stop()`. Hij annuleert de servertaak vóór `sessions.stopAll()`; het einde van het proces geeft de poort vrij. Verzoeken die dan nog op de main actor wachten, lopen niet meer, en dat is veilig.

### Aannames

- In HP's tailnet moeten MagicDNS en HTTPS-certificaten aan staan. MagicDNS staat aan (`macbook-air.taile3d957.ts.net`). `tailscale status` meldt nog geen certificaatdomein, dus HTTPS-certificaten staan waarschijnlijk uit. HP zet ze aan in de admin console (U9).
- Tailscale draait als Homebrew-daemon onder root. Een `tailscale serve` als gewone gebruiker vraagt misschien eerst `sudo tailscale set --operator=$USER`. U1 stelt dat vast, en ook of `tailscale serve` de oorspronkelijke `Host` doorgeeft (KTD2 rekent daarop).
- De iPhone is in Tailscale ingelogd met hetzelfde account als de Mac; anders houdt de login-controle uit KTD2 hem tegen.
- De Mac is niet gedeeld met andere gebruikers, Funnel staat uit, en de ACL laat alleen HP's eigen apparaten bij poort 443 van de Mac. De login-controle uit KTD2 is de tweede laag als dat later verandert.
- De Mac is een MacBook Air. Met de klep dicht slaapt hij, ook met de assertie uit KTD12.
- Een melding gaat ook uit terwijl HP achter de Mac zit, net als het geluid. Alleen een open web-app houdt hem tegen (R153).
- Panes van projecten die de Mac niet toont, hebben de maat van hun laatste plek in het venster; die kan afwijken van wat de Mac nu zou tekenen. `ChoiceScreen` mag niet op een vaste breedte rekenen.
- Melden kan via de Apple-pushdienst, dus buiten Tailscale om. Daarom staat er alleen een projectnaam in (R152).

### Risico's

| Risico | Gevolg | Wat het plan doet |
|---|---|---|
| Een webpagina of een ander apparaat in de tailnet stuurt verzoeken naar de API | Code uitvoeren als HP | KTD2 (poortwachter), KTD13 (alleen tekst, CSP), de ACL-aanname en de controle in U9 |
| Een optie kiezen met toetsen werkt anders dan verwacht | R143 en R144 halen het niet | U1 test het eerst in de gebouwde app. Lukt het niet betrouwbaar: stop en vraag HP |
| Claude Code verandert de opmaak van zijn dialogen | Keuzes worden niet meer herkend | Geen keuzes is veilig: de telefoon toont dan alleen de chat en het tekstveld. `ChoiceScreen` houdt alle opmaakkennis op één plek |
| Een verlate tik bevestigt een ander scherm | Verkeerde keuze, of Claude stopt bij de trust-dialoog | KTD4 en KTD7. De trust-dialoog is nooit een keuze |
| iOS-web push wijst de JWT af (403 BadJwtToken) | Geen meldingen | `sub` uit `push-contact`, `aud` is de origin van het endpoint, `exp` minder dan 24 uur (KTD10). U8 test één echte melding |
| De poort is bezet, bijvoorbeeld door een tweede Maestro | Geen server | KTD2: fout loggen, app draait door |
| De `.jsonl` is groot (tot 20 MB) en verandert terwijl Claude werkt | Haperend typen op de Mac | KTD5 en KTD14: lezen buiten de main actor, hooguit 4 MB per keer |
| Een tweede Maestro op de echte support-folder leegt het events-bestand | De draaiende app van HP raakt de stand kwijt | Testruns altijd met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` en `MAESTRO_PORT` (docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md) |

### Bronnen

- `docs/architecture.md`: 'When a pane takes input' (plakken plus Enter, trust-dialoog, AskUserQuestion), 'Hooks' (`Stop` en `PermissionRequest` als moment van wachten), 'Conversation files'.
- `Sources/Maestro/SessionManager.swift`: `send` weigert panes zonder conversation, `prefill` pakt de focus, `start` toont de `NSAlert`, `waiting` heeft één taak per pane, `conversations` en `view(of:)` zijn privé.
- `Sources/Maestro/MainWindowController.swift`: `select` en `openIssue` stoppen als `start` mislukt; `runCommand` is het voorbeeld voor een commando naar een pane.
- `Sources/MaestroCore/Attention.swift`: `apply` geeft `true` bij bezig naar wachten; `longestWaiting` werkt alleen per project.
- `Sources/MaestroCore/TranscriptReader.swift`: `read(projectPath:sessions:)` leest al per sessie id, maar houdt alleen tekstblokken en het slotantwoord per beurt.
- `Sources/MaestroCore/PaneLayout.swift` (`PaneRef`) en `Sources/MaestroCore/Project.swift` (`PaneID`, `PaneKind`): nog niet `Codable`.
- `Sources/Maestro/CommandBarView.swift` (`CommandBarState`, de knoppen) en `Sources/Maestro/JanitorPageView.swift` (`JanitorState`).
- SwiftTerm 1.99.3: `terminalContentSnapshot(region:buffer:)` en `send(txt:)` zijn publiek; `getText` van de terminal niet.
- FlyingFox: https://github.com/swhitty/FlyingFox (0.27.1, geen dependencies).
- Tailscale serve: https://tailscale.com/kb/1312/serve en https://tailscale.com/docs/reference/tailscale-cli/serve.
- iOS web push: https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/ en RFC 8030, 8291, 8292.
- Wakker houden: Apple QA1340 (een dichte klep is gedwongen slaap).
- `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md` en `parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`.

---

## Implementation Units

| # | Taak | Raakt | Hangt af van |
|---|---|---|---|
| U1 | Spike: keuzes, schermtekst en Tailscale in de gebouwde app | `docs/architecture.md` | - |
| U2 | Chat uit het gesprek van een pane | `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/TranscriptReaderTests.swift` | - |
| U3 | Keuzes van het scherm lezen en beslissen | `Sources/MaestroCore/ChoiceScreen.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift` | U1 |
| U4 | Web push in `MaestroCore` | `Sources/MaestroCore/WebPush.swift`, `Sources/MaestroCore/PushThrottle.swift`, `Tests/MaestroCoreTests/WebPushTests.swift`, `Tests/MaestroCoreTests/PushThrottleTests.swift` | - |
| U5 | Telefoon-API en poortwachter in `MaestroCore` | `Sources/MaestroCore/PhoneAPI.swift`, `Sources/MaestroCore/PhoneRequestGuard.swift`, `Sources/MaestroCore/Attention.swift`, `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/Project.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Tests/MaestroCoreTests/PhoneRequestGuardTests.swift`, `Tests/MaestroCoreTests/AttentionTests.swift` | - |
| U10 | De app klaar voor de telefoon | `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/MainWindowController.swift` | - |
| U6 | Server en brug | `Package.swift`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/AppDelegate.swift` | U2, U3, U5, U10 |
| U7 | De web-app | `Support/Web/*`, `scripts/build-app.sh`, `scripts/make-icon.swift` | U5 (code), U6 (verificatie) |
| U8 | Pushmeldingen aansluiten | `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/PhoneBridge.swift`, `Support/Web/app.js`, `Support/Web/sw.js` | U4, U6, U7 |
| U9 | Documentatie en eenmalige Tailscale-instelling | `docs/architecture.md`, `docs/doel.md` | U1, U8 |

U1, U2, U4, U5 en U10 kunnen naast elkaar, elk in een eigen worktree (er is één testtarget; een half test in de ene unit breekt de build van de andere). Geen twee van hen raken hetzelfde bestand. U3 start na U1. U6 wacht op U2, U3, U5 en U10. U7 kan na U5 al geschreven worden, maar zijn Verification draait pas na U6, want die heeft de server nodig. U6 en U8 raken allebei `AppDelegate.swift` en `PhoneBridge.swift`, U7 en U8 allebei `app.js`; de afhankelijkheden zetten ze op volgorde.

### U1. Spike: keuzes, schermtekst en Tailscale in de gebouwde app

**Goal:** vaststellen hoe keuzedialogen van Claude Code er op het scherm uitzien en hoe een optie met toetsen gekozen wordt, en of `tailscale serve` hier werkt.

**Requirements:** R143, R144, R148, R130; KTD6, KTD7, KTD2.

**Dependencies:** geen.

**Files:** `docs/architecture.md` (nieuwe paragraaf 'Choices on screen, as observed with Claude Code <versie>').

**Approach:**
1. Bouw de app met een tijdelijke debug-haak in `main.swift` die schermregels van een pane leest en toetsen stuurt, zoals in de learning over verifiëren vanuit een agent. De haak wordt nooit gecommit.
2. Draai met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` en een scratch-folder. Leg vast voor een AskUserQuestion met drie opties, een plan-goedkeuring (`ExitPlanMode`) en de trust-dialoog: de schermregels van het levende scherm, welke optie geselecteerd staat, en of een cijfertoets een optie kiest of dat het pijltjes plus Enter moeten zijn. Controleer elke keus aan de volgende `PostToolUse`- of session-regel in het events-bestand.
3. Leg vast of de `tool_use` van een AskUserQuestion al in de `.jsonl` staat voordat HP antwoordt.
4. Leg vast wat geplakte tekst plus Enter doet in een open AskUserQuestion en in een open plan-goedkeuring, en welke toetsen naar het vrije-tekstveld ('Type something') leiden. Leg ook vast hoe een vraag met meerdere antwoorden, een vraag met 'Other' en een dialoog met meerdere vragen eruitzien, en een plan-goedkeuring met een lang plan waarvan de vraag boven het scherm verdwijnt.
5. Probeer `tailscale serve --bg http://127.0.0.1:<poort>` als gewone gebruiker, kijk of `sudo tailscale set --operator=$USER` nodig is, leg vast welke `Host`- en `Tailscale-User-Login`-header bij de server aankomen, en of `tailscale status --json` als gewone gebruiker de `LoginName` geeft, en zet het daarna terug met `off`. Komt er geen `.ts.net`-`Host` aan: stop en vraag HP.
6. Bevestig dat `terminalContentSnapshot(region: .history(maximumScrollbackRows: -1))` het levende scherm geeft terwijl de pane op de Mac teruggescrold staat.
7. Ruim de scratch-folder in `~/.claude/projects/` en de trust-regel in `~/.claude.json` op.

**Execution note:** dit is waarnemen, geen code. Lukt kiezen met toetsen niet betrouwbaar, stop dan en vraag HP (Goal Capsule).

**Test expectation:** none -- het resultaat is een vastgelegde waarneming die U3 als fixture gebruikt.

**Verification:** `docs/architecture.md` bevat de schermtekst van de dialogen uit stap 2 en 4 als letterlijke voorbeelden, de toetsen die een optie kiezen en de route naar het vrije-tekstveld, elk bevestigd door een events-regel, en de `Host` die `tailscale serve` doorgeeft.

### U2. Chat uit het gesprek van een pane

**Goal:** de laatste berichten van één gesprek lezen als chat, met Claude's tussentijdse teksten.

**Requirements:** R140, R158; KTD5.

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/TranscriptReaderTests.swift`.

**Approach:**
1. Een nieuwe leesmodus naast `read(projectPath:sessions:)`: per sessie id een lijst `ChatMessage` (afzender, tekst, tijd), met de grenzen uit KTD5.
2. Hij gebruikt dezelfde filters voor echte berichten als de samenvatting en houdt alle tekstblokken van een assistant-regel, niet alleen het slotantwoord.
3. De cache uit KTD5 is een `actor` naast de reader; `TranscriptReader` zelf blijft `Sendable` zonder toestand.
4. De bestaande samenvattingslezing verandert niet.

**Patterns to follow:** de `Conversation`-bouwer in `TranscriptReaderTests.swift`; achteruit lezen in blokken uit `TranscriptReader`.

**Test scenarios:**
- Een gesprek met HP-bericht, twee tussentijdse teksten van Claude en een slotantwoord geeft vier berichten in volgorde.
- Een gesprek met 30 berichten geeft de laatste 20.
- Een bericht van 10.000 tekens komt terug afgekapt op 4000.
- Regels met `isMeta`, `tool_result`, `<command-name>` en `<synthetic>` komen niet in de chat.
- Een gesprek zonder echt bericht (na `/clear`) geeft een lege lijst.
- Een sessie id zonder bestand geeft een lege lijst, geen fout.
- Een bestand met 6 MB aan `tool_result`-regels achter de laatste berichten leest hooguit 4 MB en geeft de berichten die daarin vallen.
- Twee lezingen zonder wijziging van het bestand lezen het tweede keer niet opnieuw (aantoonbaar door het bestand onleesbaar te maken na de eerste lezing).
- Een regel die niet te parsen is, wordt overgeslagen.

**Verification:** de nieuwe tests slagen en de bestaande tests van `TranscriptReader` slagen ongewijzigd.

### U3. Keuzes van het scherm lezen en beslissen

**Goal:** uit de schermregels van een Claude-pane de vraag en de opties halen, de toetsen voor een optie geven, en per actie beslissen wat er gebeurt.

**Requirements:** R143, R144, R145, R148, R154; KTD6, KTD7, KTD8.

**Dependencies:** U1.

**Files:** `Sources/MaestroCore/ChoiceScreen.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`.

**Approach:**
1. Invoer is een lijst schermregels (tekst per regel), uitvoer een optionele `Choice` met vraag, labels en vingerafdruk (hash van vraag plus labels), of 'Beantwoord op de Mac', of 'trust-dialoog open'.
2. Herkent de patronen die U1 vastlegde.
3. Een functie geeft voor index n de bytes die U1 als betrouwbaar vastlegde, met de applicatiecursor-modus uit de snapshot als invoer voor pijltjes, en een tweede de bytes van de route naar het vrije-tekstveld.
4. `decide` volgt KTD7: invoer is `paneID` toen en nu, vingerafdruk toen, de `Choice` van nu, session line ja of nee, soort pane en soort actie (tekst, commando, keuze); uitvoer is sturen, tekst via vrije-tekstveld, 409 of weigeren.
5. Alle kennis van de opmaak staat in dit ene bestand.

**Patterns to follow:** pure statics in een `enum`, zoals `CommandBar.activePane`; de letterlijke schermteksten uit U1 als fixtures, met verzonnen namen (het repo is publiek).

**Test scenarios:**
- Covers AE2. De schermtekst van een AskUserQuestion met drie opties geeft drie labels in volgorde en de vraag.
- De schermtekst van een plan-goedkeuring geeft de opties van die dialoog.
- De trust-dialoog geeft geen keuze en meldt 'trust-dialoog open'.
- Een gewone prompt zonder dialoog geeft geen keuze.
- Dezelfde dialoog in een smallere breedte (labels die anders afbreken) geeft dezelfde labels en dezelfde vingerafdruk.
- Twee dialogen met dezelfde labels maar een andere vraag geven verschillende vingerafdrukken.
- Een vraag met meerdere antwoorden of een dialoog met meerdere vragen geeft 'Beantwoord op de Mac' zonder knoppen.
- Toetsen voor index 0 en 2 zijn wat U1 vastlegde, in normale en in applicatiecursor-modus.
- `decide`: een keuze met dezelfde `paneID` en dezelfde vingerafdruk geeft sturen.
- `decide`: een keuze met een andere vingerafdruk dan het scherm nu geeft 409.
- Covers AE6. `decide`: een actie met een `paneID` die niet meer op die plek staat, geeft 409.
- `decide`: tekst terwijl er nu een plan-goedkeuring open staat en de telefoon die toonde, geeft 'tekst via vrije-tekstveld'; een commando in dezelfde stand geeft 409.
- `decide`: tekst zonder getoonde keuze terwijl er nu wel een open staat, geeft 409.
- `decide`: tekst naar een pane zonder session line geeft weigeren.
- `decide`: tekst naar een shell geeft sturen, ongeacht het scherm.

**Verification:** de tests slagen met de schermteksten van U1 als fixture.

### U4. Web push in `MaestroCore`

**Goal:** een melding versleuteld naar een abonnement sturen, abonnementen bewaren en meldingen afremmen.

**Requirements:** R150, R152, R153; KTD10, KTD11.

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/WebPush.swift`, `Sources/MaestroCore/PushThrottle.swift`, `Tests/MaestroCoreTests/WebPushTests.swift`, `Tests/MaestroCoreTests/PushThrottleTests.swift`.

**Approach:**
1. `WebPush`: het VAPID-sleutelpaar laden of eenmalig maken in de support-folder; de JWT maken; de payload versleutelen volgens RFC 8291; het verzoek bouwen met de headers uit KTD10.
2. Versturen gaat via een geïnjecteerde HTTP-functie, zodat tests geen netwerk nodig hebben. De echte gebruikt `URLSession` met een time-out van 10 seconden.
3. `PushSubscriptions`: lijst in `push-subscriptions.json` met de regels uit KTD10 voor aannemen, vervangen en verwijderen.
4. `PushThrottle`: per pane-plek de laatste melding, plus het tijdstip van de laatste vraag van de telefoon; de klok is injecteerbaar.

**Execution note:** de versleuteling test-first tegen de testvector uit RFC 8291 sectie 5.

**Patterns to follow:** bestanden in de support-folder zoals `CommandBar.read` en `CommandBar.write`; een geïnjecteerde functie zoals `ProcessRunner` in `Subprocess.swift` en de `RunStub` in `ProjectInfoStoreTests.swift`.

**Test scenarios:**
- De versleuteling met de sleutels, salt en payload uit RFC 8291 sectie 5 geeft precies de body uit de RFC.
- De `Topic` van een pane is 32 tekens uit het URL-veilige Base64-alfabet, en gelijk voor dezelfde project, kolom en plek.
- Zonder `push-contact` verstuurt `WebPush` niets en geeft een fout.
- De JWT heeft `aud` gelijk aan de origin van het endpoint, `exp` minder dan 24 uur vooruit, en een handtekening van 64 bytes die met de publieke sleutel klopt.
- Het sleutelpaar wordt één keer gemaakt; een tweede `load` geeft dezelfde publieke sleutel. `vapid.key` en `push-subscriptions.json` hebben mode 0600.
- Een abonnement met endpoint `http://` of op een onbekende host wordt geweigerd; een op `web.push.apple.com` aangenomen.
- Een elfde abonnement wordt geweigerd.
- Een abonnement met een bestaand endpoint vervangt het oude, geen dubbele.
- Een antwoord 410 verwijdert het abonnement uit het bestand.
- Een antwoord 503 wordt twee keer opnieuw geprobeerd en geeft daarna een fout.
- Een leeg of kapot abonnementsbestand geeft een lege lijst.
- Covers AE7. Drie verschillende panes binnen tien seconden geven drie keer 'melden'; dezelfde pane na 30 seconden geeft 'niet melden', na 61 seconden weer 'melden'.
- Een vraag van de telefoon 5 seconden geleden geeft 'niet melden'; 11 seconden geleden 'melden'.

**Verification:** de tests slagen zonder netwerk.

### U5. Telefoon-API en poortwachter in `MaestroCore`

**Goal:** het model van wat de telefoon krijgt en stuurt, de volgorde van de startpagina, de wachtende panes over alle projecten, en de poortwachter.

**Requirements:** R131, R134, R135, R136, R162; KTD2, KTD4.

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/PhoneAPI.swift`, `Sources/MaestroCore/PhoneRequestGuard.swift`, `Sources/MaestroCore/Attention.swift`, `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/Project.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Tests/MaestroCoreTests/PhoneRequestGuardTests.swift`, `Tests/MaestroCoreTests/AttentionTests.swift`.

**Approach:**
1. `Codable`-typen voor de antwoorden en verzoeken uit de API-tabel, met `PhonePaneRef` (project-id plus de bestaande `PaneRef`) en `paneID`. `PaneRef` en `PaneID` worden `Codable`; een tweede type `PaneRef` in `MaestroCore` zou niet compileren.
2. Een functie die van projecten, status, draaiend en aandacht de vier lagen van de startpagina maakt. Een project 'met draaiende Claude' is een project dat draait. Per pane gaat de wacht- of bezig-stand mee, voor de tabs.
3. `AttentionTracker` krijgt `waitingPanes()`: alle wachtende panes over projecten heen, langst wachtend eerst, en `project(ofPane:)`.
4. `PhoneRequestGuard`: methode, `Host`, `Origin`, `Content-Type`, lengte van de body, `Tailscale-User-Login`, de verwachte login (of geen) en 'testrun ja of nee' erin, doorlaten of 403, 413 of 415 eruit, volgens KTD2.
5. Een functie die uit de JSON van `tailscale status --json` de `LoginName` van de eigen gebruiker haalt.

**Patterns to follow:** `AttentionTests.swift` (`@MainActor @Test`); `AttentionTracker.longestWaiting` voor `waitingPanes()`; de volgorde van `ProjectStore.barProjects` voor de lagen; vrije `@Test`-functies met lange namen.

**Test scenarios:**
- Twee wachtende panes in verschillende projecten komen in de volgorde waarin ze gingen wachten.
- Een project met een wachtende pane staat bij de wachtenden en ook in de laag draaiende projecten.
- Een draaiend project, een actief niet-draaiend project en een inactief project komen elk in hun eigen laag, binnen een laag alfabetisch zoals de balk.
- `leave` op een project haalt zijn panes uit `waitingPanes()`.
- Een pane die bezig wordt, verdwijnt uit `waitingPanes()`.
- `project(ofPane:)` van een onbekende pane geeft `nil`.
- De JSON van een antwoord en een verzoek gaat heen en terug zonder verlies, ook met `PaneRef` en `PaneID`.
- Poortwachter: `Host: macbook-air.taile3d957.ts.net` met een JSON-POST komt door.
- Poortwachter: `Host: evil.example` geeft 403.
- Poortwachter: `Host: 127.0.0.1:7766` geeft 403 buiten een testrun en komt door in een testrun.
- Poortwachter: `Origin: https://evil.example` geeft 403; geen `Origin` komt door.
- Poortwachter: `Content-Type: text/plain` en `text/plain; x=application/json` geven 415; `application/json; charset=utf-8` komt door.
- Poortwachter: een body van 65 KB geeft 413.
- Poortwachter: een GET zonder `Content-Type` komt door.
- Poortwachter: buiten een testrun geeft een verzoek zonder `Tailscale-User-Login`, met een andere login, of terwijl de verwachte login onbekend is, 403; met HP's login komt het door.
- Poortwachter: in een testrun komt een verzoek zonder `Tailscale-User-Login` door.
- De login uit een voorbeeld van `tailscale status --json` (verzonnen namen) is de `LoginName` van de gebruiker van `Self`; kapotte JSON of een ontbrekende gebruiker geeft geen login.

**Verification:** de tests slagen; de bestaande tests van `AttentionTracker` en `PaneLayout` slagen ongewijzigd.

### U10. De app klaar voor de telefoon

**Goal:** `SessionManager` en `MainWindowController` geven de brug wat hij nodig heeft, zonder dat de Mac anders werkt.

**Requirements:** R141, R145, R146, R147, R156, R137; KTD6, KTD7, KTD8, KTD9, KTD15.

**Dependencies:** geen.

**Files:** `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/MainWindowController.swift`.

**Approach:**
1. `SessionManager`: een getter voor de conversation id van een pane, de `PaneID` op een plek, de schermregels van een pane (KTD6), tekst naar een shell, en `send` met een vlag om de focus niet te pakken.
2. `TerminalPaneView`: de `prefill`-variant zonder `makeFirstResponder`.
3. De folder-controle uit `SessionManager.start` halen (KTD9): `start` geeft 'gestart' of 'folder weg' terug.
4. `select` en `openIssue` krijgen de parameter en de uitkomst uit KTD9; de aanroepen op de Mac houden de standaard.
5. `MainWindowController` houdt bij welke projecten aan het afsluiten zijn (KTD15).
6. `TerminalPaneView.submit` krijgt een optionele controle die vlak voor de Enter draait en hem kan tegenhouden (KTD7). De brug levert die controle met `ChoiceScreen` in U6, zodat U10 niet op U3 hoeft te wachten.

**Execution note:** de app-target heeft geen tests. Bewijs dat de Mac hetzelfde werkt in een testrun.

**Patterns to follow:** `MainWindowController.runCommand` voor een commando naar een pane; `clearAndStop` voor de afsluitstand.

**Test expectation:** none -- app-target zonder testopzet; de nieuwe getters worden in U6 met `curl` bewezen.

**Verification:** in een testrun toont een start op de Mac van een project met een verdwenen folder nog steeds de alert; Afsluiten, een commandoknop en een issue openen werken zoals voorheen; `swift test` slaagt.

### U6. Server en brug

**Goal:** de server draait in Maestro, beantwoordt de API met de echte stand en voert de acties uit.

**Requirements:** R130, R131, R133, R137, R139, R141, R142, R145, R146, R147, R154, R156, R160, R162; KTD1, KTD2, KTD4, KTD5, KTD7, KTD9, KTD12, KTD13, KTD14, KTD15.

**Dependencies:** U2, U3, U5, U10.

**Files:** `Package.swift`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/AppDelegate.swift`.

**Approach:**
1. `Package.swift`: FlyingFox `exact: "0.27.1"` voor het `Maestro`-target.
2. `PhoneServer` (geen `@MainActor`): luistert op `127.0.0.1` en de poort uit KTD2, zoekt HP's login op zoals KTD2 zegt (via `Subprocess`, buiten de main actor), laat elk verzoek eerst door `PhoneRequestGuard`, serveert de webbestanden en iconen zoals KTD13 zegt, en verdeelt het werk volgens KTD14. Het gesprek leest hij met het pad uit de brug, buiten de main actor (KTD5).
3. `PhoneBridge` (`@MainActor`): bouwt de antwoorden uit `ProjectStore`, `ProjectInfoStore`, `AttentionTracker`, `JanitorState` en `CommandBarState`, en voert acties uit via `SessionManager` en `MainWindowController`, met `ChoiceScreen.decide` en de afsluitstand (KTD7, KTD15).
4. `AppDelegate`: na `janitor.start()` de server in een taak starten en `beginActivity` aanvragen; in `applicationWillTerminate` de taak annuleren vóór `sessions.stopAll()`. Een fout uit de taak gaat naar de log op ERROR.

**Execution note:** bewijs de API met `curl` tegen een testrun met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` en `MAESTRO_PORT`, nooit tegen de draaiende app van HP. De beslissingen zelf zijn getest in U3 en U5; hier gaat het om de bedrading.

**Patterns to follow:** de poort uit een omgevingsvariabele zoals `AppDelegate` `MAESTRO_SUPPORT` leest en `JanitorClient` `MAESTRO_JANITOR`; het commando naar een pane zoals `MainWindowController.runCommand`.

**Test scenarios:** met `curl` in een testrun:
- `GET /api/home` geeft de vier lagen met de projecten uit de test-support-folder.
- `POST /api/start` op een actief project start het, en de Mac toont het (Covers AE4).
- `POST /api/start` op een inactief project maakt het actief en draaiend.
- `POST /api/start` op een project met een verdwenen folder geeft een fout als JSON en geen alert.
- `POST /api/send` met tekst naar een Claude-pane geeft een `UserPromptSubmit`-regel in het events-bestand.
- `POST /api/send` met tekst terwijl in die pane een plan-goedkeuring open staat, keurt het plan niet goed: de tekst komt in het vrije-tekstveld of het antwoord is 409.
- `POST /api/send` met een oude `paneID` geeft 409.
- `POST /api/send` naar een shell met `echo hoi` toont `hoi` in de schermtekst van de volgende `GET /api/pane` (Covers AE3).
- `POST /api/send`, `POST /api/start` en `POST /api/stop` tijdens Afsluiten van dat project geven 409.
- `POST /api/janitor/open` op een issue van een project met een verdwenen folder geeft een fout als JSON en geen alert; op een gewoon issue geeft hij project en pane terug, met `/janitor <nr> ` op de prompt.
- `GET /` heeft de headers `Content-Security-Policy` met `frame-ancestors 'none'` en `X-Frame-Options: DENY`.
- Een POST met `Host: evil.example` krijgt 403; met `Content-Type: text/plain;x=application/json` 415.
- `GET /icons/..%2f..%2fvapid.key.png` en `GET /vapid.key` geven 404.
- Een verzoek op het Wi-Fi-adres van de Mac in plaats van `127.0.0.1` krijgt geen verbinding (Covers AE5).
- Typen in een Mac-pane terwijl `curl` elke 2 seconden `GET /api/pane` vraagt op een werkende Claude met een `.jsonl` van meer dan 10 MB, hapert niet zichtbaar.
- `pmset -g assertions` toont de assertie van Maestro zolang het draait.

**Verification:** alle scenario's hierboven geven het verwachte resultaat in een testrun, en `swift test` slaagt.

### U7. De web-app

**Goal:** de pagina's op de telefoon: startpagina, project met pane-tabs, chat, keuzes, shell en Janitor.

**Requirements:** R132, R134 tot en met R148, R154, R155, R156, R158; KTD3, KTD13.

**Dependencies:** U5 voor de code, U6 voor de verificatie.

**Files:** `Support/Web/index.html`, `Support/Web/app.js`, `Support/Web/app.css`, `Support/Web/manifest.webmanifest`, `Support/Web/icon-180.png`, `Support/Web/icon-512.png`, `scripts/build-app.sh`, `scripts/make-icon.swift`.

**Approach:**
1. Eén pagina met hash-routes (`#/`, `#/p/<id>`, `#/p/<id>/<kolom>/<plek>`, `#/janitor`), zonder framework, zonder build-stap en zonder inline script (KTD13). Alle data via `textContent`.
2. Opvragen volgens KTD3; een 409 ververst de pane.
3. Claude-pane: chat, invoerveld (label volgens R148), commandoknoppen, keuzeknoppen met vingerafdruk. Een knop staat uit tot het volgende antwoord, tegen dubbel tikken. De chat blijft alleen onderaan als HP al onderaan stond, het concept in het invoerveld overleeft verversen en een 409, en zolang de pane bezig is staat 'Claude werkt...' onder de chat.
4. Pane-tabs dragen dezelfde wacht- of bezig-markering als de projectregel. Een project opent op zijn langst wachtende pane, als die er is.
5. Stoppen staat onderaan de projectpagina, los van tabs en knoppen, en vraagt bevestiging met de projectnaam. Daarna terug naar de startpagina.
6. Bovenaan de startpagina staat een vaste regel 'Janitor' met het aantal open issues, die naar `#/janitor` leidt. Een tik op een project dat niet draait, toont 'Starten...' tot het draait, of de fout uit het antwoord.
7. Shell-pane: schermtekst in een vaste-breedtefont met zijwaarts scrollen, en een commandoregel.
8. Volgt de lichte of donkere weergave van de telefoon. Manifest met `display: standalone`, naam Maestro en de iconen.
9. `build-app.sh` kopieert `Support/Web/` naar `Contents/Resources/Web/`, naar het voorbeeld van de regel voor `Support/Fonts/`. `make-icon.swift` schrijft ook de twee PNG's.

**Execution note:** dit is vooral UI. Bewijs het in de browser op de Mac tegen een testrun, daarna één keer op de iPhone.

**Test expectation:** none -- geen JavaScript-testopzet in dit repo; de API-logica is getest in U3 en U5, en U6 bewijst de API.

**Verification:** in een testrun toont de pagina de vier lagen, opent een project met tabs, verstuurt tekst en een commando, en toont 'Wacht op bevestiging op de Mac', 'Nieuw gesprek' en 'Mac niet bereikbaar' in de situaties uit R145, R158 en KTD3. Een projectnaam met `<img src=x onerror=alert(1)>` staat er als tekst. Op de iPhone staat Maestro als app op het beginscherm met het juiste icoon.

### U8. Pushmeldingen aansluiten

**Goal:** de telefoon abonneert zich, en Maestro meldt een wachtende Claude.

**Requirements:** R150, R151, R152, R153; KTD10, KTD11.

**Dependencies:** U4, U6, U7.

**Files:** `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/PhoneBridge.swift`, `Support/Web/app.js`, `Support/Web/sw.js`.

**Approach:**
1. `AppDelegate.applyNewEvents`: na het geluid, waar `apply` `true` geeft, vraagt hij `PushThrottle` en verstuurt hij volgens KTD11.
2. `PhoneBridge`: `GET /api/push/key`, `POST /api/push/subscribe` met de regels uit KTD10, en elke vraag van de telefoon zet het tijdstip in `PushThrottle`.
3. `app.js`: een knop 'Meldingen aan' met vier standen: niet als app op het beginscherm ('Voeg Maestro toe aan het beginscherm'), nog niet gevraagd (knop), toegestaan ('Meldingen staan aan'), geweigerd ('Meldingen staan uit in iOS-instellingen'). Een tik vraagt toestemming en abonneert. Bij elke start stuurt de pagina zijn abonnement opnieuw, zodat een vervangen abonnement bijgewerkt wordt.
4. `sw.js`: `push` toont altijd een melding met de projectnaam; `notificationclick` opent of focust de app op de deep link.

**Execution note:** één echte melding naar de iPhone is het bewijs; de versleuteling is al getest in U4.

**Test scenarios:**
- Covers AE1. In een testrun gaat een Claude-pane van bezig naar wachten terwijl de web-app dicht is: de iPhone krijgt een melding met de projectnaam en zonder gespreksinhoud.
- Een tik op die melding opent de app op dat project en die pane.
- Met de web-app open komt er geen melding; het geluid op de Mac speelt wel.
- Een tweede keer wachten van dezelfde pane binnen een minuut geeft geen melding.
- `POST /api/push/subscribe` met een endpoint op `example.com` geeft een fout en komt niet in het bestand.

**Verification:** de eerste vier scenario's zijn gezien op de iPhone tegen een testrun, het vijfde met `curl`.

### U9. Documentatie en eenmalige Tailscale-instelling

**Goal:** de architectuur en het doel beschrijven de telefoontoegang, en HP weet welke stappen hij één keer zelf zet.

**Requirements:** R130, R131.

**Dependencies:** U1, U8.

**Files:** `docs/architecture.md`, `docs/doel.md`.

**Approach:**
1. `docs/architecture.md`: een paragraaf 'Phone access' met de server, de poortwachter, de API, het opvragen, wat op de main actor draait, de controles uit KTD4, KTD7 en KTD15, push, en de bestanden `vapid.key`, `push-subscriptions.json` en `push-contact` in de tabel 'Files on disk'. De nieuwe bestanden in de tabellen van de twee targets. De vertrouwensgrens: elk apparaat dat bij poort 443 van de Mac kan, en elk proces dat als HP op de Mac draait, kan de API bereiken.
2. De eenmalige stappen voor HP:
   1. HTTPS-certificaten aan in de Tailscale admin console;
   2. controleren dat de Mac niet gedeeld is en de ACL alleen HP's eigen apparaten bij poort 443 laat;
   3. zo nodig `sudo tailscale set --operator=$USER`, dan `tailscale serve --bg http://127.0.0.1:7766`;
   4. `tailscale serve status` toont alleen de tailnet, geen Funnel, en de iPhone is met hetzelfde account ingelogd als de Mac;
   5. het bestand `push-contact` in de support-folder met HP's `mailto:`-adres;
   6. op de iPhone de app aan het beginscherm toevoegen en meldingen aanzetten.
3. `docs/doel.md`: een korte alinea 'Op de telefoon' in de stijl van de rest.

**Test expectation:** none -- alleen documentatie.

**Verification:** de documentatie klopt met de code; een lezer kan met alleen `docs/architecture.md` de telefoontoegang instellen.

---

## Verification Contract

- `swift test` slaagt, met de nieuwe tests uit U2, U3, U4 en U5.
- `./scripts/build-app.sh` bouwt de app zonder waarschuwingen over Swift 6-concurrency in de nieuwe bestanden.
- Elk app-scenario uit U6, U7, U8 en U10 is uitgevoerd tegen een testrun met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` en `MAESTRO_PORT`, nooit tegen de draaiende Maestro van HP.
- Na HP's eenmalige instelling opent de iPhone `https://macbook-air.taile3d957.ts.net` en ziet de startpagina; vanaf het wifi-adres van de Mac zonder Tailscale lukt dat niet.

## Definition of Done

- Alle eisen R130 tot en met R162 zijn waar, of hebben een expliciete aanname in dit plan.
- Elke unit heeft zijn Verification gehaald.
- Er staat geen debug-haak in `main.swift` en geen code van verlaten pogingen in de diff.
- De scratch-folders en trust-regels van de spike zijn opgeruimd.
- `docs/architecture.md` en `docs/doel.md` beschrijven de telefoontoegang.
