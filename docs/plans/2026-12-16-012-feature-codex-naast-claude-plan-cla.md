---
title: Codex naast Claude in Maestro - Plan
type: feat
date: 2026-12-16
deepened: 2026-12-16
topic: meer-harnesses
origin: docs/brainstorms/2026-12-15-meer-harnesses-requirements.md
artifact_contract: ce-unified-plan/v1
product_contract_source: legacy-requirements
execution: code
---

# Codex naast Claude in Maestro - Plan

## Goal Capsule

- **Doel:** HP doet binnen één project verschillende stappen van de hp-workflow met verschillende modellen, bijvoorbeeld `/hp:plan` met Claude, het verdiepen met Codex en `/hp:build` weer met Claude, en volgt en bedient dat werk op de Mac en op de telefoon.
- **Middel:** de rechterkolom krijgt naast Claude-panes ook Codex-panes, met per pane een onthouden agent (KTD1) en voor Codex een eigen uitvoering van starten, hooks, schermlezer en gespreksbestanden (KTD2 tot en met KTD7).
- **Autoriteit:** de Product Contract hieronder wint op gedrag. De KTD's winnen op mechanisme. Een unit overschrijft geen van beide.
- **Stopcondities** — HP beoordeelt nieuwe of gewijzigde hooks op de Mac. Stop de afhankelijke bouw als U2 na die beoordeling geen eigen gesprek en gebeurtenissen per pane oplevert, U5 de bedoelde skill niet kan laden of U7 een blokkerende vraag of plangoedkeuring mist.
- **Uitvoering:** `/hp:build`, TDD: elke unit met testbare logica begint met de rode test. Parallelle units elk in een eigen worktree (zie `docs/solutions/workflow-issues/parallel-tdd-units-need-a-worktree-per-unit-2026-11-23.md`).

---

## Product Contract

De eisen volgen de [brainstorm](../brainstorms/2026-12-15-meer-harnesses-requirements.md). AE1–AE8 staan in dezelfde volgorde als de voorbeelden daar.

### Summary

Een Claude-pane heet voortaan een agent-pane: een pane in de rechterkolom waarin Claude Code of Codex draait. De + rechtsboven in een pane opent een klein menu met de geïnstalleerde agents. Cmd+D geeft meteen een pane van dezelfde soort als de pane met focus. Maestro onthoudt per pane welke agent erin draait. Codex start zonder toestemmingsvragen en zonder sandbox. Wat Maestro voor een Claude-pane doet (oranje rand, geluid, pushmelding, gesprek hervatten, chat op de telefoon met keuzeknoppen, materiaal voor de samenvatting) werkt ook voor een Codex-pane. `commands.txt` blijft in de schrijfwijze van Claude. Gaat een knop naar een Codex-pane, dan zet Maestro het commando om naar de schrijfwijze van Codex. Een knop zonder Codex-tegenhanger is daar grijs.

### Problem Frame

HP heeft naast zijn Claude-abonnement een ChatGPT Plus-abonnement, waarop Codex CLI draait. Een tweede model kijkt een plan van het eerste na en vangt zo blinde vlekken. Nu draait HP Codex in een losse terminal buiten Maestro. Daar ziet hij niet wanneer Codex klaar is, het gesprek is na een herstart weg, en op de telefoon is er geen chat, keuzeknop of melding.

Maestro is op veel plekken op Claude Code gebouwd: de hooks, `--resume`, de gespreksbestanden in `~/.claude/projects/`, de schermtekst voor keuzeknoppen en de schrijfwijze van de commandobalk. Elk van die onderdelen heeft een tweede uitvoering nodig.

### Key Decisions

- **Eerst alleen Codex, met de volle behandeling.** (session-settled: user-approved, gekozen boven 'alleen draaien' en 'draaien plus wacht-signaal'.) Governs R187-R199.
- **Kiezen via de +, Cmd+D houdt de soort aan.** (session-settled: user-approved, gekozen boven 'altijd een keuze' en 'aparte sneltoetsen'.) Governs R187, R188.
- **De agent per pane wordt onthouden, ook in de eerste pane.** (session-settled: user-approved, gekozen boven 'eerste pane altijd Claude' en 'standaard per project'.) Governs R190.
- **Codex draait zonder vragen en zonder sandbox.** (session-settled: user-approved, gekozen boven 'Codex-instelling volgen'.) Governs R191.
- **De skill regelt de overdracht tussen agents.** (session-settled: user-approved.) De agents delen alleen de projectfolder. Maestro geeft geen pad, samenvatting of gesprek mee. Governs R200.
- **De samenvatting blijft Claude's werk, en Codex-gesprekken tellen mee als materiaal.** (session-settled: user-approved.) Governs R196.
- **Maestro zet commando's automatisch om bij het sturen naar Codex.** (session-settled: user-approved, gekozen boven 'per knop een tweede commando in commands.txt' en 'niets omzetten'.) Governs R200, R201.
- **Janitor blijft bij Claude.** (session-settled: user-approved.) Governs R202.
- **De hp-skills bereiken Codex buiten Maestro om.** (session-settled: user-approved.) Maestro leest `~/.agents/skills`, maar beheert die map niet. Governs R200.

### Requirements

**Een agent kiezen**

- R186. Maestro kent twee agents: Claude Code en Codex. Een agent waarvan het programma niet op de Mac staat, verschijnt nergens als keuze.
- R187. De + rechtsboven in een agent-pane opent een klein menu met de geïnstalleerde agents. Een keuze zet direct onder die pane een nieuwe pane met die agent en een leeg gesprek, in de projectfolder. Escape of naast het menu klikken laat de indeling zoals hij was. Staat alleen Claude op de Mac, dan geeft de + meteen een Claude-pane, zonder menu. De grens van drie panes in de rechterkolom blijft gelden.
- R188. Cmd+D en 'Splits pane' in een agent-pane geven een nieuwe pane met dezelfde agent als de pane met focus. In de shell-kolom verandert niets.
- R189. Elke agent-pane laat zien welke agent erin draait, op de Mac en als naam van de tab op de telefoon. Panes met dezelfde agent zijn genummerd van boven naar beneden: 'Codex 1' en 'Codex 2'. Pushmeldingen en de wachtlijst gebruiken dezelfde naam.

**Onthouden en starten**

- R190. Maestro onthoudt per pane welke agent erin draait, samen met het gesprek, ook na een herstart van de app. Sluit HP de Claude-pane en houdt hij een Codex-pane over, dan start het project daarna met Codex bovenaan. Een indeling van voor de agentkeuze bestaat uit Claude-panes.
- R191. Codex start in de projectfolder zonder toestemmingsvragen en zonder sandbox (`--dangerously-bypass-approvals-and-sandbox`).
- R192. Een Codex-pane met een onthouden gesprek hervat dat eigen gesprek, ook als er meer Codex-panes in hetzelfde project zijn. Een pane neemt nooit het gesprek van een andere pane over. Is het onthouden gesprek weg, dan start een nieuw gesprek in plaats van een dode pane. De bovenste pane van een agent zonder onthouden gesprek hervat het laatste gesprek van die agent in de folder, maar alleen als geen andere pane van die agent een gesprek onthoudt.
- R193. Enter in de laatste pane van de kolom, nadat de agent stopte, start dezelfde agent opnieuw.
- R194. Staat het programma van een onthouden agent niet meer op de Mac, dan meldt die pane wat er ontbreekt. De andere panes van het project starten gewoon.

**Wachten en bezig**

- R195. Een Codex-pane gaat op bezig als HP iets stuurt of Codex een tool gebruikt, en op wachten als Codex klaar is met zijn beurt of op een antwoord van HP wacht. Wachten geeft dezelfde oranje rand, hetzelfde Glass-geluid, dezelfde tile-status, dezelfde plek in de wachtlijst en dezelfde pushmelding als bij Claude. Bezig en wachten horen bij de pane zelf. Werk dat wacht tot een pane invoer aanneemt (de commandobalk, 'Afsluiten') typt nooit in een opstartscherm of dialoog van Codex.

**Samenvatting**

- R196. De samenvatting van een project gebruikt de gesprekken van alle agent-panes als materiaal, Codex-panes inclusief. Claude blijft de samenvatting schrijven. Ook de vingerafdruk die bepaalt of er een nieuwe samenvatting nodig is, telt Codex-gesprekken mee.

**Telefoon**

- R197. Een Codex-pane is op de telefoon een chat zoals een Claude-pane: de laatste berichten van het eigen gesprek, links naar projectbestanden, een invoerveld met de + voor een foto of bestand, en de commandoknoppen. Staat er in Codex een keuze op het scherm, dan staan de vraag en de opties eronder als knoppen en kiest een tik meteen; tekst in het vrije veld kan ook. Een antwoord gaat alleen naar de pane van die tab. Kan Maestro een dialoog van Codex niet betrouwbaar bedienen, dan staat er 'Beantwoord op de Mac'.
- R198. Een tik op een pushmelding opent de tab van de pane die wacht. Is die pane intussen gesloten, dan zegt de telefoon dat en opent hij het project.
- R199. Controleer bij Claude en Codex of de geopende pane en de vraag nog dezelfde zijn. Bij een al beantwoorde of vervangen vraag gaan oude opties en getypte tekst nergens heen. Ververs de chat en laat de oude tekst kopieerbaar in beeld.

**Commandobalk, Janitor en afsluiten**

- R200. `commands.txt` blijft in de schrijfwijze van Claude. Gaat een knop naar een Codex-pane, dan zet Maestro het commando op dat moment om:
  - `/<naam> <rest>` wordt `$<naam> <rest>` als Codex een skill met precies die naam kent. De naam mag een voorvoegsel hebben: `/hp:deepen-plan` wordt `$hp:deepen-plan`, `/hp-stijl` wordt `$hp-stijl`.
  - `/clear` blijft `/clear`: Codex begint daarmee ook een leeg gesprek, alleen in die pane.
  - Tekst die niet met `/` begint, gaat ongewijzigd.

  Argumenten gaan ongewijzigd mee en Maestro voegt niets toe. Welke skills Codex kent, leest Maestro uit `~/.agents/skills` (KTD8). Naar een Claude-pane gaat elk commando ongewijzigd.
- R201. Een knop waarvan het commando niet om te zetten is volgens R200, is in een Codex-pane grijs en stuurt niets. Voorbeelden: `/model opus`, of een skill die alleen bij Claude staat. Grijs en niet weg, zodat de balk niet verspringt. Op de Mac volgt de balk de actieve agent-pane, op de telefoon de geopende tab.
- R202. Het klaarzetten van `/janitor <nr>` gaat altijd naar een Claude-pane. Heeft het project geen Claude-pane, dan laat Maestro het issue zien met de melding dat de opdracht een Claude-pane nodig heeft, en typt het niets in een Codex-pane.
- R203. 'Afsluiten' leegt ook het gesprek van elke Codex-pane, zodat de volgende start daar met een leeg gesprek begint. De indeling en de agent per pane blijven bewaard.

### Acceptance Examples

- AE1. **De doel-workflow.** HP klikt in de Claude-pane op `plan`. Als het plan in `docs/plans/` staat, klikt hij de + en kiest Codex. In de nieuwe Codex-pane klikt hij `deepen`. Maestro stuurt `$hp:deepen-plan`, en de skill pakt zelf het nieuwste plan. Als Codex klaar is, klinkt het Glass-geluid en krijgt de Codex-pane een oranje rand. HP klikt in de Claude-pane op `clear` en daarna op `build`; daar gaat `/hp:build` ongewijzigd heen. Covers R187, R195, R200.
- AE2. **Grijze knop.** HP zet de focus op de Codex-pane. De knoppen `opus` en `fable` worden grijs; `deepen` en `build` blijven aan. Een klik op `opus` doet niets. Op de telefoon ziet HP hetzelfde in de tab 'Codex 1'. Covers R201.
- AE3. **Twee keer Codex.** Claude 1 en Codex 1 werken door terwijl Codex 2 om een keuze vraagt. Alleen Codex 2 krijgt de oranje rand. Glass klinkt eenmaal en de push noemt ‘Codex 2’. Na het antwoord werkt die pane verder. Herhaal voor een plangoedkeuring en voor een afgeronde beurt. Covers R189, R195.
- AE4. **Herstart.** HP heeft één Claude-pane en twee Codex-panes open en sluit Maestro. Na de herstart staan de drie panes op dezelfde plek en gaat elk gesprek verder waar het was. Na 'Afsluiten' en opnieuw starten staan dezelfde drie agents er weer, met lege gesprekken. Covers R190, R192, R203.
- AE5. **Telefoon.** HP opent de push, volgt de link naar het plan in de chat, keert terug en kiest de tweede optie. Alleen die Codex-pane gaat verder. Na hernummering volgt dezelfde push nog steeds de juiste pane. Na sluiting ziet HP het project en een melding, ook als een nieuwe pane dezelfde naam heeft. Covers R197, R198.
- AE6. **Oude vraag.** HP typt een antwoord op de telefoon en beantwoordt de vraag op de Mac. Een late tik verstuurt niets. Na verversen kan HP zijn tekst nog kopiëren. Een volgende vraag blijft onbeantwoord, ook als de labels gelijk zijn. Covers R199.
- AE7. **Janitor zonder Claude.** Een project heeft alleen een Codex-pane. HP kiest in Janitor een issue van dat project. Maestro laat het issue zien en meldt dat de opdracht een Claude-pane nodig heeft. In de Codex-pane wordt niets getypt. Covers R202.
- AE8. **Geen Codex geïnstalleerd.** Op een Mac zonder `codex` geeft de + meteen een Claude-pane. Een project dat eerder een Codex-pane had, start de Claude-panes gewoon; de Codex-pane meldt dat `codex` ontbreekt. Covers R186, R194.

### Scope Boundaries

- Geen andere agents dan Claude en Codex. Trigger: HP wil een derde agent echt gebruiken.
- Geen automatische keten van skills en geen uitwisseling van gesprekken tussen panes.
- Maestro zet geen skills neer en houdt `~/.agents/skills` niet bij.
- De omzetting van R200 kent geen tabel per commando. Trigger: HP wil een ingebouwd Claude-commando zoals `/compact` als knop in een Codex-pane gebruiken.
- Geen model- of denkniveau-keuze in Maestro.
- Geen extra pane openen vanaf de telefoon. Trigger: HP mist dat onderweg meer dan eens.
- De samenvatting en de uitleg bij Janitor-issues blijven door Claude geschreven.
- Een bestaande pane wisselt niet van agent.

### Deferred to Follow-Up Work

- Een `/clear` die HP zelf in een Codex-pane typt, ziet Maestro niet: Codex meldt het nieuwe gesprek pas bij de volgende prompt. Sluit HP Maestro daartussen, dan hervat die pane het oude gesprek. Trigger: HP loopt hier een keer tegenaan.
- Zoeken naar een Codex-gesprek zonder enig bekend id voor de samenvatting valt buiten deze versie. Heroverweeg dit als bij een Codex-project met aantoonbaar werk zowel de actuele als de bewaarde bron ontbreekt.

---

## Planning Contract

### Codex in de terminal

De waarnemingen gelden voor de lokale CLI 0.177.4. U2, U3 en U5 controleren de werking in de projectmap en in de terminal van Maestro.

- **Codex meldt zijn gesprek pas bij de eerste prompt.** Bij de start vuurt geen enkele hook. `SessionStart` komt samen met de eerste `UserPromptSubmit`. Na `/clear` komt het nieuwe id ook pas bij de volgende prompt. Een gesprek zonder prompt heeft geen bestand en is niet te hervatten.
- **Pluginnaam.** Gebruik voor de geïnstalleerde verdiepingsskill `$hp:deepen-plan`. De korte vorm `$deepen-plan` uit de brainstorm mist het voorvoegsel van deze plugin.
- **Maplinks.** Op deze Mac staat `deepen-plan` in `~/.agents/skills/hp-plugin/deepen-plan/SKILL.md`. De twee paden voor `find-skills` verwijzen naar dezelfde bron.
- **Codex heeft `/clear`**, dat meteen een leeg gesprek begint. `/new` vraagt in een git-repo eerst waar het gesprek moet draaien en valt daarom af.
- **Startschermen.** Ook met de rechten van R191 kan een kale Enter een update starten of een map vertrouwen. Codex kan bovendien om beoordeling van hooks vragen. Maestro laat die beoordeling aan HP.
- **Met de bypass-vlag is in geen enkele test een goedkeuringsvraag gezien** voor een commando of bestand. Of een MCP-tool er wel een kan stellen, is niet vastgesteld; zo'n dialoog valt onder 'elke andere dialoog' van KTD6. Een keuze die de beurt blokkeert is alleen in plan-modus gezien: een vraag (`Question 1/1`) en de goedkeuring van een plan (`Implement this plan?`). Buiten plan-modus stelde Codex een vraag als gewone tekst en eindigde de beurt.
- **Invoer.** Een Codex-prompt kan al bruikbaar zijn vóór de eerste sessieregel. De scherminhoud bepaalt of een actie veilig is (KTD4).
- **Codex noemt een skill naar de regel `name:` in `SKILL.md`, niet naar de map.** De map `web_fetch` heet in Codex `web-fetch`. Voor de hp-skills zijn de twee gelijk.
- **Codex zoekt skills ook dieper dan twee mappen.** Onder `claude-skills/synced/<id>/` vindt het bijvoorbeeld `pdf` en een tweede `hp-stijl`.
- **Escape tijdens een beurt geeft bij Codex wel een hook** (`Interrupt`), anders dan bij Claude.
- **Hervatten.** Een bovenste pane zonder eigen id mag het laatste gesprek van de map alleen kiezen als geen andere pane van dezelfde agent al een gesprek heeft (R192).

### Key Technical Decisions

- KTD1. **Agent en kolom staan los van elkaar.** `PaneKind.claude` blijft de sleutel voor de rechterkolom in `projects.json` en de telefoonroutes. `PaneSlot` krijgt optionele velden voor `agent`, `cleared` en `summaryConversation`. Alleen het bestaande veld `conversation` mag een gesprek hervatten. Het slot koppelt beide verwijzingen aan dezelfde agent. Lees een ontbrekende of onbekende agent als Claude, zodat één onbekende waarde geen heel projectbestand onleesbaar maakt. Behoud de limiet van drie slots. Governs R190, R196, R203.
- KTD2. **HP beoordeelt hooks op de Mac.** (session-settled: user-approved — de rechten van R191 gelden voor agentacties. De [hookbeoordeling van Codex](https://learn.chatgpt.com/docs/hooks) geldt ook voor andere bronnen in een project.) Gebruik `--dangerously-bypass-approvals-and-sandbox` volgens R191. Laat `--dangerously-bypass-hook-trust` weg. Laat HP bij een melding de benodigde definities via `/hooks` beoordelen. Start, hervatten en opnieuw starten volgen dezelfde regel. Maestro schrijft zelf geen vertrouwen in de configuratie van HP.

  Geef bij de start `check_for_update_on_startup=false`, de projectinstelling voor het canonieke pad en de vaste hookdefinities per gebeurtenis mee via `-c`. Valideer deze opties in U2 met de geïnstalleerde versie. Gebruik `--no-daemon` voor een eigen procesomgeving per pane. Houd de hooktekst gelijk tussen starts. Lees `MAESTRO_PANE` en `MAESTRO_EVENTS` uit de omgeving. Zo wijzigt de definitie niet met elk pane-id. Encodeer TOML en shellargumenten afzonderlijk. Houd HP's eigen hooks intact.
- KTD3. **Eén melding per overgang.** (session-settled: user-approved — ook een vraag zonder hook moet HP bereiken als de telefoonapp dicht is.) `SessionStart` levert het gesprek. `UserPromptSubmit` en `PostToolUse` melden bezig. `Stop`, `Interrupt` en `PermissionRequest` zijn kandidaten voor wachten. U2 meet welke signalen een vraag of plangoedkeuring betrouwbaar aankondigen.

  Herken ontbrekende signalen via KTD6 op de Mac, ook voor een verborgen pane. Gebruik een schermwijziging van SwiftTerm als die betrouwbaar doorkomt. Controleer anders periodiek alleen de betrokken levende Codex-panes. Laat hooks en schermwaarnemingen door dezelfde overgang in `AttentionTracker` gaan. Alleen de overgang van bezig naar wachten veroorzaakt Glass en een eventuele push. Een blijvende dialoog en een late hook geven geen tweede melding. Bevestigde hervatting na een antwoord maakt de pane weer bezig. Ruim waarnemers op bij procesuitgang.
- KTD4. **Controleer de bestemming ook vlak vóór Enter.** (session-settled: user-approved — een scherm kan veranderen tijdens de vertraging na plakken.) Gebruik voor Claude de sessieregel én het actuele scherm, voor Codex de herkenbare prompt van KTD6. Controleer op de hoofdthread vóór plakken en opnieuw vóór de vertraagde Enter hetzelfde levende proces, `PaneID`, de invoer en de verwachte schermtoestand. Trek de actie in bij lokale tussenkomst, vervanging, een onverwachte kiezer of een dialoog. Shift-klik plakt alleen.

  Meld bij afbreken dat eventueel geplakte tekst nog op de Mac staat. Bewaar de invoer op de telefoon en probeer de actie nooit automatisch opnieuw. Een geslaagde plakactie is geen bewijs dat de opdracht weg is. Een losse clear telt pas na Enter en de in U2 vastgestelde reactie op wissen. Antwoorden in een dialoog volgen de afzonderlijke route van KTD6.
- KTD5. **Hervat elk gesprek hoogstens eenmaal.** (session-settled: user-approved — de indeling mag na wissen of opnieuw starten geen gesprek tussen panes delen.) Bepaal de starts voor de hele indeling vóór het eerste proces draait. Reserveer de combinatie van agent en geldige UUID. Als bij laden twee slots dezelfde combinatie claimen en het eigendom onduidelijk is, start beide vers. Houd de overige slots en projecten intact. Een actief slot verliest zijn claim nooit door een late sessieregel van een ander slot. Gebruik bij Enter dezelfde startregels in deze volgorde.
  1. Begin vers bij een nieuwe split of `cleared`. Dit gaat voor een achtergebleven id.
  2. Hervat een eigen geldige id. Begin bij een verdwenen, ongeldige, dubbele of aan een andere map gekoppelde id eenmaal vers zonder mapfallback. Houd die keuze vast tot een eigen nieuw gesprek is bevestigd.
  3. Alleen het bovenste slot per agent zonder eigen of elders gereserveerd gesprek van die agent mag de laatste sessie van de map kiezen. Gebruik `--continue` voor Claude. Gebruik `resume --last` alleen als U2 bewijst dat de selectie de herkomst en eigendomsregels respecteert. Kies anders vooraf de laatste geldige, vrije CLI-sessie via U4 en hervat op id. Zonder eenduidige kandidaat begint de pane vers.
  4. Start de overige slots vers.

  **Wissen en Afsluiten.** (session-settled: user-approved — HP wil na Afsluiten een lege chat en een samenvatting van het laatste werk.) Houd voor de samenvatting per slot het laatste gesprek met echte berichten beschikbaar via `summaryConversation`. Bewaar uitsluitend de verwijzing. De telefoonchat, de startkeuze en de lijst van actieve gesprekken gebruiken die verwijzing nooit. Een nieuwe, nog lege sessie vervangt deze bron niet.

  Bij een losse clear via Maestro vervallen de actieve en opgeslagen gespreks-id tegelijk na de bevestiging uit KTD4. Houd tijdens de overgang de chat en verdere invoer tegen. Een geannuleerde Enter laat beide ids intact. Na een geslaagde reset opent de chat leeg. Zet `cleared` aan bij het wissen en pas uit bij een aantoonbaar nieuw gesprek van het huidige proces. Een late melding met de oude id herstelt niets.

  Leg bij Afsluiten de samenvattingsbronnen en de lege volgende start voor alle agentslots in één atomaire opslag vast, vóór enige reset of stop. Meld een schrijffout, herstel de toestand en houd het project open. Na succesvolle opslag vervallen de actieve koppelingen. Stuur niets naar Codex. Laat Claude waar mogelijk de bestaande reset afronden binnen drie seconden. Gebruik daarbij de vóór afsluiten gecontroleerde processen met de in KTD4 vereiste hercontrole en stuur alleen bij een lege prompt. Een bevestiging telt bij het afsluiten uitsluitend voor de wachttijd. Geen sessieregel mag de opgeslagen leegstart ongedaan maken. Governs R192, R193, R196, R203.
- KTD6. **Koppel een antwoord aan één vraag.** (session-settled: user-approved — een concept blijft van de oorspronkelijke vraag, ook na verversen.) Gebruik voor Claude en Codex de bestaande `fingerprint` als ondoorzichtige sleutel. Combineer de inhoud van de vraag en de opties met de vraagstap en bij goedkeuring het onderscheidende deel van het plan. Onderscheid herhaalde vragen op basis van een oproep-id of een waargenomen overgang in de pane. Een hertekening van dezelfde vraag laat de sleutel intact.

  Bind elk antwoord aan project, `PaneID`, gespreksversie en oorspronkelijke sleutel. De versie verandert bij een ander gesprek en bij wissen, ook als het proces blijft draaien. Gebruik geen telefoonpoll als enige bewijs van een overgang. Trek de oude sleutel in bij beantwoording op de Mac of geaccepteerde keuze op de telefoon. Bij twijfel blijft de dialoog op de Mac bedienbaar. De Codex-lezer onderscheidt deze schermen.
  - **Vraag in plan-modus**: een rij `Question N/M`, genummerde rijen, en een laatste rij met `enter to submit`. Dit wordt een keuze, met `Vraag N van M` als stap. Bij één vraag kiest en verstuurt een cijfer meteen. Bij meer vragen gaat een cijfer door naar de volgende vraag; wat een cijfer op de laatste vraag doet (`enter to submit all`), is niet vastgesteld en controleert U3 als eerste.
  - **Goedkeuring van een plan**: `Implement this plan?` met een laatste rij `enter select · esc back`. Een keuze zonder vrij veld. Een cijfer kiest meteen.
  - **Elke andere dialoog**: de laatste niet-lege rij begint met `enter `, of het is het notitieveld van een vraag, de wachtrij-vraag, een kiezer (`/model`, `/permissions`), een startscherm of een paneel. Dit wordt 'Beantwoord op de Mac'. Een vraag met aanvinkvakjes hoort hier ook bij, maar hoe Codex die toont is niet vastgesteld; U3 kijkt daar als eerste naar.
  - Anders: niets.

  U3 toetst de route voor vrije tekst via `None of the above` en het notitieveld. Controleer vóór elke pijl, de plakactie en Enter of de gemeten tussenstand bij de gereserveerde vraag hoort. Geef plakken en Enter uitsluitend vrij als het juiste invoerveld is aangetoond. Een onbekende dialoog is nooit voldoende bewijs. Lukt de proef niet, laat het vrije veld voor dit scherm weg. Governs R197, R199.
- KTD7. **Lees uitsluitend het eigen gesprek.** (session-settled: user-approved — een bestandsnaam alleen bewijst de herkomst niet.) Zoek onder `~/.codex/sessions/JJJJ/MM/DD/` naar een kandidaat met de geldige UUID achter in de bestandsnaam. Controleer vóór het lezen van berichten het canonieke bestand binnen de sessiemap, de sessie-id, de interactieve CLI-bron via `source` (alleen `originator` is onvoldoende) en de canonieke werkmap uit de metadata. Vergelijk met de bedoelde projectmap. Ontbreekt een eenduidige match, geef dan geen inhoud aan chat of samenvatting.

  Bewaar de vindplaats per projectmap en id. Controleer de herkomst ook bij een cachetreffer en verwerp een vervangen of verplaatst bestand. Bewaar een misser maximaal vijf seconden om de zoekactie niet bij iedere telefoonpoll te herhalen. Verwerk na validatie alleen deze berichten.
  - een bericht van HP: `event_msg`, `payload.type` `item_completed`, `item.type` `UserMessage`;
  - het antwoord van Codex: `item.type` `AgentMessage` met `phase` `final_answer`; `phase` `commentary` is tussentekst, die de telefoon-chat wel toont en de samenvatting niet;
  - een plan: `item.type` `Plan`, in de chat als bericht van Codex;
  - uitsluitend als U4 bewijst dat een zichtbare vraag anders ontbreekt, de vraagtekst uit de betreffende aanroep. Laat de overige argumenten, tooluitvoer en alle andere gebeurtenissen weg.

  Hergebruik `ReverseLines` om vanaf het einde te lezen. Decodeer alleen kandidaatregels en controleer daarna de volledige gebeurtenis. De grenzen voor de chat in `TranscriptReader` zijn 4 MiB teruglezen, 20 berichten en 4000 tekens per bericht. Voor de samenvatting gelden acht beurten en 2000 tekens per bericht. De blokgrootte van 64 KiB begrenst het geheugen van een lange, samengestelde regel niet. Meet dit in U4. Gebruik `item.id` van het laatste echte bericht als vingerafdruk als de proef de stabiliteit ervan bevestigt. De API behoudt `claude` als afzender voor de opmaak van agentberichten. Governs R196, R197.
- KTD8. **Gebruik de geregistreerde skillnaam.** (session-settled: user-approved — bewijs voor de ingestelde knoppen welke skill Codex werkelijk laadt.) Lees `~/.agents/skills` bij appstart en bij een nieuwe Codex-pane. Volg maplinks, sla kapotte links over en bezoek een canonieke map maar eenmaal. Onderzoek ook geneste verzamelingen. Gebruik de naam uit de kop van `SKILL.md`, bijvoorbeeld `web-fetch` in de map `web_fetch`. Controleer in U5 hoe Codex ontbrekende of dubbele namen behandelt.

  De [naamherkenning in Codex 0.177.4](https://github.com/openai/codex/blob/rust-v0.177.4/codex-rs/ext/skills/src/loader/namespace.rs) gebruikt het dichtstbijzijnde geldige pluginmanifest, ook achter een maplink. Vergelijk voor de ingestelde knoppen zowel de naam als het bronpad met de CLI. Laat een onzekere koppeling grijs. Beheer van skills blijft buiten Maestro.
- KTD9. **Scheid knoppen van getypte tekst.** (session-settled: user-approved — ook een knop met gewone tekst mag geen vraag beantwoorden.) Laat de telefoon bij een knop een index in de getoonde lijst en de oorspronkelijke opdracht meesturen. Controleer op de server dat beide nog overeenkomen met de actuele lijst. Behandel elke knop als opdracht vóór de omzetting. Een open keuze weigert alle knoppen.

  Gebruik in `runCommand` en `PhoneBridge.send` dezelfde pure omzetting uit U5. Alleen een Codex-knop krijgt de schrijfwijze van R200. Geef een skill zonder argumenten één afsluitende spatie om de keuzelijst te sluiten. Behoud gewone invoer, de bestaande bescherming tegen slashopdrachten bij keuzes en het gedrag van shells. Bijlagen hebben een eigen route. Governs R197, R200, R201.
- KTD10. **Namen komen uit de indeling.** `PaneLayout` geeft per slot van de agent-kolom de naam: de agent plus zijn volgnummer binnen die agent, altijd met nummer ('Claude 1', 'Codex 1', 'Codex 2'). De Mac toont de naam als klein label rechtsboven in de pane, altijd zichtbaar, links van de + en x. De telefoon, de wachtlijst en de pushmelding krijgen de naam van de server. Governs R189.
- KTD11. **Volg bij een push uitsluitend de oorspronkelijke pane.** (session-settled: user-approved — een vervanger kan op dezelfde plek dezelfde naam krijgen.) Gebruik `#/p/<project>/claude/<slot>/<paneID>`. Zoek binnen dat project de actuele plek van het id op in `/api/home`. Controleer het id ook in het antwoord van `/api/pane` voordat de tab zichtbaar of bedienbaar wordt. Bij een tussentijdse verplaatsing mag de telefoon de actuele plek opnieuw ophalen. Ontbreekt het id, toon dan ‘Deze pane is gesloten’ bij het project met zijn tabs. Sla hier de automatische keuze van de eerste of langst wachtende pane over. Bij een netwerkfout blijft de bestaande verbindingsmelding gelden.

  Gebruik project en `PaneID` ook voor de tijdslimiet, de onderdrukking voor de bekeken pane en het pushonderwerp. Behoud de bestaande tijden en de controle op Mac-activiteit. Zo behoudt een verplaatste pane zijn limieten en erft een vervanger ze niet. Governs R189, R198.
- KTD12. **Of een agent op de Mac staat, zoekt Maestro één keer op bij het starten van de app**, met `Subprocess.path`, het vaste pad `/opt/homebrew/bin/codex` en de variabele `MAESTRO_CODEX` voor een testrun, naar het voorbeeld van `MAESTRO_JANITOR`. `Subprocess.path` geeft de waarde van de variabele terug zonder te kijken of dat bestand bestaat; Maestro kijkt daarna zelf of het gevonden pad een uitvoerbaar bestand is. Een slot waarvan de agent ontbreekt, krijgt een pane zonder proces met de regel '`codex` staat niet op deze Mac'. Die pane telt niet als gestopt proces, zodat het slot in de indeling blijft staan. Governs R186, R194. Het opzoeken is klaar voordat het eerste project start; de start van projecten wacht daarop.

### High-Level Technical Design

De pijlen tonen welke signalen de Mac per pane samenbrengt (KTD2–KTD4).

```mermaid
flowchart TB
    Start[SessionManager start een slot] --> Welke{agent van het slot}
    Welke -->|claude| CC["claude --settings hooks.json"]
    Welke -->|codex| CX["codex ... -c hooks.Event=..."]
    CC -- hook --> Ev[(events-bestand)]
    CX -- hook --> Ev
    Ev --> Log[HookEventLog] --> App[AppDelegate]
    CX --> Scherm[Actuele vraag of goedkeuring] --> App
    App --> Tr[AttentionTracker] --> Rand[rand, geluid, tile, push]
    Log -- sessieregel --> SM[SessionManager onthoudt gesprek in het slot]
```

Een gewone opdracht doorloopt twee controles op beide apparaten.

```mermaid
flowchart TB
    S[Opdracht] --> A{Juiste pane en bruikbare prompt?}
    A -->|nee| Nee[Stop zonder Enter]
    A -->|ja| P[Plak]
    P -->|Shift| E[Klaargezet]
    P -->|verzenden| B{Zelfde proces en verwachte invoer?}
    B -->|nee| Nee
    B -->|ja| OK[Enter en resultaat terugmelden]
```

De startkeuze van KTD5 geldt per agent. Na Afsluiten volgen chat en samenvatting elk hun eigen route.

| Moment | Hervatten en telefoonchat | Bron voor de samenvatting |
|---|---|---|
| Gesprek A heeft berichten | A | A |
| Afsluiten mislukt bij opslaan | A blijft open | A |
| Afsluiten is opgeslagen | Lege volgende start | A |
| Late melding van A of herstart zonder bericht | Leeg | A |
| Nieuw gesprek B met eigen werk | B | B |

Een telefoonactie blijft gekoppeld aan wat HP zag toen hij begon te typen of een knop koos.

```mermaid
sequenceDiagram
    participant T as Telefoon
    participant B as PhoneBridge
    participant P as Pane
    B-->>T: PaneID, gespreksversie, eventuele vraag en knoppen
    T->>B: Actie met oorspronkelijke gegevens
    B->>P: Controleer eigenaar en huidig scherm
    alt Doel of vraag gewijzigd
        B-->>T: 409, ververs en behoud de tekst
    else Actie toegestaan
        loop Per invoerstap
            B->>P: Controleer de verwachte toestand vóór de toets
        end
        B-->>T: Succes na laatste stap of conflict bij afbreken
    end
```

### API

Wijzigingen in de telefoon-API. Alles wat hier niet staat, blijft zoals het is.

| Route | Wijziging |
|---|---|
| `GET /api/home` | Geef per pane `paneID` en `name` en bij een agent ook `agent`. De wachtlijst krijgt dezelfde naam. Elke knop krijgt `codex` voor de beschikbaarheid. De volgorde bepaalt `buttonIndex`, vanaf nul. |
| `GET /api/pane` | Voeg voor een agent `agent`, `name` en `conversationVersion` toe. `ready` en de eventuele keuze volgen KTD4 en KTD6. Geef de actuele vraagsleutel mee als `fingerprint`. |
| `POST /api/send` | Stuur de oorspronkelijke pane-id, versie, eventuele vraagsleutel en tekst. Stuur alleen bij een knop ook `buttonIndex`. Verouderde knop, gewijzigde bestemming of knop bij een keuze geeft 409. Een onvertaalbare Codex-knop geeft 422. |
| `POST /api/choose` | Controleer ook `conversationVersion` en de oorspronkelijke vraagsleutel. Weiger een tweede verzoek voor dezelfde beantwoorde vraag met 409. |
| `POST /api/upload` | Voeg de gespreksversie toe aan de query. Controleer opnieuw na opslag. Verwijder bij weigering de ontvangen bijlage en stuur geen toets. |
| `POST /api/janitor/open` | Geef `project`, `pane` en `paneID` voor de Claude-pane waar de opdracht klaarstaat of ingepland is. Geef zonder beschikbare Claude alleen `project` en `message`. |
| Pushmelding | Behoud `title` en voeg `body` met de pane-naam toe. De URL volgt KTD11. |

Ververs bij 409 zonder de actie opnieuw te versturen. Houd gewone verzoeken van oudere Claude-clients bruikbaar waar de bestemming eenduidig is. Weiger bij een open dialoog of een ontbrekende vereiste versie een onduidelijke actie zonder toetsen te sturen. Laat shellverzoeken ongewijzigd.

### Assumptions

- Noteer bij elke CLI-proef de werkelijke versie. Geef de scherm- en gespreksvoorbeelden die versie mee, zoals bij `ChoiceScreenTests.swift`.
- Controleer de projectinstelling bij een pad via een maplink, bijvoorbeeld `/tmp` tegenover `/private/tmp`. Alleen de bedoelde proefmap krijgt de instelling. U2 controleert de TOML-vorm `projects={"<projectfolder>"={trust_level="trusted"}}`.
- U2 toetst of `PermissionRequest` in deze configuratie optreedt. Een ontbrekend signaal voor een vraag of plan valt onder KTD3.
- Een bestand dat de telefoon meestuurt, komt als pad op de prompt van Codex, zoals bij Claude. U8 controleert dit.
- Testdata gebruikt verzonnen namen; de repo is publiek.

### Risks

- **Toestemming.** Beoordeel alleen de verwachte definities. Wijzigingen en extra projecthooks blijven zichtbaar voor HP. Maestro bevestigt geen startscherm. Controleer dit bij elke startvariant in U2.
- **Schermwijzigingen.** Test na een CLI-update de schermvoorbeelden opnieuw. Bij onbekende schermen weigert Maestro automatische invoer en verwijst de telefoon naar de Mac.
- **Subprocessen.** Controleer in U2 met een onschadelijk kort proces wat na Escape en na afsluiten nog doorloopt. Noteer de uitkomst in `docs/architecture.md`.

---

## Implementation Units

### Uitvoeringstabel

| # | Task | Touches | Depends on |
|---|------|---------|------------|
| U1 | Agent per slot, namen, startkeuze | `Sources/MaestroCore/Agent.swift` (nieuw), `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift` | - |
| U2 | Codex starten en hooks | `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/HookSettings.swift`, `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/HookSettingsTests.swift` | U1 |
| U3 | `CodexScreen`: schermlezer | `Sources/MaestroCore/CodexScreen.swift` (nieuw), `Tests/MaestroCoreTests/CodexScreenTests.swift` (nieuw), `Tests/MaestroCoreTests/AttentionTests.swift` | - |
| U4 | Codex-gesprekken lezen | `Sources/MaestroCore/CodexTranscriptReader.swift` (nieuw), `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/CodexTranscriptReaderTests.swift` (nieuw) | U1 |
| U5 | `CodexSkills` en omzetten | `Sources/MaestroCore/CodexSkills.swift` (nieuw), `Sources/MaestroCore/CommandBar.swift`, `Tests/MaestroCoreTests/CodexSkillsTests.swift` (nieuw), `Tests/MaestroCoreTests/CommandBarTests.swift` | - |
| U6 | Samenvatting telt Codex mee | `Sources/MaestroCore/SummaryWriter.swift`, `Sources/MaestroCore/ProjectSummary.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift`, `Tests/MaestroCoreTests/ProjectSummaryTests.swift` | U1, U4 |
| U7 | Mac-app: panes, menu, balk, Janitor, afsluiten | `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/PaneContainerView.swift`, `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/MaestroCore/IssueRouting.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift` | U1, U2, U3, U4, U5 |
| U8 | Telefoon: API, bridge, server | `Sources/MaestroCore/PhoneAPI.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/PhoneServer.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/PushThrottle.swift`, `Sources/MaestroCore/WebPush.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/PushThrottleTests.swift`, `Tests/MaestroCoreTests/WebPushTests.swift` | U3, U4, U5, U7 |
| U9 | Webapp: namen, grijze knoppen, pushlink | `Support/Web/app.js`, `Support/Web/sw.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_agents.py` (nieuw) | - |
| U10 | Documentatie | `docs/architecture.md`, `docs/doel.md` | U6, U7, U8, U9 |

U1, U3, U5 en U9 kunnen tegelijk in eigen worktrees. U9 gebruikt de API-tabel als contract voor de testserver. Na U1 kunnen U2 en U4 tegelijk. U6 en U7 mogen parallel zodra hun eigen afhankelijkheden klaar zijn. U7 heeft U4 nodig om vóór hervatten de herkomst van gesprekken te controleren. U8 volgt op U7 omdat beide `PhoneBridge.swift` wijzigen. U10 wacht ook op de samenvatting uit U6.

### U1. Agent per slot, namen, startkeuze

- **Goal:** de indeling weet per slot welke agent er draait, geeft elke agent-pane zijn naam en bepaalt hoe een slot start.
- **Requirements:** R188, R189, R190, R192, R196, R203; KTD1, KTD5, KTD10.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/Agent.swift`, `Sources/MaestroCore/PaneLayout.swift`, `Sources/MaestroCore/ProjectStore.swift`, `Tests/MaestroCoreTests/PaneLayoutTests.swift`, `Tests/MaestroCoreTests/ProjectStoreTests.swift`.
- **Approach:**
  1. `Agent` met de weergavenaam ('Claude', 'Codex') en de programmanaam (`claude`, `codex`).
  2. Decodeer de optionele velden volgens KTD1. Schrijf ontbrekende velden in een ongewijzigd oud bestand niet terug.
  3. `add(after:in:)` neemt de agent van het nieuwe slot mee.
  4. Nieuwe functies: de naam van een slot (KTD10), de start van een slot (KTD5, als de bestaande waarde `LaunchSpec.ClaudeStart`: `resume`, `continueLast` of `fresh`), het onderste slot van een agent (voor U7, R202), en gesprek wissen plus `cleared` zetten.
  5. Valideer de claims in de volledige indeling bij laden en bij `setConversation`. Houd de samenvattingsbron apart. Laat `ProjectStore` een schrijffout terugmelden. Bevestig wijzigingen aan de indeling pas na succesvolle opslag.
- **Patterns to follow:** de bestaande tests in `PaneLayoutTests.swift`; `ProjectStoreTests.swift` voor het laden van een oud `projects.json`.
- **Test scenarios:**
  - Een `projects.json` zonder `agent` laadt als Claude-panes en schrijft terug zonder het veld.
  - Een slot met `agent: "gemini"` laadt als Claude; het bestand wordt niet opzij gezet.
  - Een indeling met Codex, Claude, Codex blijft na opslaan en laden in die volgorde met die agents. Covers AE4.
  - Namen: Claude, Codex, Codex geeft 'Claude 1', 'Codex 1', 'Codex 2'; één Codex-pane heet 'Codex 1'.
  - Een pane toevoegen onder slot 0 met agent Codex zet een Codex-slot op index 1; bij drie slots wordt het geweigerd.
  - Start: een slot met gesprek geeft `resume` met dat id.
  - Start: het bovenste Codex-slot zonder gesprek, terwijl 'Codex 2' er één onthoudt, geeft `fresh`.
  - Start: het bovenste Codex-slot zonder gesprek en zonder ander Codex-gesprek geeft `continueLast`, ook als het op index 1 onder een Claude staat.
  - Start: een slot met `cleared` geeft `fresh`, ook als het het bovenste is. Covers AE4.
  - Start: een indeling met alleen Claude-slots zonder onthouden gesprek geeft dezelfde uitkomst als nu (index 0 `continueLast`, de rest `fresh`).
  - Start: het bovenste Claude-slot zonder gesprek, terwijl het tweede Claude-slot er één onthoudt, geeft `fresh`. Nu geeft `SessionManager` daar `continueLast`, omdat hij alleen naar index 0 kijkt.
  - Controleer KTD5 met twee identieke UUID’s, een derde geldig slot en een tweede project. Na opslaan en herladen worden de dubbele ids niet hervat. Het derde slot en het andere project zijn ongewijzigd.
  - Een dubbel gemelde eigen id is onschadelijk. Een sessieregel voor dezelfde id vanuit een andere pane neemt het gesprek niet over.
  - Bij `cleared` plus een oude id wint de leegstart. Test een herstart zonder nieuw bericht, een late melding en een nieuw eigen gesprek.
  - Simuleer een onschrijfbaar projectbestand. De aanroeper ontvangt de fout en de indeling in geheugen en op schijf blijft gelijk.
  - Het onderste Claude-slot van Claude, Codex is index 0; van Codex alleen is er geen.
- **Verification:** alle scenario's groen in `swift test`.

### U2. Codex starten en hooks

- **Goal:** `LaunchSpec` bouwt voor een Codex-slot het commando van KTD2, met de hooks van KTD3.
- **Requirements:** R191, R192, R193, R195; KTD2, KTD3, KTD5.
- **Dependencies:** U1.
- **Files:** `Sources/MaestroCore/LaunchSpec.swift`, `Sources/MaestroCore/HookSettings.swift`, `Tests/MaestroCoreTests/LaunchSpecTests.swift`, `Tests/MaestroCoreTests/HookSettingsTests.swift`.
- **Approach:**
  1. `LaunchSpec` krijgt de agent erbij, met Claude als standaardwaarde; `ClaudeStart` houdt zijn naam en wordt de start voor beide agents. Zo blijft de aanroep in `SessionManager.swift` compileren tot U7 hem aanpast.
  2. `HookSettings` geeft voor Codex de lijst `-c`-argumenten; de commando's `echo …` en de `sed` voor het gespreks-id deelt hij met de Claude-versie. `Stop` meldt bij Codex altijd wachten, zonder de controle op achtergrondtaken van Claude.
  3. Eén hulpfunctie zet een tekst eerst in een TOML-tekst (`\` en `"` met een backslash ervoor) en dan in een shell-argument tussen enkele aanhalingstekens.
  4. Ondersteun een verse start, hervatten op gevalideerde UUID en de aantoonbaar veilige mapkeuze uit KTD5. Houd het terugvallen naar een verse start bij een verdwenen gesprek beperkt tot één poging.
  5. `slashCommand` (een klik op een `/commando` in de tekst van een pane) geldt alleen voor een Claude-pane. In een Codex-pane is zo'n tekst geen link, zodat er geen Claude-schrijfwijze op de prompt van Codex komt.
- **Eerste check vóór de tests.** Controleer de geïnstalleerde versie. Gebruik in tmux een eigen socket, een vertrouwde proefmap en een aparte Codex-configuratie met onschadelijke proefhooks. Controleer de startopties van KTD2 voor een verse start, hervatten op id en het laatste gesprek.
  - Controleer een onbekende UUID en `resume --last` in een lege map. Beide routes moeten precies één bruikbare verse pane opleveren. Controleer bij Escape de `Interrupt`-hook en het gedrag van subprocessen.
  - Maak geschiedenis met een interactieve sessie, een andere bron, een subagent en een andere werkmap. Vergelijk de keuze van `resume --last` met KTD5 vóór de eerste prompt. Test de configuratie met een al bezette id. Laat in dat geval de app geen automatische mapkeuze doen.
  - Beproef een maplink en een pad met spaties. Controleer de werkmap en of de CLI bij hervatten de juiste map en het juiste gesprek kiest.
  - Vergelijk de eerste start, de start na handmatige beoordeling en de start na wijziging van één hook. Een onbeoordeelde projecthook mag niet draaien. Controleer wat Codex onthoudt en laat startschermen volledig aan HP over.
  - Hervat één gesprek naast een vers gesprek in dezelfde map. Geef elke pane een eigen id. Controleer per prompt de regels voor sessie, bezig en wachten in het proefbestand. Controleer dat een subagent het gesprek van de pane niet vervangt.
  - Leg in plan-modus voor een vraag en voor `Implement this plan?` vast welke gebeurtenissen vóór het antwoord optreden. Controleer ook `PreToolUse` en de terugkeer naar bezig. Ontbreekt een betrouwbaar signaal, geef de schermvoorbeelden aan U3 en toets de vervangende waarneming in U7.
  - Meet bij `/clear` op een lege prompt, bij een gevulde prompt en tijdens werk hoe een geslaagde reset herkenbaar is vóór een volgend bericht. Een geweigerde reset mag de gesprekskoppeling niet wissen. Sluit alleen de eigen proefsessies.
- **Patterns to follow:** `LaunchSpecTests.swift` en `HookSettingsTests.swift`.
- **Test scenarios:**
  - Een vers Codex-slot gebruikt de rechten van R191, een eigen procesomgeving en de gevalideerde project- en update-instellingen. Geen startvariant bevat de vlag die hookbeoordeling overslaat.
  - Een gevalideerde UUID levert hervatten op dat id op. Valt de sessie tussen controle en start weg, controleer dan één verse start.
  - Een id dat geen UUID is (`x; rm -rf ~`) komt niet in het commando; het slot start vers.
  - Test `continueLast` met de keuze uit de eerste proef. Een onveilige automatische keuze geeft nooit een ongecontroleerde `resume --last`.
  - Een projectpad `/tmp/mijn tuin/o'neil` staat goed in het commando: het resultaat, door `zsh -c 'printf %s …'` gehaald, geeft de TOML-tekst met het pad letterlijk terug.
  - Controleer per gebeurtenis uit KTD3 de TOML-instelling en de regel die de hook schrijft. Een andere pane-id wijzigt de hookdefinitie niet.
  - Het commando voor Claude is byte voor byte gelijk aan nu.
  - De omgeving van een Codex-pane bevat `MAESTRO_PANE` en `MAESTRO_EVENTS`.
- **Verification:** de eerste check is gedaan en beschreven in het bouwverslag; alle scenario's groen in `swift test`.

### U3. CodexScreen: schermlezer

- **Goal:** van de schermrijen van een Codex-pane zeggen of Codex invoer neemt en welke keuze er staat.
- **Requirements:** R195, R197, R199; KTD3, KTD4, KTD6.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/CodexScreen.swift`, `Tests/MaestroCoreTests/CodexScreenTests.swift`, `Tests/MaestroCoreTests/AttentionTests.swift`.
- **Approach:** laat `CodexScreen` de actuele invoermogelijkheid, de keuze en de bewezen toetsen opleveren. Geef de vraagstap en relevante planinhoud mee bij het bepalen van de inhoudelijke vingerafdruk. U8 koppelt die aan de concrete vraag van KTD6.
- **Execution note:** controleer eerst in tmux (eigen socket, scratch-map, plan-modus) de reeks voor het vrije veld: pijl omlaag tot `None of the above`, plakken, Enter. Komt de tekst als antwoord aan, dan geeft de lezer die pijlen als `freeTextKey`. Zo niet, test dan dat vrije invoer uit staat en geen toets weggaat. Kijk in dezelfde sessie naar twee dingen die niet zijn vastgesteld. Eén: wat een cijfer doet op de laatste van meerdere vragen (`enter to submit all`). Verstuurt het niet meteen, dan wordt die laatste vraag 'Beantwoord op de Mac'. Twee: hoe een vraag met aanvinkvakjes eruitziet. Neem dat scherm op als test met de uitkomst 'Beantwoord op de Mac'; lukt het niet om er een te krijgen, meld dat in het bouwverslag.
- **Patterns to follow:** `ChoiceScreenTests.swift`. Gebruik geanonimiseerde rijen met het versienummer uit de proef van U3. Vergelijk bij integratie met de waarnemingen uit U2.
- **Test scenarios:**
  - Het gewone scherm (lijn, `› Ask Codex to do anything`, lijn, statusregel `GPT-… high · /private/tmp/demo-garden`, hintregel): `ready`, niets te kiezen.
  - Het startbeeld met alleen `? for shortcuts` onder de lijn: niet `ready`.
  - Het gewone scherm tijdens een beurt (`• Working (5s • esc to interrupt)`): `ready`.
  - Het gewone scherm met tekst op de prompt en een lege hintregel: `ready`.
  - 'Update available', 'Folder access' en 'Hooks need review': niet `ready`, 'Beantwoord op de Mac'.
  - Een open `$`-lijst (`enter insert · esc close`): niet `ready`.
  - Controleer de toestand na plakken op een smal en breed scherm. Onderscheid een prompt, een gedeeltelijk getekend scherm en een plangoedkeuring die vóór Enter verschijnt.
  - Vraag `Question 1/1` met `Red`, `Green`, `Blue`, `None of the above`: een keuze met die vier labels, de vraagtekst, en optie 2 geeft de toets `2`. Covers AE5.
  - Vraag `Question 1/2`: de stap is 'Vraag 1 van 2'.
  - Dezelfde vraag met `›` op optie 3: het vrije veld vraagt één pijl omlaag (als de execution note het bevestigde).
  - Het notitieveld van een vraag (`tab or esc to clear notes | enter to submit answer`): 'Beantwoord op de Mac'.
  - `Implement this plan?` met drie opties: een keuze zonder vrij veld.
  - De kiezer van `/model`, de wachtrij-vraag (`enter submit   ⌃] skip`) en het paneel van `/status`: 'Beantwoord op de Mac'.
  - Dezelfde vraag opnieuw tekenen geeft dezelfde inhoudelijke vingerafdruk. Dezelfde labels op een andere stap of boven een ander plan geven een andere vingerafdruk. Een afgekapt plan zonder onderscheidend kenmerk is alleen op de Mac te beantwoorden. Covers AE6.
  - De tekst `Implement this plan?` midden in de chat, met het gewone scherm eronder: niets te kiezen.
  - Een leeg scherm en een scherm met alleen lege rijen: niet `ready`, niets.
  - Laat bij een lopende beurt een vraag verschijnen met en zonder bijbehorende hook. Controleer met `AttentionTracker` één overgang, ook bij dubbel signaal en bij hetzelfde scherm na een projectwissel. Na hervatting kan een nieuwe vraag weer aandacht vragen.
- **Verification:** alle scenario's groen in `swift test`.

### U4. Codex-gesprekken lezen

- **Goal:** de chat, de laatste beurten en de vingerafdruk van een Codex-gesprek, achter dezelfde ingang als voor Claude.
- **Requirements:** R192, R196, R197. KTD5, KTD7.
- **Dependencies:** U1.
- **Files:** `Sources/MaestroCore/CodexTranscriptReader.swift`, `Sources/MaestroCore/TranscriptReader.swift`, `Tests/MaestroCoreTests/CodexTranscriptReaderTests.swift`.
- **Approach:**
  1. `TranscriptReader` krijgt bij `read(projectPath:sessions:)`, `chat` en `file` de agent erbij, met Claude als standaardwaarde, en geeft een Codex-gesprek door aan de nieuwe lezer. Door de standaardwaarde blijven de aanroepen in `SummaryWriter.swift` en `PhoneServer.swift` compileren tot U6 en U8 ze aanpassen. `ReverseLines` wordt intern in plaats van privé, zodat de nieuwe lezer hem hergebruikt.
  2. De map met gesprekken is een parameter (standaard `~/.codex/sessions`), zodat de tests een tijdelijke map gebruiken.
  3. Gebruik één herkomstcontrole voor hervatten, chat en samenvatting. Geef `ChatCache` naast het gesprek de agent en projectmap mee. Doe het bestandswerk buiten de hoofdthread.
- **Patterns to follow:** `TranscriptReaderTests.swift` bouwt bestanden op uit losse JSON-regels in een tijdelijke map.
- **Eerste check.** Vergelijk twee interactieve CLI-proefgesprekken in verschillende werkmappen met een sessie uit een andere bron. Stel vast welke metadata de id, CLI-herkomst en werkmap bewijzen, ook na hervatten via een maplink. Controleer expliciet `source` met een editor- en subagentsessie naast de CLI. Als U2 de automatische mapkeuze uitsluit, controleert U7 bij integratie de selectie via U4. Ontbreekt betrouwbaar bewijs, stop de afhankelijke stap. Controleer het formaat van KTD7, de rollen, de ids en de weergave van een vraag buiten plan-modus. Gebruik bij een vraag in een tool-aanroep uitsluitend aantoonbaar zichtbare vraagtekst. Noteer bestandsgrootte, langste regel en geheugengebruik bij teruglezen. Test ook een regel groter dan een blok en een bestand groter dan de chatgrens.
- **Test scenarios:**
  - Een bestand met één `UserMessage` en één `AgentMessage` (`final_answer`) geeft twee chatberichten, afzender `user` en `claude`, met de tijd van de regel.
  - Een `AgentMessage` met `phase` `commentary` staat in de chat en niet in de beurten voor de samenvatting.
  - Regels `session_meta`, `response_item` met rol `developer`, `reasoning`, `token_count` en een `response_item` van rol `user` met AGENTS.md-tekst geven geen bericht.
  - Een `Plan`-item geeft een bericht van Codex met de plantekst.
  - Een `UserMessage` met een skill-deel geeft de getypte tekst (`$hp:deepen-plan`), niet de inhoud van de skill.
  - Een regel `compacted` met oude berichten erin geeft geen berichten.
  - Een geldige sessie in `2026/12/16/` levert via een maplink naar hetzelfde project dezelfde berichten. Een verdwenen sessie geeft geen inhoud.
  - Test met dezelfde opgegeven UUID in twee projecten, ook met een gevulde cache. Verkeerde map, afwijkende metadata, dubbele kandidaten, een ander brontype en een bestandslink buiten de sessiemap geven geen berichten. Vervang een eerder geldig bestand en herhaal.
  - Controleer bij de keuze op map een recentere sessie van een editor, een subagent en een gesprek dat aan een andere pane toebehoort. Geen van deze drie mag de gekozen CLI-sessie vervangen.
  - Een regel van 800 KB zonder een van de drie zoekteksten wordt niet gedecodeerd (de lezer blijft binnen zijn grens).
  - Kapotte JSON op één regel wordt overgeslagen; de rest komt door.
  - De vingerafdruk verandert na een nieuw bericht en niet na een nieuwe regel `token_count`.
  - De Claude-lezer geeft voor een Claude-gesprek hetzelfde als nu.
- **Verification:** alle scenario's groen in `swift test`.

### U5. CodexSkills en omzetten

- **Goal:** weten welke skills Codex kent en een commando van de balk omzetten naar de schrijfwijze van Codex.
- **Requirements:** R200, R201; KTD8, KTD9.
- **Dependencies:** geen.
- **Files:** `Sources/MaestroCore/CodexSkills.swift`, `Sources/MaestroCore/CommandBar.swift`, `Tests/MaestroCoreTests/CodexSkillsTests.swift`, `Tests/MaestroCoreTests/CommandBarTests.swift`.
- **Eerste check.** Gebruik twee onschadelijke plannen met herkenbare namen in een afgeschermde proefmap. Geef beide plannen YAML-frontmatter en een sectie `## Implementation Units`. Zorg dat de proefmap een `docs/doel.md` en `docs/architecture.md` bevat. Bekijk welke namen en bronpaden Codex voor de ingestelde knoppen kent. Controleer in de interactieve CLI dat `$hp:deepen-plan ` met afsluitende spatie en daarna Enter de juiste `SKILL.md` laadt. Herhaal met het pad van het oudere plan als argument, inclusief spaties. Controleer de geladen vervolgskill en het geopende bestand. Een antwoord waarin het model alleen de naam herhaalt geldt niet als bewijs.
- **Approach:** houd het vinden van namen en bronpaden gescheiden van de pure omzetting in `CommandBar.codexForm`. Vergelijk de ingestelde knoppen in beide richtingen met de CLI-lijst van de proef. Controleer ontbrekende en onverwachte namen, maplinks en dubbelzinnige paden. Herhaal de proef vanaf beide apparaten zodra de balken zijn gekoppeld.
- **Patterns to follow:** `CommandBarTests.swift`; `PhoneUploadTests.swift` voor een tijdelijke map.
- **Test scenarios:**
  - Een map `find-skills/SKILL.md` geeft de skill `find-skills`.
  - Een maplink `hp-plugin` naar `…/plugins/tuin/skills` met ernaast `.claude-plugin/plugin.json` (`"name": "tuin"`) en daarin `snoeien/SKILL.md` geeft `tuin:snoeien`.
  - Een maplink naar een verzameling zonder `plugin.json` geeft de kale naam.
  - Een `plugin.json` zonder `name` of met kapotte JSON geeft de kale naam.
  - De map `web_fetch` met `name: web-fetch` levert `web-fetch`. Gebruik voor een ontbrekende naam het in de eerste check bewezen gedrag.
  - Een geïnstalleerde skill in een diepere verzameling en een plugin achter een maplink volgen KTD8. Test een verwijzing naar een bovenliggende map zonder eindeloos doorlopen.
  - Twee links naar dezelfde skill tellen eenmaal. Bij twee verschillende bronnen met dezelfde naam kiest Maestro geen willekeurige bron.
  - Een map die niet bestaat geeft een lege verzameling, geen fout.
  - Een dode maplink wordt overgeslagen.
  - `/tuin:snoeien` met die skill bekend wordt `$tuin:snoeien ` (met spatie). Covers AE1.
  - `/tuin:snoeien docs/plan.md` wordt `$tuin:snoeien docs/plan.md`.
  - Argumenten met dubbele spaties, aanhalingstekens en een `=` blijven letterlijk staan. Shift-klik voegt precies één spatie toe, zonder Enter.
  - `/clear` blijft `/clear`.
  - `/model opus` en `/tuin:onbekend` geven niets. Covers AE2.
  - `/snoeien` geeft niets als alleen `tuin:snoeien` bestaat.
  - `commit en draai daarna publish.sh` gaat ongewijzigd.
  - Een leeg commando en alleen `/` geven niets.
- **Verification:** alle scenario's groen in `swift test`. Bewijs geladen skill, bronpad en ontvangen argumenten. De volledige AE1-proef volgt na samenvoeging van de Mac- en telefoonbediening.

### U6. Samenvatting telt Codex mee

- **Goal:** de samenvatting en zijn vingerafdruk gebruiken de gesprekken van alle agent-panes.
- **Requirements:** R196, R203. KTD1, KTD5, KTD7.
- **Dependencies:** U1, U4.
- **Files:** `Sources/MaestroCore/SummaryWriter.swift`, `Sources/MaestroCore/ProjectSummary.swift`, `Tests/MaestroCoreTests/SummaryWriterTests.swift`, `Tests/MaestroCoreTests/ProjectSummaryTests.swift`.
- **Approach:** laat `SummaryWriter.conversations(of:)` per slot eerst het actuele gesprek met echte berichten gebruiken en anders de bewaarde bron uit KTD5. Een ontbrekend Codex-gesprek mag nooit een willekeurig Claude-gesprek opleveren. Behoud de bestaande zoekregel voor oudere Claude-projecten zonder verwijzingen. Schrijf zodra Codex voorkomt per kop de pane-naam en per antwoord de agent. Gebruik voor elk geselecteerd gesprek de gevalideerde bron en het laatste echte bericht in de vingerafdruk. Behoud de bestaande vorm voor uitsluitend Claude. Alleen `LockedClaude` schrijft de samenvatting voor HP.
- **Patterns to follow:** `SummaryWriterTests.swift`.
- **Test scenarios:**
  - Een project met een Claude- en een Codex-gesprek geeft materiaal met beide, elk onder zijn eigen kop.
  - Een nieuw bericht in het Codex-gesprek verandert de vingerafdruk; zonder nieuw bericht blijft hij gelijk en volgt er geen aanroep.
  - Sluit een gemengd project af en herstart vóór de vertraagde samenvatting. De oude gesprekken staan in de invoer voor Claude, terwijl de telefoon lege chats toont. Test de bronkeuze hier in Core en de volledige route na samenvoeging van U6–U8.
  - Herhaal met uitsluitend Codex en een ouder Claude-bestand in dezelfde map. Zonder geldige Codex-bron komt geen gesprek in de samenvatting. Een leeg nieuw gesprek vervangt het laatste werk niet. Het eerste echte bericht van de nieuwe sessie doet dat wel.
  - Een ongewijzigd Claude-project zonder aparte samenvattingsbron geeft hetzelfde materiaal en dezelfde vingerafdruk als nu. Bij alleen Codex staat boven het antwoord ‘Codex’ en bij het gesprek de juiste pane-naam.
- **Verification:** alle scenario's groen in `swift test`.

### U7. Mac-app: panes, menu, balk, Janitor, afsluiten

- **Goal:** op de Mac draait, start, heet en reageert een Codex-pane zoals de requirements zeggen.
- **Requirements:** R186, R187, R188, R189, R190, R192, R193, R194, R195, R196, R200, R201, R202, R203; KTD3, KTD4, KTD5, KTD9, KTD10, KTD12.
- **Dependencies:** U1, U2, U3, U4, U5.
- **Files:** `Sources/Maestro/SessionManager.swift`, `Sources/Maestro/MainWindowController.swift`, `Sources/Maestro/PaneContainerView.swift`, `Sources/Maestro/CommandBarView.swift`, `Sources/Maestro/AppDelegate.swift`, `Sources/Maestro/TerminalPaneView.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/MaestroCore/IssueRouting.swift`, `Tests/MaestroCoreTests/IssueRoutingTests.swift`.
- **Approach:**
  1. `AppDelegate` zoekt bij de start welke agents er staan (KTD12) en leest `CodexSkills`.
  2. `SessionManager`: de spec van een slot komt uit de agent en de start van U1. `addPane` neemt de agent mee. Een slot waarvan de agent ontbreekt krijgt de pane met de melding van KTD12; `processTerminated` haalt dat slot niet weg. De tekst bij een gestopte agent noemt de agent. Controleer bij hervatten de gereserveerde id en de herkomst uit U4. Koppel alleen een bevestigde eigen sessie aan de pane. Hercontroleer na het lezen of die processtart en het slot nog bij elkaar horen. Sla bij handmatig splitsen en sluiten eerst de voorgenomen indeling op. Wijzig daarna de levende panes. Houd een al beëindigd proces bij een opslagfout zichtbaar als gestopt slot.
  3. Verbind `SessionManager.send` en `TerminalPaneView.submit` met KTD4. Geef de aanroeper onderscheid tussen klaargezet, verzonden en afgebroken. Laat `AppDelegate` het scherm en de hooks volgens KTD3 samenbrengen. Controleer bij de eerste app-proef of schermwijzigingen ook buiten beeld doorkomen.
  4. De +: bij meer dan één geïnstalleerde agent een `NSMenu` op de knop, met de pane en de agent in `representedObject`, zodat de keuze bij de aangeklikte pane hoort en niet bij de pane met focus. Bij alleen Claude, en in de shell-kolom, direct een pane zoals nu. Cmd+D geeft de agent van de pane met focus.
  5. `PaneContainerView` toont de naam van KTD10 als label.
  6. Laat `runCommand` de agent van de actieve pane gebruiken voor beschikbaarheid en verzending. Voer KTD9 eenmaal uit en laat `CommandBarState` bij focuswisseling de balk bijwerken. Een geannuleerde Enter en Shift-klik laten het gesprek intact.
  7. Kies in `openIssue` eenmaal de onderste beschikbare Claude-pane. Gebruik dezelfde pane-id voor het klaarzetten, de focus en het antwoord van `IssueOpening`. Hercontroleer bij uitgestelde invoer de pane-id en het gekozen issue. Zonder Claude blijft het issue op de Mac zichtbaar met ‘Deze opdracht heeft een Claude-pane nodig’ via `info.setMessage`. Geef dit geval apart door aan `PhoneBridge.openIssue` en houd de switch in U7 volledig. U8 levert de definitieve JSON uit de API-tabel.
  8. Laat `clearAndStop` de indeling van KTD5 opslaan voordat de sluitacties beginnen. Laat `SessionManager.remember` tijdens het afsluiten geen gesprek terugschrijven. Geef bij mislukte opslag ook via `PhoneBridge.close` een fout terug. De huidige helper `onKnownProject` geeft na de actie altijd succes terug.
- **Execution note:** dit zit in de executable target en heeft geen unit tests. Controleer in de gebouwde app met een test-supportfolder, volgens `docs/solutions/workflow-issues/verify-the-app-from-an-agent-with-a-test-support-folder-2026-11-29.md`. Het menu op de + kan een agent niet bedienen; dat controleert HP met de hand.
- **Patterns to follow:** `MainMenu.swift` met `moveFocus` voor `representedObject`; `JanitorClient.swift` voor de testvariabele; `IssueRoutingTests.swift`.
- **Test scenarios:**
  - Test in `IssueRoutingTests.swift` Claude boven Codex, een ontbrekende Claude en een indeling met alleen Codex. Controleer ook dat een vervangen pane geen late Janitor-opdracht krijgt. Covers AE7.
  - Covers AE3. Herhaal de proef met een verborgen project en gesloten telefoonapp. Speel bij een vraag en plangoedkeuring zowel het ontbrekende als het dubbele signaal na. Controleer de pane-id van de ene overgang, rand, tile, wachtlijst, Glass en aanroep van `notifyWaiting`. Controleer hervatting na antwoord en het opruimen bij sluiten.
  - Open na plakken en vóór Enter een goedkeuring, wissel van proces of typ lokaal. Geen Enter bereikt de nieuwe toestand. Een geannuleerde clear en Shift-klik behouden het gesprek.
  - Testrun met `MAESTRO_CODEX` op een pad dat niet bestaat: de Claude-pane start, de Codex-pane toont de melding, en `projects.json` houdt het Codex-slot. Covers AE8.
  - Covers AE4. Herstart met drie eigen gesprekken. Sluit daarna af terwijl een late Codex-sessieregel binnenkomt en Claude nog op een reset wacht. Herstart ook na het verstrijken van de drie seconden. Alle chats beginnen leeg en de indeling blijft behouden.
  - Laat opslaan mislukken op de Mac en via de telefoon. Geen enkel proces stopt of krijgt een reset. Probeer daarna opnieuw met een schrijfbaar bestand.
  - Simuleer een schrijffout bij splitsen en bij sluiten van een pane. Na de fout komen volgorde en aantal plaatsen op de Mac overeen met de bewaarde indeling. Controleer ook een proces dat zelf stopt.
  - Testrun: een klik op een commando terwijl Codex zijn `/model`-kiezer open heeft, typt niets.
- **Verification:** de testrun-scenario's zijn gedaan en beschreven; `swift test` is groen; HP heeft het menu op de + gezien (AE1, AE2).

### U8. Telefoon: API, bridge, server

- **Goal:** de telefoon-API geeft een Codex-pane als chat met keuzes, namen en grijze knoppen, en stuurt naar Codex wat de regels toestaan.
- **Requirements:** R189, R197–R203. KTD4–KTD7, KTD9–KTD11.
- **Dependencies:** U3, U4, U5, U7.
- **Files:** `Sources/MaestroCore/PhoneAPI.swift`, `Sources/Maestro/PhoneBridge.swift`, `Sources/Maestro/PhoneServer.swift`, `Tests/MaestroCoreTests/PhoneAPITests.swift`, `Sources/MaestroCore/ChoiceScreen.swift`, `Sources/MaestroCore/PushThrottle.swift`, `Sources/MaestroCore/WebPush.swift`, `Tests/MaestroCoreTests/ChoiceScreenTests.swift`, `Tests/MaestroCoreTests/PushThrottleTests.swift`, `Tests/MaestroCoreTests/WebPushTests.swift`.
- **Approach:**
  1. Pas de berichten in `PhoneAPI` aan volgens de API-tabel. Verplaats de private `PushPayload` uit `PhoneBridge.swift` naar Core. Geef het werkelijk gekozen Janitor-doel terug. Gebruik bij afwezigheid van Claude de berichtvariant zonder pane.
  2. Laat `PhoneBridge` bij tonen en handelen dezelfde actuele schermlezer gebruiken. Een Codex-prompt kan al bruikbaar zijn vóór de eerste sessieregel. Laat `ChoiceScreen.decide` onderscheid maken tussen tekst, knop en keuze. Controleer bij een antwoord de oorspronkelijke identiteit uit KTD6. Reserveer de actie vóór de eerste toets. Verwerk elke volgende stap op de hoofdthread en stop bij lokale tussenkomst, gelijktijdige invoer, afsluiten of vervangen.
  3. Laat `PhoneServer` de chat en links buiten de hoofdthread ophalen. Laat de route voor vertraagde invoer asynchroon op het eindresultaat wachten. De huidige synchrone actie geeft al antwoord vóór de vertraagde Enter. Geef pas succes terug als de gevraagde stappen uitgevoerd zijn.
  4. Geef de actuele pane-id door aan `PushThrottle` en `WebPush.topic`. Registreer een bekeken pane pas nadat de server de bijbehorende pane heeft gevonden.
- **Eerste controle met de gebouwde app** — probeer een foto en een bestand met spaties. Controleer of het pad zonder Enter op de bedoelde Codex-prompt komt en de Mac-focus blijft staan.
- **Patterns to follow:** `PhoneAPITests.swift` en `docs/solutions/workflow-issues/a-task-that-adds-a-phone-route-touches-phoneserver-2026-12-08.md`.
- **Test scenarios:**
  - De JSON van een home met 'Claude 1' en 'Codex 1' heeft per pane `name`, `agent` en `paneID`, en per commando `codex`.
  - De JSON van een pane zonder agent (een shell) heeft geen `agent`.
  - Controleer de pushtekst ‘Codex 2 wacht op je’ en het id in de URL. Verplaats de pane binnen één minuut en hergebruik de oude plaats. Controleer tijdslimiet, onderdrukking en onderwerp afzonderlijk voor beide ids. Covers AE3.
  - Testrun met `curl`: `GET /api/pane` van een Codex-pane geeft de chat van zijn eigen gesprek.
  - Controleer de knop voor `/hp:deepen-plan`, de grijze modelknop, een verouderde index en een knop met gewone tekst. Bij een vraag verstuurt geen van deze knoppen een toets. Vrije tekst uit het invoerveld volgt uitsluitend de antwoordroute. Covers AE2.
  - Test een oude optie, dubbel tikken en een identieke volgende vraag voor beide agents. Verwacht 409 en geen extra toets. Herhaal met een veranderd plan en dezelfde goedkeuringslabels. Een upload die na clear aankomt wordt geweigerd en verwijderd. Covers AE6.
  - Controleer beide Janitor-antwoorden. De pane-id komt overeen met het doel van de voorinvulling. Zonder Claude ontbreken de pane en de invoer. Covers AE7.
  - Open `Implement this plan?` vóór plakken en in een tweede proef pas vóór Enter. Geen van beide acties keurt het plan goed. Meld het conflict aan de telefoon, behoud het concept en controleer ook een proceswissel tijdens de vertraging.
  - Wis via de balk en ververs de telefoon vóór de eerste nieuwe prompt. De eerdere chat blijft weg, ook na een late hook en na herstart. Bij afgebroken Enter blijft de oude chat juist zichtbaar.
- **Verification:** `swift test` groen. Leg de uitkomsten van de API-proeven vast.

### U9. Webapp: namen, grijze knoppen, pushlink

- **Goal:** de telefoon toont de namen van de server, maakt niet om te zetten knoppen grijs in een Codex-tab en opent een pushlink op de juiste pane.
- **Requirements:** R189, R197–R202. KTD6, KTD9–KTD11.
- **Dependencies:** geen; werkt tegen de gestubde API uit de tabel 'API'.
- **Files:** `Support/Web/app.js`, `Support/Web/sw.js`, `Support/Web/app.css`, `Tests/Web/conftest.py`, `Tests/Web/test_phone_agents.py`.
- **Approach:**
  1. Draai eerst de skill `modern-web-guidance`.
  2. `paneLabel` gebruikt `name` van de server en valt terug op de huidige tekst als het veld ontbreekt.
  3. Laat `commandButton` de getoonde index en opdracht meesturen. Schakel onbeschikbare knoppen en alle opdrachten bij een vraag uit. Ververs de knoppen bij wisseling van agent, pane-id, gespreksversie, vraag of lijst. Behoud kleuren en scheiders.
  4. Volg KTD11 bij een pushlink, ook als de app al open is. Laat de melding bij een gesloten pane staan tot HP zelf een andere bestemming kiest.
  5. `sw.js` toont `body` uit de payload en valt terug op 'Claude wacht op je'.
  6. De vaste teksten in `app.js` die Claude noemen (zoals 'Claude werkt...' en 'Bericht aan Claude') gebruiken de agent van de tab: in een Codex-tab staat er Codex.
  7. Open bij een Janitor-antwoord met pane de gecontroleerde Claude-tab. Blijf bij een antwoord zonder pane op de Janitor-pagina. Toon de melding naast het gekozen issue en behoud haar bij verversen.
  8. Bewaar bij het eerste teken de pane-id, gespreksversie en vraagsleutel bij het concept. Een verversing mag het concept nooit aan de nieuwste vraag koppelen. Toon bij verandering of 409 de oude tekst in een kopieerbaar veld zonder verzendknop, ook als de nieuwe vraag geen tekst toelaat. Geef de nieuwe vraag zo nodig een leeg veld. Verwijder alleen het succesvol verzonden concept of de tekst die HP zelf weggooit.
  9. Gebruik `textContent` voor alle tekst. Meld bij afbreken na plakken dat de invoer mogelijk op de Mac staat. Verstuur bij verbindingsverlies niets opnieuw.
- **Patterns to follow:** breid `Tests/Web/conftest.py` uit vanuit `HOME`, `PANE` en `CLAUDE_PANE`. Laat de testserver project, kolom én slot onderscheiden en per verzoek de pane en vraag kunnen wijzigen.
- **Test scenarios:**
  - Een project met 'Claude 1', 'Codex 1', 'Codex 2' toont die drie namen als tabs, vóór de shells en 'Bestanden'.
  - Controleer in de Codex-tab dat `opus` grijs blijft en geen verzoek veroorzaakt. `deepen` stuurt de originele opdracht met de juiste `buttonIndex`. Een getypte tekst heeft geen knopindex. Covers AE2.
  - In een gewone Claude-prompt zijn alle knoppen beschikbaar. Bij een vraag is ook een knop met gewone tekst uitgeschakeld.
  - De wachtlijst op de startpagina toont 'Codex 2' bij het project. Covers AE3.
  - Een pushlink met een pane-id dat in home op slot 1 staat, terwijl de link slot 2 noemt, opent slot 1.
  - Hergebruik het slot en de naam met een nieuwe pane-id. Toon het project en de sluitmelding. Open geen vervangende tab.
  - Wissel de pane tussen het antwoord van `/api/home` en `/api/pane`. Toon geen verkeerde chat. Controleer ook de link naar het plan en de terugkeer naar de bedoelde vraag. Covers AE5.
  - Vervang tijdens het typen de pane of de vraag. Test met een poll en met een 409 vóór die poll, ook bij identieke opties en de overgang naar een bevestiging zonder tekstveld. De oude tekst blijft kopieerbaar. De nieuwe vraag krijgt geen antwoord. Herhaal bij Claude. Covers AE6.
  - Een home zonder de nieuwe velden (oude server) toont de tabs met de oude namen en alle knoppen aan.
  - In een Codex-tab staat bij het invoerveld 'Bericht aan Codex', in een Claude-tab 'Bericht aan Claude'.
  - Controleer dat de gekozen Claude-tab klopt. Zonder Claude staan het geselecteerde issue en ‘Deze opdracht heeft een Claude-pane nodig’ na verversen samen in beeld. Er gaat geen invoer naar Codex. Covers AE7.
- **Verification:** `uv run --with pytest --with playwright pytest Tests/Web` groen.

### U10. Documentatie

- **Goal:** architectuur en doel beschrijven de twee agents.
- **Requirements:** alle; KTD1 tot en met KTD12.
- **Dependencies:** U6, U7, U8, U9.
- **Files:** `docs/architecture.md`, `docs/doel.md`.
- **Approach:**
  1. Leg in `docs/architecture.md` de waargenomen CLI-versie, de startopties, handmatige hookbeoordeling, signalen per scherm, invoercontrole, gespreksbestanden en skillselectie vast. Werk de tabel van MaestroCore, opslag, API en de gevallen waarin bediening op de Mac nodig is bij.
  2. `docs/doel.md`: de alinea over de rechterkolom, de + en Cmd+D, de commandobalk, Janitor, 'Afsluiten' en de telefoon in gewone taal bijwerken.
- **Test expectation:** none -- alleen documentatie.
- **Verification:** de beschrijving klopt met de samengevoegde code van U6 tot en met U9.

---

## Verification Contract

| Wat | Hoe | Wanneer |
|---|---|---|
| Swift-logica | `swift test` | U1 tot en met U8 |
| Webapp | `uv run --with pytest --with playwright pytest Tests/Web` | U9 |
| Codex in het echt | de eerste check van U2 en de execution notes van U3, U4 en U5, in een scratch-map met tmux op een eigen socket | U2, U3, U4, U5 |
| De gebouwde app | testrun met `MAESTRO_SUPPORT`, `MAESTRO_JANITOR`, `MAESTRO_PORT` en waar nodig `MAESTRO_CODEX`; `curl` voor de telefoonroutes | U7, U8 |
| Mac en iPhone | Controleer de + en AE1–AE3 en AE5 in een geïsoleerd proefproject met de gebouwde app. Gebruik voor de iPhone de beveiligde Tailscale-verbinding. | na samenvoeging U7–U9, met HP |

**Proef voor AE1.** Geef in beide balken dezelfde verdiepingsopdracht. Test per apparaat eenmaal zonder argument en eenmaal met een expliciet pad naar het oudere proefplan. Controleer het bronpad van de geladen skill en vervolgskill, de argumenten en het gekozen bestand. Accepteer bij elke proef een herkenbare bevinding. Zonder argument verandert alleen het nieuwste proefplan. Met pad verandert alleen het aangewezen plan. Laat Claude het gewijzigde bestand lezen in dezelfde projectmap. Gebruik voor de bouwknop een onschadelijke proef en controleer de ontvangen tekst.

**Proef met de echte telefoonserver.** Controleer na samenvoeging van U6–U9 de volledige webapp met het geïsoleerde proefproject en de Janitor-stub. Volg een push vóór en na verplaatsing, sluit de pane en hergebruik het slot. Herhaal AE6 met een concept en een gewone tekstknop. Controleer bij AE7 zowel de daadwerkelijke voorinvulling bij Claude als het zichtbare issue zonder Claude. Bevestig op de Mac welk proces invoer ontving.

Gebruik `MAESTRO_PORT` alleen voor lokale proeven. Gebruik voor de iPhone via Tailscale de normale login, een aparte testinstallatie met eigen pushabonnement en een `push-contact` in de testmap. Start zonder poortoverride als 7766 vrij is. Controleer de luisterende instantie en de unieke proefprojectnaam op de telefoon. Laat bij een bezette poort de persoonlijke instantie ongemoeid.

---

## Definition of Done

- Alle scenario's van U1 tot en met U9 bestaan als tests of als beschreven testrun en zijn groen; elke unit met testbare logica begon met een rode test.
- `swift test` en de webtests zijn groen op de samengevoegde branch.
- Na beoordeling van de hooks zijn twee gelijktijdige gesprekken aantoonbaar van hun eigen pane. AE3 slaagt ook als een vraag of plangoedkeuring geen hook geeft.
- AE1 werkt op beide apparaten. Een gewijzigde prompt vóór Enter geeft geen onbedoeld antwoord of gewist gesprek.
- AE4 slaagt na gewoon herstarten en na Afsluiten. De chat begint na Afsluiten leeg en de samenvatting blijft het laatste werk van elke agent beschrijven. Een verkeerde map, dubbele id of late hook geeft geen toegang tot een ander gesprek.
- AE5–AE7 slagen tegen de echte telefoonserver. Een verplaatste pane blijft bereikbaar. Een vervanger krijgt geen antwoord. Een oud concept blijft kopieerbaar. Janitor zonder Claude laat het issue met de melding zien.
- Een `projects.json` van voor deze wijziging laadt ongewijzigd.
- In `~/.codex` staat niets wat Maestro heeft geschreven.
- `docs/architecture.md` en `docs/doel.md` zijn bijgewerkt.
- Geen code van verlaten pogingen in de diff.
