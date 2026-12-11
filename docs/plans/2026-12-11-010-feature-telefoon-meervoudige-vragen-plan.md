---
title: Meervoudige vragen beantwoorden vanaf de telefoon - Plan
type: feat
date: 2026-12-11
topic: telefoon-meervoudige-vragen
execution: code
---

# Meervoudige vragen beantwoorden vanaf de telefoon - Plan

## Doel

Stelt Claude een AskUserQuestion met twee of meer vragen tegelijk, dan staat er op de Mac een dialoog met tabbladen. De telefoon toont nu alleen "Beantwoord op de Mac", en zo'n vraag houdt het werk vast tot HP achter de Mac zit. Dat komt vaak voor in plan- en reviewflows. HP moet ze ook vanaf de iPhone of iPad kunnen beantwoorden: vraag voor vraag een rij knoppen, en aan het eind een knop om de antwoorden te versturen.

## Gedrag

- R163. Staat er een dialoog met meerdere vragen open, en is de vraag in beeld er een met één antwoord, dan toont de telefoon die vraag met zijn opties als knoppen, zoals een losse AskUserQuestion nu.
- R164. Boven de vraag staat waar HP is: "Vraag 1 van 2 · Bevindingen", met de koppen uit de tabbalk.
- R165. Een tik kiest de optie met zijn cijfer. Claude Code gaat dan naar de volgende vraag; de telefoon ververst de pane en toont die.
- R166. Na de laatste vraag staat het overzicht in beeld ("Review your answers"). De telefoon toont per vraag de kop en het gekozen antwoord, en twee knoppen: **Versturen** (optie 1, `Submit answers`) en **Annuleren** (optie 2, `Cancel`).
- R167. Een vraag met meerdere antwoorden (vinkjes) in zo'n dialoog blijft "Beantwoord op de Mac". De vragen die al beantwoord zijn blijven dan staan; HP maakt de dialoog op de Mac af.
- R168. Het tekstveld werkt in een tabblad zoals bij een losse vraag ("Antwoord als tekst"), mits U1 bevestigt dat Enter in het vrije veld van een tabblad naar de volgende vraag gaat. Zo niet, dan neemt een tabblad geen tekst en heet het veld daar niet zo. Op het overzicht neemt de pane geen tekst en geen commando's.
- R169. Elke stap heeft zijn eigen vingerafdruk (vraag plus labels). Is het scherm veranderd tussen tonen en tikken, dan gebeurt er niets en ververst de telefoon de pane (R154 geldt per stap).

Een tik op een tabblad of op het overzicht geeft geen hook-event: de pane blijft wachtend, en er gaat geen nieuwe pushmelding uit. Pas **Versturen** geeft een `busy`-regel.

## Aanpak

Alles zit in `ChoiceScreen`, de enige plek die de schermlayout kent.

- `askUserQuestion` geeft nu `.answerOnMac` zodra de kopregel `Submit` bevat. Dat wordt: lees de tabbalk (`←  ☐ Kop  ☒ Kop  ✔ Submit  →`), tel de tabs zonder `Submit`, bepaal welke tab actief is (zie U1), en parse de vraag eronder op dezelfde manier als een losse vraag. Vinkjes (`[ ]`, `[✔]`) blijven `.answerOnMac`.
- `read` herkent het overzicht als keuze in plaats van `.answerOnMac`: de vraag is de samenvatting van de regels met `●` en `→`, de labels zijn `Submit answers` en `Cancel`, gekozen met hun cijfer.
- `PhoneChoice` krijgt een optioneel veld `step` (`"Vraag 1 van 2 · Bevindingen"`), dat de telefoon boven de vraag zet. Bij een losse vraag ontbreekt het.
- `Reading.choice` krijgt `freeTextKey: String?`. Het overzicht heeft geen vrij veld: `nil`, en `decide` geeft dan `.refuse` voor tekst en `.conflict` voor een commando, zoals nu.
- `app.js`: `choiceButtons` toont `step` als die er is. Geen andere wijziging; na een tik ververst de telefoon de pane al.

## Units

| Unit | Bestanden | Test |
|---|---|---|
| U1 Schermen vastleggen | `docs/architecture.md` ('Choices on screen') | met de hand in de gebouwde app met een testmap: een AskUserQuestion met twee en met drie vragen met één antwoord. Leg vast: hoe de actieve tab eruitziet in de tabbalk, dat een cijfer in een niet-laatste tab kiest en doorgaat, wat het vrije veld plus Enter in een tabblad doet, de volledige schermregels van het overzicht inclusief voettekst, en dat `1` op het overzicht één `busy`-regel geeft |
| U2 Parser | `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/PhoneAPI.swift`, `Sources/Maestro/PhoneBridge.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift` | met de schermen uit U1 als fixture: tab 1 van 2 is een keuze met `step` "Vraag 1 van 2 · Groenten"; tab 2 geeft "Vraag 2 van 2"; het overzicht is een keuze met labels `Submit answers` en `Cancel` en zonder vrij veld; tekst op het overzicht is `.refuse`; een tab met vinkjes blijft `.answerOnMac`; een losse vraag heeft geen `step` en dezelfde vingerafdruk als nu |
| U3 Webapp | `Support/Web/app.js`, `Tests/Web/test_phone_answer_on_mac.py` of een nieuw `test_phone_steps.py` | Playwright: een keuze met `step` toont die tekst boven de vraag; een keuze zonder `step` toont hem niet |

Uitvoering: U1 eerst, want de parser hangt af van de vastgelegde schermen. Daarna U2 en U3 naast elkaar.

## Documentatie

`docs/architecture.md`: de vastgelegde schermen uit U1 bij 'Choices on screen', en de zin dat meerdere vragen 'Beantwoord op de Mac' geven wordt: alleen vinkjes geven dat nog.

## Buiten scope

- Vragen met meerdere antwoorden (vinkjes) op de telefoon. Trigger: HP loopt er vanaf de iPad op vast.
- Terug naar een eerdere vraag om een antwoord te wijzigen. HP kan op het overzicht **Annuleren** kiezen en Claude vragen het opnieuw te stellen. Trigger: HP vraagt erom.
- Een pushmelding per stap. Trigger: HP mist dat de dialoog nog openstaat.
