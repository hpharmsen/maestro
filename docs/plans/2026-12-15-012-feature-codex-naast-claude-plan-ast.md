---
title: Codex naast Claude in Maestro - Plan
type: feat
date: 2026-12-15
topic: meer-harnesses
deepened: 2026-12-16
origin: docs/brainstorms/2026-12-15-meer-harnesses-requirements.md
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
execution: code
verified_at: caefb2548fbfe90494427787b9c7555e3ef0b0a2
---

# Codex naast Claude in Maestro - Plan

## Goal Capsule

HP kan een plan met Claude maken, het met Codex laten verdiepen en met Claude bouwen. Hij kan op de Mac of telefoon zien wie op hem wacht en in het juiste gesprek antwoorden.

- **Middel**: twee soorten agent in de bestaande rechterkolom, met een eigen gesprek per pane en één commandobalk (KTD1 tot KTD7).
- **Gezag**: HP bepaalt het gedrag. R186 tot R203 gaan voor op technische keuzes. De uitvoering volgt die keuzes.
- **Eerste bewijs**: U1 toont op de echte CLI aan dat een hook zijn eigen pane kent, dat twee panes dezelfde map veilig delen en dat de skill werkelijk wordt geladen. Ontbreekt bewijs voor een kernfunctie, dan stopt de bouw en legt U1 de afwijking vast. Een versie die Codex alleen start voldoet niet.
- **Uitvoering**: eerst de mislukte test per gedrag, dan de wijziging. HP doet de publicatie en push.

---

## Product Contract

De eisen en grenzen komen uit de [brainstorm](../brainstorms/2026-12-15-meer-harnesses-requirements.md). AE1 tot AE8 nummeren de voorbeelden in de oorspronkelijke volgorde.

### Summary

De + laat HP de agent kiezen. Cmd+D herhaalt de agent van de pane met focus. Maestro onthoudt elke keuze en biedt op beide apparaten de juiste knoppen, wachtstatus en chat. Het plan omvat de hele brainstorm, inclusief leeg beginnen na Afsluiten en bescherming tegen verouderde antwoorden.

### Problem Frame

HP wil een tweede model via zijn bestaande ChatGPT-abonnement laten meekijken. In een losse terminal mist hij Maestro's wachtmelding, hervatten per pane en telefoonbediening. De bestaande knoppen gebruiken bovendien de schrijfwijze van Claude.

### Key Decisions

- **Volledige ondersteuning voor Codex** (session-settled: user-approved, gekozen boven alleen starten of alleen melden, want dat laat de telefoonworkflow open). Governs R187-R199.
- **Kiezen met +** (session-settled: user-approved, gekozen boven een menu bij elke sneltoets, want dat vertraagt herhaald splitsen). Governs R187, R188.
- **Bewaren per pane** (session-settled: user-approved, gekozen boven een vaste eerste Claude of een standaard per project, want die verliezen de gekozen indeling). Governs R190.
- **De eerste Codex-pane hervat** (session-settled: user-approved, gekozen boven 'alleen de bovenste pane van de kolom', want dan begint Codex onder een Claude altijd leeg). Governs R192.
- **Expliciete startrechten** (session-settled: user-approved, gekozen boven de lokale standaardinstellingen van Codex, want die kunnen de workflow onderbreken). Governs R191.
- **Een scherm voor inloggen of vertrouwen telt als wachten** (session-settled: user-directed, gekozen boven alleen een aanwijzing in de pane, want HP wil het ook onderweg merken). Governs R195.
- **Een knop op een startende pane wordt geweigerd** (session-settled: user-approved, gekozen boven bewaren tot de prompt er is, want een bewaarde knop gaat later onverwacht af). Governs R195, R201.
- **De skill kiest het plan** (session-settled: user-approved, gekozen boven een tweede selectieregel in Maestro, want die kan afwijken). Governs R200.
- **Claude schrijft de samenvatting** (session-settled: user-approved, één schrijver voor alle gesprekken). Governs R196.
- **Automatische vertaling** (session-settled: user-approved, gekozen boven twee lijsten, want die vragen dubbel onderhoud). Governs R200, R201.
- **Janitor bij Claude, zonder extra pane** (session-settled: user-approved, het bestaande gedrag van de code blijft: een klik op een issue voegt nooit een pane toe). Governs R202.
- **Zonder Codex geeft + een Claude** (session-settled: user-approved, gekozen boven vervangen in dezelfde pane, want een pane wisselt nooit van agent). Governs R187, R194.
- **Afsluiten markeert en stopt** (session-settled: user-approved, gekozen boven eerst `/clear` typen, want typen kan achter een klaargezette opdracht of bijlage belanden). Governs R203.
- **Skills buiten Maestro** (session-settled: user-approved, de bestaande maplinks verzorgen de installatie). Governs R200, R201.

### Requirements

**Kiezen en herkennen**

- R186. Alleen geïnstalleerde exemplaren van Claude Code en Codex zijn kiesbaar.
- R187. De + opent een klein menu. Een keuze voegt direct onder de bron een lege pane toe in de projectmap. Escape of wegklikken verandert niets. Is er maar één agent geïnstalleerd, dan start die direct. Rechts passen maximaal drie panes.
- R188. Cmd+D en 'Splits pane' kopiëren de agent van de pane met focus. Shells houden hun gedrag.
- R189. Nummer per soort van boven naar beneden, ook bij één pane. Toon dezelfde naam, bijvoorbeeld 'Codex 2', op de Mac, in tabs, wachtlijst en push.

**Start en herstel**

- R190. Bewaar soort en gesprek per pane, ook bovenaan en na een herstart. Oude indelingen bevatten rechts uitsluitend Claude.
- R191. Start Codex in de projectmap met `--dangerously-bypass-approvals-and-sandbox`. Claude behoudt `--dangerously-skip-permissions`.
- R192. Hervat precies het eigen Codex-gesprek. Een verdwenen gesprek geeft een leeg gesprek. De bovenste Codex-pane zonder opgeslagen gesprek hervat het laatste Codex-gesprek van de map. Neem nooit een gesprek van een andere pane over.
- R193. Enter na einde van het proces in de laatste pane herstart dezelfde agent.
- R194. Meld een ontbrekend programma in de betreffende pane, op de Mac en in de tab op de telefoon, en start de overige normaal. Is die pane de enige agent van het project, dan voegt + direct een Claude toe en herhalen Cmd+D en Enter de melding.

**Aandacht en samenvatting**

- R195. Inzending of toolgebruik maakt de Codex-pane bezig. Beurteinde, vraag, goedkeuring en een scherm voor inloggen of vertrouwen zetten haar op wachten. Gebruik dezelfde oranje rand, Glass, tile, wachtlijst en push als voor Claude. De Janitor-opdracht wacht op een bruikbare prompt. Een knop op een pane die nog opstart wordt op beide apparaten geweigerd. Maestro typt nooit in opstartschermen of dialogen.
- R196. Claude verwerkt alle agentgesprekken in de projectsamenvatting. Alle tellen mee in de vingerafdruk. De samenvatting is voor HP en gaat nooit als invoer naar een agent.

**Telefoon**

- R197. Toon de laatste eigen berichten met opmaak, bestandslinks, invoer, foto- en bestandsbijlagen en knoppen volgens R200 en R201. Toon vraag of goedkeuring met direct bedienbare opties; tekst in het vrije veld kan ook. Bedien alleen de geopende pane. Toon 'Beantwoord op de Mac' als Maestro een dialoog niet betrouwbaar kan bedienen.
- R198. Een push opent de juiste tab. Is de pane gesloten, meld dit en open het project.
- R199. Na beantwoording elders of vervanging van de pane gaan oude opties en tekst nergens heen. Ververs en behoud de getypte tekst voor beide agents.

**Opdrachten en afsluiten**

- R200. Bewaar één `commands.txt` in de schrijfwijze van Claude. Vertaal bij een Codex-knop alleen de eerste opdracht. Alleen de schuine streep verandert: `/prefix:naam` wordt `$prefix:naam` en `/naam` wordt `$naam`, bij een bekende skill onder `~/.agents/skills`, inclusief maplinks. Behoud alle argumenten letterlijk. Gewone tekst en alle invoer voor Claude blijven gelijk. Alleen `/clear` heeft een eigen vertaling: een leeg gesprek in die pane. Maestro voegt geen planpad, gesprek of andere context toe.
- R201. Laat onvertaalbare knoppen grijs op hun plaats en stuur niets. Op de Mac volgt de balk de agent met focus of de laatst gebruikte agent. Op de telefoon bepaalt de tab het doel.
- R202. Zet `/janitor <nr>` uitsluitend klaar bij Claude. Toon zonder Claude het issue en meld dat een Claude-pane nodig is. Typ niets.
- R203. Afsluiten bewaart voor elke agent-pane dat zij leeg begint en stopt het project, zonder iets te typen. Soort en indeling blijven.

### Acceptance Examples

| ID | Handeling van HP | Waarneembaar resultaat | Covers |
|---|---|---|---|
| AE1 | Claude plan → + Codex → deepen → Claude clear en build | Codex krijgt `$hp:deepen-plan`, vindt zelf het nieuwste plan en meldt zich met Glass en rand. Claude krijgt `/hp:build` in dezelfde map. | R187, R195, R200 |
| AE2 | Wissel naar Codex op beide apparaten | opus en fable blijven grijs, deepen en build werken met de geïnstalleerde skills. | R200, R201 |
| AE3 | Laat alleen Codex 2 een vraag stellen naast Claude 1 en Codex 1 | Alleen Codex 2 wacht, de push noemt die pane. | R189, R195 |
| AE4 | Herstart de app met die drie panes, kies daarna Afsluiten en start opnieuw | Eerst drie eigen gesprekken, daarna dezelfde drie agents met lege gesprekken. | R190, R192, R203 |
| AE5 | Open de push, lees het gelinkte plan en tik op optie twee | Alleen de bedoelde Codex-pane gaat verder. | R197, R198 |
| AE6 | Antwoord op de Mac en tik daarna op de oude optie | De telefoon ververst en de volgende vraag blijft open. | R199 |
| AE7 | Open een Janitor-issue met uitsluitend Codex | Issue en melding in beeld, geen invoer. | R202 |
| AE8 | Gebruik + zonder Codex en open een bewaarde gemengde indeling | Direct Claude tot de limiet. Alleen de ontbrekende pane meldt een probleem. | R186, R187, R194 |

### Scope Boundaries

HP kiest elke stap. De projectmap is de enige overdracht. Geen automatische keten, wisseling in een bestaande pane, modelkeuze, denkniveau of installatie van skills. Claude blijft ook de Janitor-uitleg schrijven. Het vertrouwensscherm van Claude houdt zijn huidige gedrag: geen wachtmelding. Heroverweeg een derde agent pas bij concreet gebruik, extra ingebouwde vertalingen bij een tweede gewenst commando en splitsen op de telefoon als HP het onderweg herhaaldelijk mist.

---

## Planning Contract

### Assumptions

Dit zijn voorstellen voor gevallen die de brainstorm openlaat.

- **A1** Een nieuw project begint met Claude als dat kan, anders met de enige beschikbare agent. Zonder beide blijft een zichtbare melding en vervalt de keuze. Een opgeslagen of oude indeling houdt altijd haar soort.
- **A2** HP voegt de vaste Maestro-hook eenmalig zelf toe aan `~/.codex/hooks.json`, naast de hook die daar al staat, en keurt hem in Codex goed met `/hooks`. Maestro bewerkt de persoonlijke configuratie niet. Codex bewaart de goedkeuring per hooktekst, dus een gewijzigde tekst vraagt opnieuw goedkeuring. Daarom verandert de hooktekst nooit per pane of per versie. HP voegt de hook pas toe nadat de versie met de hookmodus (U11) is geïnstalleerd: een oudere Maestro negeert argumenten en zou bij elke hook als tweede app starten. In de proefopstelling wijst de hook naar de testbuild.
- **A6** De Mac toont de naam van een agent-pane altijd, als klein label rechtsboven in de pane. De knoppen + en x verschijnen ernaast als de muis boven de pane staat.

### Key Technical Decisions

- KTD1. **Kolom en agent apart.** Behoud de twee sleutels `shell` en `claude` van `PaneLayout` en de telefoonroutes. `PaneKind` blijft de kolom; alles wat van de agent afhangt leest het slot. Een derde `PaneKind` is afgewezen: die breekt de opslag per twee kolommen in `PaneLayout` en de routecontrole van de telefoon. Nieuwe gegevens staan alleen in nieuwe, optionele sleutels van `PaneSlot`, nooit als nieuwe waarde in een bestaand veld. Ontbreekt de soort in een rechterslot, lees dan Claude. Een onbekende soort laadt zonder fout en gedraagt zich als een ontbrekend programma. De positie bepaalt de volgorde, de bestaande `PaneID` identificeert één processtart en agent plus gesprek identificeert de geschiedenis (R187 tot R190). Deze plekken behandelen de rechterkolom nu nog als Claude en krijgen een eigenaar: de voorloopslash als commando in `ChoiceScreen` (U8), de startargumenten in `LaunchSpec` (U2), de aanklikbare slash-links (U7), de lezer in `SummaryWriter` (U3), de tekst 'Claude is gestopt' in `SessionManager` (U6) en de teksten in `Support/Web/app.js` (U10).
- KTD2. **Hervat op identiteit.** `SessionManager` reserveert de opgeslagen gesprekken vóór de starts, ook tijdens parallel opstarten. Eén gedeelde controle keurt elk gespreks-id voordat het naar een opdrachtregel of lezer gaat; een ongeldig id geeft een verse start. Codex krijgt een expliciet id. `resume --last` is afgewezen: het kan het gesprek van de buur kiezen. Voor de markering 'begin leeg' en de bron van de samenvatting gelden vaste regels (R192, R196, R203):
  - Een slot heeft een gesprek om te hervatten of de markering 'begin leeg', nooit beide.
  - De markering vervalt alleen in dezelfde opslag die een nieuw id bewaart. Dat id verschilt van de samenvattingsbron en komt van een proces dat na de markering startte. Een late melding van een eerder proces verandert niets.
  - De markering overleeft Stoppen zonder nieuw werk.
  - De samenvattingsbron bereikt nooit een startopdracht. Een ontbrekend bestand telt als geen bron.
  - Beide gegevens verhuizen mee als een slot opschuift.
- KTD3. **Vaste hook, wisselende pane.** Gebruik het bestaande eventbestand. Een vaste hook roept het Maestro-programma aan in een aparte modus, vóór AppKit start. De instelling `notify` van Codex is afgewezen: die meldt alleen het einde van een beurt, dus geen bezig en geen vraag, en HP gebruikt haar al.
  - **Start.** Codex start altijd met `--no-daemon`. Zonder dat argument loopt het werk via een gedeelde achtergrondserver met een eigen omgeving, die bovendien een andere versie kan hebben dan de CLI.
  - **Koppeling.** Het Codex-proces krijgt naast `MAESTRO_PANE` een startkenmerk met hetzelfde pane-id. De hookmodus schrijft alleen als beide gelijk zijn. Een Codex die door Claude of in een shell is gestart erft wel `MAESTRO_PANE` maar niet het kenmerk, en blijft dus stil. Codex geeft een hook mogelijk een opgeschoonde omgeving. U1 beslist welke route geldt.
  - **Uitwijk zonder omgeving.** Bereiken de variabelen de hook niet, dan schrijft de hookmodus een regel met het Codex-sleutelwoord, het gespreks-id, de gebeurtenis en een SHA-256-digest van `cwd` uit de hookinvoer, zonder pane-id en zonder pad. `SessionManager` koppelt die regel aan een pane: een hervatte pane kent haar id vooraf, en verse Codex-panes van één map starten één voor één, zodat een nieuw id met de digest van die map bij precies één wachtende pane hoort. Het eventbestand komt dan uit `MAESTRO_EVENTS` als die er is, anders uit een vast padargument in de hooktekst (voor de afgeschermde testopstelling), anders uit de gewone supportmap.
  - **Controle.** Elk id in de regel moet een geldig UUID zijn. De gebeurtenis komt uit een vaste lijst. Er gaat geen pad of vrije tekst in de regel. De modus leest een begrensde invoer, schrijft één regel in één schrijfactie, geeft niets terug en logt niets uit de invoer. Codex-regels hebben een eigen sleutelwoord en `AppDelegate` past ze alleen toe op een slot met Codex.
  - **Geen tweede app.** Elk argument betekent: geen venster. Een onbekend argument stopt stil en laat het eventbestand ongemoeid.
  - Geen wisselende hooktekst, geen automatische goedkeuring en geen `--dangerously-bypass-hook-trust` (R191, R195).
- KTD4. **Hooks bepalen wachten.** Alleen hookregels zetten een Codex-pane op bezig of wachten, via `AttentionTracker`. Het scherm wordt gelezen op het moment van een actie, zoals `PhoneBridge` nu doet, en om te zien of een pane invoer aanneemt. Doorlopend het scherm volgen als tweede bron is afgewezen: een late hook gooit het schermoordeel om, en `docs/architecture.md` wees een tweede bron naast de hooks eerder af. Eén begrensde uitzondering: tot de eerste sessieregel van een Codex-pane leest Maestro het opstartscherm en meldt het eenmaal wachten bij een herkend scherm voor inloggen of vertrouwen. Die lezer kan alleen 'wachten' opleveren en stopt bij de sessieregel. Toont U1 dat een wachtsignaal binnen een sessie ontbreekt, dan mag dezelfde lezer dat ene signaal aanvullen, onder dezelfde beperking. Alleen een herkende prompt laat automatische tekst toe. Een herkende vraag laat alleen een passend antwoord toe. Onduidelijke schermen blijven dicht (R195, R197).
- KTD5. **Eén vertaler in Core.** De Mac en de server berekenen beschikbaarheid en verzending met dezelfde regel, ook voor een aangeklikte slash-link in een pane. Maak onderscheid tussen knop, handgetypte tekst, keuze en bijlage. Een skill is bekend als de naam na het voorvoegsel een map met `SKILL.md` onder `~/.agents/skills` is. Voorvoegsel en naam bestaan elk uit kleine letters, cijfers en streepjes, hooguit 64 tekens; de uitvoer wordt uit die gekeurde delen opgebouwd, met het voorvoegsel zoals het in `commands.txt` staat. Een knop met stuurtekens in zijn argumenten wordt geweigerd. Codex start in elke variant via `exec`, ook bij hervatten, zodat er geen shell achter de agent zit. De verse herstart na een mislukte hervatting doet `SessionManager` (U6), niet een `||` in de opdrachtregel zoals Claude nu heeft. `/clear` blijft ook bij Codex `/clear`: de [CLI-handleiding](https://learn.chatgpt.com/docs/developer-commands?surface=cli) beschrijft dat als een nieuw gesprek in dezelfde sessie, geblokkeerd tijdens werk, terwijl `/new` om een map kan vragen. U1 bewijst de invoer en het nieuwe gespreks-id (R200, R201).
- KTD6. **Controle per antwoord.** De bestaande vingerafdruk van vraag en labels herkent een identieke volgende vraag niet. `AttentionTracker` houdt daarom per pane een volgnummer van de wachtovergangen bij, in een eigen veld dat blijft staan als HP het project verlaat. Dat nummer is de instantie van een vraag. Bij een dialoog met tabs gaat de stap mee in de vingerafdruk, want Claude meldt een volgende tab niet. Een actie van de telefoon reserveert de pane tot haar laatste toets. Die reservering vervangt de huidige garantie dat lezen, beslissen en sturen in één beurt van de hoofdthread gebeuren. Een gereserveerde pane weigert een tweede actie met een conflict. Vóór iedere vervolgtoets leest Maestro het scherm opnieuw en gaat alleen door bij de verwachte tussenstand; de bestaande wachttijd van 100 milliseconden tussen plakken en Enter blijft. De instantie vervalt bij lokale beantwoording, een nieuwe vraag, een proceswissel of een geaccepteerde tik (R199).
- KTD7. **Eén leespad per formaat.** Eén Codex-lezer levert zichtbare berichten aan chat en samenvatting. Hij zoekt het bestand op gekeurd gespreks-id onder de sessiemap van Codex; een pad uit de hookinvoer wordt niet gebruikt. Voorwaarden: het echte pad ligt per onderdeel binnen de sessiemap, het is een gewoon bestand, het id in de eerste regel is het gevraagde id, de map in die regel is de projectmap en de bron is de CLI en geen subagent. Lezen is begrensd zoals bij Claude. Gebruik de bestaande Claude-lezer en `LockedClaude` voor hun eigen taken. Geen lokale kopie van volledige gesprekken en geen database-afhankelijkheid (R196, R197).

### High-Level Technical Design

**Componenten en gegevensstromen**

```mermaid
flowchart TB
    A[PaneLayout] --> B[SessionManager]
    B --> C[SwiftTerm en agentproces]
    C -- hook --> M[Hookmodus van Maestro]
    M --> D[HookEventLog]
    D --> F[AppDelegate en SessionManager]
    C -- opstartscherm tot sessieregel --> F
    F --> G[AttentionTracker]
    G --> H[Rand, tile, Glass en push]
    F --> I[Agent en gesprek per pane]
    I --> J[TranscriptReader of CodexTranscript]
    J --> K[ChatCache en PhoneServer]
    J --> L[SummaryWriter en LockedClaude]
    C -- scherm bij een actie --> N[PhoneBridge]
    G -- volgnummer van de vraag --> N
```

**Startbeslissing**: neem de eerste toepasselijke rij, ook bij Enter.

| Situatie | Start | Bewaking |
|---|---|---|
| Programma ontbreekt of soort onbekend | Toon melding in het slot | Bewaar agent en gesprek |
| Nieuwe split of markering 'begin leeg' | Vers | Negeer mapgeschiedenis |
| Geldig eigen id | Hervat dat id | Controleer gemelde sessie |
| Opgeslagen id weg, ongeldig of dubbel | Eenmaal vers | Geen herhaallus of mapfallback |
| Bovenste pane van haar soort zonder id | Laatste eigen kandidaat van deze map die geen andere pane heeft, anders vers | KTD2 |
| Overige zonder id | Vers | Geen overname |

**Levensloop van een Codex-pane.** Claude houdt zijn huidige regel: de sessieregel is het teken dat de pane invoer aanneemt.

```mermaid
stateDiagram-v2
    [*] --> Opstart
    Opstart --> Geblokkeerd: scherm voor inloggen of vertrouwen, meldt wachten
    Geblokkeerd --> Opstart: scherm verdwenen
    Opstart --> Opstart: hervatten mislukt, eenmaal vers
    Opstart --> Prompt: sessie gekoppeld en prompt zichtbaar
    Prompt --> Bezig: inzending
    Bezig --> Vraag: vraag of goedkeuring gemeld
    Vraag --> Bezig: antwoord verwerkt
    Vraag --> Prompt: Escape
    Bezig --> Prompt: beurt klaar of onderbroken
    Prompt --> Prompt: clear, nieuw gesprek gemeld
    Prompt --> Gestopt: proces eindigt
    Bezig --> Gestopt: proces eindigt
    Gestopt --> Opstart: Enter in de laatste pane
    Gestopt --> [*]: extra pane sluit
```

Vanuit elke toestand blokkeert een onbekend scherm invoer. Procesuitgang trekt alle open acties en reserveringen in. Een prompt na beurteinde mag voor de aandacht nog op 'wachten' staan.

**Telefoonprotocol**

```mermaid
sequenceDiagram
    participant T as Telefoon
    participant B as PhoneBridge
    participant P as Terminalpane
    T->>B: Pane opvragen
    B-->>T: PaneID, gesprek, eventuele vraaginstantie en beschikbare knoppen
    T->>B: Actie met oorspronkelijke PaneID, gesprek en eventuele vraaginstantie
    B->>P: Lees eigenaar en scherm opnieuw
    alt Gewijzigd of gereserveerd
        B-->>T: 409, ververs en behoud concept
    else Geldig
        B->>P: Reserveer de pane
        loop Voor elke benodigde toets
            B->>P: Controleer tussenstand en stuur alleen bij overeenkomst
        end
        B-->>T: Succes na laatste stap of conflict bij afbreken
    end
```

**Velden tussen server en web-app.** U8 en U10 bouwen los van elkaar tegen deze afspraak.

| Waar | Veld | Inhoud |
|---|---|---|
| Tab en wachtlijst | `name` | De naam volgens R189, bijvoorbeeld 'Codex 2' |
| Tab en wachtlijst | `agent` | `claude` of `codex`; ontbreekt bij een shell |
| Paneweergave | `ready` | Bestaand veld: neemt de pane invoer aan |
| Paneweergave | `notice` | Tekst die de tab toont als `ready` onwaar is: start nog, log in op de Mac, programma ontbreekt, keur de hook goed |
| Paneweergave | `conversation` | Het gesprek waar chat, concept en bijlage bij horen; leeg zonder gesprek |
| Paneweergave | `disabled` | De nummers van de knoppen die voor deze pane grijs zijn |
| Paneweergave | `commandsVersion` | Kenmerk van de knoppenlijst waarop `disabled` slaat |
| Keuze | `instance` | Het volgnummer van de vraag uit KTD6 |
| Sturen, kiezen, bijlage | `conversation`, `instance` | De waarden die de telefoon kreeg, naast de bestaande `paneID` en `fingerprint` |
| Sturen van een knop | `button`, `commandsVersion` | Het nummer van de knop in plaats van zijn tekst; de server zoekt de opdracht zelf op |
| Push | titel en link | Projectnaam met de naam van de pane; de link bevat project en `PaneID`, nooit gesprekstekst |

### Risks and Dependencies

- **Skillnamen.** De lokale CLI rapporteert 0.177.4. Bij HP werkt `$hp:deepen-plan` in Codex, en de skillkiezer toont de skill als `$deepen-plan (hp)`. Het voorvoegsel zegt welke plugin bedoeld is, ook bij een naam die lokaal twee keer bestaat. Voor een knop zonder voorvoegsel, zoals `/hp-stijl`, geldt dat niet. Maatregel: U1 toetst geplakte tekst apart van de skillkiezer, met en zonder voorvoegsel. Een naam zonder voorvoegsel die twee keer bestaat en waarvan U1 niet kan bewijzen welke skill laadt, maakt de knop grijs. Geen stille omzetting en geen automatische herhaling van een opdracht.
- **Omgeving van de hook.** De broncode van Codex geeft een hook een eigen, opgeschoonde omgeving. Maatregel: de eerste stap van U1 en de uitwijk in KTD3. Werkt geen van beide routes, dan stopt de bouw.
- **Achtergrondserver.** Bij HP draait een achtergrondserver van Codex in versie 0.178.0 naast CLI 0.177.4. Maatregel: `--no-daemon` als vast startargument; U1 legt beide versies vast.
- **Een oudere Maestro wist de nieuwe gegevens.** Een eerdere versie negeert onbekende sleutels en schrijft bij elke statuswijziging het hele bestand terug. Daarna is elke Codex-pane een Claude-pane en is 'begin leeg' weg. Maatregel: vóór de eerste opslag in het nieuwe formaat bewaart Maestro eenmalig een kopie van `projects.json` in de supportmap. Het restrisico is aanvaard: HP start geen oudere versie.
- **Vergaande rechten.** R191 geeft het agentproces dezelfde ruimte als Claude nu heeft. De telefoon krijgt er geen nieuw soort risico bij: de grens blijft HP's eigen apparaten en zijn eigen gebruiker op de Mac. Het werkelijke verschil is de nieuwe schermlezer voor Codex; KTD4 en KTD6 houden die dicht bij twijfel. Laat de bestaande telefoonbeveiliging intact. Neem geen prompts, tooluitvoer, tokens of gesprekken op in events, push of logs.
- **Publieke repo.** Echte sessiebestanden van Codex bevatten paden, een git-adres en instructietekst. Maatregel: testvoorbeelden en de schermregels in `docs/architecture.md` worden met de hand geschreven naar de waargenomen vorm, met verzonnen namen. Een test weigert een voorbeeld met een thuismap, een mailadres of een bestaande projectnaam.
- **Geen stabiel formaat.** Het Codex-transcript is geen contract, en Codex kan oude sessies naar een database verplaatsen. Maatregel: U1 controleert het formaat van interactieve CLI-sessies en of het bestand volledig blijft. De lezer slaat elke regel over die hij niet kent. Houd alle bestandswerk buiten de hoofdthread en voorkom bij iedere telefoonpoll een volledige zoekactie in de geschiedenis.
- **Ontbrekende goedkeuring van de hook.** Zonder goedgekeurde hook meldt geen Codex-pane zich. Maatregel: een Codex-pane die leeft maar na de start geen sessieregel geeft, toont op Mac en telefoon de aanwijzing uit A2.

---

## Implementation Units

Elke rij geeft de bestanden en afhankelijkheden van de gelijkgenummerde unit. De testbundel dekt alleen `MaestroCore`: gedrag dat een test moet bewijzen staat daar, en gedrag van de app wordt in de gebouwde app aangetoond. Bij parallel werk krijgt elke unit een [eigen worktree](../solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md) omdat Swift de tests samen compileert.

Vrij naast elkaar: 03, 04 en 05 na 02; 11 naast 03 en 05; 10 naast 05, 06, 07, 08 en 11. Twee voorwaarden maken dat veilig. U3, U4 en U5 voegen alleen toe aan bestaande typen, omdat hun aanroepers buiten hun bestanden liggen. De testhulpen `makeTempDir` en `append` in `HookEventLogTests.swift` blijven ongewijzigd, omdat de tests van U3 en U5 ze gebruiken.

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| 01 | Leg het gedrag van de CLI vast | `docs/architecture.md` | - |
| 02 | Bewaar agent en startkeuze per slot | `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/AgentKind.swift` (nieuw), `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift`, `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift` | 01 |
| 03 | Lees eigen chats en voed de samenvatting | `Sources/MaestroCore/CodexTranscript.swift` (nieuw), `Sources/MaestroCore/TranscriptReader.swift`, `Sources/MaestroCore/SummaryWriter.swift`, `Sources/MaestroCore/ProjectSummary.swift`, `Sources/MaestroCore/ChatPaths.swift`, `Sources/MaestroCore/ProjectInfoStore.swift`, `Tests/MaestroCoreTests/CodexTranscriptTests.swift` (nieuw), `Tests/MaestroCoreTests/TranscriptReaderTests.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift`, `Tests/MaestroCoreTests/ProjectSummaryTests.swift`, `Tests/MaestroCoreTests/ChatPathsTests.swift`, `Tests/MaestroCoreTests/ProjectInfoStoreTests.swift` | 02 |
| 04 | Herken signalen en veilige invoer | `Sources/MaestroCore/CodexHook.swift` (nieuw), `Sources/MaestroCore/HookEventLog.swift`, `Sources/MaestroCore/CodexScreen.swift` (nieuw), `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/AgentInput.swift` (nieuw), `Sources/MaestroCore/Attention.swift`, `Tests/MaestroCoreTests/CodexHookTests.swift` (nieuw), `Tests/MaestroCoreTests/HookEventLogTests.swift`, `Tests/MaestroCoreTests/CodexScreenTests.swift` (nieuw), `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/AgentInputTests.swift` (nieuw), `Tests/MaestroCoreTests/AttentionTests.swift` | 02 |
| 05 | Vertaal knoppen bij verzending | `Sources/MaestroCore/CommandBar.swift`, `Tests/MaestroCoreTests/CommandBarTests.swift` | 02 |
| 11 | Schrijf hookregels vanuit het Maestro-programma | `Sources/Maestro/main.swift`, `Sources/MaestroCore/CodexHook.swift`, `Sources/MaestroCore/HookEventLog.swift`, `Tests/MaestroCoreTests/CodexHookTests.swift`, `Tests/MaestroCoreTests/HookEventLogTests.swift` | 04 |
| 06 | Start en volg de juiste agent op de Mac | `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/PaneContainerView.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/MaestroCore/AgentKind.swift`, `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/Subprocess.swift`, `Tests/MaestroCoreTests/AgentKindTests.swift` (nieuw), `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/SubprocessTests.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift` | 02, 03, 04, 11 |
| 07 | Verbind balk, Janitor en Afsluiten | `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/MaestroCore/CommandBar.swift`, `Sources/MaestroCore/IssueRouting.swift`, `Sources/MaestroCore/AgentInput.swift`, `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/CommandBarTests.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`, `Tests/MaestroCoreTests/AgentInputTests.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift`, `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift` | 02, 04, 05, 06 |
| 08 | Laat de server dezelfde pane bedienen | `Sources/MaestroCore/PhoneAPI.swift`, `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/WebPush.swift`, `Sources/MaestroCore/PushThrottle.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/WebPushTests.swift`, `Tests/MaestroCoreTests/PushThrottleTests.swift`, `Sources/Maestro/PhoneServer.swift`, `Sources/Maestro/PhoneBridge.swift` | 04, 07 |
| 10 | Toon beide agents in de web-app | `Support/Web/app.js`, `Support/Web/app.css`, `Support/Web/sw.js`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_agents.py` (nieuw), `Tests/Web/test_phone_commands.py`, `Tests/Web/test_phone_attach.py`, `Tests/Web/test_phone_panel.py`, `Tests/Web/test_phone_files.py`, `Tests/Web/test_phone_edit.py` | 04 |
| 09 | Controleer de hele workflow en werk de uitleg bij | `docs/doel.md`, `docs/architecture.md` | 01, 08, 10 |

### U1. Bewijs de CLI-koppeling

**Bestand en afhankelijkheden**: rij 01. R191 tot R197, R200 tot R203. Dit is een praktijkproef vóór productcode.

**Eerste controle**: noteer de versie van de CLI en van een draaiende achtergrondserver. Gebruik twee interactieve terminals met verschillende startkenmerken in dezelfde vertrouwde wegwerpmap, gestart met `--no-daemon`. Werk met afgeschermde testconfiguratie en de geïnstalleerde skills. Gebruik een tijdelijke waarnemer die alleen de benodigde velden vastlegt. Houd de echte instellingen intact.

1. Controleer als eerste of `MAESTRO_PANE`, `MAESTRO_EVENTS` en het startkenmerk de hook bereiken. Zo niet: bewijs de uitwijk uit KTD3 met twee verse panes in één map die na elkaar starten. Werkt geen van beide, stop.
2. Covers AE1. Controleer in de skillkiezer én bij plakken van `$hp:deepen-plan`, zonder en met een testplan als argument, welke `SKILL.md` werkelijk wordt geladen. Herhaal met `$hp:build`, `$compound-engineering:ce-plan`, de dubbele naam zonder voorvoegsel `$hp-stijl`, een voorvoegsel dat niet bij de skill hoort en argumenten met spaties. Controleer een verwijzing in Claude-schrijfwijze naar een volgende skill. Gebruik onschadelijke proefdata en staak vóór echte bouw- of publicatieacties. Een tekstueel antwoord van het model bewijst geen skillselectie.
3. Covers AE3 / AE4. Hervat één gesprek op id naast een vers gesprek. Vergelijk bij start, toolgebruik, vraag, één antwoord, beurtstop, onderbreken, hervatten en wissen de pane, sessie, beurt en volgorde van de gebeurtenissen. Leg vast wat een verdwenen id geeft (melding en afsluitcode) en of Codex bij een andere map om een keuze vraagt. Test een losse Codex, een Codex die vanuit een Claude-pane start en een subagent: zoek het veld dat een subagent van de hoofdbeurt onderscheidt. Eis één aflevering in de juiste pane. Probeer zonder en met goedgekeurde hook.
4. Inspecteer de eigen sessiebestanden vóór en na het eerste bericht. Leg de relatie tussen id, bron, map, tijd, zichtbare rollen, tussenberichten en eindantwoord vast, en bevestig dat het id een UUID is. Controleer wat leeg, verwijderd, hervat en gecompacteerd opleveren en of het bestand volledig blijft. Meet de selectie van het laatste gesprek bij meerdere mappen.
5. Leg prompt, opstart, inloggen, vertrouwen, vraag, goedkeuring, vrij veld en onbekend dialoog vast als schermregels met verzonnen namen. Noteer of inloggen en vertrouwen een hook geven. Noteer toetsvolgorde en zichtbare bevestiging bij smalle en brede terminal. Controleer foto, bestand met spaties, plakken met Enter en `/clear` bij rust en tijdens werk.
6. Leg vast wat `/clear` verandert aan id, bestand en berichtgrens, met de start-hook als waarneming. Herstart direct daarna zonder nieuw bericht. Controleer dat de oude chat wegblijft en de buur onaangeroerd is.

**Bewijs**: leg in `docs/architecture.md` het waargenomen gedrag vast naast de bestaande Claude-waarnemingen. Ontbreekt een eenduidige koppeling tussen hook en pane, een betrouwbare skillaanroep of een bruikbare vraag met antwoord, stop de afhankelijke bouw. Documenteer het concrete verschil en de beslissing die nodig is. Gissen op basis van bestandsdatum is uitgesloten.

### U2. Maak de indeling achterwaarts compatibel

**Bestanden en afhankelijkheden**: rij 02. R186 tot R194, R203.

**Eerst testen**

- Decodeer een project zonder indeling en een oude indeling met aandelen en gesprekken. Sla opnieuw op en controleer dat elke oude rechterpane Claude blijft.
- Een bestand met een onbekende soort en een onbekende extra sleutel laadt alle projecten. Een bestand in het nieuwe formaat decodeert zonder fout met een kopie van de huidige structuur in de test.
- Covers AE4. Voeg twee Codex-panes toe, weiger de vierde, sluit de bovenste Claude en herlaad. Controleer volgorde, namen, aandelen en eigen gesprekken. Eén pane heet 'Claude 1'.
- Test elke rij van de startbeslissing, inclusief dubbel id, ongeldige invoer, een gepromoveerde lege split en een pad met spaties. Met Claude boven Codex hervat de Codex-pane zonder id het laatste Codex-gesprek van de map; hoort dat gesprek al bij een andere pane, dan begint zij leeg.
- Test de regels van KTD2: een slot met markering heeft geen gesprek; een id van een proces van vóór de markering laat haar staan; Afsluiten, start, Stoppen, start is nog steeds leeg; de samenvattingsbron komt in geen enkele startopdracht voor; beide gegevens verhuizen mee als de pane erboven sluit.
- De eerste opslag in het nieuwe formaat laat een kopie van het oude bestand achter; een tweede opslag overschrijft die niet.

**Aanpak en bewijs**: leg soort, nummering, de markering 'begin leeg' en de samenvattingsbron vast volgens KTD1 en KTD2. Breid `LaunchSpec` uit met de in U1 bewezen varianten, met `--no-daemon`. Zet de ene controle van gespreks-id's hier neer en laat de bestaande controles in `LaunchSpec` en `TranscriptReader` ernaar verwijzen. Houd paden uit geïnterpoleerde shelltekst. Behoud aanroepers met hun bestaande Claude-standaard. Geef `ProjectStore.add` een initiële agent mee voor een werkelijk nieuw project. Test dat opnieuw toevoegen van een bestaande map zonder indeling de oude Claude-standaard behoudt. Controleer ook een nieuwe map met uitsluitend Codex.

### U3. Lees gesprekken voor chat en samenvatting

**Bestanden en afhankelijkheden**: rij 03. R192, R196, R197.

**Eerst testen**

- Twee Codex-gesprekken in één map en een nieuwer bestand uit een andere bron leveren per id precies de eigen chat en een correcte laatste kandidaat op. Weiger een verkeerde map, een link naar buiten de sessiemap, een link naar een ander gesprek binnen de sessiemap, een subagent en een ongeldig id.
- Gebruik kleine, met de hand geschreven voorbeelden naar de vorm uit U1, met dubbele representaties, systeeminstructies, toolresultaten, privéredeneringen, tussenantwoorden en afgebroken laatste regels. Toon uitsluitend zichtbare gebruikers- en agentberichten, precies eenmaal. Een later aangevulde regel verschijnt bij de volgende lezing.
- Een test weigert elk voorbeeldbestand met een thuismap, een mailadres of een bestaande projectnaam.
- Controleer de bestaande chatlimieten en een geldig projectpad in een Codex-antwoord. Verborgen bestanden blijven uitgesloten.
- Een gemengde samenvatting bevat alle gesprekken met hun juiste afzender, in een vaste volgorde ook als Claude en Codex hun tijden anders schrijven. Houd Git en Claude gelijk. Een nieuw echt Codex-bericht wijzigt de vingerafdruk. Alleen de bestandsdatum veranderen heeft geen effect. Een ongewijzigd gesprek veroorzaakt geen tweede aanroep.
- Een project met alleen Claude houdt zijn bestaande vingerafdruk en krijgt dus geen nieuwe samenvatting door deze wijziging. Oude samenvattingen blijven leesbaar.
- Leeg beginnen na Afsluiten houdt het laatste werk beschikbaar voor de samenvatting. In de nieuwe chat is dat werk onzichtbaar. Een project met alleen Codex krijgt geen willekeurige Claude-geschiedenis.
- Covers R196. De samenvatting komt alleen in het samenvattingsbestand en de strook; er bestaat geen route naar een pane.

**Aanpak en bewijs**: gebruik KTD7. Bewaar de gevonden locatie voor volgende lezingen. Deel het begrensde lezen en de cache van `TranscriptReader` waar het formaat dat toelaat. Laat `ProjectInfoStore` de map van de Codex-lezer doorgeven zoals het dat voor Claude doet, zodat tests een tijdelijke map gebruiken en nooit de echte thuismap lezen. Geef `ChatPaths` de juiste afzender. Het nieuwe bronveld in de vingerafdruk blijft leeg voor Claude. Zet tijden om naar één vorm vóór het sorteren en gebruik bron, bestand en vast id of digest van het laatste echte bericht in `SummaryWriter`. Controleer de aangeleverde tekst via de bestaande procesinjectie.

### U4. Scheid wachten, invoer en vraagidentiteit

**Bestanden en afhankelijkheden**: rij 04. R195, R197, R199.

**Eerst testen**

- Covers AE3. Speel de gebeurtenissen van U1 door elkaar af. Een herhaald einde, late gebeurtenis van een vorig gesprek, onvolledige regel en subagent geven geen extra wachtmelding. Een nieuw antwoord maakt alleen de betrokken pane bezig.
- Hookinvoer met een regeleinde, een spatie of een te lang id levert geen regel op. Een onbekende gebeurtenis ook niet. Een geldige invoer levert precies één regel zonder pad of vrije tekst.
- Met omgeving: een startkenmerk dat afwijkt van `MAESTRO_PANE` levert geen regel op. Zonder omgeving: de regel draagt het gespreks-id en de digest van de map, en hoort bij de ene wachtende verse pane van die map of bij de pane die dat id hervat; een regel voor een onbekende map of een onbekend id verandert niets.
- Een Codex-regel voor een slot met Claude verandert niets aan het gesprek van die pane.
- Een opstartscherm voor inloggen of vertrouwen geeft eenmaal wachten, ook bij herhaald lezen. Een sessiemelding zonder prompt en een gedeeltelijk getekend scherm blokkeren tekst. Een dialoog die alleen in oude schermtekst staat levert geen antwoordknoppen.
- Covers AE5. De ondersteunde keuze, goedkeuring en vrije invoer leveren per scherm de gemeten toetsen. Ontbrekende opties, afgekorte tekst en onbekende varianten leiden tot bediening op de Mac.
- Covers AE6. Twee identieke vragen na elkaar krijgen een verschillend volgnummer. Het nummer blijft staan nadat HP het project verlaat. Twee tabs met dezelfde vraag en labels hebben een verschillende vingerafdruk. Herhaal met een lokale toets vóór een telefoonactie, dubbel tikken en een gewijzigde dialoog tussen plakken en Enter. Geen enkele volgende toets mag in een nieuwe vraag vallen.

**Aanpak en bewijs**: maak de omzetting van hookinvoer naar regels en de Codex-schermlezer afzonderlijk testbaar. Gebruik KTD3, KTD4 en KTD6. `CodexScreen` herkent prompt, vraag, goedkeuring, inloggen en vertrouwen; Claude houdt `ChoiceScreen` en zijn sessieregel. Houd `HookLine` en `ChoiceScreen` compatibel met de bestaande switches. U6 verbindt nieuwe regels met `AppDelegate` en U8 nieuwe schermvarianten met `PhoneBridge`. Behoud het oude Claude-regelformaat en de bestaande tests voor meervoudige vragen en panelen. Bij gebrek aan onderscheidend bewijs blijft de betreffende dialoog alleen op de Mac bedienbaar.

### U5. Vertaal knoppen zonder de lijst te wijzigen

**Bestanden en afhankelijkheden**: rij 05. R200, R201.

**Eerst testen**

- Covers AE1 / AE2. Controleer `/hp:deepen-plan`, `/hp:build`, `/hp-stijl`, `/clear`, losse tekst en argumenten met dubbele spaties, aanhalingstekens en `=`. Claude ontvangt het origineel.
- Test lege en ontbrekende mappen, directe skills, geneste maplinks, dubbele namen, kapotte links en lussen. `/hp:deepen-plan` wordt `$hp:deepen-plan` en `/hp-stijl` wordt `$hp-stijl`. Een mapnaam of voorvoegsel met een spatie, regeleinde of stuurteken telt niet. Een nieuw toegevoegde skill wordt na verversing herkend.
- Een knop met een stuurteken in zijn argumenten geeft geen uitvoer.
- Controleer dat `/model opus`, `/model fable` en onbekende namen zonder geschikte skill geen uitvoer geven. Titels, volgorde, kleuren en scheiders blijven intact.

**Aanpak en bewijs**: laat `CommandBar.parse` de lijststructuur bepalen. Lees alleen mappen met `SKILL.md`, bezoek elke canonieke map eenmaal en gebruik de naamregel van KTD5. Pas voor dubbele namen zonder voorvoegsel de uitkomst van U1 toe; zonder bewijs is de knop grijs. Geef geen willekeurig bestand voorrang. Controleer beschikbaarheid opnieuw bij verzending. Geen tweede lijst of wijzigingen in de skillmappen.

### U11. Schrijf hookregels vanuit het Maestro-programma

**Bestanden en afhankelijkheden**: rij 11. R195.

**Eerst testen**

- De keuze tussen app en hookmodus: zonder argument de app, met het hookargument de hookmodus, met elk ander argument niets.
- De hookmodus voegt een regel toe aan een bestaand eventbestand en laat de eerdere regels staan. De plek van het bestand volgt de volgorde uit KTD3: omgeving, padargument, supportmap.
- Twee gelijktijdige aanroepen leveren twee hele regels op.

**Aanpak en bewijs**: leid de modus in `main.swift` af vóór aanmaak van de app, volgens KTD3. De controle van de invoer komt uit `CodexHook` (U4). Bewijs in de gebouwde app dat de aanroep met een onbekend argument geen venster opent en het eventbestand niet leegt.

### U6. Verbind Mac-panes met hun processen

**Bestanden en afhankelijkheden**: rij 06. R186 tot R195.

**Eerste controle**: vergelijk de echte SwiftTerm-snapshot en procesomgeving in de gebouwde testapp met U1. Controleer dat het opstartscherm van een pane buiten beeld leesbaar is.

**Eerst testen**

- Covers AE8. Met nul, één of twee uitvoerbare programma's klopt de keuze. Een bestand dat niet uitvoerbaar is telt niet mee. Annuleren, een inmiddels gesloten bronpane en drie bezette plaatsen veranderen niets.
- Covers R188. Cmd+D in een Codex-pane geeft Codex, in een Claude-pane Claude, in de shellkolom een shell.
- Covers R189. Na het sluiten van de middelste van drie panes kloppen de namen opnieuw, en de Mac toont ze volgens A6.
- Covers R193. Codex is de laatste pane en stopt; Enter start Codex met het eigen gesprek, niet Claude.
- Covers R194. Codex ontbreekt en is de enige agent-pane: + voegt direct een Claude toe, Cmd+D en Enter herhalen de melding. Een ontbrekend programma in een extra slot behoudt zijn plek en laat andere processen starten.
- Covers AE4. Controleer herstart met twee eigen sessies en een verdwenen sessie.
- Controleer in de app dat een vraag buiten beeld precies één overgang, Glass en aanroep van `notifyWaiting` veroorzaakt, dat een inlogscherm dat ook doet en dat stoppen alle vertraagde acties en lezers opruimt.

**Aanpak**

1. Vul `Subprocess.path` aan met een controle op uitvoerbaarheid, buiten de hoofdthread. De bestaande padtests in `SummaryWriterTests.swift` krijgen een uitvoerbaar testbestand. Geef de keuze uit A1 door bij toevoegen, eerste import en aanmaken via Janitor. Laat `SessionManager` vóór starten of hervatten de bestemming bepalen. Test het verdwijnen van een bestand tijdens de start en een onverwacht id bij hervatten. Blokkeer dan chat en invoer en probeer hooguit eenmaal een lege start. Hercontroleer na asynchroon werk of de pane nog bestaat. Onderscheid startfout van normale procesuitgang, want `processTerminated` sluit extra panes nu direct.
2. Geef + een eigen menu bij de aangeklikte pane. Behoud `splitPane` voor menu en sneltoets. Toon de naam volgens A6 en werk namen en focus bij via de bestaande weergave van de indeling. Vervang 'Claude is gestopt' door de naam van de agent.
3. Koppel hookregels via de bestaande overgang in `AppDelegate`, met de voorwaarde uit KTD3 dat een Codex-regel alleen een slot met Codex raakt. Lees het opstartscherm van een Codex-pane volgens KTD4 tot haar sessieregel. Houd de actuele sessie apart van gereedheid. Een Codex-pane die leeft maar geen sessieregel geeft, toont de aanwijzing uit A2.

**Bewijs**: loop de Mac-stappen van AE3, AE4 tot de eerste herstart en AE8 door met echte terminals. Controleer procesargumenten en opgeslagen indeling. Controleer dat een Codex die vanuit een Claude-pane start het gesprek van die pane niet verandert. Controleer dat links, muisselectie, shellfocus en bestaande Claude-hooks blijven werken.

### U7. Richt de Mac-bediening op de juiste agent

**Bestanden en afhankelijkheden**: rij 07. R195, R196, R200 tot R203.

**Eerst testen**

- Covers AE2. Een wissel van focus, daarna een klik in de shell en een verschoven slot behouden het juiste doel. Is de laatst gebruikte agent-pane gesloten en staat de focus in een shell, dan is de bovenste agent-pane het doel en volgt het grijs haar agent. Shift-klik voegt één spatie toe zonder Enter. Een grijze knop heeft geen effect.
- Een knop op een pane die nog opstart of geblokkeerd is stuurt niets en geeft de bestaande pieptoon. Er blijft niets wachten.
- Een aangeklikte `/hp:build` in een Codex-pane wordt `$hp:build`; een onvertaalbare link doet niets.
- Covers AE7. Kies bij Claude boven Codex de werkelijke Claude-index. Zonder Claude-pane met een werkend programma blijft het issue zichtbaar met melding. Een vervangen doel krijgt geen late opdracht.
- Covers AE4. Afsluiten met een werkende, startende en wachtende pane typt nergens iets en stopt direct. Na herladen begint iedere agent-pane leeg met haar eigen soort. Gewoon Stoppen hervat wel. Een klaargezette opdracht of bijlage op de prompt wordt niet verstuurd.
- Na een mislukte opslag is de indeling in het geheugen gelijk aan die van vóór de poging. De app meldt de fout en houdt het project open.

**Aanpak**

1. Laat de balk reageren op focus en beschikbaarheid. Bewaar het laatste doel op identiteit in plaats van op nummer en bepaal bij elke actie de actuele plek. Stuur een aangeklikte slash-link door dezelfde vertaler als een knop.
2. Laat `openIssue` één bestemming voor zowel klaarzetten als telefoon kiezen: de onderste Claude-pane met een werkend programma, zonder een pane toe te voegen. Pas de afhandeling van `IssueOpening` in `PhoneBridge` tegelijk aan.
3. Laat `clearAndStop` voor alle agentslots de samenvattingsbron en de markering 'begin leeg' in één opslag bewaren en daarna stoppen. Het typen van `/clear`, het wachten op een nieuwe sessie en de termijn van drie seconden vervallen. Laat `ProjectStore` een mislukte opslag terugmelden en de vorige indeling herstellen; het project blijft dan open. Geef bij afsluiten vanaf de telefoon via `PhoneBridge.close` een fout terug: `onKnownProject` geeft nu altijd succes.
4. Een losse `/clear` op een Codex-pane volgt de gewone weg van een knop. Het nieuwe gesprek is wat de start-hook daarna meldt.

**Bewijs**: controleer een losse clear en de eerste nieuwe beurt na herstart. Voer de Mac-helft van AE1 tot AE4 en AE7 uit.

### U8. Laat de server dezelfde pane bedienen

**Bestanden en afhankelijkheden**: rij 08. R189, R194 tot R203.

**Eerste controle**: controleer op de iPhone de bestaande beveiligde verbinding en een push voor een Claude-pane in de beginscherm-app. Zet een geldig contactadres in `push-contact` in de testmap. Gebruik een testinstallatie zonder bestaand pushabonnement en meld die aan bij de geïsoleerde app. Controleer de push als de Mac inactief is en de telefoon de doelpane niet bekijkt.

**Eerst testen**

- Covers AE2 / AE3. Een gemengd project levert de velden uit het ontwerp: namen, agent, wachtlijst en per pane de grijze knoppen. Een knopnummer bij een verouderde lijst verzendt niets.
- Covers R194 en R195. Een pane die opstart, op inloggen wacht, haar programma mist of geen goedgekeurde hook heeft, geeft `ready` onwaar met de passende tekst en weigert tekst, knop, keuze en bijlage.
- Covers AE6. Een actie met een oud gesprek of een oude vraaginstantie geeft een conflict. Een tweede actie op een gereserveerde pane ook. Een verandering tijdens de vertraagde invoer breekt af zonder de volgende toets. Herhaal voor Claude, ook bij de overgang van vrije tekst naar een bevestiging zonder tekstveld. Test een late bijlage na clear met dezelfde pane-id.
- Covers R198. Een push na hernummeren opent de verplaatste pane en toont haar huidige naam. Een push voor een gesloten pane meldt sluiting en opent het project. De bestaande tijdslimieten, Mac-activiteit en onderdrukking voor de bekeken pane blijven gelden.
- Covers AE7. Zonder bruikbare Claude geeft het openen van een issue de melding terug en wordt niets verzonden.
- Afsluiten vanaf de telefoon gebruikt dezelfde route als de tile. Een mislukte opslag geeft een fout en laat het project open.

**Aanpak**

1. Geef in `PhoneAPI` de velden uit het ontwerp mee. Laat `PhoneServer` de chat en links buiten de hoofdthread lezen. Behoud de [bestaande routes](../solutions/workflow-issues/a-task-that-adds-a-phone-route-touches-phoneserver-2026-12-08.md).
2. Zoek de opdracht van een knop serverzijdig op uit het knopnummer en de actuele lijst. Leid bij een agent-pane geen knop meer af uit een voorloopslash; pas `ChoiceScreen` daarop aan. Verwerp een combinatie van startpagina en pane uit verschillende processtarts.
3. Laat `PhoneBridge` de actie per stap op de hoofdthread controleren volgens KTD6. Breek af als het scherm niet de verwachte tussenstand toont of het project stopt. Geef pas succes terug na de laatste toets. Meld gedeeltelijke invoer of een onzekere uitkomst zonder te herhalen. Een onbedienbare dialoog weigert ook opdrachten en bijlagen. Behoud het bestaande gedrag voor shells.
4. Gebruik project en `PaneID` voor pushlink, onderdrukking en onderwerp. Zoek de actuele positie in de projectgegevens.

**Bewijs**: de Swift-tests dekken beide agents en verouderde acties. Vraag de routes van een geïsoleerde testapp op voor een gemengd project en vergelijk de velden met het ontwerp.

### U10. Toon beide agents in de web-app

**Bestanden en afhankelijkheden**: rij 10. R189, R194, R195, R197 tot R202.

**Eerst testen**

- Covers AE2 / AE3. Geef de teststub een gemengd project. Controleer namen, wachtlijst, werkaanduiding, knoppen, kleuren, scheiders en doel bij tabwisseling. De teksten noemen de agent van de tab, niet altijd Claude. Een grijze knop verzendt niets.
- Covers R194 en R195. Een tab met `ready` onwaar toont de tekst uit `notice` en biedt geen verzendknop, bijlage of knoppen.
- Covers AE5. Toon alleen eigen berichten met opmaak en links. Volg een link, keer terug, kies de tweede optie en test in een aparte vraag vrije invoer. Controleer bijlagen zonder Enter en opruimen na weigering.
- Covers AE6. Laat een poll de vraag of pane vervangen tijdens het typen. Test tikken vóór en na die poll en een dubbel verzoek. Verwacht verversen, behoud van het concept en geen herverzending. Een achterhaald concept blijft zichtbaar in zijn veld, te kopiëren of te verwijderen, zonder verzendknop. De actuele vraag krijgt een eigen leeg veld als zij vrije tekst aanneemt.
- Covers R198. Een pushlink naar een gesloten pane toont de sluitmelding en het project. De melding toont de naam van de pane, zonder gespreksinhoud.
- Covers AE7. Zonder bruikbare Claude blijven het gekozen Janitor-issue en de melding samen zichtbaar.
- De bestaande tests die de inhoud van een keuzeverzoek of de tabnaam 'Claude 1' vastleggen, slagen met de nieuwe velden.

**Aanpak en bewijs**: bouw tegen de velden uit het ontwerp, met de stub in `conftest.py`. Bind concept, knop en bijlage aan de getoonde pane en het getoonde gesprek. Stuur een knop als nummer met het kenmerk van de lijst. Toon de naam ook via `sw.js`. De browsertests dekken beide agents en verouderde acties.

### U9. Bewijs de workflow en actualiseer de documentatie

**Bestanden en afhankelijkheden**: rij 09. R186 tot R203.

**Eerste controle**: speel AE1 tot AE8 in een geïsoleerd project op Mac en iPhone door, met een onschadelijk testplan. Controleer aan de hand van de ontvangen opdracht dat de skill zelf het plan kiest. Herhaal AE8 zonder de echte installatie te verwijderen. Herhaal op de iPhone de proeven uit U1 met een foto, een bestand en een keuze in de eigen Codex-pane. Bevestig dat een antwoord maar eenmaal aankomt en de Mac-focus blijft staan.

**Aanpak en bewijs**: werk de uitleg van de rechterkolom, startrechten, hookconfiguratie en verwijdering daarvan, opslag, chat en meldingen bij. Beschrijf in `docs/doel.md` dat Afsluiten niets meer typt en dat een Janitor-issue nooit een pane toevoegt. Noteer versie, resterende schermbeperkingen en het bewezen resultaat per voorbeeld in `docs/architecture.md`. Geen nieuwe productlogica in deze unit.

---

## Verification Contract

| Controle | Units | Geslaagd wanneer |
|---|---|---|
| Interactieve Codex CLI | U1 | Koppeling tussen hook en pane, eigen sessies, daadwerkelijk geladen skills, klaar voor invoer, keuzes en wissen zijn reproduceerbaar vastgelegd. |
| `swift test` | U2 tot U8, U11 | De volledige suite slaagt inclusief oude opslag, Claude, shells, samenvattingen en telefoongedrag. |
| `uv run --with pytest --with playwright pytest Tests/Web` | U10 | Beide agents, bestandslinks, bijlagen en antwoordconflicten slagen in de browser. |
| `scripts/build-app.sh` en geïsoleerde app | U6 tot U9, U11 | Koppel agent en gesprek uit `projects.json` via het slot aan het proces. De `PaneID` in `events` en `/api/pane` komt overeen. Geen tweede app gebruikt de echte supportmap. |
| iPhone via Tailscale | U8, U9 | Een echte push opent het juiste gesprek. Een antwoord gaat precies eenmaal naar die pane. Een oude vraag blijft zonder effect. |

Volg de [lokale verificatieprocedure](../solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md) met een eigen `MAESTRO_SUPPORT` en een stub voor `MAESTRO_JANITOR`. Zet vooraf een geldige `projects.json` met één uniek herkenbaar proefproject klaar om automatische import te voorkomen. Gebruik alleen voor lokale tests een vrije `MAESTRO_PORT`. Die instelling slaat de logincontrole over.

Voer de afgeschermde iPhone-proef via Tailscale pas uit wanneer poort 7766 vrij is. Start de geïsoleerde app zonder `MAESTRO_PORT`, controleer dat die instantie op 7766 luistert en verifieer op de telefoon eerst de unieke naam van het proefproject. Laat een draaiende persoonlijke instantie ongemoeid en stel de proef bij een bezette poort uit.

Verwijder na afloop alleen de tijdelijke diagnostiek uit `main.swift`. Behoud de hookmodus uit U11 en bouw de app opnieuw.

---

## Definition of Done

- U1 heeft de externe aannames bevestigd of afwijkingen zijn opgelost met behoud van de afgesproken werking.
- U2 tot U8, U10 en U11 voldoen elk aan hun bewijs en de volledige suites slagen samen.
- U9 legt de uitkomsten van AE1 tot AE8 vast. Geen geslaagde proef claimen op basis van uitsluitend een stub of schermafbeelding.
- De oude indeling blijft leesbaar. Gesprekken, antwoorden en meldingen komen aantoonbaar bij de juiste pane aan.
- Proefhooks, tijdelijke diagnostiek, verlaten oplossingen en privégegevens zijn uit de wijzigingen verwijderd.
