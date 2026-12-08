# Taak 01: server-en-brug (U6)

**Doel:** FlyingFox-server op `127.0.0.1:7766` (of `MAESTRO_PORT`) in Maestro, met `PhoneBridge` op de main actor die de API uit het plan beantwoordt en de acties uitvoert.

**Acceptatie:** `swift build` zonder concurrency-waarschuwingen in de nieuwe files; `swift test --skip aTimeoutThrowsWithinASecond` groen; elk `curl`-scenario uit plan-sectie U6 gedraaid tegen een testrun met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR` en `MAESTRO_PORT`, met de uitkomst in het rapport.

**Raakt:** `Package.swift`, `Package.resolved`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/MaestroCore/TranscriptReader.swift` en `Sources/MaestroCore/PhoneAPI.swift` (alleen het samenvoegen van de chattypen, met tests in `Tests/MaestroCoreTests/`)

**Hangt af van:** geen

**Aanpak:** volg plan U6 met KTD1, 2, 4, 5, 7, 9, 12, 13, 14, 15. Afwijkingen uit `context.md`: kiezen met cijfer, tekst bij keuze via `freeText`, chattypen samenvoegen, ISO 8601-datums. FlyingFox `exact: "0.27.1"` alleen voor het `Maestro`-target (product `FlyingFox`; het trekt de eigen module `FlyingSocks` mee, verder niets). Statische webbestanden: serveer de vaste lijst uit KTD13 uit `Contents/Resources/Web`; die map bestaat pas na taak 02, dus een 404 tot dan is goed.

**Rapporteer terug:** gewijzigde files, de curl-uitkomsten per scenario, wat niet te bewijzen was.
