---
title: Projectmenu op de telefoon - Plan
type: feat
date: 2026-12-08
topic: telefoon-projectmenu
execution: code
---

# Projectmenu op de telefoon - Plan

## Doel

De knop "Project stoppen" onder aan een pane kost op de iPhone te veel ruimte. Hij verdwijnt. Rechts naast de projecttitel komt een hamburgerknop met een menu met dezelfde acties als het contextmenu van een tegel op de Mac: **Stoppen**, **Afsluiten**, **Naar inactief** en **Hernoemen**.

## Gedrag

- De hamburgerknop staat in de vastgepinde balk, rechts op de hoogte van de titel. Een tik opent een menu eronder, een tik op de knop of naast het menu sluit het.
- **Stoppen**, **Afsluiten** en **Naar inactief** vragen eerst om bevestiging (`confirm`), zoals "Project stoppen" nu. Lukt de actie, dan gaat de telefoon naar de startpagina.
- **Hernoemen** vraagt de nieuwe naam met `prompt`, met de huidige naam ingevuld. Een lege naam of Annuleren doet niets. Na het hernoemen blijft de telefoon op de pane, en de titel toont bij de volgende poll de nieuwe naam.
- Mislukt een actie, dan toont de telefoon de fouttekst met `alert`, zoals Stoppen nu doet.

## API

| Route | Body | Doet op de Mac |
|---|---|---|
| `POST /api/stop` | `PhoneProjectRequest` | bestaat al: `MainWindowController.stop` |
| `POST /api/close` | `PhoneProjectRequest` | `MainWindowController.clearAndStop`: `/clear` naar elke Claude-pane, dan stoppen |
| `POST /api/deactivate` | `PhoneProjectRequest` | `MainWindowController.deactivate` |
| `POST /api/rename` | `PhoneRenameRequest` (`project`, `name`) | `ProjectStore.rename`, daarna ververst het Mac-venster |

Elke nieuwe route geeft 409 `.closing` als het project net wordt afgesloten, en 404 voor een onbekend project, zoals `stop`. `rename` geeft 422 bij een naam die na trimmen leeg is. Afsluiten op een project dat niet draait doet niets en geeft 200, zoals `stop`.

`MainWindowController.refresh` is privé. Hernoemen vanaf de telefoon krijgt een methode `rename(_:to:)` op de controller, naast de bestaande `rename(_:)` met dialoog, zodat de bridge niet aan de store en het venster tegelijk hoeft te zitten.

## Units

| Unit | Bestanden | Test |
|---|---|---|
| U1 Body voor hernoemen | `Sources/MaestroCore/PhoneAPI.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift` | round-trip van `PhoneRenameRequest` |
| U2 Routes en acties | `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/MainWindowController.swift` | met de hand in een testrun (`MAESTRO_SUPPORT`, `MAESTRO_PORT`): elke route met `curl`, daarna `projects.json` lezen |
| U3 Menu in de webapp | `Support/Web/app.js`, `Support/Web/app.css`, `Tests/Web/test_phone_scroll.py` | Playwright: geen stopknop meer, het menu heeft de vier opties, elke optie stuurt de juiste POST |

Uitvoering: U1 eerst (U2 heeft het type nodig). U3 kan naast U1 en U2. Alles in één worktree, op volgorde, door één sessie.

## Buiten scope

- Verwijderen, website wijzigen en andere opties van het Mac-menu. Trigger: HP vraagt erom.
- Een eigen dialoog in plaats van `confirm` en `prompt`. Trigger: de native dialogen werken niet goed in de PWA op het beginscherm.
