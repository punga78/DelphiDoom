# War1: differenze tra il remake, War1gus e l'originale (issue #253)

Studio di sola lettura, senza eseguire nulla: `Reference\war1` (remake in C, zlib), `Reference\war1gus` (importer `war1tool.cpp`,
script Lua delle campagne e delle unita' sul motore Stratagus, **GPL-2.0**: si usa per capire, **nessun codice o dato e' copiato**
nel repository) e il nostro `Games\War`. I dati commerciali restano in `Reference\_dati\warcraft` e non entrano nel repository.
L'originale (DOS) non ha sorgente pubblico: il suo comportamento si vede solo in DOSBox, con confronti a mano dell'utente.

## 1. Missione 4 degli umani: causa trovata

- La missione e' il livello **123** del `DATA.WAR` (tileset 2, dungeon). Il test `DelphiDoom.Tests.War.LevelUnitCoverage` (dati
  veri, si ignora senza `DATA.WAR`) passa in rassegna le unita' di partenza dei 66 livelli e prova che **l'unico tipo che il
  modello non sa creare e' `WAR_UNIT_WOUNDED` (16), cinque unita' nel solo livello 123**. Tutti gli altri livelli sono interi.
- Nel remake `unitStats[]` (`war_units.c:236`, 28 voci) non ha `WAR_UNIT_WOUNDED`, ne' `DRAGON_CYCLOPS_GIANT`, 26 e 30: `wu_getUnitStats`
  usa `FIND_BY_TYPE` e cade su `assert(index < length)` (`war_units.c:702`). Quindi la missione 4 degli umani **non e' mai
  stata giocabile nel remake** (e' fuori dalla sua demo); non e' un difetto del nostro porting.
- In Warcraft 1 le unita' "ferite" sono il soggetto della missione (salvare Lothar e i feriti). In War1gus
  (`campaigns\human\04_c.sms`): le unita' del giocatore 4 sono feriti (`unit-wounded-lothar` per Lothar), partono con 5 punti
  ferita (`SetUnitVariable HitPoints 5`), tornano soldati (footman, o Lothar) quando superano i 20; vittoria quando Lothar
  e' vicino al punto di partenza (`IfNearUnit`/`IfRescuedNearUnit`), sconfitta se il giocatore non ha piu' unita' o se Lothar
  scende sotto 1 punto ferita. `scripts\units.lua`: "Wounded" 60 punti ferita, nessun attacco, immagine `neutral/units/wounded`.
  Nota: la parte "5 punti e guarigione" e' dichiarata da War1gus un "Hack" per il suo motore: non e' provata come regola dell'originale.
- Nostro comportamento: `TWarDatabase.GetUnitStats` -> `EWarException` (differenza voluta, `Games\War\README.md`), il programma esce con codice 1.
- **Proposta (non fatta: serve una decisione dell'utente)**: dare a `WOUNDED` statistiche proprie in una tabella *supplementare* (non nella
  tabella generata dal C: i golden `model.tables`, `map.tables` restano uguali), cosi' `TWarDatabase.TryGetUnitStats` e
  `TWarUnitCatalog.FindStats` le trovano. Valori candidati da War1gus: punti ferita 60, armatura 0, nessun attacco/mana, velocita'
  0 (gia' cosi' nel nostro codice). Mancano nelle fonti: raggio visivo (si propone 2 come gli altri non combattenti). Poi
  regola dei feriti (guarigione, passaggio a footman/Lothar) e condizione di vittoria della missione 4 in `TWarObjectives`
  (oggi: solo le tre `wcamp_check*` del remake, il resto della campagna non ha obiettivi). Prima di farlo conviene confrontare in DOSBox
  come si comportano i feriti (punto 4 della lista) perche' i numeri non sono verificabili qui.

## 2. Tileset dungeon

- Remake: `MAP_TILESET_DUNGEON` esiste, ma `renderRuin/Wall/Road/Forest` (`war_entities.c:1968..2151`) hanno
  `assert(tileset == FOREST || SWAMP)`: la prima mappa dungeon con strade, muri o rovine ferma il gioco (**orchi 4**: `war_entities.c:2085`).
  Anche `war_trees.c:234` usa le tegole della palude per gli alberi abbattuti del dungeon.
- War1gus (`war1tool.cpp:228..623`) estrae per il dungeon **tegole proprie**: muro (66), strada (81), rovine 4x4..1x1 (83),
  muro in costruzione (22), ingresso della miniera 2x3, pentagramma, pareti nord con botti/armadio. Quindi l'originale ha muri,
  strade e rovine nel dungeon: l'`assert` e' una lacuna del remake.
- Nostro codice: per il dungeon usiamo le tegole della palude (differenza voluta, `Games\War\CLAUDE.md`, parte B). Non provato su dati: la
  mappa dungeon con muri/rovine non e' mai stata disegnata. Livelli dungeon del `DATA.WAR` (tileset 2): 123 124 131 132 161..167 182..188
  (gli ultimi sono mappe del menu di una partita personalizzata).
- Proposta: usare le tegole dungeon vere del tileset (War1gus elenca gli indici 66, 81, 83, ...: da verificare sul tileset del DATA.WAR), dopo aver visto in DOSBox come sono i muri del dungeon.

## 3. Cosa fa War1gus rispetto al remake

| Area | War1gus (Stratagus) | Remake in C / nostro port |
|---|---|---|
| Livelli | `war1tool` estrae da `DATA.WAR` mappe in `.smp`/`.sms` e le campagne in `campaigns\<razza>\NN_c.sms` (Lua) | legge il livello dal `DATA.WAR` (info, tegole visive, passabilita': `Level.*`) |
| Tileset | `scripts\tilesets\*_campaign.lua`: tegole con ruoli (muro, strada, rovine, alberi) per forest, swamp, dungeon | solo forest e swamp hanno raccordi; dungeon: palude |
| Vittoria | trigger Lua per missione: M1 umani 6 fattorie + 1 caserma; M5-M6, M9-M11 nessun nemico (`GetNumOpponents == 0`); M7 nessun contadino del giocatore 4 e nessun nemico; M4 Lothar al punto di partenza; orchi 4 nessun nemico | tre `wcamp_check*Objectives` (`Campaign.Objectives`): oro/legna/edifici/distruzione; il remake gioca solo le due missioni della demo; vittoria controllata prima della sconfitta |
| Sconfitta | `TotalNumUnits == 0` per tutte le missioni (4: anche Lothar morto) | tutte le unita' o gli edifici del giocatore |
| Statistiche | `scripts\units.lua`, `balancing.lua`, `upgrade.lua`: una tabella per unita' (anche Wounded, Lothar, Medivh), rimescolata con valori propri di Stratagus | `unitStats[]` 28 voci, `buildingStats`, `upgradeStats` (nostro `Model.StatData`, generata dal C) |
| IA | script Lua (`scripts\ai\`), con ondate e costruzione | copione fisso di 408 righe di C (giocatore 1: municipio e lavoratori, poi pausa); ATTACK/DEFEND non esistono |
| Movimento | motore di Stratagus (A star, formazioni) | campi di flusso + RVO "non ORCA", nessuna formazione |
| Combattimento | formule di Stratagus (danno base/piercing, armatura) | formule del remake (`we_takeDamage`, 1..9 + casuale) |
| Salvataggio | stato di Stratagus | storia dei comandi rigiocata (nostro) |

Il remake e il nostro porting **non** sono quindi una riproduzione dell'originale; sono fedeli al remake (golden sul C). War1gus
e' una seconda interpretazione (con regole sue) e va usato come indizio, mai come oracolo.

## 4. Differenze note nostro port / remake / originale

1. Obiettivi: `wcamp_getCampaignData` ha la funzione solo per i tipi della demo del remake; per gli altri `checkObjectivesFunc` e' nullo (nessuna vittoria automatica: da verificare giocando).
2. Livello 123 (umani 4): non si carica (WOUNDED senza statistiche); orchi 4 (probabilmente 124, dungeon): carica (nessuna unita' senza dati), ma muri/strade/rovine con tegole di palude.
3. Musica muta; effetti non ascoltati; filmati finali, WIN/LOSE e HMAP/OMAP non collegati.
4. IA: solo il copione del remake.
5. Il remake non ha formazioni, ne' comando di pattuglia, ne' colori per fazione (il remake e', in tutto, piu' povero dell'originale).
6. Caricamento di un salvataggio: replay dell'intera storia (lento in partite lunghe).
7. Debug: righe oblique con una coordinata in (-1, 0) e alfa parziali non uguali a SDL (limiti dichiarati in #197).
8. Operaio fermo accanto al cantiere (2026-12-15, prova a mano su umani 2): lo stato che spinge un follow (riparazione, attacco, ...) controlla la portata in caselle (`wu_unitInRange`, distanza di Chebyshev), il follow la distanza in pixel dal punto piu' vicino (`range * 16`). Su una casella in diagonale all'angolo dell'edificio, con l'evitamento che tiene l'unita' fuori dal centro della casella, l'unita' e' in portata ma a piu' di 16 pixel: il move finisce bloccato dopo 3 s, il follow ne spinge un altro e il C (senza `onResume`) gira cosi' per sempre, senza messaggio; l'edificio resta al 0%. Sui dati veri: circa 1 sito su 17 vicino al contadino di umani 2 e 1 su 11 di orchi 2, per qualunque edificio (non dipende dal tipo: fattoria, fucina e chiesa allo stesso sito). **Nel port**: dopo un move bloccato, essere in portata in caselle basta al follow (`TWarFollowState`, campo `ChildBlocked`); le storie senza move bloccati non cambiano.

9. Niente piu' costruzioni ne' unita' dopo qualche minuto (2026-12-15, prova a mano su umani 2, "dopo un'unita' che sfora il cibo non si costruisce piu' niente"): **il cibo non c'entra** (nel salvataggio dell'utente 11 unita' per 13 di cibo; l'addestramento oltre il cibo e' rifiutato con NOT ENOUGH FOOD come nel C, `we_checkFarmFood`, e le costruzioni non guardano il cibo, ne' nel C ne' nel port). Ogni suono e' un'entita' della piscina da 1024 posti (`wa_createAudio`); il C con un dispositivo audio la toglie quando il suono finisce (`wa_playWave`/`wa_playMidi` la segnano, `wg_updateGame` la rimuove), senza dispositivo (l'harness dei golden) non la toglie mai, e il port faceva sempre cosi'. Nel salvataggio dell'utente (41083 fotogrammi, circa 11 minuti) c'erano **957 entita' di suoni** su 1023 posti: `CreateBuilding` dava 0 (costruzione rifiutata in silenzio, soldi restituiti) e `CreateDude` dava 0 (la caserma resta al 100% per sempre: l'unita' "che non arriva"). **Nel port**: con un'uscita audio (il programma) un suono che non gira rende subito il posto e tiene l'id che ha preso; un brano (0..44) tiene l'entita'; senza uscita (golden, test) come il C senza dispositivo. Nella scena della mappa (`ExplainRefusals`) un edificio rifiutato perche' la piscina o gli stati sono pieni dice NO ROOM FOR MORE UNITS e addestramento e miglioramento rifiutati per oro o legna dicono NOT ENOUGH GOLD/LUMBER (il C tace: `we_enoughPlayerResources`; il modello da solo resta muto come il C per i golden 194). `WAR_SAVE_MODEL_VERSION` 5.

10. Partite lunghe senza finestra (2026-12-15, `Tests\Source\DelphiDoom.Tests.War.LongPlay.pas`, sul `DATA.WAR` vero, solo con `DELPHIDOOM_WAR_LONGPLAY`): ogni missione umana e orca 1..12 giocata 15 minuti (25 la prima) con ordini dati al modello come il pannello (raccolta, addestramento, fattorie e caserma, attacco del nemico piu' vicino, clic sulle unita' per i suoni). **Tenuti in tutte le 24**: nessuna eccezione, nessuna unita' con il centro fuori dalla mappa, al piu' 1 entita' di suono nella piscina (migliaia di suoni), ogni rifiuto con un messaggio, nessun lavoratore nascosto oltre 15 s (salvo chi costruisce: sta dentro l'edificio finche' non e' finito). **Trovato e corretto**: un edificio rifiutato perche' l'operaio ha gia' nello stesso tic una richiesta piu' forte o precedente (un altro ordine, la morte) diceva NO ROOM FOR MORE UNITS con la piscina quasi vuota; ora tace come il C e come gli altri ordini a chi non li accetta (`TWarConstructionCommands.TryPlaceBuilding`; il messaggio resta solo per piscina o stati pieni; solo testo dell'interfaccia, `WAR_SAVE_MODEL_VERSION` resta 5). **Corretto anche** (caso che nelle partite non si raggiunge): un lavoratore che esce dalla miniera senza posto per lo stato della consegna (512 per tipo) restava nascosto in miniera e prendeva 100 oro a ogni aggiornamento fino a vuotarla (il C scrive su un puntatore nullo); ora va inattivo col carico (`TWarMiningState.UpdateState`, test `GatherStates.DovrebbeUscireDallaMinieraSeNonSiPuoCreareLaConsegna`, falliva prima: 1000 oro presi). Nelle 24 partite gli stati di un tipo occupati non superano 95 su 512 (nessuna perdita), quindi `WAR_SAVE_MODEL_VERSION` resta 5. **Lavoratori fermi** (contati, non corretti): 59 note in 24 partite (fermo da 20 s mentre cammina verso miniera o municipio, o 120 s senza consegne); 36 lavoratori ripartono da soli (da 6 a 101 s dopo la nota, mediana 42), 9 sono ancora fermi alla fine, due per 648 s (umani 11, due contadini col carico d'oro sovrapposti a 0,3 pixel su una casella di una fattoria, accanto a un'altra fattoria e al municipio). Guardati da vicino solo 3 casi (`DELPHIDOOM_WAR_LONGPLAY_DUMP`): (a) orchi 12 a 90 s, un contadino tra due soldati fermi: togliendo uno dei due l'evitamento ridà una velocita'; (b) umani 11 a 252 s, il contadino sta su una casella fissa (la fattoria) che il campo di flusso non raggiunge, va dritto verso il municipio e l'evitamento lo ferma contro le fattorie (togliendo una delle due fattorie riparte); (c) orchi 12 a 124 s, soldati in marcia accanto. **Spiegazione dedotta, non provata contro il C**: l'evitamento e il campo di flusso sono uguali al C sui golden della #195 (non su questi scenari); le unita' non hanno collisione con le caselle fisse, quindi un'unita' puo' trovarsi dentro un edificio e da li' non ha direzione. Due regole del port provate e **tolte** perche' non correggevano il caso di umani 11 (la partita lunga dava lo stesso blocco di 648 s) e un test sintetico non riproduceva il blocco: rifiutare un edificio sopra un'unita' che cammina e far uscire dalla casella fissa verso la casella del campo piu' vicina. **Osservazione dell'utente** (contadino sparito, oro fermo per circa 6 minuti): non riprodotta sulla sua partita. Un lavoratore solo su ogni miniera di umani e orchi 1-2 consegna 13-21 volte in 6 minuti; da ogni casella libera a 4 dal municipio e dalla miniera (380 prove) entra e consegna; 5 lavoratori sulla stessa miniera per 6 minuti senza blocchi; il salvataggio rapido dell'utente (umani 2, 104286 fotogrammi) rigiocato con l'uscita audio non ha lavoratori nascosti ne' fermi, e rigiocato senza uscita (la piscina si riempie dopo 8 minuti come prima della correzione dei suoni) nemmeno. **Meccanismo piu' probabile**: un lavoratore fermo come in (b), sopra o dietro un edificio (disegnato sotto di esso: "sparito") e senza consegne per minuti, finche' il giocatore non lo sposta; in miniera (2 s) e dentro il municipio (1 s) un lavoratore esce dalla selezione e non e' disegnato, ma per pochi secondi.

## 5. Lista di controllo per la giocata a mano (Warcraft32)

Per ogni voce annotare: missione, tempo di gioco, cosa succede, e se in DOSBox accade lo stesso.

- [ ] **Umani 1** (fattorie e caserma): costruire 6 fattorie e una caserma: arriva la vittoria? I contadini raccolgono oro e legna? Il cibo limita l'addestramento?
- [ ] **Umani 2 e 3**, **orchi 1-3**: condizione di vittoria e di sconfitta (distruggere tutti i nemici, perdere tutto); fine missione e passaggio al briefing successivo.
- [ ] **Umani 4**: si carica (dalla regola dei feriti `e1cf02c61`; `Tools\Verifica\200\Prova-Esecuzioni.ps1` lo prova con codice 0). In DOSBox osservare: dove sono i feriti e Lothar, come appaiono (sprite "wounded"), quanti punti ferita hanno, cosa serve per salvarli (avvicinarsi? un chierico?), cosa diventano, come si vince.
- [ ] **Orchi 4** (dungeon): si carica; disegnare strade/muri/rovine: confronto dei tile con DOSBox. Costruire un muro nel dungeon e guardare il tile.
- [ ] Missioni dungeon 8 (umani) e orchi 8: stessa osservazione dei tile, presenza di Medivh/ingressi della miniera.
- [ ] Costruzione: anteprima verde/rossa, costo, tempo, annulla (rimborso); riparazione; strade e muri; addestramento in coda e annullamento.
- [ ] Combattimento: frecce, catapulta, incantesimi (pioggia di fuoco, nube velenosa, risuscita, vista), morte e cadaveri, danno ai muri; portata e velocita' rispetto a DOSBox.
- [ ] Movimento: gruppi che si incrociano (evitamento RVO), bloccaggio dopo 3 secondi, percorso attorno ai muri; l'originale non ha formazioni.
- [ ] Nebbia: bersagli rivelati, alberi tagliati, minimappa.
- [ ] Menu F10: opzioni, velocita', volumi, obiettivi, ricomincia, fine; trucchi; Salva (F5) e Carica (F9): tempo di caricamento dopo 5, 15, 30 minuti di partita.
- [ ] Audio: se si sente (effetti con posizione), volume con la distanza; la musica e' muta (atteso).
- [ ] Filmati: introduzione dal menu "Replay introduction"; finali non collegati (atteso).
- [ ] Qualunque arresto: copiare l'ultima riga di `stderr`/`crash.txt`.

## 6. Lista di controllo per il confronto in DOSBox (a mano, con `Reference\_dati\warcraft`)

Mai eseguito da automatismi. Per ogni punto: stessa missione, stessi ordini, confronto di screenshot e tempi.

1. **Feriti della missione 4 umana**: punti ferita, raggio visivo, cosa li fa tornare soldati, dove e' Lothar, condizione di vittoria.
2. **Tile del dungeon**: muro, strada, rovine, ingresso della miniera, pentagramma (War1gus ha tile propri per ognuno).
3. **Statistiche**: tempo di addestramento e costo di un fante e di un contadino, danno e portata di arciere e catapulta, velocita' di marcia, punti ferita di Lothar e Medivh (remake: 50 e 110).
4. **Vittoria/sconfitta** della missione 1 (6 fattorie e caserma) e di una missione "distruggi tutti": quando compare il messaggio.
5. **IA** del giocatore 1 nella missione 2: quante unita' costruisce e quando attacca (il nostro copione e' fermo dopo l'avvio).
6. **Formazioni e pattuglia**: confermare che non esistono (il remake non le ha).
7. **Salvataggio**: se l'originale salva la posizione delle unita' e il tempo.
