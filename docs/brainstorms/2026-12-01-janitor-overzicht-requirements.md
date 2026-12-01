---
title: Janitor-overzicht in Maestro - Requirements
type: feat
date: 2026-12-01
topic: janitor-overzicht
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: file
input_path: docs/janitor_idea.md
---

# Janitor-overzicht in Maestro - Requirements

## Goal Capsule

**Doel:** HP ziet in Maestro welke Janitor-issues openstaan, begint met één klik aan een issue in het juiste project, en sluit een issue zonder dat de mail erover in zijn inbox blijft hangen.

**Middel:** een vaste Janitor-tile links in de tiles bar met een lijst van open issues; doorklikken opent het project met `/janitor <nr>` klaar in Claude; sluiten loopt via `janitor close`, dat ook de mailthread weggooit.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

Helemaal links in de tiles bar staat een vaste Janitor-tile, gescheiden van de projecttiles door een subtiele verticale lijn. Een klik toont in plaats van de strook en de kolommen een lijst met de open en awaiting-user issues, in twee groepen: fouten uit justlog en vondsten van het security-project, die laatste met hun ernst. Een klik op een issue opent het project waar het bij hoort, maakt dat project zo nodig aan, en zet `/janitor <nr> ` klaar in een Claude-pane zonder te versturen. Sluiten kan vanuit de lijst en vanuit de projectstrook van dat project. Sluiten is `janitor close`; Janitor zelf gooit daarbij de Gmail-thread van het issue weg als die nog in de inbox staat.

### Problem Frame

Janitor meldt issues per mail. Om er een op te pakken zoekt HP het nummer op, gaat naar het project, start Claude en typt `/janitor <nr>`. Het overzicht staat in de terminal (`janitor list`), niet in Maestro, en na het sluiten blijft de mail in de inbox staan tot HP die zelf weggooit.

### Key Decisions

- **Vaste tile helemaal links, met een verticale scheidingslijn.** (session-settled: user-directed, gekozen boven een apart venster en een sheet.) Governs R63, R64.
- **De lijst laadt bij openen; geen badge, geen verversing op de achtergrond, geen attention.** (session-settled: user-approved, gekozen boven badge met periodieke verversing.) Governs R65.
- **Alleen open en awaiting-user.** (session-settled: user-approved, gekozen boven 'ook recent gesloten'.) Governs R66.
- **Twee groepen: Fouten en Security.** (session-settled: user-approved, gekozen boven één tabel.) Governs R67.
- **Een security-issue opent het project van het pad uit de vondst.** Valt dat pad niet in een bekend project, dan het Janitor-project `security`. (session-settled: user-approved, gekozen boven 'altijd de security-folder'.) Governs R70.
- **`/janitor <nr> ` staat klaar, niet verstuurd.** De skill verwacht een verzoek achter het nummer. (session-settled: user-approved.) Governs R72.
- **Een pane met een gesprek met berichten krijgt geen prefill; dan komt er een split.** (session-settled: user-approved, gekozen boven 'altijd splitsen'.) Governs R73, R74.
- **Een project dat nog niet in Maestro staat, of inactive is, wordt active en start meteen.** (session-settled: user-approved, gekozen boven eerst vragen.) Governs R71.
- **Sluiten in de projecttab via een knop in de projectstrook.** (session-settled: user-approved, gekozen boven een knop op de pane en sluiten via de skill.) Governs R77.
- **De mail weggooien hoort in Janitor, niet in Maestro.** Janitor heeft het Gmail-token en de `gmail_thread_id` al; zo werkt het ook buiten Maestro. (session-settled: user-approved, gekozen boven een eigen Gmail-koppeling in Maestro.) Governs R79, R80.
- **De thread gaat naar de prullenbak, niet naar het archief.** (session-settled: user-approved.) Governs R79.

### Requirements

De nummering loopt door op `docs/brainstorms/2026-11-29-pane-splits-requirements.md`.

**De Janitor-tile**

- R63. Helemaal links in de tiles bar staat altijd een Janitor-tile, ook als er geen issues openstaan. Rechts ervan scheidt een subtiele verticale lijn hem van de projecttiles. De tile wordt niet smaller of breder met de projecttiles mee en heeft geen contextmenu.
- R64. Een klik op de Janitor-tile toont de issuelijst op de plek van de projectstrook en de kolommen. De Janitor-tile is dan de geselecteerde tile. Een klik op een projecttile toont dat project weer zoals voorheen; de terminals van alle projecten blijven intussen doorlopen.
- R65. De lijst wordt gelezen op het moment dat de Janitor-tile geselecteerd wordt, en opnieuw na elke sluitactie. Er is geen verversing op de achtergrond, geen badge en geen needs-attention voor de Janitor-tile.

**De lijst**

- R66. De lijst toont de issues met status `open` en `awaiting-user`, van alle projecten.
- R67. De lijst heeft twee groepen. 'Fouten' bevat de issues met bron `justlog` en elke andere bron behalve `security`, met per regel: nummer, project, korte omschrijving, status, laatst bijgewerkt en een sluitknop. 'Security' bevat de issues met bron `security`, met per regel: nummer, ernst, pad of onderwerp van de vondst, korte omschrijving, status, laatst bijgewerkt en een sluitknop. Binnen 'Security' staat de hoogste ernst bovenaan, daarbinnen het laatst bijgewerkte; binnen 'Fouten' het laatst bijgewerkte bovenaan.
- R68. De korte omschrijving is het onderwerp van het issue zonder het voorvoegsel (`[ERROR] <project>:`, `[security] <ernst>:`, `[backup] <ernst>:`) en zonder regeleinden, afgekapt op de breedte van de kolom.
- R69. Lukt het lezen niet (de `janitor` CLI ontbreekt of geeft een fout), dan toont de lijst die fout in één regel en blijft de rest van Maestro werken. Zonder open issues toont de lijst dat er niets openstaat.

**Doorklikken naar een issue**

- R70. Een klik op een issueregel bepaalt de folder van het issue. Bij een justlog-issue is dat `project_config.path` uit Janitor. Bij een security-issue is dat het pad uit de vondst als dat binnen de folder van een Maestro-project ligt; anders `project_config.path` van het Janitor-project `security`.
- R71. Bij die folder hoort het Maestro-project waarvan de folder gelijk is aan de folder van het issue, of anders het project waarvan de folder er het dichtst boven ligt. Is er zo'n project niet, dan maakt Maestro er een aan met als naam de Janitor-projectnaam en als folder de folder van het issue, zoals de + dat zou doen (kleur, icoon zoeken). Een nieuw of inactive project wordt active; het project start (running) en wordt getoond.
- R72. In de gekozen Claude-pane (R73, R74) staat daarna `/janitor <nr> ` in de prompt, met het nummer zoals Janitor het toont en een spatie erachter, niet verstuurd. Die pane krijgt de focus.
- R73. De gekozen pane is de bovenste Claude-pane als het project net gestart is of als het gesprek van die pane nog geen echt bericht van HP heeft. Een net gestarte Claude die zijn laatste gesprek hervat (`--continue`) telt als een pane met berichten als dat gesprek berichten heeft.
- R74. Heeft de bovenste Claude-pane wel een gesprek met berichten, dan splitst Maestro de Claude-kolom zoals Cmd+D dat doet, onder de onderste Claude-pane, en komt de prefill in de nieuwe pane. Is de kolom vol, dan krijgt de onderste Claude-pane de prefill als zijn gesprek nog geen echt bericht heeft; anders meldt Maestro dat de Claude-kolom vol is en zet het niets klaar.
- R75. De prefill komt pas in de prompt als Claude klaar is om invoer te ontvangen, zodat de tekst niet verloren gaat tijdens het opstarten of in een trust-dialoog.
- R76. Maestro onthoudt per project, alleen in het geheugen, welk issue er het laatst vanuit de lijst in geopend is. Dat koppelt de sluitknop in de strook (R77) aan het issue.

**Sluiten**

- R77. De projectstrook van een project met een onthouden issue (R76) toont een knop 'Issue <nr> sluiten', zolang dat issue niet gesloten is. Na sluiten verdwijnt de knop; de pane en het gesprek blijven staan.
- R78. Sluiten vanuit de lijst of de strook roept `janitor close <nr>` aan, zonder bevestigingsdialoog. In de lijst verdwijnt de regel daarna. Mislukt het sluiten, dan blijft het issue staan en toont Maestro de fout van de CLI.
- R79. *(Janitor)* `janitor close` gooit de Gmail-thread met de `gmail_thread_id` van het issue in de prullenbak, als een bericht van die thread nog het label INBOX heeft. Zonder `gmail_thread_id`, of als de thread niet meer in de inbox staat, gebeurt er niets met de mail.
- R80. *(Janitor)* Een mislukte Gmail-actie (netwerk, verlopen token, thread weg) houdt het sluiten niet tegen: het issue is gesloten, en de CLI meldt de mislukte mailactie als waarschuwing en schrijft die als `system`-regel in het issue. Maestro toont die waarschuwing.
- R81. *(Janitor)* Hetzelfde weggooien gebeurt bij `janitor status <nr> closed`, de weg die de `/janitor`-skill gebruikt, zodat een issue op geen enkele manier gesloten wordt met de mail nog in de inbox.

**Data uit Janitor**

- R82. *(Janitor)* `janitor list --json` geeft per issue in de lijst van R66: id, project, bron, status, onderwerp, laatst bijgewerkt, `project_config.path`, en voor bron `security` de ernst en het pad van de vondst. Maestro leest de issues alleen via de CLI, nooit rechtstreeks uit `issues/` of de SQLite-index.

### Acceptance Examples

- AE1. Janitor-tile, issue 00364 (voorbeeld, `/Users/hp/proj/klanten/voorbeeld`). Maestro heeft project Voorbeeld op precies die folder, active, niet running. Klik op 00364: Voorbeeld start, de bovenste Claude hervat zijn laatste gesprek, dat heeft berichten, dus de Claude-kolom splitst en de nieuwe pane toont `/janitor 00364 ` in de prompt met de focus.
- AE1b. Een issue met folder `/Users/hp/proj/x/sub`, terwijl Maestro alleen project x op `/Users/hp/proj/x` kent: het issue opent in x. Komt er later een project op `/Users/hp/proj/x/sub` bij, dan wint dat.
- AE2. Issue 00363 (nieuwsbrief). Maestro kent geen project op die folder of erboven. Klik: project nieuwsbrief komt in de bar, active en running, en de bovenste Claude-pane heeft `/janitor 00363 ` klaarstaan, want er is nog geen gesprek.
- AE3. Security-issue 00330, pad `/Users/hp/.zsh_history`. Dat valt in geen Maestro-project, dus Maestro opent (of maakt) het project `security` op `~/.local/share/security-inbox`.
- AE4. Project draait al met drie Claude-panes, alle drie met berichten. Klik op een issue van dat project: Maestro toont het project en meldt 'Claude-kolom vol'; er staat niets klaar.
- AE5. In de strook van Voorbeeld staat 'Issue 00364 sluiten'. Klik: `janitor close 00364`, de thread `18c0ffee00000001` gaat naar de prullenbak, de knop verdwijnt. Openen van de Janitor-tile toont 00364 niet meer.
- AE6. Sluiten terwijl Gmail onbereikbaar is: het issue is gesloten, Maestro toont 'mail niet weggegooid: <reden>', en de mail staat nog in de inbox.

### Assumptions

- De `janitor` CLI staat op `/usr/local/bin/janitor`, of op het `PATH` van een login-shell; Maestro zoekt hem op dezelfde manier als `claude`.
- Janitors Gmail-token heeft een scope waarmee threads naar de prullenbak kunnen. Is dat niet zo, dan moet het token één keer opnieuw toestemming krijgen.
- Een issue in de lijst heeft een `project_config`; een project dat niet in Janitors `config.toml` staat, of waarvan het pad niet bestaat, kan niet geopend worden. De regel blijft dan zichtbaar en een klik meldt waarom het niet lukt.
- De ernst en het pad van een security-vondst staan nu alleen in onderwerp en body van het issue. R82 vraagt Janitor die als velden te leveren, zodat Maestro geen markdown parseert.

### Scope Boundaries

- Geen gesloten issues, geen zoeken of filteren in de lijst. Trigger: HP zoekt vanuit Maestro naar een oud issue.
- Geen statuswijzigingen anders dan sluiten (geen heropenen, geen `fix` of `rerun` vanuit Maestro).
- Geen eigen detailweergave van een issue in Maestro; het detail is de projecttab met Claude en `/janitor`.
- Geen badge of melding bij nieuwe issues. Trigger: HP mist een nieuw issue omdat hij de mail niet zag.
- Het onthouden issue per project (R76) overleeft geen herstart van Maestro.
