# Handoff: telefoontoegang, U6 tot en met U9

**Geschreven:** 2026-12-08
**Reden:** eerste golf (U1, U2, U4, U5, U10) en U3 af; server, web-app, push en docs in een verse sessie

## Staat

- Branch: `telefoontoegang`
- Worktree: `.worktrees/telefoontoegang/`
- WIP-commit: geen nodig, tree was schoon; laatste commit `026e662`
- Plan: `docs/plans/2026-12-08-007-feature-telefoontoegang-plan.md`
- Tests: 779 groen met `swift test --skip aTimeoutThrowsWithinASecond`; die ene timingtest faalt alleen onder parallelle builds en slaagt los

## Taken

| # | Taak | Status | Hangt af van | Raakt |
|---|------|--------|--------------|-------|
| 01 | server-en-brug (U6) | done | - | `Package.swift`, `Package.resolved`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/MaestroCore/TranscriptReader.swift`, `Sources/MaestroCore/PhoneAPI.swift` |
| 02 | web-app (U7) | done | - (verificatie na 01) | `Support/Web/*` (behalve `sw.js`), `scripts/build-app.sh`, `scripts/make-icon.swift` |
| 03 | pushmeldingen (U8) | done (iPhone-test door HP nog open) | 01, 02 | `Sources/Maestro/PhoneServer.swift` (alleen de twee push-routes), `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/PhoneBridge.swift`, `Support/Web/app.js`, `Support/Web/sw.js` |
| 04 | docs-en-afronding (U9) | doing | 03 | `docs/architecture.md`, `docs/doel.md` |

Na 04: `/hp:verify`, HP's akkoord, `/hp:finish` (stappen 4 tot en met 7 van `/hp:build`).

## Niet in scope

- `tailscale serve` instellen: staat al (`https://macbook-air.taile3d957.ts.net` naar `http://127.0.0.1:7766`, tailnet only). Niet aanraken, geen `off`.
- De uitgestelde punten uit het plan (Ctrl-C-knop, meldingen samenvoegen).
