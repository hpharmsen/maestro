# Doel: Mac terminal app om makkelijk met Claude projecten te werken

## Opzet
De basis-eenheid in de applicatie is het project. Een project heeft een folder, een kleur en een status. De projecten staan op alfabetische volgorde in de balk. Status kan zijn: running, active of inactive. 

## Interface
De applicatie besstaat uit 1 window, resizable. Standaard is deze gecentreerd en neemt 3/4 van de hoogte en 3/4 van de breedte van het scherm in.
De bovenste balk is 2 em hoog en heeft tiles voor de verschillende projecten. Deze staan altijd in beeld. Een tile is het icoon van het project met de naam klein eronder. De applicatie zoekt het icoon zelf, in de folder van het project of als favicon van zijn website. Een project zonder icoon toont zijn initialen op de kleur van het project; alleen daar is de kleur nog te zien. Rechtsonder het icoon staat een stip voor de git-stand: oranje bij werk dat niet gecommit is, geel bij commits die niet gepusht zijn of een branch zonder upstream, en geen stip als alles op de remote staat. Dat geldt ook voor projecten die niet draaien; de stip van een project dat niet gekozen is loopt hooguit een minuut achter. De meest rechter tile is een + om een nieuw project toe te voegen. Als de tiles niet meer passen, worden ze smaller.
Onder de balk staat de projectstrook van het gekozen project: links de links naar live, localhost en de git-repo, de git-stand en de stap in de hp-workflow, rechts een samenvatting in één of twee zinnen van wat er het laatst gedaan is en wat er nog openstaat. De applicatie maakt die samenvatting zelf als een project stopt. De strook opent als een project start en is dicht te klikken, ook met Cmd+I.
De rest van het window bestaat uit 2 delen. De linker 1/3 is een zsh terminal opgestart in de folder van het gekozen project. De rechter 2/3 draait claude --dangerously-skip-permissions in diezelfde folder.
De lijn tussen die twee moet vershuifbaar zijn zodat links of rechts groter gemaakt kan worden.
Beide kolommen zijn los van elkaar te splitsen in maximaal drie panes boven elkaar. Links komt er dan een extra shell bij, rechts een extra Claude met een leeg gesprek. Splitsen gaat met Cmd+D, sluiten met Cmd+W, allebei ook via het menu Beeld en via de knopjes + en x die rechtsboven in een pane verschijnen als de muis erboven staat. Een extra pane sluit ook vanzelf als zijn shell of Claude stopt. De laatste pane van een kolom blijft altijd staan. De scheidingen zijn versleepbaar en Cmd+Option+pijltjes springen naar de pane erboven, eronder, links of rechts. De pane met focus heeft een accentrand, de andere zijn iets gedimd, en een Claude die wacht krijgt een oranje rand. Maestro onthoudt per project de indeling en het gesprek van elke Claude-pane, ook na een herstart.
Onder de Claude-kolom staat een balk met knoppen voor slash-commando's. Een klik zet het commando in de Claude-pane waarin HP het laatst werkte en verstuurt het; een shift-klik zet het alleen klaar, met een spatie erachter, zodat HP kan doortypen. De knop met het potlood rechts opent een tekstveld met de commando's, één per regel. Een regel als `commit en publish=/commit en draai daarna publish.sh` geeft een knop met een eigen titel. De lijst geldt voor alle projecten en blijft bewaard.

## Janitor
Helemaal links in de balk staat een vaste tile voor Janitor, met een lijntje tussen die tile en de projecten. Een klik toont op de plek van de strook en de terminals de openstaande Janitor-issues van alle projecten, in twee groepen, elk met een kop in een eigen kleur: Fouten en Security. Maestro houdt de lijst op de achtergrond bij: bij het starten, daarna elk kwartier, bij een klik op de tile en na elke sluitactie. Er is geen badge. De tile toont de bezem van het Janitor-project op een rode achtergrond en is grijs zolang er geen issues openstaan. De terminals van alle projecten lopen intussen door.
Bij elk issue staat in gewone taal wat er aan de hand is, en eronder na een pijl wat er van HP nodig is: een voorstel dat op zijn 'ja' wacht, tegoed aanvullen, of het issue kan dicht. Maestro laat die uitleg op de achtergrond door Claude schrijven, één issue tegelijk, en bewaart hem, zodat hij er meteen staat als de pagina opengaat. Verandert een issue, dan komt er een nieuwe uitleg. Zolang die er nog niet is, toont het issue het onderwerp van Janitor. Het nummer, met een # ervoor, en de projectnaam staan groter boven de uitleg, de projectnaam in kleur. De pagina volgt de lichte of donkere weergave van de Mac.
Een klik op een issue opent het project dat bij de folder van het issue hoort en start het als het niet draait. Bestaat dat project nog niet, dan maakt Maestro het aan. In de prompt van Claude staat dan `/janitor <nr> ` klaar, niet verstuurd. Heeft het project één Claude-pane waarin nog niets gezegd is, dan staat het daar. Is die ene pane al in gebruik, dan komt er een nieuwe pane onder. Zijn er al twee of drie Claude-panes, dan staat het in de onderste en komt er geen pane bij.
Tussen de shell en Claude staat dan ook het issue zelf, over de volle hoogte, zoals het in de mail staat. Links in het issue openen in de browser. Met de x rechtsboven gaat het issue weer uit beeld en krijgt Claude de ruimte terug; het issue zelf blijft open. De scheidingen links en rechts ervan zijn versleepbaar.
Elke regel in de lijst heeft een sluitknop, en de strook van een project waarin een issue geopend is toont de knop 'Issue <nr> sluiten'. Sluiten vraagt geen bevestiging en gooit ook de mail van Janitor over het issue weg. Lukt dat laatste niet, dan is het issue wel gesloten en staat de reden in rood in beeld.

## Op de telefoon
Zolang Maestro draait, is het via Tailscale ook op de iPhone te gebruiken, op het `.ts.net`-adres van de Mac. Alleen HP's eigen apparaten in zijn tailnet komen erbij, niet het lokale netwerk en niet internet. Op het beginscherm gezet heet de app Maestro, met het Maestro-icoon. Wat HP op de telefoon doet, gebeurt in dezelfde panes als op de Mac, en beide blijven live.
De startpagina toont eerst de panes die wachten, dan de projecten waarin Claude draait, dan de andere actieve projecten en onderaan de inactieve als tekst. Een tik op een project start het als het niet draait, en de Mac wisselt mee. Een project toont zijn panes als tabs. Een Claude-pane is een chat met de laatste berichten van het eigen gesprek van die pane, een invoerveld en de knoppen van de commandobalk. Staat er een keuze op het scherm, zoals een vraag van Claude of de goedkeuring van een plan, dan staan de opties er als knoppen onder; een tik kiest meteen. Tekst kan dan ook, als antwoord in het vrije veld. Een shell-pane toont zijn schermtekst met een commandoregel. De Janitor-issues staan er ook, in Fouten en Security, en een tik opent het issue zoals op de Mac. Is er op de Mac intussen iets veranderd, dan gaat er niets weg en ververst de telefoon.
Begint een Claude te wachten, dan krijgt HP een pushmelding met de projectnaam, hooguit één per pane per minuut en geen zolang de app op de telefoon open is. Een tik op de melding opent die pane. Zolang Maestro draait, gaat de Mac niet vanzelf slapen; het scherm mag wel uit.

## Projectstatus
Running - Dit project is nu bezig. De claude sessie en .zsh zijn actief.
Active - Dit is een actief onderhouden project maar op dit moment doen we er niks mee. Er draait ook geen claude. Klikken op de tab van een actief project zet hem op running (start zsh en claude). 
Inactive - Dit project wordt niet meer actief onderhouden. Het staat niet in de tiles bar maar kan wel weer aan de tiles bar toegevoegd worden via een dropdown met alle inactieve projecten.
In de tiles bar moet duidelijk zijn of een project actief of inactief is. 
Ook moet er een optie zijn om een project van running naar active te zetten en van active naar inactive.
Het rechtermuis-menu van een draaiend project heeft naast 'Stoppen' ook 'Afsluiten'. Dat stuurt eerst `/clear` naar elke Claude-pane en stopt het project daarna, zodat de volgende start met lege gesprekken begint.

## Needs attention
Als eeen project een nieuw bericht van claude code heeft, dan moet dit duidelijk worden in de tiles bar.

## De terminal
Liefs zo veel mogelijk als mijn huidige setup via Oh My Zshell. Dus inclusief de prompt. Liefst leest het uit mijn oh my zshell settings.

## De claude sessie
URL's moeten klikbaar zijn zodat de browser hiermee opstart.
