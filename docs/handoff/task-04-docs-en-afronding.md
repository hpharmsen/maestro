# Taak 04: docs-en-afronding (U9)

**Doel:** `docs/architecture.md` en `docs/doel.md` beschrijven de telefoontoegang, daarna de rest van `/hp:build`.

**Acceptatie:** `docs/architecture.md` heeft een paragraaf "Phone access" volgens plan U9 (server, poortwachter, API, opvragen, main actor, KTD4/7/15, push, de drie bestanden in "Files on disk", de nieuwe files in de tabellen van beide targets, de vertrouwensgrens, HP's eenmalige stappen; `tailscale serve` staat al, HTTPS-certificaten staan al aan); `docs/doel.md` heeft een alinea "Op de telefoon"; geen em-dashes. Daarna `/hp:verify` groen.

**Raakt:** `docs/architecture.md`, `docs/doel.md`

**Hangt af van:** 03

**Aanpak:** de secties uit de spike staan al in `docs/architecture.md`; verwijs ernaar. Na de docs: `/hp:verify`, resultaten met rood/groen-bewijs (de rode commits staan in `git log main..telefoontoegang`) aan HP, wachten op akkoord, dan `/hp:finish`.

**Rapporteer terug:** gewijzigde files, uitkomst van `/hp:verify`.
