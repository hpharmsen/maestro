# Meer knoppen

1. Rechtsonder elk icoon moet een git indicator komen in de vorm van een stip
    - gele stip: gecommit, niet gepushd
    - oranje stip: ongecommit werk
    - geen stip: alles gecommit en gepushed
    - Dit geldt ook voor gesloten projecten

2. Onder de Claude code vensters komt een toolbar met hierin knoppen die shortcuts zijn naar slash-commando's in Claude. In eerste instantie zijn dit: /clear /hp:build /handoff /pickup.
    - Klikken op een knop zet het commando (met newline) in het actieve Claude venster
    - Shift-klikken laat de newline weg
    - Rechts in de balk staat een knopje om de commando's te editen. Editen is gewoon een multiline tekstveld waarin de commando's staan. Een per regel.
    - Als er een = teken in een regel staat, betekent dat een split tussen titel van de knop en het commando. Bijvoorbeeld: commit en publish=/commit en draai daarna publish.sh