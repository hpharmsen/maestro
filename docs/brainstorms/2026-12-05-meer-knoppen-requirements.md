---
title: Git-stip op de tiles en commandobalk onder Claude - Requirements
type: feat
date: 2026-12-05
topic: meer-knoppen
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: file
input_path: docs/meer-knoppen.md
---

# Git-stip op de tiles en commandobalk onder Claude - Requirements

## Goal Capsule

**Doel:** HP ziet in de tiles bar welke projecten nog werk hebben dat niet gecommit of niet gepusht is, en start zijn vaste slash-commando's in Claude met één klik.

**Middel:** een stip rechtsonder het icoon van elke tile die de git-stand toont, en een balk onder de Claude-kolom met knoppen die een commando naar de actieve Claude-pane sturen. De knoppen staan in één lijst die HP zelf bewerkt.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

Elke projecttile krijgt rechtsonder het icoon een stip: oranje bij ongecommit werk, geel bij commits die niet gepusht zijn, geen stip als alles op de remote staat. Dat geldt ook voor projecten die niet draaien. Onder de Claude-kolom komt een balk met knoppen voor slash-commando's. Een klik verstuurt het commando in de actieve Claude-pane, een shift-klik zet het alleen klaar op de prompt. Rechts in de balk staat een knop die een tekstveld opent met de commando's, één per regel, waarin `titel=commando` een knop een eigen titel geeft.

### Problem Frame

De git-stand staat nu alleen in de projectstrook, en dus alleen van het gekozen project. Werk dat in een ander project is blijven liggen, valt pas op als HP die tile aanklikt. De vaste commando's van de hp-workflow typt HP elke keer opnieuw.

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

### Acceptance Examples

- AE1 (R111). Een project met twee gewijzigde bestanden en drie ongepushte commits toont een oranje stip. Na een commit wordt hij geel, na een push verdwijnt hij.
- AE2 (R110, R113). HP commit in project A, kiest project B en werkt daar verder. De tile van A toont een gele stip, ook nadat A gestopt is.
- AE3 (R111). Een project met een repository zonder remote en zonder gewijzigde bestanden toont een gele stip.
- AE4 (R116). HP klikt op `/clear` terwijl de focus in de tweede Claude-pane staat. Die pane begint een leeg gesprek; de andere Claude-panes merken er niets van.
- AE5 (R117). HP shift-klikt op `/hp:build`. Op de prompt staat `/hp:build`, niet verstuurd, en de cursor staat erachter.
- AE6 (R118). HP typt in de shell en klikt op `/hp:pickup`. Het commando gaat naar de Claude-pane waarin hij het laatst werkte.
- AE7 (R121). De regel `commit en publish=/commit en draai daarna publish.sh` geeft een knop met de titel 'commit en publish' die `/commit en draai daarna publish.sh` verstuurt.
- AE8 (R120). HP voegt in project A een regel toe en slaat op. De nieuwe knop staat ook in project B, en na een herstart van Maestro nog steeds.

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
