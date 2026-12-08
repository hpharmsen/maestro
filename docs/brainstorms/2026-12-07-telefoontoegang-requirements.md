---
title: Maestro op de telefoon via Tailscale - Requirements
type: feat
date: 2026-12-07
topic: telefoontoegang
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: prompt
input_text: |
  Maestro draait hier op mijn mac. Maar wat ik eigenlijk zou willen is dat ik er via mijn telefoon ook bij kan (als mijn mac aan staat). Kan dat met een web-app via Tailscale?
---

# Maestro op de telefoon via Tailscale - Requirements

## Goal Capsule

**Doel:** HP bedient zijn draaiende Claude-sessies en shells vanaf zijn iPhone zolang de Mac aan staat, en krijgt een melding als een Claude op hem wacht.

**Middel:** Maestro serveert zelf een telefoonvriendelijke web-app, alleen bereikbaar via HP's Tailscale-netwerk. De web-app werkt op dezelfde panes als het Mac-venster: wat HP op de telefoon doet, staat ook op de Mac.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

Maestro start bij het opstarten een kleine webserver die alleen op het Tailscale-adres luistert, met HTTPS via `tailscale serve`. De startpagina toont eerst de wachtende panes, dan de projecten met een draaiende Claude, dan de overige actieve projecten, en onderaan als tekst de inactieve. Een project opent met zijn panes als tabs. Een Claude-pane toont het gesprek als chat met een invoerveld, de commandoknoppen en knoppen voor keuzevragen. Een shell-pane toont zijn schermtekst met een commandoregel eronder. De Janitor-lijst staat er ook. Wacht een Claude, dan komt er een pushmelding. Zolang Maestro draait, gaat de Mac niet in systeemslaap.

### Problem Frame

Maestro draait alleen op de Mac. Een Claude die halverwege een taak op een antwoord wacht, blijft wachten tot HP achter zijn bureau zit. De terminals leven als PTY's binnen het Maestro-proces, dus een losse terminal-server (ttyd, ssh + tmux) kan niet bij die sessies; de toegang moet uit Maestro zelf komen.

### Key Decisions

- **Maestro serveert de web-app zelf.** De panes zijn SwiftTerm-PTY's in het Maestro-proces. Governs R130.
- **Tailscale is de beveiliging.** (session-settled: user-approved, gekozen boven een extra pincode.) Geen eigen inlog. Governs R130, R131.
- **Chatweergave voor Claude, geen gespiegelde terminal.** (session-settled: user-approved.) Een PTY heeft één breedte, die van de Mac-kolom; gespiegeld is dat op een telefoon onleesbaar. Governs R140-R145.
- **Shell als schermtekst plus commandoregel.** (session-settled: user-approved, gekozen boven een gespiegelde terminal.) Interactieve programma's (vim, less) zijn op de telefoon niet te bedienen. Governs R146, R147.
- **Altijd aan.** (session-settled: user-approved, gekozen boven een schakelaar in het menu.) Server en wakker houden lopen mee zolang Maestro draait. Governs R130, R160.
- **Pushmeldingen op de iPhone.** (session-settled: user-approved.) Dat vraagt HTTPS en dat de web-app als app op het beginscherm staat. Governs R150-R152.

### Requirements

**Server en toegang**

- R130. Zolang Maestro draait, serveert het een web-app die alleen via HP's Tailscale-netwerk bereikbaar is, via HTTPS op het `*.ts.net`-adres van de Mac.
- R131. De server is niet bereikbaar via het lokale netwerk of internet buiten Tailscale.
- R132. De web-app is als app aan het beginscherm van de iPhone toe te voegen (naam Maestro, Maestro-icoon).
- R133. Wat HP op de telefoon doet, gebeurt in dezelfde panes als op de Mac. Beide blijven live en zien elkaars invoer.

**Startpagina**

- R134. Bovenaan staan de panes die op HP wachten, met project en pane, langst wachtend eerst.
- R135. Daaronder de projecten met een draaiende Claude, dan de overige actieve projecten, elk met icoon, naam, wacht- of bezig-markering en git-stip zoals de tile.
- R136. Onderaan staan de inactieve projecten als tekstregels, zonder icoon.
- R137. Een tik op een niet-draaiend project start het, zoals een klik op de tile op de Mac.
- R138. De pagina werkt zichzelf bij zonder verversen.

**Project en panes**

- R139. Een project toont zijn panes als tabs (Claude 1, Claude 2, Shell 1 ...), in de volgorde van de layout. Een draaiend project is te stoppen.
- R140. Een Claude-pane toont de laatste beurten van zijn gesprek als chat: HP's berichten en Claude's antwoorden, als leesbare tekst.
- R141. Een invoerveld stuurt tekst naar die pane en verstuurt hem, zoals typen plus Enter op de Mac.
- R142. De commandoknoppen uit `commands.txt` staan onder de chat. Een tik verstuurt het commando in die pane.
- R143. Stelt Claude een vraag met keuzes (AskUserQuestion), dan staan de opties als knoppen in beeld; een tik kiest die optie in de pane.
- R144. Vraagt Claude om goedkeuring van een plan of een andere keuze in een dialoog, dan staan die keuzes ook als knoppen.
- R145. Een pane die geen invoer neemt (nog geen session line, trust-dialoog open) toont dat en accepteert geen invoer.
- R146. Een shell-pane toont de huidige schermtekst als platte tekst, bijgewerkt terwijl de shell draait.
- R147. Een commandoregel onder de shell stuurt de getypte tekst met Enter naar de shell.

**Meldingen**

- R150. Gaat een Claude-pane van bezig naar wachten, dan krijgt de iPhone een pushmelding met de projectnaam.
- R151. Een tik op de melding opent dat project op die pane.
- R152. De melding bevat geen inhoud van het gesprek, alleen project en dat er gewacht wordt.

**Janitor**

- R155. De web-app toont de openstaande Janitor-issues in dezelfde twee groepen en met dezelfde uitleg als de Janitor-pagina.
- R156. Een tik op een issue opent het project zoals op de Mac, met `/janitor <nr> ` klaar in de Claude-pane, en toont die pane op de telefoon.

**Mac wakker houden**

- R160. Zolang Maestro draait, voorkomt het systeemslaap. Het scherm mag uit.

### Acceptance Examples

- AE1 (R134, R150, R141). Claude in project A stopt met een vraag. De iPhone geeft een melding; HP tikt erop, leest het antwoord, typt een reactie en verstuurt. Op de Mac staat die reactie in dezelfde pane en Claude gaat verder.
- AE2 (R143). Claude stelt een AskUserQuestion met drie opties. Op de telefoon staan drie knoppen; HP tikt de tweede en Claude gaat verder met die keuze.
- AE3 (R147). HP typt `git status` in de commandoregel van Shell 1 en ziet de uitvoer in de schermtekst.
- AE4 (R137). HP tikt op een actief project dat niet draait. Het start, op de Mac en op de telefoon.
- AE5 (R131). Vanaf een ander apparaat op hetzelfde wifi, zonder Tailscale, is de web-app niet bereikbaar.

### Scope Boundaries

- Geen gespiegelde terminal, geen interactieve programma's in de shell.
- Panes splitsen en sluiten, de projectstrook en de samenvatting zitten niet in de web-app.
- Geen extra inlog bovenop Tailscale.
- Geen toegang als de Mac uit staat of Maestro niet draait.

### Assumptions

- In de tailnet staan MagicDNS en HTTPS-certificaten aan, zodat `tailscale serve` een geldig certificaat geeft. Zonder HTTPS werken pushmeldingen en de beginscherm-app op iOS niet.
- Pushmeldingen lopen via Apple's pushdienst en dus buiten Tailscale om; daarom bevatten ze geen gespreksinhoud (R152).
- De chat leest het gesprek uit de `.jsonl` van de pane, zoals `TranscriptReader` al doet. Hoe de opties van een AskUserQuestion of een plan-dialoog betrouwbaar uit gesprek of scherm te halen zijn, en hoe een tik die optie kiest (pijltjestoetsen of tekst), moet bij het plannen worden uitgezocht.
- Altijd wakker houden betekent dat de Mac niet meer vanzelf slaapt zolang Maestro open staat. HP koos daarvoor.
- Claude Code heeft zelf "Remote Control" voor sessies vanaf de telefoon. Of dat met Maestro's panes samengaat is niet onderzocht; de web-app hangt er niet van af.
