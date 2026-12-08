# Taak 03: pushmeldingen (U8)

**Doel:** de telefoon abonneert zich op meldingen, en Maestro meldt een Claude-pane die van bezig naar wachten gaat.

**Acceptatie:** `POST /api/push/subscribe` met een endpoint op `example.com` geeft een fout en komt niet in `push-subscriptions.json` (curl, testrun); één echte melding op HP's iPhone volgens de scenario's uit plan U8, door HP bevestigd.

**Raakt:** `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/PhoneBridge.swift`, `Support/Web/app.js`, `Support/Web/sw.js`

**Hangt af van:** 01, 02

**Aanpak:** volg plan U8 met KTD10 en KTD11. De haak is `AppDelegate.applyNewEvents` (regel met `NSSound(named: "Glass")`). Sleutel voor `PushThrottle` en `WebPush.topic` is `PhonePaneRef`; vind die via `AttentionTracker.project(ofPane:)` en de plek van de pane in `SessionManager`. Een fout uit `WebPush.send` en een ontbrekende `push-contact` naar de log op ERROR (justlog bestaat niet in Swift; volg de bestaande `os.Logger` van de app). HP moet `push-contact` (mailto-adres) in de support-folder zetten.

**Rapporteer terug:** gewijzigde files, curl-uitkomst, wat HP op de iPhone moet bevestigen.
