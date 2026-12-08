# Taak 02: web-app (U7)

**Doel:** de statische web-app in `Support/Web/`: startpagina in vier lagen, project met pane-tabs, chat, keuzeknoppen, shell en Janitor, plus manifest en iconen.

**Acceptatie:** `scripts/build-app.sh` zet `Support/Web/` in `build/Maestro.app/Contents/Resources/Web/`; `grep -n innerHTML Support/Web/*.js` geeft niets; na taak 01 de verificatie uit plan U7 in een testrun (browser op de Mac via `http://127.0.0.1:$MAESTRO_PORT`), inclusief een projectnaam `<img src=x onerror=alert(1)>` die als tekst verschijnt.

**Raakt:** `Support/Web/index.html`, `Support/Web/app.js`, `Support/Web/app.css`, `Support/Web/manifest.webmanifest`, `Support/Web/icon-180.png`, `Support/Web/icon-512.png`, `scripts/build-app.sh`, `scripts/make-icon.swift`

**Hangt af van:** geen voor de code (het API-model staat in `Sources/MaestroCore/PhoneAPI.swift`); de verificatie wacht op 01

**Aanpak:** volg plan U7 met KTD3 en KTD13. Geen `sw.js` en geen pushknop: die horen bij taak 03. Gebruik de veldnamen van de `Codable`-typen in `PhoneAPI.swift`. Keuzeknoppen sturen `index` en `fingerprint`; een 409 ververst de pane.

**Rapporteer terug:** gewijzigde files, hoe geverifieerd, wat alleen op de iPhone te zien is.
