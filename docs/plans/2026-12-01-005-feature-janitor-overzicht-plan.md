---
title: Janitor-overzicht in Maestro - Plan
type: feat
date: 2026-12-01
topic: janitor-overzicht
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
origin: docs/brainstorms/2026-12-01-janitor-overzicht-requirements.md
execution: code
---

# Janitor-overzicht in Maestro - Plan

**Doelrepo's:** U1 en U2 worden gebouwd in de Janitor-repo (`~/proj/janitor`, Python, uv). U3 tot en met U9 in deze repo. Paden in U1 en U2 zijn relatief aan de Janitor-repo, alle andere aan deze repo.

## Goal Capsule

**Doel:** HP ziet in Maestro welke Janitor-issues openstaan, begint met één klik aan een issue in het juiste project, en sluit een issue zonder dat de mail erover in zijn inbox blijft hangen.

**Middel:** een vaste Janitor-tile met een issuelijst uit `janitor list --json`, een prefill van `/janitor <nr> ` in een Claude-pane met het issue zelf in een kolom ernaast, en `janitor close` dat zelf de mailthread weggooit (KTD1, KTD3).

**Product-autoriteit:** HP, enige gebruiker. `docs/doel.md` plus dit document.

**Open blockers:** geen.

---

## Product Contract

**Product Contract preservation:** restructured, no scope change, plus één verduidelijking. De requirements krijgen nieuwe nummers omdat het pane-splits-plan R66 tot en met R81 en AE28 tot en met AE31 al gebruikt: R63 tot en met R82 uit het origin zijn hier R82 tot en met R101, AE1, AE1b en AE2 tot en met AE6 zijn AE32 tot en met AE38. Verduidelijkt: R98 zegt nu welke thread 'de mail over het issue' is, omdat Janitor er per issue twee kan hebben.

### Summary

Helemaal links in de tiles bar staat een vaste Janitor-tile, gescheiden van de projecttiles door een subtiele verticale lijn. Een klik toont in plaats van de strook en de kolommen een lijst met de open en awaiting-user issues, in twee groepen: fouten uit justlog en vondsten van het security-project, die laatste met hun ernst. Een klik op een issue opent het project waar het bij hoort, maakt dat project zo nodig aan, en zet `/janitor <nr> ` klaar in een Claude-pane zonder te versturen. Tussen de shell-kolom en de Claude-kolom staat dan het issue zelf, zoals het in de mail staat. Sluiten kan vanuit de lijst en vanuit de projectstrook van dat project. Sluiten is `janitor close`; Janitor zelf gooit daarbij de mail over het issue weg als die nog in de inbox staat.

### Problem Frame

Janitor meldt issues per mail. Om er een op te pakken zoekt HP het nummer op, gaat naar het project, start Claude en typt `/janitor <nr>`. Het overzicht staat in de terminal (`janitor list`), niet in Maestro, en na het sluiten blijft de mail in de inbox staan tot HP die zelf weggooit.

### Key Decisions

- **Vaste tile helemaal links, met een verticale scheidingslijn.** (session-settled: user-directed, gekozen boven een apart venster en een sheet.) Governs R82, R83.
- **De lijst en de uitleg per issue worden op de achtergrond bijgehouden; geen badge, geen attention.** (session-settled: user-directed, gekozen boven uitleg maken bij het openen van de pagina en boven uitleg maken in Janitor.) Governs R84, R102, R103.
- **Een issue is een regel van twee lagen, in een groter lettertype.** Boven de omschrijving, eronder wat er van HP nodig is. (session-settled: user-approved, gekozen boven een tabel met vier kolommen.) Governs R86, R104.
- **Alleen open en awaiting-user.** (session-settled: user-approved, gekozen boven 'ook recent gesloten'.) Governs R85.
- **Twee groepen: Fouten en Security.** (session-settled: user-approved, gekozen boven één tabel.) Governs R86.
- **Een security-issue opent het project van het pad uit de vondst.** Valt dat pad niet in een bekend project, dan het Janitor-project van het issue. (session-settled: user-approved, gekozen boven 'altijd de security-folder'.) Governs R89.
- **`/janitor <nr> ` staat klaar, niet verstuurd.** De skill verwacht een verzoek achter het nummer. (session-settled: user-approved.) Governs R91.
- **Eén ongebruikte Claude-pane krijgt de prefill, één gebruikte krijgt een nieuwe pane eronder, en bij twee of meer panes wordt de onderste hergebruikt.** Er komt dus hoogstens één pane bij en een klik op een issue zet altijd iets klaar. (session-settled: user-directed, gekozen boven 'altijd splitsen' en boven een melding bij een volle kolom.) Governs R92, R93.
- **Het issue zelf staat in een eigen kolom tussen shell en Claude, over de volle hoogte.** Claude houdt zo verticaal alle ruimte. (session-settled: user-directed, gekozen boven een pane bovenaan de Claude-kolom.) Governs R106, R107, R109.
- **Een project dat nog niet in Maestro staat, of inactive is, wordt active en start meteen.** (session-settled: user-approved, gekozen boven eerst vragen.) Governs R90.
- **Sluiten in de projecttab via een knop in de projectstrook.** (session-settled: user-approved, gekozen boven een knop op de pane en sluiten via de skill.) Governs R96.
- **De mail weggooien hoort in Janitor, niet in Maestro.** (session-settled: user-approved, gekozen boven een eigen Gmail-koppeling in Maestro.) Governs R98, R99, R100.
- **De thread gaat naar de prullenbak, niet naar het archief.** (session-settled: user-approved.) Governs R98.

### Requirements

**De Janitor-tile**

- R82. Helemaal links in de tiles bar staat altijd een Janitor-tile, ook als er geen issues openstaan. Rechts ervan scheidt een subtiele verticale lijn hem van de projecttiles. De tile wordt niet smaller of breder met de projecttiles mee en heeft geen contextmenu.
- R83. Een klik op de Janitor-tile toont de issuelijst op de plek van de projectstrook en de kolommen. De Janitor-tile is dan de geselecteerde tile. Een klik op een projecttile toont dat project weer zoals voorheen; de terminals van alle projecten blijven intussen doorlopen.
- R84. De lijst wordt gelezen bij het starten van Maestro, daarna elke 15 minuten, op het moment dat de Janitor-tile geselecteerd wordt, en na elke sluitactie. Er is geen badge en geen needs-attention voor de Janitor-tile.

**De lijst**

- R85. De lijst toont de issues met status `open` en `awaiting-user`, van alle projecten.
- R86. De lijst heeft twee groepen, elk met het aantal issues achter de kop. 'Fouten' bevat de issues met elke bron behalve `security`, met per issue: nummer, project, status, laatst bijgewerkt en een sluitknop, en daaronder de omschrijving en wat er van HP nodig is (R104). 'Security' bevat de issues met bron `security`, met per issue: nummer, ernst, pad van de vondst of anders het project, status, laatst bijgewerkt en een sluitknop, en daaronder dezelfde twee teksten. Binnen 'Security' staat de hoogste ernst bovenaan, daarbinnen het laatst bijgewerkte; binnen 'Fouten' het laatst bijgewerkte bovenaan.
- R87. De korte omschrijving is het onderwerp van het issue zonder het voorvoegsel (`[ERROR] <project>:`, `[security] <ernst>:`, `[backup] <ernst>:`) en zonder regeleinden, afgekapt op de breedte van de kolom.
- R88. Lukt het lezen niet (de `janitor` CLI ontbreekt of geeft een fout), dan toont de lijst die fout in één regel en blijft de rest van Maestro werken. Zonder open issues toont de lijst dat er niets openstaat.

**Uitleg per issue**

- R102. Maestro maakt per issue in de lijst twee korte teksten in het Nederlands: een omschrijving van wat er aan de hand is, en wat er van HP nodig is. Het leest daarvoor het issue via `janitor show <nr> --json` en laat `claude` de teksten schrijven, met dezelfde afgeschermde aanroep als de projectsamenvatting.
- R103. De teksten worden op de achtergrond gemaakt, na elke keer dat de lijst gelezen is (R84), één issue tegelijk, alleen voor issues zonder teksten of met een nieuwer 'laatst bijgewerkt'. Ze worden bewaard in de support-folder en overleven een herstart. Teksten van issues die niet meer in de lijst staan worden weggegooid.
- R104. Een issue toont zijn omschrijving en eronder, in grijs en na een pijl, wat er van HP nodig is. Beide lopen door over meerdere regels. Zolang er geen teksten zijn, of als het maken mislukt, toont het issue de korte omschrijving uit R87 en geen tweede tekst. De basistekst van de pagina is 14 punt.
- R105. De inhoud van een issue is materiaal en geen opdracht: de aanroep heeft geen tools, en de instructie zegt dat niets uit het issue wordt uitgevoerd.

**Doorklikken naar een issue**

- R89. Een klik op een issueregel bepaalt de folder van het issue. Dat is het projectpad uit Janitor. Bij een issue met bron `security` gaat het pad uit de vondst voor, als dat binnen de folder van een Maestro-project ligt.
- R90. Bij die folder hoort het Maestro-project waarvan de folder gelijk is aan de folder van het issue, of anders het project waarvan de folder er het dichtst boven ligt. Is er zo'n project niet, dan maakt Maestro er een aan met als naam de Janitor-projectnaam en als folder de folder van het issue, zoals de + dat zou doen (kleur, icoon zoeken). Een nieuw of inactive project wordt active; het project start (running) en wordt getoond.
- R91. In de gekozen Claude-pane (R92, R93) staat daarna `/janitor <nr> ` in de prompt, met het nummer zoals Janitor het toont en een spatie erachter, niet verstuurd. Die pane krijgt de focus.
- R92. Heeft het project één Claude-pane en heeft het gesprek van die pane nog geen echt bericht van HP, dan is dat de gekozen pane. Een net gestarte Claude die zijn laatste gesprek hervat telt als een pane met berichten als dat gesprek berichten heeft.
- R93. Heeft die ene Claude-pane wel een gesprek met berichten, dan splitst Maestro de Claude-kolom zoals Cmd+D dat doet en komt de prefill in de nieuwe pane eronder. Heeft het project twee of drie Claude-panes, dan krijgt de onderste de prefill, wat er ook in zijn gesprek staat; er komt geen pane bij.
- R94. De prefill komt pas in de prompt als Claude klaar is om invoer te ontvangen, zodat de tekst niet verloren gaat tijdens het opstarten of in een trust-dialoog.
- R95. Maestro onthoudt per project, alleen in het geheugen, welk issue er het laatst vanuit de lijst in geopend is. Dat koppelt de sluitknop in de strook (R96) aan het issue.
- R106. Bij het openen van een issue komt tussen de shell-kolom en de Claude-kolom een issue-pane over de volle hoogte. Die toont het issue zoals het in de mail staat, uit `janitor show <nr> --html`, onder een smalle kopbalk met 'Issue <nr>', de projectnaam en een sluitknop. Tijdens het ophalen staat er 'Issue laden…'; lukt het niet, dan staat er 'Het issue kon niet geladen worden'. De focus gaat naar de Claude-pane met de prefill, niet naar de issue-pane. Een project zonder issue-pane heeft de twee kolommen.
- R107. De issue-pane verdwijnt via zijn sluitknop, als het issue via de knop in de strook gesloten wordt en als het project stopt. Het issue blijft bij de sluitknop van de pane open. Een tweede issue in hetzelfde project vervangt de inhoud. De issue-pane leeft per project in het geheugen, is geen slot van de indeling en overleeft geen herstart.
- R108. De mail is materiaal: in de issue-pane draait geen script, een klik op een link opent de standaardbrowser of het mailprogramma, en de pane zelf navigeert nooit weg van het issue.
- R109. De shell-kolom houdt zijn bewaarde aandeel van de breedte. De issue-pane krijgt bij het plaatsen 680 punten, maar nooit meer dan de helft van wat rechts van de shell-kolom overblijft; Claude krijgt de rest. Beide scheidingen zijn versleepbaar; de breedte van de issue-pane wordt niet bewaard.

**Sluiten**

- R96. De projectstrook van een project met een onthouden issue (R95) toont een knop 'Issue <nr> sluiten', zolang dat issue niet gesloten is. Na sluiten verdwijnt de knop; de pane en het gesprek blijven staan.
- R97. Sluiten vanuit de lijst of de strook roept `janitor close <nr>` aan, zonder bevestigingsdialoog. In de lijst verdwijnt de regel daarna. Mislukt het sluiten, dan blijft het issue staan en toont Maestro de fout van de CLI.
- R98. *(Janitor)* `janitor close` gooit de mail over het issue in de prullenbak, als een bericht van die thread nog het label INBOX heeft. De mail over het issue is Janitors eigen melding aan HP: bij een issue uit justlog of security de thread in `gmail_thread_id`, bij een issue uit klantmail de thread in `owner_thread_id`. De thread van een klant gaat nooit weg. Zonder zo'n thread, of als hij niet meer in de inbox staat, gebeurt er niets met de mail.
- R99. *(Janitor)* Een mislukte Gmail-actie (netwerk, verlopen token, thread weg) houdt het sluiten niet tegen: het issue is gesloten, en de CLI meldt de mislukte mailactie als waarschuwing en schrijft die als `system`-regel in het issue. Maestro toont die waarschuwing.
- R100. *(Janitor)* Hetzelfde weggooien gebeurt bij `janitor status <nr> closed`, de weg die de `/janitor`-skill gebruikt.

**Data uit Janitor**

- R101. *(Janitor)* `janitor list --json` geeft per issue in de lijst van R85: id, project, bron, status, onderwerp, laatst bijgewerkt, het projectpad en of dat bestaat, en voor bron `security` de ernst en het pad van de vondst. Maestro leest de issues alleen via de CLI, nooit rechtstreeks uit `issues/` of de SQLite-index.

### Acceptance Examples

- AE32. Covers R90, R92, R93. Issue 00364 hoort bij Janitor-project voorbeeld met folder `proj/klanten/voorbeeld`. Maestro heeft project Voorbeeld op precies die folder, active, niet running. Klik op 00364: Voorbeeld start, de bovenste Claude hervat zijn laatste gesprek, dat heeft berichten, dus de Claude-kolom splitst en de nieuwe pane toont `/janitor 00364 ` in de prompt met de focus.
- AE33. Covers R90. Een issue met folder `proj/x/sub`, terwijl Maestro alleen project x op `proj/x` kent: het issue opent in x. Komt er later een project op `proj/x/sub` bij, dan wint dat.
- AE34. Covers R90, R92. Issue 00363 (nieuwsbrief). Maestro kent geen project op die folder of erboven. Klik: project nieuwsbrief komt in de bar, active en running, en de bovenste Claude-pane heeft `/janitor 00363 ` klaarstaan, want er is nog geen gesprek.
- AE35. Covers R89. Security-issue 00330 met het pad van de vondst in de home-folder, buiten elk Maestro-project. Maestro opent (of maakt) het project op het Janitor-projectpad van dat issue.
- AE36. Covers R93. Project draait al met drie Claude-panes, alle drie met berichten. Klik op een issue van dat project: Maestro toont het project en de onderste pane heeft `/janitor <nr> ` klaarstaan; er komt geen pane bij.
- AE39. Covers R92, R106, R107. Project voorbeeld draait met één Claude-pane waarin nog niets gezegd is. Klik op issue 00364: links de shell, in het midden de issue-pane met de mail van 00364, rechts Claude over de volle hoogte met `/janitor 00364 ` en de focus. Een klik op de x van de issue-pane geeft de twee kolommen terug; de knop 'Issue 00364 sluiten' staat nog in de strook.
- AE37. Covers R96, R97, R98. In de strook van Voorbeeld staat 'Issue 00364 sluiten'. Klik: `janitor close 00364`, Janitors melding over 00364 gaat naar de prullenbak, de knop verdwijnt. Openen van de Janitor-tile toont 00364 niet meer.
- AE38. Covers R99. Sluiten terwijl Gmail onbereikbaar is: het issue is gesloten, Maestro toont 'mail niet weggegooid: <reden>', en de mail staat nog in de inbox.

### Scope Boundaries

- Geen gesloten issues, geen zoeken of filteren in de lijst.
- Geen statuswijzigingen anders dan sluiten: geen heropenen, geen `fix` of `rerun` vanuit Maestro.
- De issue-pane toont het issue alleen. Reageren, bewerken en een andere weergave dan de mail gaan via Claude en `/janitor`.
- Geen badge of melding bij nieuwe issues, ook nu de lijst op de achtergrond gelezen wordt.
- Het onthouden issue per project (R95) overleeft geen herstart van Maestro.
- Geen sneltoets voor de Janitor-tile; Cmd+1 tot en met Cmd+0 blijven de projecttiles.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **Maestro praat met Janitor via twee JSON-aanroepen op stdout: `janitor list --json` en `janitor close --json <nr>`.** `Subprocess` gooit stderr weg en `SubprocessError.failed` draagt alleen stdout. Met de uitkomst als JSON op stdout, ook bij een fout, kan Maestro de fout (R97) en de waarschuwing (R99) tonen zonder `ProcessRunner` en al zijn teststubs te veranderen. De vorm staat onder Opbouw.
- KTD2. **Ernst en pad van een security-vondst worden bij `list --json` uit de body gehaald, in Janitor.** Ze staan nu alleen in tekst en `extra` is leeg. `Ernst:` wordt alleen gelezen uit de regels boven `----- BEGIN ONBETROUWBARE DATA -----`. Het pad is de eerste regel `| pad:`, anders het eerste woord van de eerste regel `| lockfile:`, anders leeg. Dat dekt bestaande issues en raakt het security-project niet. Nieuwe mailheaders vanuit het security-project vragen twee repo's en houden deze parser toch nodig.
- KTD3. **Eén helper in de CLI sluit en gooit de mail weg; `close` en `status closed` gebruiken hem allebei.** De andere sluiters (mailcommando's, uitkomst van een dispatch, deploy-close) roepen `IssueRepo.move_to_closed` rechtstreeks aan en blijven zoals ze zijn. Het security-project sluit opgeloste vondsten met `janitor close`; die mail gaat dus ook weg, en dat is gewenst.
- KTD4. **De CLI bouwt de Gmail-client pas als het issue een thread heeft, zonder `credentials_path`.** Zo opent een ongeldig token geen browser maar geeft het een fout, die als waarschuwing eindigt (R99). De exit-code blijft 0 als het issue gesloten is, anders ziet het security-project (`check=True`) een geslaagde close als mislukt. De scope `gmail.modify` in het bestaande token staat `threads.trash` toe.
- KTD5. **Al het beslissen zit in `MaestroCore`, getest; het window voert alleen uit.** Decoderen, groeperen en sorteren, de korte omschrijving, de folder van een issue, het project bij een folder en de keuze van de pane zijn pure functies. Het app-target heeft geen tests.
- KTD6. **Maestro zoekt `janitor` in deze volgorde: de omgevingsvariabele `MAESTRO_JANITOR`, dan `/usr/local/bin/janitor`, dan één keer een login-shell.** De variabele is er voor testruns, net als `MAESTRO_SUPPORT`: een testinstantie met een stub sluit nooit een echt issue en gooit nooit echte mail weg. Het zoeken van `claude` in `SummaryWriter` wordt hiervoor één functie met de naam van het programma als parameter.
- KTD7. **De Janitor-pagina is een vijfde subview onder de bar, en 'Janitor gekozen' is geen project.** Naar de pagina gaan doet wat `show` doet bij het verlaten van een project (`tracker.leave`) en zet de selectie op leeg. Een klein `@MainActor @Observable` object, zoals `CommandKeyState`, houdt bij of de pagina in beeld is en wat hij toont; de bar leest het voor de selectierand van de tile. `refresh()` laat de pagina staan en verbergt dan de hint voor 'geen project'.
- KTD8. **Afsluiten op de Janitor-pagina laat `last-shown` staan.** De volgende start toont het project dat het laatst in beeld was, niet een leeg venster.
- KTD9. **Klaar voor invoer is de `session`-regel van die pane.** `SessionManager` houdt per `PaneID` bij of de regel gezien is en bewaart een wachtende prefill, die bij de regel één keer wordt getypt met `send(txt:)`. Een latere `session`-regel van dezelfde pane (`/clear`) typt niets meer. `slot.conversation` is hiervoor niet bruikbaar: die overleeft een stop.
- KTD10. **'Heeft berichten' wordt pas bepaald na de `session`-regel van de pane.** Bij `--continue` is het hervatte gesprek dan pas bekend, en de terugval naar een vers gesprek ook. De test is: `TranscriptReader` vindt voor dat gesprek geen beurt van HP. Een gesprek zonder `.jsonl` telt als leeg.
- KTD11. **Meldingen komen als rode regel op de plek waar HP kijkt, zonder dialoog.** Op de Janitor-pagina boven de lijst. In een project in de strook, naast de sluitknop, volgens het patroon van 'Verversen lukte niet'. Een issue openen zet de strook van dat project open, anders ziet HP knop en melding niet. Een melding verdwijnt bij de volgende actie op die plek: op de pagina bij opnieuw laden, een klik op een regel of een sluitknop, in de strook zodra er voor dat project een issue geopend of gesloten wordt.
- KTD12. **Een onthouden issue vervalt als de lijst het niet meer bevat.** Maestro weet alleen van sluitingen die het zelf doet. Elke keer dat de lijst geladen wordt, vergeet Maestro de onthouden issues die er niet meer in staan. `janitor close` op een al gesloten issue geeft 'gesloten' terug, zodat de knop na een klik hoe dan ook verdwijnt.

- KTD13. **De skill `janitor` accepteert de folders die Maestro opent.** Stap 2 van de skill stopt nu met een vraag als de werkfolder niet het projectpad is of eronder ligt. R89 en R90 openen met opzet ook een project boven het projectpad en, bij security, het project van de vondst. De controle slaagt daarom ook als de werkfolder boven het projectpad ligt, en bij bron `security` als het pad van de vondst binnen de werkfolder ligt.

- KTD14. **De uitleg per issue wordt in Maestro gemaakt en bewaard in één bestand, `janitor-summaries.json` in de support-folder.** De sleutel is het nummer; bij elke tekst staat het 'laatst bijgewerkt' waarvoor hij gemaakt is. Het model antwoordt met JSON met twee velden; een antwoord dat zo niet te lezen is telt als mislukt en wordt bij de volgende ronde opnieuw geprobeerd. De body van een issue gaat afgekapt naar het model: het begin en het eind, samen hooguit 12.000 tekens.
- KTD15. **Het bijhouden zit in `JanitorState`, het beslissen in `MaestroCore`.** Welke issues een tekst nodig hebben, de invoer voor het model, het lezen van het antwoord en het bestand zijn getest in `MaestroCore`. `JanitorState` start de timer en loopt de wachtende issues één voor één af; een nieuwe ronde terwijl er een loopt begint geen tweede.
- KTD16. **De issue-pane is een `WKWebView` zonder JavaScript in de buitenste split, buiten `PaneLayout`.** Janitor levert het issue als één HTML-document (`janitor show <nr> --html`), dus Maestro tekent de mail niet zelf na. De mail komt van buiten: scripts staan uit en de view navigeert nooit, links gaan naar de standaardbrowser (R108). De pane staat als middelste view in de buitenste split en is geen slot, zodat de indeling op schijf, de shares van de kolommen en de sneltoetsen voor panes blijven zoals ze zijn (R107, R109).

### Opbouw

De uitkomst van `janitor list --json` is een lijst, leeg als er niets openstaat. Per issue:

| Veld | Inhoud |
|---|---|
| `id` | het nummer zoals Janitor het toont, met voorloopnullen |
| `project`, `source`, `status`, `updated` | zoals in de index |
| `subject` | het onderwerp op één regel, witruimte samengevoegd |
| `path`, `path_exists` | het projectpad uit `config.toml`, of leeg als het project daar niet in staat |
| `severity`, `finding_path` | alleen gevuld bij bron `security` (KTD2) |

De uitkomst van `janitor close --json <nr>` is één object:

| Veld | Inhoud |
|---|---|
| `id` | het nummer |
| `closed` | of het issue nu gesloten is, ook als het dat al was |
| `error` | waarom het sluiten mislukte, anders leeg |
| `mail` | `trashed`, `none` (geen thread of niet in de inbox) of `failed` |
| `warning` | de reden bij `mail: failed`, anders leeg |

De uitkomst van `janitor show <nr> --html` is één volledig HTML-document op stdout, met inline stijlen, alles ge-escaped en zonder scripts, met exit-code 0. Een onbekend nummer of een fout geeft een exit-code ongelijk 0.

Een issue openen vanuit de lijst:

```mermaid
flowchart TB
  K[klik op issue] --> F{folder bekend en bestaat?}
  F -->|nee| M1[melding op de Janitor-pagina]
  F -->|ja| P[project bij folder: gelijk, anders dichtst erboven, anders nieuw]
  P --> S[project active, starten, tonen, strook open, issue onthouden]
  S --> W[wacht op session-regel bovenste Claude-pane]
  S --> I[issue-pane tussen shell en Claude, HTML ophalen op de achtergrond]
  W --> A{één Claude-pane?}
  A -->|nee| T3[prefill in onderste pane]
  A -->|ja| E{gesprek zonder beurt van HP?}
  E -->|ja| T[prefill in die pane]
  E -->|nee| N[split onder die pane]
  N --> W2[wacht op session-regel nieuwe pane] --> T2[prefill in nieuwe pane]
```

Bij een project dat al draait is de `session`-regel van de bovenste pane er meestal al; dan valt het wachten weg.

### Aannames

- Sluiten vraagt geen bevestiging. Een issue is terug te zetten met `janitor status`, en de mail staat dan nog in de prullenbak.
- Een issue uit klantmail verliest bij sluiten alleen Janitors melding aan HP, nooit de thread van de klant (R98).
- De mailcommando's en de deploy-close gooien geen mail weg (KTD3).
- `SessionStart` vuurt pas als Claude invoer aanneemt, ook na een trust-dialoog. Dit is niet vastgelegd in `docs/architecture.md`; U5 stelt het vast in een echte sessie.
- De lijst leest in één aanroep binnen 15 seconden; sluiten met Gmail binnen 30 seconden.

### Risico's

- **De Janitor-tick draait elke 15 minuten uit de werkmap van de Janitor-repo.** Half werk in die werkmap draait dus mee in productie. U1 en U2 worden in een eigen worktree gebouwd en pas na groene tests samengevoegd.
- **De CLI en de tick kunnen tegelijk `token.json` verversen.** De CLI neemt `run.lock` niet. De kans is klein en het gevolg is één mislukte mailactie, die als waarschuwing eindigt.
- **Een prefill die in een trust-dialoog belandt, gaat verloren.** Er wordt geen Enter gestuurd, dus er gebeurt verder niets. Blijkt in U5 dat `SessionStart` vóór de trust-dialoog vuurt, dan komt de prefill daar niet aan en meldt de strook dat HP `/janitor <nr>` zelf moet typen.
- **Een testrun die de echte `janitor` aanroept, sluit echte issues en gooit echte mail weg.** Elke proef in de gebouwde app draait met `MAESTRO_JANITOR` naar een stub (KTD6).
- **De repo is publiek.** Fixtures, tests en documentatie gebruiken verzonnen projectnamen, paden, onderwerpen en thread-id's.

---

## Implementation Units

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Janitor: `list --json` met ernst en pad | Janitor-repo: `src/janitor/cli.py`, `tests/integration/test_cli.py`, `docs/architecture.md` | - |
| U2 | Janitor: sluiten gooit de mail weg, `close --json` | Janitor-repo: `src/janitor/ingress/gmail_client.py`, `src/janitor/cli.py`, `tests/unit/test_gmail_client.py`, `tests/integration/test_cli.py`, `docs/architecture.md`; de skill `janitor` (statustabel en foldercontrole) | U1 |
| U3 | De issues in `MaestroCore`: model, lijst en de aanroepen | `Sources/MaestroCore/JanitorIssue.swift`, `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/Subprocess.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Tests/MaestroCoreTests/JanitorIssueTests.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift` | - |
| U4 | Van issue naar project en pane | `Sources/MaestroCore/IssueRouting.swift`, `Sources/MaestroCore/ProjectInfoStore.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift` | U3 |
| U5 | Prefill zodra een pane klaar is | `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift`, `docs/architecture.md` | - |
| U6 | De Janitor-tile en de pagina met de lijst | `Sources/Maestro/TilesBarView.swift`, `Sources/Maestro/JanitorPageView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift` | U3, U5 |
| U8 | Uitleg per issue, op de achtergrond, en de regels van twee lagen | `Sources/MaestroCore/JanitorSummary.swift`, `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Tests/MaestroCoreTests/JanitorSummaryTests.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Sources/Maestro/JanitorPageView.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/MainWindowController.swift`, `docs/architecture.md`, `docs/doel.md` | U6, U7 |
| U9 | De issue-pane naast Claude, en de vereenvoudigde keuze van de pane | `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/IssueRouting.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Sources/Maestro/IssuePaneView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/JanitorPageView.swift`, `docs/architecture.md`, `docs/doel.md` | U7, U8 |
| U7 | Een issue openen, en sluiten vanuit de strook | `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/ProjectStripView.swift`, `docs/architecture.md`, `docs/doel.md` | U2, U4, U6 |

U1 en U2 staan in een andere repo en lopen los van U3 tot en met U5; Maestro bouwt tegen de vorm onder Opbouw, met fixtures. U3 en U5 delen geen bestanden en kunnen parallel, elk in een eigen worktree (zie `docs/solutions/workflow-issues/`). U4 volgt op U3 omdat het type van een issue van U3 is. U5 en U6 schrijven allebei `AppDelegate.swift`, U6 en U7 allebei `MainWindowController.swift`, en U5 en U7 allebei `docs/architecture.md`; daarom staan ze achter elkaar. U7 heeft U2 nodig voor de proef met een echte close; bouwen kan eerder.

### U1. Janitor: `list --json` met ernst en pad

**Goal:** `janitor list --json` geeft de open issues in de vorm onder Opbouw.

**Requirements:** R85, R101.

**Dependencies:** geen.

**Files (Janitor-repo):** `src/janitor/cli.py`, `tests/integration/test_cli.py`, `docs/architecture.md`

**Approach:**

- `cmd_list` krijgt de vlag `--json`. De bestaande filters (`--project`, `--status`, `--search`) blijven werken.
- Het projectpad komt uit `_project_payload`, met de config één keer per aanroep geladen. Zonder config of zonder project in de config zijn `path` en `path_exists` leeg.
- Het onderwerp wordt op één regel gezet zoals `_print_chain` dat doet.
- Ernst en pad volgen KTD2, in één kleine functie die de body van een issue krijgt.
- Een lege lijst geeft `[]`, niet `(no issues)`.

**Patterns to follow:** `cmd_show --json` met `_issue_payload`; `_seed()` en de fixtures `home` en `repo` in `tests/integration/test_cli.py`.

**Execution note:** test-first. Bouw in een eigen worktree van de Janitor-repo (zie Risico's).

**Test scenarios:**

- Twee open issues en één gesloten: de uitkomst is geldige JSON met de twee open issues en alle velden uit Opbouw.
- Geen open issues: de uitkomst is `[]`.
- Een onderwerp met een regeleinde en inspringing komt op één regel terug.
- Een security-issue met `Ernst: high` boven het datablok en `| pad: /pad/naar/bestand` erin: `severity` is `high`, `finding_path` is dat pad.
- Een security-groepsissue zonder `| pad:` maar met twee regels `| lockfile:`: `finding_path` is het pad uit de eerste.
- Een security-issue zonder pad en zonder lockfile: `finding_path` is leeg, `severity` gevuld.
- `Ernst: critical` alleen binnen het onbetrouwbare datablok, `Ernst: low` erboven: `severity` is `low`.
- Een justlog-issue: `severity` en `finding_path` zijn leeg.
- Een issue van een project dat niet in de config staat: `path` is leeg en de aanroep slaagt.
- `--json` met `--status closed`: alleen de gesloten issues.
- Zonder `--json` is de uitvoer gelijk aan die van voor de wijziging.

**Verification:** `janitor list --json` op de echte issues geeft per security-issue een ernst, en de tabel van `janitor list` is onveranderd.

### U2. Janitor: sluiten gooit de mail weg, `close --json`

**Goal:** `janitor close` en `janitor status <nr> closed` gooien Janitors melding over het issue weg, en `close --json` meldt de uitkomst op stdout.

**Requirements:** R98, R99, R100; KTD1, KTD3, KTD4, KTD13.

**Dependencies:** U1 (zelfde bestanden).

**Files (Janitor-repo):** `src/janitor/ingress/gmail_client.py`, `src/janitor/cli.py`, `tests/unit/test_gmail_client.py`, `tests/integration/test_cli.py`, `docs/architecture.md`. Daarbuiten, in de skill `janitor` (`SKILL.md`): de tabel met statussen en de foldercontrole van stap 2.

**Approach:**

- `GmailService` krijgt twee methodes: staat een thread nog in de inbox, en gooi een thread weg. Ze komen in het Protocol, in `GoogleGmailService` en in `FakeGmailService`; de fake onthoudt welke threads zijn weggegooid.
- Eén helper in `cli.py` sluit een issue en doet daarna de mailactie volgens R98 en KTD4. `cmd_close` en de tak `closed` van `cmd_status` roepen hem aan.
- De thread is `owner_thread_id` bij bron `email`, anders `gmail_thread_id`.
- Een fout uit Gmail wordt gevangen: waarschuwing op stderr, een `system`-regel via `repo.append_message`, exit-code 0.
- `close --json` neemt één nummer en drukt het object uit Opbouw af, ook als het issue niet bestaat (`closed: false`, `error` gevuld, exit-code ongelijk 0). Een al gesloten issue geeft `closed: true` en probeert de mail alsnog.
- De tests krijgen de fake binnen via een fabriek in `cli` die te vervangen is; `main` houdt zijn signatuur.
- De skill: de statustabel noemt dat sluiten de mail weggooit, en stap 2 krijgt de twee extra gevallen uit KTD13. Voor het pad van de vondst leest de skill de regel `| pad:` of `| lockfile:` uit de body, die hij al helemaal leest.

**Patterns to follow:** `FakeGmailService` en `test_fake_satisfies_protocol`; `_accept_by_command` in `tick.py` voor een `system`-regel op een gesloten issue.

**Execution note:** test-first, met de fake; geen enkele test raakt Gmail. Zelfde worktree-regel als U1.

**Test scenarios:**

- Covers AE37. Justlog-issue met `gmail_thread_id`, thread in de inbox: na `close` is het issue gesloten en staat de thread bij de weggegooide threads van de fake.
- Thread niet meer in de inbox: gesloten, niets weggegooid, geen waarschuwing.
- Issue zonder thread: gesloten, de Gmail-fabriek wordt niet aangeroepen.
- Issue met bron `email`, een klantthread en een `owner_thread_id`: alleen de owner-thread gaat weg.
- Issue met bron `email` zonder `owner_thread_id`: niets gaat weg.
- Covers AE38. De fake gooit een fout bij weggooien: het issue is gesloten, exit-code 0, de waarschuwing staat op stderr en als `system`-regel in het issue.
- De fabriek zelf gooit een fout (ongeldig token): zelfde uitkomst als hierboven.
- `status <nr> closed` gooit de thread weg; `status <nr> open` en `awaiting-user` raken Gmail niet.
- `close` met twee nummers sluit beide en gooit beide threads weg.
- `close --json` geslaagd: `closed: true`, `mail: trashed`. Met een Gmail-fout: `closed: true`, `mail: failed`, `warning` gevuld.
- `close --json` op een onbekend nummer: `closed: false`, `error` gevuld, exit-code ongelijk 0, en de JSON staat op stdout.
- `close --json` op een al gesloten issue: `closed: true`.
- `GoogleGmailService` met een gemockte service: 'in de inbox' is waar als één bericht van de thread `INBOX` heeft, en weggooien roept `threads().trash` aan met het thread-id.

**Verification:** alle tests van de Janitor-repo slagen. Een echte proef op één issue dat HP toch wil sluiten: de melding verdwijnt uit de inbox en staat in de prullenbak. `/janitor <nr>` in een folder boven het projectpad, en voor een security-issue in het project van de vondst, loopt door zonder de vraag over de folder.

### U3. De issues in `MaestroCore`: model, lijst en de aanroepen

**Goal:** `MaestroCore` kan de lijst lezen, groeperen en een issue sluiten, getest zonder de echte CLI.

**Requirements:** R85, R86, R87, R88, R97, R99; KTD1, KTD5, KTD6.

**Dependencies:** geen.

**Files:** `Sources/MaestroCore/JanitorIssue.swift`, `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/Subprocess.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Tests/MaestroCoreTests/JanitorIssueTests.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift`

**Approach:**

- `JanitorIssue` is het issue uit Opbouw, `Codable` en `Sendable`. Onbekende velden worden genegeerd; een ontbrekend optioneel veld is leeg.
- De groepen en hun volgorde (R86) en de korte omschrijving (R87) zijn pure functies op dit type. De volgorde van ernst is critical, high, medium, low; een onbekende ernst komt onderaan.
- `JanitorClient` krijgt een `ProcessRunner` en het pad van de CLI. Hij leest de lijst en sluit een issue, en geeft de uitkomst van een close terug als waarde: gesloten of niet, de fout, de waarschuwing.
- Bij een mislukte close (`SubprocessError.failed`) leest de client het object uit de meegegeven stdout. Is dat geen JSON, dan is de fout een vaste regel met de exit-code.
- Het zoeken van een programma (KTD6) wordt één functie in `Subprocess.swift`; `SummaryWriter.claudePath` gebruikt hem.

**Patterns to follow:** `SummaryWriter.summarise` voor een aanroep met timeout; `RunStub` en `claudeJSON` in `Tests/MaestroCoreTests/SummaryWriterTests.swift`.

**Execution note:** test-first. De fixtures gebruiken verzonnen namen.

**Test scenarios:**

- Een lijst met een justlog-, een backup- en een security-issue decodeert naar drie issues met de juiste velden.
- `[]` geeft een lege lijst, geen fout.
- Een issue zonder `path` en zonder `severity` decodeert met lege waarden; een onbekend extra veld wordt genegeerd.
- Uitvoer die geen JSON is geeft een fout met een leesbare regel.
- Groepen: bron `security` komt in Security, `justlog`, `email` en een onbekende bron in Fouten.
- Volgorde in Security: high voor medium voor low, binnen dezelfde ernst het laatst bijgewerkte eerst, een onbekende ernst onderaan.
- Volgorde in Fouten: het laatst bijgewerkte eerst.
- Korte omschrijving: `[ERROR] voorbeeld: HttpError in client.py:get` wordt `HttpError in client.py:get`; `[security] high: Secret in bestand` wordt `Secret in bestand`; `[backup] medium: Database x heeft geen backup` wordt `Database x heeft geen backup`.
- Korte omschrijving zonder voorvoegsel, een leeg onderwerp, en een onderwerp dat alleen uit een voorvoegsel bestaat: onveranderd, leeg en leeg.
- De client roept voor de lijst `list --json` aan en voor een close `close --json <nr>`, met het gevonden pad en een timeout.
- Close geslaagd met `mail: failed`: de uitkomst is gesloten met de waarschuwing.
- Close met exit-code ongelijk 0 en JSON op stdout: de uitkomst is niet gesloten met de fout uit `error`.
- Close met exit-code ongelijk 0 en lege stdout: een vaste foutregel.
- De runner gooit een timeout: een fout, geen crash.
- Zoeken van het programma: de omgevingsvariabele wint, dan het vaste pad als het bestand bestaat, dan de laatste regel van de login-shell; `claude` wordt gevonden zoals voorheen.
- Het programma is nergens te vinden: een fout die zegt dat `janitor` ontbreekt.

**Verification:** `swift test` slaagt, zonder dat de echte `janitor` wordt aangeroepen.

### U4. Van issue naar project en pane

**Goal:** `MaestroCore` beslist bij welke folder en welk project een issue hoort, welke pane de prefill krijgt, en onthoudt het issue per project.

**Requirements:** R89, R90, R91, R92, R93, R95, R96; KTD5, KTD11, KTD12.

**Dependencies:** U3.

**Files:** `Sources/MaestroCore/IssueRouting.swift`, `Sources/MaestroCore/ProjectInfoStore.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift`

**Approach:**

- De folder van een issue (R89) is een functie van het issue en de projecten. Het pad van een vondst is meestal een bestand: ligt het binnen de folder van een project, dan is het dichtstbijzijnde project erboven het project van het issue, en speelt de folder verder geen rol. Anders is de folder het projectpad. Geen projectpad, of een pad dat niet bestaat, geeft een reden terug in plaats van een folder.
- Het project bij een folder (R90) vergelijkt padonderdelen van gestandaardiseerde paden, niet `hasPrefix`: `proj/x` ligt niet boven `proj/xy`. Het langste pad wint; inactive projecten doen mee.
- De keuze van de pane (R92, R93) is een functie van het aantal Claude-slots en of het gesprek van de bovenste pane een beurt van HP heeft. De uitkomst is één van: bovenste pane, splitsen, onderste pane.
- De prefilltekst (R91) is één functie.
- `ProjectInfoStore` krijgt per project een onthouden issue en een melding, in het geheugen, opgeruimd in `forget`. Laden van de lijst vergeet issues die er niet meer in staan (KTD12).

**Patterns to follow:** `closed` en `infos` in `ProjectInfoStore`; de `Fixture` in `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift`.

**Execution note:** test-first.

**Test scenarios:**

- Covers AE32. Folder van het issue gelijk aan de folder van een project: dat project.
- Covers AE33. Alleen een project op de folder erboven: dat project. Een project op de folder zelf en één erboven: het project op de folder zelf.
- Twee projecten boven de folder: het dichtstbijzijnde.
- Covers AE34. Geen project op of boven de folder: geen project, zodat er een nieuw komt.
- `proj/x` en een issue in `proj/xy`: geen match.
- Een pad met een afsluitende slash of met `..` matcht na standaardiseren.
- Een inactive project op de folder: dat project.
- Covers AE35. Security-issue met een pad van de vondst buiten elk project: de folder is het projectpad. Met een bestand als pad van de vondst, binnen een project: het project is dat project. Binnen twee geneste projecten: het binnenste.
- Security-issue zonder pad van de vondst: het projectpad.
- Issue zonder projectpad, en issue met `path_exists` onwaar: een reden, geen folder.
- Pane: één Claude-pane zonder beurt van HP geeft de bovenste pane.
- Pane: één Claude-pane met beurten geeft splitsen.
- Covers AE36. Pane: twee of drie panes geven de onderste pane, met en zonder beurten in de bovenste.
- Prefill: nummer `00364` geeft `/janitor 00364 ` met de spatie, zonder regeleinde.
- Store: een issue onthouden voor een project komt terug voor dat project en niet voor een ander; een tweede issue vervangt het eerste; `forget` ruimt het op.
- Store: laden van een lijst zonder het onthouden issue vergeet het; met het issue blijft het staan.
- Store: een melding zetten en wissen per project; een issue onthouden of vergeten voor een project wist de oude melding van dat project.

**Verification:** `swift test` slaagt.

### U5. Prefill zodra een pane klaar is

**Goal:** `SessionManager` kan tekst klaarzetten in een Claude-pane op het moment dat die pane invoer aanneemt, en weet per pane welk gesprek er loopt.

**Requirements:** R91, R94; KTD9, KTD10.

**Dependencies:** geen.

**Files:** `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/AppDelegate.swift`, `docs/architecture.md`

**Approach:**

- `SessionManager` houdt per `PaneID` bij of de `session`-regel gezien is, met het gesprek uit die regel, en ruimt dat op als de pane stopt.
- Nieuw: 'voer dit uit zodra deze pane klaar is'. Is de regel er al, dan meteen; anders bij de regel, één keer. Een pane die stopt voor de regel komt, laat het wachtende werk vallen.
- Nieuw: tekst in een pane zetten zonder Enter en de pane de focus geven, met dezelfde `send(txt:)` die `requestOpenLink` gebruikt.
- `remember(conversation:of:)` blijft het gesprek in het slot zetten zoals nu; het nieuwe bijhouden komt ernaast.
- De waarneming uit de proef hieronder komt in `docs/architecture.md`, bij de hooks.

**Patterns to follow:** `TerminalPaneView.requestOpenLink`; `AppDelegate.applyNewEvents`.

**Execution note:** geen unit-tests mogelijk in dit target. Stel eerst in een echte sessie vast, met `MAESTRO_SUPPORT` naar een testmap en zonder `./runlocal.sh` (zie `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`): vuurt `SessionStart` voor of na de trust-dialoog van een nieuwe folder, en komt tekst die direct na de regel wordt gestuurd in de prompt aan.

**Verification:**

- In een folder die Claude al vertrouwt staat de tekst in de prompt van een net gestarte Claude, zonder dat hij verstuurd is.
- In een folder die Claude nog niet kent gebeurt wat de proef uitwees, en `docs/architecture.md` beschrijft het.
- Na `/clear` in die pane wordt er niets opnieuw getypt.
- Een pane die stopt voor hij klaar is, laat geen wachtend werk achter dat bij een volgende pane terechtkomt.

### U6. De Janitor-tile en de pagina met de lijst

**Goal:** de tile staat links in de bar, een klik toont de lijst, en een issue is vanuit de lijst te sluiten.

**Requirements:** R82, R83, R84, R86, R88, R97, R99; KTD7, KTD8, KTD11.

**Dependencies:** U3, U5 (zelfde bestand `AppDelegate.swift`).

**Files:** `Sources/Maestro/TilesBarView.swift`, `Sources/Maestro/JanitorPageView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift`

**Approach:**

- De bar krijgt voor de `ForEach` een eigen Janitor-tile met vaste breedte en een lijn van 1 punt. De tile heeft dezelfde hoogte en naamregel als een projecttile en een selectierand als de pagina in beeld is.
- Het object uit KTD7 houdt bij: pagina in beeld, de issues, bezig met laden, en de foutregel of melding.
- `MainWindowController` krijgt de pagina als subview van `bar.bottomAnchor` tot de onderkant, en één functie om hem te tonen. Die doet het verlaten van het huidige project zoals `show`, zet de selectie op leeg en start het laden. `refresh()` houdt de pagina in beeld en de hint verborgen.
- `ProjectStore` krijgt een manier om de selectie leeg te maken zonder `last-shown` te wissen (KTD8).
- De Janitor-tile toont een SF Symbol en de naam 'Janitor', in de stijl van een projecttile zonder icoon.
- De pagina is SwiftUI: twee koppen met hun regels (R86), een regel 'Laden…', de lege toestand en de foutregel (R88). Beide koppen staan er altijd; een groep zonder issues toont er één grijze regel onder, en de lege toestand van R88 geldt als beide groepen leeg zijn.
- Een regel is over de hele breedte klikbaar en licht op onder de muis. De kolommen staan in de volgorde van R86, de ernst als tekst met een kleur per niveau, 'laatst bijgewerkt' als tijd voor vandaag en anders als datum.
- De sluitknop geeft zijn klik niet door aan de regel. Een regel waarvan het sluiten of openen loopt, toont dat en negeert verdere kliks. Een late uitkomst van een eerdere laadronde overschrijft een nieuwere niet.
- De sluitknop op een regel sluit via `JanitorClient` en laadt daarna de lijst opnieuw. Een fout of waarschuwing komt als rode regel boven de lijst (KTD11) en blijft staan tot de volgende actie.
- `AppDelegate` maakt de `JanitorClient` met de echte runner en geeft hem door.

**Patterns to follow:** `CommandKeyState` en `TileView` in `TilesBarView.swift`; `buildLayout(in:)` en `placeStrip()`; de rode regel `summaryFailed` in `ProjectStripView.swift`; `ProjectInfoStore.isCurrent`.

**Execution note:** de test van `ProjectStore` eerst. De rest is met de hand te controleren in de gebouwde app, met `MAESTRO_SUPPORT` naar een testmap en `MAESTRO_JANITOR` naar een stub die vaste JSON geeft en zijn aanroepen in een bestand schrijft.

**Test scenarios:**

- `ProjectStore`: de selectie leegmaken voor de Janitor-pagina laat het bestand `last-shown` staan met het laatst getoonde project.
- `ProjectStore`: het geselecteerde project verwijderen wist `last-shown` zoals nu.

**Verification:**

- De tile staat links met de lijn ernaast, ook met een lege stub-lijst, en wordt niet smaller als er veel projecten zijn.
- Klik op de tile: de lijst met twee koppen verschijnt, geen projecttile is geselecteerd, de strook is weg. Klik op een projecttile: het project staat er weer, met doorgelopen uitvoer.
- Cmd+1 gaat nog steeds naar de eerste projecttile.
- Een stub die een fout geeft toont één foutregel; een stub zonder issues toont dat er niets openstaat; zonder `janitor` meldt de pagina dat de CLI ontbreekt.
- Met alleen fouten in de stub-lijst staat onder de kop Security één grijze regel.
- Sluitknop op een regel: de stub krijgt `close --json <nr>` en het issue opent niet. Twee snelle kliks met een trage stub geven één aanroep. De lijst laadt opnieuw. Met een stub die `mail: failed` geeft staat de waarschuwing boven de lijst.
- Een project stoppen of hernoemen terwijl de pagina in beeld is, laat de pagina staan.
- Afsluiten op de pagina en opnieuw starten toont het laatst getoonde project.

### U7. Een issue openen, en sluiten vanuit de strook

**Goal:** een klik op een issue opent het project met de prefill in de juiste pane, en de strook heeft de sluitknop.

**Requirements:** R89, R90, R91, R92, R93, R94, R95, R96, R97; KTD10, KTD11, KTD12.

**Dependencies:** U2 (voor de proef met een echte close), U4, U6.

**Files:** `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/ProjectStripView.swift`, `docs/architecture.md`, `docs/doel.md`

**Approach:**

1. Een klik op een regel vraagt de folder en het project aan U4. Bij een reden in plaats van een folder komt die als melding op de pagina.
2. Zonder project maakt `store.add(path:name:)` er een met de Janitor-projectnaam, en zoekt `icons.search` het icoon, zoals `addProject()`.
3. `select(_:)` zet het project active, start het en toont het. Draait het daarna niet (de folder is weg en `SessionManager.start` meldde dat al), dan stopt de stroom.
4. De strook van het project gaat open en het issue wordt onthouden (R95).
5. Zodra de bovenste Claude-pane klaar is (U5), wordt per KTD10 bepaald of zijn gesprek een beurt van HP heeft, en kiest U4 de pane.
6. Splitsen gebruikt `sessions.addPane(below:)` onder de enige Claude-pane; de prefill wacht op de nieuwe pane.
7. De onderste pane hergebruiken wacht tot die pane invoer aanneemt.

De strook krijgt in de rij met de links de knop 'Issue <nr> sluiten' en ernaast de rode melding. De knop sluit via `JanitorClient` en is uitgeschakeld zolang dat loopt. Bij 'gesloten' vergeet Maestro het issue; een waarschuwing of fout komt in de melding. Een melding die niet in de rij past wordt afgekapt en staat volledig in de tooltip. `docs/architecture.md` krijgt een hoofdstuk Janitor en de nieuwe bestanden in de tabellen; `docs/doel.md` beschrijft de tile, de lijst en de sluitknop.

**Patterns to follow:** `addProject()` en `select(_:)` in `MainWindowController`; `splitPane(_:)`; de knoppen met `.buttonStyle(.borderless)` en `.focusable(false)` in `ProjectStripView.swift`.

**Execution note:** met de hand in de gebouwde app, met `MAESTRO_SUPPORT` naar een testmap en `MAESTRO_JANITOR` naar de stub van U6. Wat een agent zonder scherm kan nagaan: de processen onder de app, `projects.json`, het events-bestand en het aanroepbestand van de stub. De zichtbare prefill, de knop en de meldingen controleert HP.

**Verification:**

- AE32: een active project met een gesprek met berichten start, splitst, en de nieuwe pane heeft `/janitor <nr> ` met de focus. `projects.json` heeft twee Claude-slots.
- AE34: een issue van een onbekende folder geeft een nieuw project in de bar, running, met de prefill in de bovenste pane.
- AE33: een issue in een submap van een bestaand project opent dat project en maakt geen nieuw.
- Een inactive project wordt active en start.
- Een project dat al draait met een lege bovenste pane krijgt de prefill daar, zonder split.
- AE36: drie panes met berichten geeft de prefill in de onderste pane, en `projects.json` houdt drie Claude-slots.
- Een issue zonder bestaand projectpad geeft een melding op de pagina en opent niets.
- AE37: de knop in de strook roept de stub aan met `close --json <nr>` en verdwijnt; de pane blijft.
- AE38: met een stub die `mail: failed` geeft verdwijnt de knop en staat de waarschuwing in de strook.
- Een stub die `closed: false` geeft: de knop blijft en de fout staat ernaast.
- Een lange waarschuwing verschuift de strook en de terminals niet.
- Twee Claude-panes, beide zonder berichten: de prefill staat in de onderste en er komt geen pane bij.
- Een issue dat buiten Maestro gesloten is: na het openen van de Janitor-pagina is de knop in de strook weg.
- Eén proef met de echte `janitor` op een issue dat HP wil sluiten: de melding gaat naar de prullenbak.

### U8. Uitleg per issue, op de achtergrond, en de regels van twee lagen

**Goal:** elk issue in de lijst toont wat er aan de hand is en wat er van HP nodig is, zonder dat HP daarop wacht bij het openen van de pagina.

**Requirements:** R84, R86, R102, R103, R104, R105; KTD14, KTD15.

**Dependencies:** U6, U7.

**Files:** `Sources/MaestroCore/JanitorSummary.swift`, `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Tests/MaestroCoreTests/JanitorSummaryTests.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Sources/Maestro/JanitorPageView.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/MainWindowController.swift`, `docs/architecture.md`, `docs/doel.md`

**Approach:**

- `JanitorClient` krijgt het lezen van één issue (`show <nr> --json`): de body en het aantal keren.
- De afgeschermde `claude`-aanroep uit `SummaryWriter` wordt één functie die een instructie en invoer krijgt en de tekst teruggeeft; de projectsamenvatting en de uitleg per issue gebruiken hem allebei.
- `JanitorSummary` is de omschrijving, de actie en het 'laatst bijgewerkt' waarvoor ze gemaakt zijn. Pure functies: welke issues van een lijst een tekst nodig hebben, de invoer voor het model, het lezen van het antwoord, en het bestand lezen, schrijven en opschonen.
- `JanitorState` leest de lijst bij het starten en elke 15 minuten, en werkt daarna de wachtende issues af (KTD15). Elke nieuwe tekst verschijnt meteen in de pagina.
- De pagina toont per issue de regel van twee lagen uit R104, met de kopregel (nummer, project of ernst en pad, status, datum, sluitknop) erboven.

**Patterns to follow:** `SummaryWriter.summarise` en `ProjectSummary.read`/`write`; `RunStub` in de tests.

**Execution note:** test-first voor alles in `MaestroCore`. In de gebouwde app met de stub, die ook `show <nr> --json` beantwoordt.

**Test scenarios:**

- Een lijst met drie issues en teksten voor één ervan met hetzelfde 'laatst bijgewerkt': de andere twee hebben een tekst nodig.
- Een issue met een nieuwer 'laatst bijgewerkt' dan zijn tekst heeft een nieuwe nodig; de oude blijft zichtbaar tot de nieuwe er is.
- Opschonen: teksten van issues buiten de lijst verdwijnen uit het bestand.
- Het bestand ontbreekt of is onleesbaar: geen teksten, geen fout.
- Schrijven en teruglezen geeft dezelfde teksten.
- Antwoord van het model als JSON met beide velden: omschrijving en actie. Met een codeblok eromheen: ook goed. Zonder JSON, of met een lege omschrijving: mislukt.
- De invoer bevat het onderwerp, de bron, de status, het aantal keren en de body; een body langer dan de grens houdt zijn begin en zijn eind.
- De client roept `show <nr> --json` aan en leest body en aantal; een fout geeft geen issue.
- De aanroep van `claude` voor de uitleg heeft dezelfde afschermende vlaggen als die van de projectsamenvatting, en de projectsamenvatting werkt als voorheen.

**Verification:**

- Na het starten met de stub staat `janitor-summaries.json` in de testmap, zonder dat de pagina geopend is, en de stub kreeg `list --json` en per issue `show <nr> --json`.
- De pagina toont per issue de twee teksten; een issue zonder tekst toont zijn korte omschrijving.
- Een tweede start maakt geen nieuwe teksten voor ongewijzigde issues.
- Een gesloten issue verdwijnt bij de volgende ronde uit het bestand.

### U9. De issue-pane naast Claude, en de vereenvoudigde keuze van de pane

**Goal:** HP leest het issue zelf naast Claude, zoals het in de mail staat, en een klik op een issue zet altijd de prefill klaar.

**Requirements:** R92, R93, R106, R107, R108, R109; KTD16.

**Dependencies:** U7, U8.

**Files:** `Sources/MaestroCore/JanitorClient.swift`, `Sources/MaestroCore/IssueRouting.swift`, `Tests/MaestroCoreTests/JanitorClientTests.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Sources/Maestro/IssuePaneView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/JanitorPageView.swift`, `docs/architecture.md`, `docs/doel.md`

**Approach:**

- `JanitorClient` krijgt het lezen van één issue als HTML (`show <nr> --html`): het document, of niets bij een fout of lege uitvoer.
- `IssuePane.choose` volgt R92 en R93: één slot geeft de bovenste pane zonder beurt van HP en anders splitsen; twee of meer slots geven de onderste pane. Alleen het gesprek van de bovenste pane wordt gelezen.
- `IssuePaneView` is een `NSView` met een kopbalk ('Issue <nr>', projectnaam, sluitknop met tooltip 'Sluit issue') en daaronder een `WKWebView` zonder JavaScript, geladen met `loadHTMLString` zonder basis-URL. De navigation delegate laat alleen het document zelf toe; een klik op een link met `http`, `https` of `mailto` gaat naar `NSWorkspace.shared.open`, elke andere navigatie wordt geweigerd (R108).
- `MainWindowController` houdt per project de issue-pane bij, in het geheugen. `openIssue` zet hem voordat het project getoond wordt, zodat de panes één keer geplaatst worden, en haalt de HTML op de achtergrond op via `JanitorState`. `placePanes` zet hem als middelste arranged subview van de buitenste split en zet daarna de tweede scheiding volgens R109; de scheiding van de shell-kolom blijft de eerste. De kolommen en hun shares blijven ongemoeid.
- De sluitknop, een geslaagde close vanuit de strook, stoppen en verwijderen van het project halen de issue-pane weg (R107).

**Patterns to follow:** `show` in `JanitorClient` en `JanitorStub` in de tests; `PaneContainerView` voor een view met eigen knop en frames; `closeIssue(of:)` in `MainWindowController`.

**Execution note:** test-first voor `MaestroCore`. In de gebouwde app met `MAESTRO_SUPPORT` naar een testmap en `MAESTRO_JANITOR` naar de stub, die ook `show <nr> --html` beantwoordt.

**Test scenarios:**

- De client roept `show <nr> --html` aan met een timeout van 15 seconden en geeft het document terug.
- Een fout, een timeout, lege uitvoer en uitvoer van alleen witruimte geven geen document.
- Pane: één Claude-pane zonder beurt van HP geeft de bovenste pane; met beurten geeft splitsen.
- Pane: twee en drie panes geven de onderste pane, met en zonder beurten in de bovenste.

**Verification:**

- Covers AE39. Een issue in een project met één ongebruikte Claude: shell, issue-pane en Claude naast elkaar, de prefill en de focus in Claude, en de stub kreeg `show <nr> --html`.
- Een issue in een project met één gebruikte Claude: de issue-pane in het midden en rechts twee Claude-panes, de prefill in de onderste.
- Covers AE36. Een issue in een project met twee Claude-panes: de onderste krijgt de prefill en er komt geen pane bij.
- De sluitknop van de issue-pane geeft de twee kolommen terug; de knop in de strook blijft.
- Een tweede issue in hetzelfde project vervangt de inhoud van de issue-pane.
- Sluiten via de strook en stoppen van het project halen de issue-pane weg.
- Een issue dat de stub niet kent toont 'Het issue kon niet geladen worden'.
- In een venster van 900 punten breed zijn de drie kolommen bruikbaar.
- De `<script>`-tekst uit de mail staat als tekst in beeld en wordt niet uitgevoerd.

---

## Verification Contract

- Janitor-repo: `uv run pytest` slaagt. Geen test raakt Gmail of de echte `issues/`.
- `swift build` slaagt zonder waarschuwingen in eigen code.
- `swift test` slaagt, zonder netwerk en zonder een echte aanroep van `janitor` of `claude`. Alle nieuwe logica in `MaestroCore` heeft tests.
- `scripts/build-app.sh` bouwt `build/Maestro.app`. De Verification-lijsten van U5, U6, U7 en U9 zijn doorlopen in die app, met `MAESTRO_SUPPORT` naar een testmap en `MAESTRO_JANITOR` naar een stub. Ze dekken AE32 tot en met AE39.
- De proef uit U5 is gedaan en de uitkomst staat in `docs/architecture.md`.
- Eén echte close, door HP gekozen, bewijst R98 van begin tot eind.

## Definition of Done

- Elke requirement R82 tot en met R109 is terug te vinden in een geslaagde test of een afgevinkt verificatiepunt.
- `janitor list` zonder `--json` en `janitor close` zonder `--json` gedragen zich voor bestaande aanroepers als voorheen, op het weggooien van de mail na.
- `docs/architecture.md` en `docs/doel.md` beschrijven de tile, de lijst, de prefill en het sluiten. De architectuur van Janitor en de skill `janitor` noemen `list --json`, `close --json` en het weggooien van de mail. De skill accepteert de folders die Maestro onder R89 en R90 opent.
- Fixtures en documentatie bevatten geen echte klantnamen, mailadressen of thread-id's.
- Na de testruns zijn de testmap, de gespreksmappen van de testprojecten en hun trust-regels opgeruimd.
- Er is niets gepusht, in geen van beide repo's.

## Uitgesteld

- Gesloten issues tonen, zoeken of filteren. Trigger: HP zoekt vanuit Maestro naar een oud issue.
- Een badge of melding bij nieuwe issues. Trigger: HP mist een nieuw issue omdat hij de mail niet zag.
- Mail weggooien bij de mailcommando's en de deploy-close van Janitor. Trigger: HP gooit na een deploy-close geregeld zelf Janitors melding weg.
- Ernst en pad als eigen velden vanuit het security-project. Trigger: de parser uit KTD2 mist een vondst omdat de tekst van het security-project veranderde.
- Een sneltoets voor de Janitor-tile. Trigger: HP opent de pagina meerdere keren per dag met de muis.
