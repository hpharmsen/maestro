---
title: Bestandsbrowser op telefoon en iPad - Requirements
type: feat
date: 2026-12-13
topic: bestandsbrowser
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: prompt
input_text: |
  Ik zou het handig vinden als ik bestanden (vooral text, markdown en pdf) ook op mijn telefoon/ipad kan bekijken. Ik denk aan een filebrowser knopje die de projectfolder opent waar ik doorheen kan bladerenen dan een bestand kan openen om te bekijken of mogelijk zelfs te editen.
---

# Bestandsbrowser op telefoon en iPad - Requirements

## Goal Capsule

**Doel:** HP leest en verbetert de bestanden van een project vanaf zijn iPhone of iPad, zonder achter de Mac te zitten. Vooral plannen, brainstorms en andere Markdown die Claude net geschreven heeft.

**Middel:** Het projectscherm van de telefoon-webapp krijgt een tab 'Bestanden' met een browser door de projectfolder. Tekst en Markdown zijn te bekijken en te bewerken, PDF en afbeeldingen te bekijken. Bestandspaden in de Claude-chat openen het bestand.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

In het projectscherm staat na de pane-tabs (Claude 1, Shell 1 ...) een tab 'Bestanden'. Die toont de projectfolder: mappen eerst, dan bestanden, alfabetisch, zonder wat git negeert en zonder verborgen bestanden. Een tik op een map gaat erin, een broodkruimelpad gaat terug. Een tik op een bestand opent het: Markdown opgemaakt, andere tekst als platte tekst, PDF en afbeeldingen als weergave. Tekst en Markdown hebben een knop Bewerken die een tekstveld met Opslaan geeft. Is het bestand intussen gewijzigd, dan vraagt Opslaan of HP wil overschrijven of herladen. Op de iPad staan lijst en bestand naast elkaar.

### Problem Frame

Claude schrijft plannen, requirements en notities als bestanden in het project. Op de telefoon ziet HP alleen de chat: hij leest hooguit wat Claude erover zegt, niet het bestand zelf. Een kleine correctie (een zin in een plan, een typo in een README) kan nu alleen via een opdracht aan Claude of achter de Mac.

### Key Decisions

- **Alleen telefoon en iPad, niet de Mac.** (session-settled: user-approved.) Op de Mac zijn Finder en een editor er al. Dit is een bewuste uitzondering op de regel dat Maestro-wijzigingen in beide versies komen. Governs R170.
- **Bekijken plus tekst bewerken, geen bestandsbeheer.** (session-settled: user-approved, gekozen boven alleen bekijken en boven ook aanmaken/hernoemen/verwijderen.) Governs R178-R182, scope boundaries.
- **Toon wat git niet negeert.** (session-settled: user-approved, gekozen boven alles behalve .git en boven een schakelaar.) Overzichtelijk en houdt `.env` en andere geheimen van het scherm. Governs R172, R173.
- **Afbeeldingen tonen, binaire bestanden niet.** (session-settled: user-approved.) Governs R176, R177.
- **Ingang is een extra tab na de panes.** (session-settled: user-approved, gekozen boven een knop in de projectkop of op de startpagina.) Governs R170.
- **Bij een conflict vraagt Opslaan: overschrijven of herladen.** (session-settled: user-approved, gekozen boven weigeren en boven stil overschrijven.) Governs R181.
- **Paden in de chat zijn links.** (session-settled: user-approved.) Governs R184.
- **iPad: lijst en bestand naast elkaar.** (session-settled: user-approved, gekozen boven de telefoonindeling.) Governs R185.

### Requirements

**Ingang en navigatie**

- R170. Het projectscherm van de web-app heeft na de pane-tabs een tab 'Bestanden'. De Mac-app krijgt geen bestandsbrowser.
- R171. De tab opent op de hoofdmap van het project. Mappen staan eerst, dan bestanden, elk alfabetisch (hoofdletterongevoelig). Een tik op een map opent die map; een broodkruimelpad bovenaan gaat terug naar elke bovenliggende map.
- R172. In een git-repo staat niet in de lijst wat git negeert, en ook `.git` zelf niet.
- R173. Verborgen bestanden en mappen (naam begint met `.`) staan nooit in de lijst, ook niet in een project zonder git.
- R174. De browser komt nooit buiten de projectfolder, ook niet via `..` of een symlink die naar buiten wijst. Een genegeerd of verborgen bestand is ook niet op te vragen als iemand het pad zelf intypt.

**Bekijken**

- R175. Een Markdown-bestand (`.md`, `.markdown`) opent opgemaakt, met dezelfde opmaak als Claude's teksten in de chat.
- R176. Een ander tekstbestand (code, `.txt`, `.json`, `.yaml`, configuratie ...) opent als platte tekst in een vast-brede letter, met behoud van regels.
- R177. Een PDF opent als leesbare weergave waarin HP door alle pagina's kan scrollen. PNG, JPG, GIF, WebP en SVG openen als afbeelding.
- R178. Een bestand dat geen tekst, PDF of afbeelding is, staat in de lijst maar is grijs en opent niet.
- R179. Een bestand dat te groot is om prettig te tonen, opent niet en zegt dat het te groot is. De grens kiest het plan.

**Bewerken**

- R180. Een tekst- of Markdown-bestand heeft een knop Bewerken. Die toont de ruwe tekst in een tekstveld met Opslaan en Annuleren. Opslaan schrijft het bestand weg en toont daarna weer de weergave.
- R181. Is het bestand gewijzigd sinds HP het opende, dan schrijft Opslaan niets weg maar vraagt: overschrijven of herladen. Overschrijven schrijft HP's tekst weg. Herladen haalt de nieuwe versie op en gooit HP's wijzigingen weg.
- R182. Annuleren of weggaan met niet-opgeslagen wijzigingen vraagt eerst of HP die wil weggooien.
- R183. Een opgeslagen bestand houdt zijn regeleindes en eindigt met een regeleinde als het origineel dat deed, zodat `git diff` alleen HP's wijziging toont.

**Chat**

- R184. Een pad in een Claude-bericht dat naar een bestaand, zichtbaar bestand in het project wijst, is een link. Een tik opent dat bestand in de tab Bestanden. Een pad dat niet bestaat blijft gewone tekst.

**iPad**

- R185. Op een breed scherm (iPad) staan de lijst links en het geopende bestand rechts naast elkaar. Op een smal scherm (iPhone) is het lijst, tik, bestand schermvullend, terug.

### Acceptance Examples

- AE1 (R184, R175). Claude schrijft "Plan staat in docs/plans/2026-12-13-bestandsbrowser-plan.md". HP tikt op het pad en leest het plan opgemaakt.
- AE2 (R180, R183). HP opent `README.md`, tikt Bewerken, verbetert een typo en slaat op. Op de Mac toont `git diff` precies die ene regel.
- AE3 (R181). HP bewerkt een plan op de telefoon. Intussen past Claude hetzelfde bestand aan. HP tikt Opslaan en krijgt de vraag overschrijven of herladen; hij kiest herladen en ziet Claude's versie.
- AE4 (R172, R173, R174). In de lijst staan geen `.git`, `.venv`, `node_modules` of `.env`. Een verzoek om `../` of om `.env` geeft geen inhoud.
- AE5 (R177). HP opent een PDF van twaalf pagina's en scrollt naar de laatste.
- AE6 (R185). Op de iPad in liggende stand staat de mappenlijst links; een tik op een bestand toont het rechts, de lijst blijft staan.

### Scope Boundaries

- Geen bestandsbrowser in de Mac-app.
- Geen bestanden aanmaken, hernoemen, verplaatsen of verwijderen; geen mappen aanmaken.
- Geen uploaden via de browser; de + in de Claude-chat blijft de manier om een bestand naar de Mac te sturen.
- Geen schakelaar om genegeerde of verborgen bestanden toch te tonen.
- Geen syntax highlighting, zoeken in bestanden of zoeken op bestandsnaam.
- PDF's en afbeeldingen zijn niet te bewerken of te annoteren.

### Assumptions

- Een project is via de web-app alleen te openen door erop te tikken, wat het start als het niet draait. De tab Bestanden hoeft dus niets bijzonders te doen voor een project dat niet draait.
- De bestaande beveiliging (alleen via Tailscale met HP's login, `PhoneRequestGuard`) geldt ook voor de nieuwe routes. Lezen en schrijven van projectbestanden is daarmee niet ruimer dan wat HP's eigen processen al kunnen, maar R174 houdt de toegang binnen de projectfolder.
- Bestandsinhoud komt uit repo's en van Claude, dus de web-app zet die net als de chat in met `textContent` en de eigen Markdown-renderer, nooit als HTML. Een SVG mag geen script uitvoeren in de context van de app.
- Voor het plan uit te zoeken:
  - De gatekeeper staat nu hooguit 64 KB body toe; opslaan van een groter tekstbestand vraagt een eigen grens voor de schrijfroute.
  - Hoe "wat git negeert" bepaald wordt (bijvoorbeeld `git ls-files` of `git check-ignore`) en hoe snel dat is in een grote repo.
  - Hoe iOS Safari een PDF van meerdere pagina's in een home screen app toont binnen de huidige Content-Security-Policy; een `<iframe>` of `<embed>` toont op iOS soms alleen de eerste pagina.
  - Hoe "gewijzigd sinds openen" wordt vastgesteld (wijzigingstijd plus grootte, of een hash van de inhoud).
  - Welke paden in chattekst als bestandspad herkend worden (relatief aan de projectfolder, absoluut binnen de projectfolder, met of zonder `:regelnummer`).
