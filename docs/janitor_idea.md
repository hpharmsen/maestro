# Janitor overzichtspagina in Maestro

Ik zit er over te denken om in Maestro een aparte pagina te maken voor Janitor issues. De pagina geeft een overzicht van openstaande issues met nummer, project, korte omschrijving en status. Mogelijk onderscheid tussen issues die uit errors komen via justlog en issues die uit het security project komen want die laatste hebben bijvoorbeeld ook een 'ernst'.

Vanuit daar moet ik kunnen doorklikken naar de issue, en die start dan meteen een claude code sessie in de juiste folder zodat ik ermee aan de slag kan. Als het project een Maestro project is, moet het detailscherm wellicht gewoon de tab in Maestro zijn met "/janitor <issuenummer>" prefilled in Claude code. Als dat project al open was met een (niet lege) Claude sessie dan een split maken naar een tweede CLaude code venster met /janitor in het onderste venster.
Als het nog geen Maestro project was, maak er dan een aan.

Vanuit het detailscherm en het hoofdscherm moet je een issue kunnen sluiten. Sluiten checkt of er nog een mailtje over deze issue in mijn inbox staat. Zo ja: dat mailtje weggooien.