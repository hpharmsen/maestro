---
title: Codex naast Claude in Maestro - Requirements
type: feat
date: 2026-12-15
topic: meer-harnesses
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
input_source: prompt
input_text: |
  Ik wil naast Claude Code ook andere harnesses/modellen kunnen draaien vanuit Maestro. In eerste instantie Codex.
  Help me nadenken over wat wijsheid is. Ik denk nu aan bij het opstarten van een extra 'Claude code' window kunnen kiezen tussen de geïnstalleerde mogelijkheden. Het doel is: kunnen plannen met de een en dan deepen-plan met de ander draaien en /hp:build weer met de volgende.
---

# Codex naast Claude in Maestro - Requirements

## Goal Capsule

**Doel:** HP kan binnen één project verschillende stappen van de hp-workflow met verschillende modellen doen. Bijvoorbeeld `/hp:plan` met Claude, `/hp:deepen-plan` met Codex (op zijn ChatGPT Plus-abonnement, dus zonder per token te betalen) en `/hp:build` weer met Claude. Hij volgt en bedient dat werk op de Mac en op de telefoon.

**Middel:** De rechterkolom van Maestro kan naast Claude-panes ook Codex-panes hebben. Bij een nieuwe pane kiest HP via de + welke van de twee. Een Codex-pane krijgt dezelfde behandeling als een Claude-pane: wacht-signaal, gesprek onthouden, telefoon-chat met keuzeknoppen, commandoknoppen en meetellen in de samenvatting.

**Product-autoriteit:** HP, enige gebruiker.

**Open blockers:** geen.

## Product Contract

### Summary

Een Claude-pane heet voortaan een agent-pane: een pane in de rechterkolom waarin Claude Code of Codex draait. De + rechtsboven in een pane opent een klein menu met de geïnstalleerde agents. Cmd+D geeft meteen een nieuwe pane van dezelfde soort als de pane met focus. Maestro onthoudt per pane welke agent erin draait, ook voor de eerste pane van een project. Codex start zonder toestemmingsvragen en zonder sandbox, zoals Claude nu met `--dangerously-skip-permissions`. Alles wat Maestro nu voor een Claude-pane doet (oranje rand, geluid, pushmelding, gesprek hervatten na een herstart, chat op de telefoon met keuzeknoppen, materiaal voor de samenvatting) werkt ook voor een Codex-pane. `commands.txt` blijft in de schrijfwijze van Claude. Stuurt HP een knop naar een Codex-pane, dan zet Maestro het commando op dat moment om naar de schrijfwijze van Codex: `/hp:deepen-plan` wordt `$deepen-plan`. Een knop zonder Codex-tegenhanger, zoals `/model opus`, is in een Codex-pane grijs.

### Problem Frame

HP heeft naast zijn Claude-abonnement een ChatGPT Plus-abonnement. Codex CLI draait op dat abonnement. Een tweede model laat een plan van het eerste nakijken en verdiepen, en vangt zo blinde vlekken. Nu draait HP Codex in een losse terminal, buiten Maestro. Daar ziet hij niet wanneer Codex klaar is, het gesprek is na een herstart weg, en op de telefoon ziet hij alleen schermtekst zonder chat, keuzeknoppen of melding.

Maestro is op veel plekken op Claude Code gebouwd: de hooks voor wachten en bezig, `--resume` voor het gesprek, de gespreksbestanden in `~/.claude/projects/` voor de samenvatting en de telefoon-chat, en de schermtekst van Claude voor keuzeknoppen. Codex heeft van al die onderdelen een eigen versie (hooks in `~/.codex/hooks.json`, `codex resume <id>`, gesprekken in `~/.codex/sessions`). Elk onderdeel moet dus een tweede uitvoering krijgen.

Ook de commandobalk is op Claude gebouwd. De knoppen in `commands.txt` roepen skills aan als `/hp:build`, en Codex kent die schrijfwijze niet: daar is het `$build`. Zonder omzetting werkt de knop `deepen`, de kern van de doel-workflow, niet in een Codex-pane.

### Key Decisions

- **Eerst alleen Codex, met de volle behandeling.** (session-settled: user-approved, gekozen boven 'alleen draaien' en 'draaien plus wacht-signaal'.) Wacht-signaal, gesprek onthouden en telefoon-chat met keuzeknoppen horen er meteen bij. Governs R187-R199.
- **Kiezen via de +, Cmd+D houdt de soort aan.** (session-settled: user-approved, gekozen boven 'altijd een keuze' en 'aparte sneltoetsen'.) Governs R187, R188.
- **De agent per pane wordt onthouden, ook in de eerste pane.** (session-settled: user-approved, gekozen boven 'eerste pane altijd Claude' en 'standaard per project'.) Governs R190.
- **Codex draait zonder vragen en zonder sandbox.** (session-settled: user-approved, gekozen boven 'Codex-instelling volgen'.) Governs R191.
- **De skill regelt de overdracht tussen agents.** (session-settled: user-approved.) De agents delen alleen de projectfolder. Welk plan `$deepen-plan` of `/hp:build` pakt, bepaalt de skill zelf (zonder argument het laatste plan uit `docs/plans/`). Maestro geeft geen pad, samenvatting of gesprek mee. Een tweede manier van plan kiezen in Maestro zou kunnen afwijken van de regels in de skill. Governs R200.
- **De samenvatting blijft Claude's werk, en Codex-gesprekken tellen mee als materiaal.** (session-settled: user-approved.) Governs R196.
- **Maestro zet commando's automatisch om bij het sturen naar Codex.** (session-settled: user-approved, gekozen boven 'per knop een tweede commando in commands.txt' en 'niets omzetten'.) `commands.txt` blijft één lijst in de schrijfwijze van Claude. Maestro weet welke skills Codex kent uit `~/.agents/skills` en zet een commando pas om op het moment van sturen. Governs R200, R201.
- **Janitor blijft bij Claude.** (session-settled: user-approved.) Het klaarzetten van `/janitor <nr>` gaat altijd naar een Claude-pane. Governs R202.
- **De hp-skills bereiken Codex buiten Maestro om.** (session-settled: user-approved.) Codex leest skills uit `~/.agents/skills`, waar maplinks naar de skillmappen van Claude staan. Maestro leest die map, maar beheert hem niet. Governs scope boundaries.

### Requirements

**Een agent kiezen**

- R186. Maestro kent twee agents: Claude Code en Codex. Een agent waarvan het programma niet op de Mac staat, verschijnt nergens als keuze.
- R187. De + rechtsboven in een agent-pane opent een klein menu met de geïnstalleerde agents. Een keuze zet direct onder die pane een nieuwe pane met die agent en een leeg gesprek, in de projectfolder. Escape of naast het menu klikken laat de indeling zoals hij was. Staat alleen Claude op de Mac, dan geeft de + meteen een Claude-pane, zonder menu. De grens van drie panes in de rechterkolom blijft gelden, welke agents er ook in draaien.
- R188. Cmd+D en 'Splits pane' in een agent-pane geven een nieuwe pane met dezelfde agent als de pane met focus. In de shell-kolom verandert niets.
- R189. Elke agent-pane laat zien welke agent erin draait, op de Mac en als naam van de tab op de telefoon. Panes met dezelfde agent zijn genummerd van boven naar beneden, dus twee Codex-panes heten 'Codex 1' en 'Codex 2'. Pushmeldingen en de wachtlijst gebruiken dezelfde naam.

**Onthouden en starten**

- R190. Maestro onthoudt per pane welke agent erin draait, samen met het gesprek, ook na een herstart van de app. De eerste pane van een project is dus niet altijd Claude: sluit HP de Claude-pane en houdt hij een Codex-pane over, dan start het project daarna met Codex bovenaan. Een indeling die Maestro bewaarde voordat er een agentkeuze was, bestaat uit Claude-panes.
- R191. Codex start in de projectfolder zonder toestemmingsvragen en zonder sandbox (`--dangerously-bypass-approvals-and-sandbox`), net zoals Claude nu met `--dangerously-skip-permissions`.
- R192. Een Codex-pane met een onthouden gesprek hervat dat eigen gesprek, ook als er meer Codex-panes in hetzelfde project zijn. Een pane neemt nooit het gesprek van een andere pane over. Is het onthouden gesprek weg, dan start een nieuw gesprek in plaats van een dode pane. De eerste pane zonder onthouden gesprek hervat het laatste Codex-gesprek van die folder, zoals Claude nu met `--continue`.
- R193. Enter in de laatste pane van de kolom, nadat de agent stopte, start dezelfde agent opnieuw.
- R194. Staat het programma van een onthouden agent niet meer op de Mac, dan meldt die pane wat er ontbreekt. De andere panes van het project starten gewoon.

**Wachten en bezig**

- R195. Een Codex-pane gaat op bezig als HP iets stuurt of Codex een tool gebruikt, en op wachten als Codex klaar is met zijn beurt of op een antwoord van HP wacht (een vraag, een goedkeuring). Wachten geeft dezelfde oranje rand, hetzelfde Glass-geluid, dezelfde tile-status, dezelfde plek in de wachtlijst en dezelfde pushmelding als bij Claude. Bezig en wachten horen bij de pane zelf: werkt Claude door terwijl Codex wacht, dan krijgt alleen de Codex-pane de rand. Werk dat wacht tot een pane invoer aanneemt (de commandobalk, 'Afsluiten') wacht bij een Codex-pane ook tot Codex klaar is om invoer te nemen, en typt nooit in een opstartscherm of dialoog van Codex.

**Samenvatting**

- R196. De samenvatting van een project gebruikt de gesprekken van alle agent-panes als materiaal, Codex-panes inclusief. Claude blijft de samenvatting schrijven. Ook de vingerafdruk die bepaalt of er een nieuwe samenvatting nodig is, telt Codex-gesprekken mee. De samenvatting is voor HP en gaat niet als invoer naar een agent.

**Telefoon**

- R197. Een Codex-pane is op de telefoon een chat zoals een Claude-pane: de laatste berichten van het eigen gesprek, links naar projectbestanden, een invoerveld met de + voor een foto of bestand, en de commandoknoppen (met de omzetting van R200 en de grijze knoppen van R201). Staat er in Codex een keuze op het scherm (een vraag of een goedkeuring), dan staan de vraag en de opties eronder als knoppen en kiest een tik meteen; tekst in het vrije veld kan ook. Een antwoord gaat alleen naar de pane van die tab. Kan Maestro een dialoog van Codex niet betrouwbaar bedienen, dan staat er 'Beantwoord op de Mac' in plaats van knoppen.
- R198. Een tik op een pushmelding opent de tab van de pane die wacht. Is die pane intussen gesloten, dan zegt de telefoon dat, en opent hij het project.
- R199. Is een vraag al beantwoord (op de Mac, of de pane is vervangen) als HP op de telefoon een optie aantikt of tekst verstuurt, dan stuurt Maestro niets. De telefoon ververst de chat, en getypte tekst blijft in het invoerveld staan. Dit geldt voor Claude- en Codex-panes.

**Commandobalk, Janitor en afsluiten**

- R200. `commands.txt` blijft in de schrijfwijze van Claude. Gaat een knop naar een Codex-pane, dan zet Maestro het commando op dat moment om:
  - `/<voorvoegsel>:<naam> <rest>` wordt `$<naam> <rest>`, als Codex een skill `<naam>` kent. Voorbeeld: `/hp:deepen-plan` wordt `$deepen-plan`.
  - `/<naam> <rest>` zonder voorvoegsel wordt `$<naam> <rest>`, als Codex een skill `<naam>` kent. Voorbeeld: `/hp-stijl`.
  - `/clear` wordt het Codex-commando dat een leeg gesprek begint. Alleen het gesprek van die pane wordt leeg.
  - Tekst die niet met `/` begint, gaat ongewijzigd.

  Argumenten (`<rest>`) gaan ongewijzigd mee, en Maestro voegt niets toe. Welke skills Codex kent, leest Maestro uit de mapnamen onder `~/.agents/skills` (inclusief de maplinks). Naar een Claude-pane gaat elk commando ongewijzigd, zoals nu.
- R201. Een knop waarvan het commando niet om te zetten is volgens R200, is in een Codex-pane grijs en stuurt niets. Voorbeelden: `/model opus` en `/model fable` (modellen van Claude), of een skill die alleen bij Claude staat. Grijs, en niet weg, zodat de balk niet verspringt als de focus naar een andere pane gaat. Op de Mac volgt de balk de actieve agent-pane (de pane met focus, anders de laatst gebruikte), op de telefoon de geopende tab.
- R202. Het klaarzetten van `/janitor <nr>` gaat altijd naar een Claude-pane. Heeft het project geen Claude-pane, dan laat Maestro het issue zien met de melding dat de opdracht een Claude-pane nodig heeft, en typt het niets in een Codex-pane.
- R203. 'Afsluiten' leegt ook het gesprek van elke Codex-pane, zodat de volgende start daar met een leeg gesprek begint. De indeling en de agent per pane blijven bewaard.

### Acceptance Examples

- **De doel-workflow.** HP klikt in de Claude-pane op `plan`. Als het plan in `docs/plans/` staat, klikt hij de + en kiest Codex. In de nieuwe Codex-pane klikt hij `deepen`. Maestro stuurt `$deepen-plan`, en de skill pakt zelf het nieuwste plan. HP bespreekt de suggesties met Codex. Als Codex klaar is, klinkt het Glass-geluid en krijgt de Codex-pane een oranje rand. HP klikt in de Claude-pane op `clear` en daarna op `build`; daar gaat `/hp:build` ongewijzigd heen. Alle stappen werken op dezelfde projectfolder, en HP kopieert geen tekst van de ene pane naar de andere.
- **Grijze knop.** HP zet de focus op de Codex-pane. De knoppen `opus` en `fable` worden grijs; `deepen` en `build` blijven aan. Een klik op `opus` doet niets. Op de telefoon ziet HP hetzelfde in de tab 'Codex 1'.
- **Twee keer Codex.** Een project heeft 'Claude 1', 'Codex 1' en 'Codex 2'. Codex 2 stelt een vraag terwijl Claude 1 en Codex 1 doorwerken. Alleen Codex 2 krijgt de oranje rand, en de pushmelding noemt 'Codex 2'.
- **Herstart.** HP heeft één Claude-pane en twee Codex-panes open en sluit Maestro. Na de herstart staan de drie panes op dezelfde plek en gaat elk gesprek verder waar het was, elk in de eigen pane. Na 'Afsluiten' en opnieuw starten staan dezelfde drie agents er weer, met lege gesprekken.
- **Telefoon.** Codex vraagt in een pane om een keuze terwijl HP weg is. HP krijgt een pushmelding, tikt erop en komt in de tab van die Codex-pane. Hij opent het plan via de link in de chat, ziet de opties als knoppen en tikt op de tweede. Op de Mac gaat alleen die Codex-pane verder.
- **Oude vraag.** HP heeft een vraag van Codex al op de Mac beantwoord. Op de telefoon tikt hij daarna nog een optie van die vraag aan. Maestro stuurt niets en de chat ververst; de volgende vraag van Codex blijft onbeantwoord.
- **Janitor zonder Claude.** Een project heeft alleen een Codex-pane. HP kiest in Janitor een issue van dat project. Maestro laat het issue zien en meldt dat de opdracht een Claude-pane nodig heeft. In de Codex-pane wordt niets getypt.
- **Geen Codex geïnstalleerd.** Op een Mac zonder `codex` geeft de + meteen een Claude-pane, zoals nu. Bij drie panes rechts kan er geen vierde bij. Een project dat eerder een Codex-pane had, start de Claude-panes gewoon; de Codex-pane meldt dat `codex` ontbreekt.

### Scope Boundaries

- Geen andere agents dan Claude en Codex (aider, Gemini CLI en dergelijke niet). Trigger om dat te heroverwegen: HP wil een derde agent echt gebruiken.
- Geen automatische keten van skills (plan, dan deepen, dan build) en geen uitwisseling van gesprekken tussen panes. De projectfolder is het enige wat de agents delen.
- Maestro zet geen skills neer en houdt `~/.agents/skills` niet bij. Maestro leest die map alleen voor R200.
- De omzetting van R200 kent geen tabel per commando, behalve `/clear`. Trigger om dat te heroverwegen: HP wil een tweede ingebouwd Claude-commando (zoals `/compact`) als knop in een Codex-pane gebruiken.
- Geen model- of denkniveau-keuze in Maestro. Dat regelt HP in Codex zelf (`/model`) of in `~/.codex/config.toml`.
- Geen extra pane openen vanaf de telefoon. Trigger: HP mist dat onderweg meer dan eens.
- De samenvatting en de uitleg bij Janitor-issues blijven door Claude geschreven.
- Een bestaande pane wisselt niet van agent. Een andere agent betekent een nieuwe pane.

### Assumptions

- Codex-hooks geven genoeg signalen om bezig en wachten te herkennen, en een gesprek-id bij de start, zoals de hooks van Claude. Dit is nog niet gecontroleerd met Codex 0.177.4. Geven ze dat niet, dan moet de planning een andere bron zoeken voordat R192-R195 te bouwen zijn.
- Maestro kan elk hook-signaal aan de juiste pane koppelen, ook met twee Codex-panes in dezelfde folder. Dit moet bij de planning in de praktijk worden aangetoond: twee Codex-panes tegelijk, één hervat gesprek, en een antwoord dat precies één keer aankomt.
- Het formaat van de gespreksbestanden in `~/.codex/sessions` is, net als dat van Claude, geen publiek formaat. Het moet bekeken worden zoals eerder bij Claude.
- Codex laat vragen en goedkeuringen anders op het scherm zien dan Claude. Voor de keuzeknoppen (R197) moet dat eerst bekeken worden, zoals eerder voor Claude in architecture.md.
- Codex kent alle skills van Claude. In `~/.agents/skills` staan drie maplinks: naar de hp-plugin, naar de compound-engineering-plugin en naar `~/.claude/skills`. Een nieuwe skill in een van die mappen is daardoor meteen ook in Codex beschikbaar.
- Codex roept een skill aan met `$<naam>`, zonder plugin-voorvoegsel: `$deepen-plan`, `$ce-plan`. `/hp:deepen-plan` geeft in Codex 'Unrecognized command'. Of Codex na `$deepen-plan` echt de skill laadt, en niet alleen de tekst als gewone vraag leest, moet bij de planning worden getest.
- De mapnaam van een skill is gelijk aan de naam waarmee Codex hem aanroept. Voor de hp-skills klopt dat (map `deepen-plan`, `name: deepen-plan`). Twee skills met dezelfde naam in verschillende mappen komen nu niet voor.
- Codex geeft tekst achter `$<naam>` door als argument, zoals Claude dat doet achter `/hp:<naam>`. Nog niet getest.
- Welk Codex-commando een leeg gesprek begint (`/clear` of `/new`), moet bij de planning worden nagekeken in Codex 0.177.4.
- De skills noemen elkaar in de schrijfwijze van Claude, bijvoorbeeld `/compound-engineering:ce-brainstorm`. Dat Codex die verwijzing volgt naar de skill `ce-brainstorm`, is nog niet getest.

### How This Work Fits Together

Dit is één samenhangend stuk werk: alle requirements dienen dezelfde Codex-pane. Bij de planning ligt het voor de hand om eerst te controleren hoe Codex zich gedraagt (hooks met twee panes tegelijk, gespreksbestanden, schermtekst bij keuzes, het commando voor een leeg gesprek, `$<naam>` met argumenten), net als bij Claude in architecture.md, en daarna pas te bouwen.
