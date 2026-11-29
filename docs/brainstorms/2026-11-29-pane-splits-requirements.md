---
title: Gesplitste panes - Requirements
type: feat
date: 2026-11-29
topic: pane-splits
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: prompt
input_text: |
  Ik wil een manier om binnen een Maestro project meerdere shells en/of het Claude code sessies te draaien. Ik denk aan het vertikaal splitten van de windows hiervoor zodat beide 1/2 van de hoogte innemen, mogelijk zelfs 3x 1/3 als er nog een bij komt. Is dat iets voor /plan of meer voor /ideate?
---

# Gesplitste panes - Requirements

## Goal Capsule

**Doel:** HP draait binnen één project naast elkaar meerdere shells en meerdere Claude-sessies, zonder Maestro te verlaten, en vindt die indeling terug na een herstart.

**Middel:** de shellkolom en de Claudekolom zijn elk op te splitsen in maximaal drie panes boven elkaar.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

De linkerkolom (shells) en de rechterkolom (Claude) zijn elk los van elkaar te splitsen, tot drie panes boven elkaar. Een split in de linkerkolom geeft altijd een shell, rechts altijd een Claude-sessie. Toevoegen gaat met een sneltoets, een menu-item of een knopje in de pane; sluiten ook, of door de sessie in die pane te beëindigen. Elke kolom houdt minimaal één pane. De scheidingen zijn versleepbaar. Het aantal panes, hun hoogtes en het gesprek van elke Claude-pane komen terug als het project opnieuw start.

### Problem Frame

Een project heeft nu precies één shell en één Claude. Een tweede shell voor `./runlocal.sh` of een logtail kan niet, net zo min als een tweede Claude die iets onderzoekt of reviewt terwijl de eerste bouwt. HP mist beide even vaak. Bij de opzet van versie 1 is dit als eerste uitbreiding vastgelegd (R28).

### Key Decisions

- **Beide kolommen zijn los te splitsen.** (session-settled: user-directed, HP mist een extra shell en een extra Claude even vaak.) Governs R47.
- **Links blijft shells, rechts blijft Claude.** Toevoegen vraagt dus niet om een keuze, en het donkere en lichte kleurschema blijven per kolom kloppen. (session-settled: user-approved, gekozen boven 'vrij per split'.) Governs R48.
- **Toevoegen en sluiten via sneltoets, menu en knopje in de pane; sluiten ook door de sessie te beëindigen.** (session-settled: user-directed, gekozen boven alleen sneltoets en menu.) Governs R51, R52, R53.
- **Elke kolom houdt minimaal één pane, met het huidige gedrag.** (session-settled: user-approved, gekozen boven een kolom die mag verdwijnen.) Governs R54.
- **Maximaal drie per kolom, versleepbaar.** (session-settled: user-approved, gekozen boven 'altijd gelijk' en 'onbeperkt'.) Governs R49, R50.
- **De indeling komt terug na stoppen en herstarten.** (session-settled: user-directed, gekozen boven 'altijd één shell en één Claude'.) Governs R59.
- **Elke Claude-pane heeft zijn eigen gesprek, ook na een herstart.** Twee panes die allebei het laatste gesprek hervatten zouden in hetzelfde gesprek schrijven. (session-settled: user-approved, gekozen boven 'alleen de bovenste hervat'.) Governs R60, R61.
- **Wisselen met Cmd+Option+pijltjes, focus zichtbaar met een accentrand.** (session-settled: user-approved, gekozen boven Cmd+[ en Cmd+] en alleen klikken.) Governs R55, R56.
- **De focus springt naar de wachtende Claude.** (session-settled: user-approved, gekozen boven 'alleen de tile'.) Governs R57, R58.
- **De samenvatting leest alle gesprekken van het project, niet alleen het laatste.** (session-settled: user-directed, gekozen boven 'laatst actieve gesprek'.) Governs R62.

### Requirements

De nummering loopt door op `docs/brainstorms/2026-11-23-tile-iconen-requirements.md`.

**Indeling**

- R47. De shellkolom en de Claudekolom zijn elk los van elkaar verticaal te splitsen in panes boven elkaar.
- R48. Een nieuwe pane in de shellkolom is altijd een zsh-shell, een nieuwe pane in de Claudekolom altijd een Claude-sessie. Beide starten in de projectfolder, met dezelfde vlaggen, kleuren en lettertypes als de bestaande pane in die kolom.
- R49. Een kolom heeft minimaal één en maximaal drie panes. Een nieuwe pane verdeelt de kolom in gelijke delen (1/2 of 1/3).
- R50. De scheidingen tussen panes in een kolom zijn versleepbaar, net als de lijn tussen de kolommen. Elke pane houdt een minimale hoogte.

**Toevoegen en sluiten**

- R51. Cmd+D voegt een pane toe in de kolom met focus, direct onder de pane met focus. De nieuwe pane krijgt de focus. Het menu heeft een item met dezelfde werking. Zit de kolom al op drie, dan gebeurt er niets.
- R52. Cmd+W sluit de pane met focus. Het menu heeft een item met dezelfde werking. Elke pane die gesloten kan worden heeft daarnaast een klein knopje om te sluiten, en elke kolom onder de drie heeft een knopje om een pane toe te voegen.
- R53. Een extra pane sluit ook vanzelf als zijn sessie eindigt: `exit` in een shell of het afsluiten van Claude. Na het sluiten verdelen de overgebleven panes de ruimte en gaat de focus naar de pane erboven, of eronder als er geen pane boven zat.
- R54. De laatste pane van een kolom is niet te sluiten: hij heeft geen sluitknopje en Cmd+W doet er niets. Daar blijft het huidige gedrag: een shell die eindigt krijgt een nieuwe shell, en een gestopte Claude laat een regel achter waarna Enter hem opnieuw start (R30).

**Focus en aandacht**

- R55. Cmd+Option+pijltjes verplaatsen de focus naar de pane erboven, eronder, links of rechts. Links en rechts gaan naar de pane in de andere kolom die het dichtst bij dezelfde hoogte zit.
- R56. De pane met focus heeft een subtiele accentrand; de andere panes zijn iets gedimd.
- R57. De tile toont 'wacht op HP' zodra één Claude-pane van het project wacht, zoals nu (R12). Klikken op die tile of 'Spring naar wachtend project' zet de focus op de wachtende Claude-pane. Wachten er meerdere, dan gaat de focus naar de pane die het langst wacht.
- R58. Een wachtende Claude-pane zonder focus heeft een gekleurde rand, zodat HP ziet welke Claude op hem wacht.

**Onthouden en gesprekken**

- R59. Maestro onthoudt per project hoeveel panes elke kolom heeft en hoe hoog ze zijn. Start het project opnieuw, ook na een herstart van Maestro, dan komt die indeling terug met verse shells in de projectfolder.
- R60. Een nieuwe Claude-pane uit een split begint met een leeg gesprek.
- R61. Maestro onthoudt per Claude-pane welk gesprek daar liep. Bij een herstart hervat elke Claude-pane zijn eigen gesprek. Zonder onthouden gesprek, bijvoorbeeld bij de eerste start van een project met deze versie, hervat de bovenste Claude-pane het laatste gesprek van de folder zoals nu (R7). Een gesloten pane wordt vergeten, samen met zijn gesprek.
- R62. De samenvatting in de projectstrook neemt de laatste beurten mee van het gesprek van elke Claude-pane van het project, in plaats van alleen het laatste gesprek.

**Wat hiermee verandert aan eerdere requirements**

- R3: een kolom kan nu uit meerdere panes bestaan. De verdeling links 1/3, rechts 2/3 blijft.
- R7: geldt nu alleen voor de bovenste Claude-pane zonder onthouden gesprek. R60 en R61 gelden voor de rest.
- R30: geldt nu alleen voor de laatste Claude-pane in de kolom. Een extra Claude-pane sluit (R53).

### Acceptance Examples

- AE20. **Covers R51, R53.** HP heeft focus in de shell en drukt Cmd+D. Onder de shell verschijnt een tweede shell op halve hoogte, met focus. HP start daar `./runlocal.sh`. Later typt HP `exit` in die shell: de pane verdwijnt en de eerste shell neemt de hele hoogte weer in.
- AE21. **Covers R59, R61.** HP heeft twee Claude-panes met elk een eigen gesprek en stopt het project. De volgende dag start HP het project opnieuw. Rechts staan weer twee Claude-panes op de hoogtes van gisteren, elk met het gesprek dat er gisteren liep.
- AE22. **Covers R57, R58.** HP werkt in project A. In project B rondt de onderste van twee Claudes zijn beurt af. Tile B toont 'wacht op HP'. HP drukt 'Spring naar wachtend project': project B staat voor, met de focus in de onderste Claude-pane.
- AE23. **Covers R54.** De Claudekolom heeft één pane. HP drukt Cmd+W met focus in die pane: er gebeurt niets. HP typt `/exit`: de pane meldt dat Claude gestopt is, en Enter start hem opnieuw.

### Assumptions

- Een extra Claude-pane die eindigt sluit altijd, ook als Claude direct bij het starten met een fout stopt. De foutmelding is dan niet te lezen. Blijkt dat in de praktijk vervelend, dan blijft zo'n pane met een regel staan zoals de laatste pane (R54).
- Een herstarte shell begint in de projectfolder; de map waar HP in stond wordt niet onthouden.

### Scope Boundaries

- Geen shells in de Claudekolom of Claude in de shellkolom.
- Geen horizontaal splitsen binnen een kolom, geen derde kolom.
- Geen Claude-pane in een eigen git-worktree; alle Claude-panes werken in de projectfolder. Trigger om dit te heroverwegen: twee Claudes zitten elkaar in dezelfde bestanden in de weg.
- Een kolom verbergen of één pane maximaliseren valt buiten deze versie.
