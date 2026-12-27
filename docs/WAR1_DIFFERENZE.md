# War1: differenze tra il remake, War1gus e l'originale (issue #253)

Studio dei sorgenti di riferimento (senza eseguirli; dal §2.1 in poi anche prove del nostro gioco e test sul `DATA.WAR` vero): `Reference\war1` (remake in C, zlib), `Reference\war1gus` (importer `war1tool.cpp`,
script Lua delle campagne e delle unita' sul motore Stratagus, **GPL-2.0**: si usa per capire, **nessun codice o dato e' copiato**
nel repository) e il nostro `Games\War`. I dati commerciali restano in `Reference\_dati\warcraft` e non entrano nel repository.
L'originale (DOS) non ha sorgente pubblico: il suo comportamento si vede solo in DOSBox, con confronti a mano dell'utente.

## 1. Missione 4 degli umani: causa trovata e corretta

**Stato (2026-12-16)**: corretto. `WAR_UNIT_WOUNDED` ha le statistiche del port (`TWarPortUnitStats`), la regola dei feriti e
di Lothar e' `TWarRescue` (vittoria e sconfitta), e `Warcraft32 -data bin\War -headless -nosound -quitafter 1800 -play human 4`
(e `orc 4`, `human 8`, `orc 8`) esce con codice 0; i test `LevelUnitCoverage`, `RescueReal`, `RescueScene`, `MissionScene` e
`DungeonRock.DovrebbeGiocareLeMappeDungeonSenzaErrori` lo provano sul `DATA.WAR` vero. Il testo che segue e' lo studio di partenza.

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
- **Proposta (fatta il 2026-12-09, `TWarPortUnitStats` e `TWarRescue`: `Games\War\CLAUDE.md`, "Regola di campagna dei feriti")**: dare a `WOUNDED` statistiche proprie in una tabella *supplementare* (non nella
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
- Nostro codice **fino al 2026-12-25**: per il dungeon le tegole della palude (gli indici della colonna palude presi dal tileset
  del dungeon: botti, porte e pietre a caso). Livelli dungeon del `DATA.WAR` (tileset 2): 123 124 131 132 161..167 182..188
  (gli ultimi sono mappe del menu di una partita personalizzata).
- **Dal 2026-12-27 (issue #289, decisione dell'utente: War1gus e' il riferimento, niente confronto in DOSBox)**: le tegole del
  dungeon di War1gus, `TWarConstructTiles` (`Games\War\DelphiDoom.War.MapUi.ConstructTiles.pas`, chiamata da
  `TWarMapRenderer.DrawRoad/DrawWall/DrawRuin`). **Un pezzo solo senza raccordi, come War1gus** (la stessa tegola per tutte le
  16 direzioni e per tutte le parti delle rovine):

  | Pezzo | Foresta / palude | Dungeon (War1gus) | Cosa si vede (tileset 195 del `DATA.WAR`) |
  |---|---|---|---|
  | Strada (15 tipi) | `roadsData` del remake | **81** (`dungeon-road`) | pietre grigie sul pavimento della grotta |
  | Muro integro e danneggiato (< 50%) | `wallsData` del remake | **66** (`dungeon-wall`; War1gus non ha un muro danneggiato per nessun tileset) | blocchi di pietra chiara ("wall top" in `dungeon.lua`) |
  | Muro distrutto (0 punti) | `wallsData` del remake | **22** (`dungeon-wall-construction`) | muro rotto con travi e detriti |
  | Rovine (15 tipi) | `ruinsData` del remake | **83** (`dungeon-ruins4x4..1x1`) | pavimento: invisibile sul pavimento, copre il bordo della grotta se la rovina ci sta sopra |

  **Come sono stati letti gli indici** (`war1tool.cpp`, solo letto): nelle righe `TU`/`RP` di `Todo[]` il numero dopo il record
  (2, 5, 14, ...) e' l'indice della **voce** di `TilesetUnitDirections[]`/`TilesetRuinParts[]`, non una tegola; le tegole sono i
  numeri dentro le voci, e `ConvertTilesetUnit`/`ConvertRuin` li usano come indice della **megatile** (`mega + n * 8`), che e'
  l'indice della tegola nell'immagine 512 x 256 del port: la prova e' che le voci della foresta e della palude di War1gus (strada
  56..70 e 57..71, rovine 41..49 con 55 e 42..50 con 54) sono numeri delle tabelle del remake per lo stesso pezzo. Le quattro tegole sono state viste
  sul `DATA.WAR` vero (PNG di ispezione di `GraphicsParity`, `DELPHIDOOM_WAR_PNG_OUT`, e la scena di `DungeonConstructs`).
  **Il muro "in costruzione"** di War1gus (22) non ha un corrispondente: nel remake il muro nasce integro (`PlaceWall` da' subito
  60 punti); la stessa voce per la foresta e' 34, che il remake disegna per il muro distrutto della foresta: per questo 22 e' il
  muro distrutto del dungeon. **La strada**: War1gus estrae la 81 ma in gioco disegna `contrib\graphics\buildings\dungeon_road.png`
  (un'immagine aggiunta dai suoi autori, 16 direzioni di sole pietre su fondo trasparente: non viene dal `DATA.WAR`, non si usa
  ne' si copia); il port usa la 81, che e' la tegola dell'originale con lo stesso disegno (pietre) ma con il pavimento sotto.
  Foresta e palude non cambiano (golden 197 uguali); solo disegno: nessun dato del modello, `WAR_SAVE_MODEL_VERSION` resta 10.

### 2.1 La roccia del dungeon non e' un bosco (2026-12-16, corretto)

- **Oracolo: le mappe visive dei livelli del `DATA.WAR`** (disegnate dall'originale). Le regole degli alberi del remake
  (`createForestEntities` sulle caselle 128 della mappa dei passaggi, `we_determineTreeTiles`, la colonna foresta o palude di
  `treesData` che `renderForest` scrive nella mappa a ogni fotogramma) danno a ogni albero la tegola che il livello ha gia' nel
  **93-100%** dei casi su tutti i 48 livelli foresta e palude (il resto sono angoli e bordi): il metodo e' giusto. Sui 18 livelli
  dungeon (123, 124, 131, 132, 161..167, 182..188) le stesse regole fanno da 1099 a 2624 "alberi" e **nessuno** ha la tegola del
  livello: le caselle 128 del dungeon sono la **roccia** della grotta, non alberi. Test: `DelphiDoom.Tests.War.DungeonRock`
  (`DovrebbeDareAgliAlberiLeTegoleDelLivelloNeiBoschiENellePaludi`, `DovrebbeNonDareMaiLaTegolaDelLivelloAllaRocciaDelDungeon`).
- **Effetto prima della correzione** (port: il C si ferma sull'`assert` di `renderForest` e non disegna mai un dungeon): dal
  secondo fotogramma ogni casella di roccia era riscritta con una tegola degli alberi della palude presa dal tileset del dungeon
  (2301 caselle in orchi 4: la roccia diventava un motivo a scaglie), la minimappa con lei, e un lavoratore poteva "tagliare" la
  roccia e aprire passaggi.
- **Correzione** (differenza voluta): `TWarMapBuilder.DungeonRockAsForests` (predefinito True come il C, cosi' il golden
  `map.maps` del costruttore resta uguale); la scena della mappa (`TWarMapScene.Enter`) lo mette a False sempre: sul dungeon le
  caselle 128 restano fisse nella griglia e non diventano boschi; foresta e palude non cambiano. Nessuno script dei golden 197
  usa un dungeon. `WAR_SAVE_MODEL_VERSION` **6** (meno entita' sui dungeon, quindi gli id delle unita' cambiano). Test che
  falliva prima: `DungeonRock.DovrebbeLasciareLaRocciaComeNelLivelloNellaScena` (2301 caselle cambiate, ora 0).
- **Non provabile dai dati**: strade, muri e rovine nel dungeon. **Nessun livello dungeon ha
  strade o muri di partenza** (contati sui 18 livelli), quindi non c'e' una tegola dell'originale con cui confrontarli; dal
  2026-12-27 si usano quelle di War1gus (§2). Nei dungeon della campagna non ci sono edifici (niente rovine) e nessun lavoratore del giocatore costruisce;
  le mappe dungeon della partita personalizzata (161..167, 182..188), provate senza finestra (`-script` con `custom N`, 900
  fotogrammi, codice 0 per tutte e 14), partivano con la camera in (0, 0) e nessuna unita' in vista: era l'unita' nulla del
  lettore (punto sotto e §4 punto 12, corretto).
- **Censimento dai dati (issue #289, 2026-12-25)**: test `DelphiDoom.Tests.War.DungeonConstructs` (7, `DATA.WAR` vero, ignorati
  senza). Nessuna strada, muro o rovina c'e' all'inizio su un dungeon, e prima della correzione del lettore nessuna si poteva
  creare senza trucchi: (1) nessuno dei 18 livelli ha strade o muri di partenza; (2) i quattro dungeon della campagna hanno la maschera delle
  caratteristiche **tutta a zero** (nessun edificio, strada o muro; strada e muro hanno lo stesso bit, 21), oro e legna del
  giocatore a 0, nessun edificio di nessun giocatore (nessuna rovina possibile), nessuna miniera, nessun lavoratore del giocatore
  (i peoni prigionieri di orchi 8 non avrebbero con cosa pagare, e con le regole del port il pannello non offre nulla); (3) nelle
  14 mappe dungeon personalizzate il giocatore riceve **un lavoratore** per posizione (letto come quello del computer; il C lo
  perdeva e dava un'unita' nulla, tipo 0 in (0, 0): corretto il 2026-12-25, §4 punto 12), il computer un lavoratore (161..167)
  o mostri (182..188), nessun edificio e nessuna miniera; (4) giocate 20 s con le regole del port (161..167): nessun edificio,
  strada, muro o rovina; il copione del computer chiede un municipio, ma `wu_getProducerUnitOfType` da' -1 per ogni edificio,
  quindi il suo lavoratore non costruisce mai, e al lavoratore del giocatore nessuno da' ordini. **Con la correzione** il
  giocatore delle 162..167 ha 1000 oro, 400 legna, la maschera tutta a 1 e un lavoratore: giocando puo' costruire municipio,
  strade e muri, quindi nel port le tegole del dungeon si vedono senza trucchi (quelle della palude fino al 2026-12-25, quelle
  di War1gus dal 2026-12-27, §2). Senza le regole del port (golden del C, `-script` dei test) il giocatore ha ancora l'unita' nulla e serve il trucco.
  Se nel DOS si costruisca in un dungeon non si sa (§8.10, non piu' da provare: decisione dell'utente del 2026-12-27).
- **Altri valori della mappa dei passaggi** (istogramma di tutti i livelli): foresta e palude hanno 0, 0x10, 0x40, 0x80; il
  dungeon ha 0, **0x0C** (226 caselle) e **0x20** (584), che War1gus chiama "porta (solo dungeon)" e "ingresso del dungeon?"
  (`war1tool.cpp:3284`). Il remake e il port le trattano come terreno libero (`TWarPathGrid`: fisse solo 64 e 128). Se in
  DOSBox le porte o gli ingressi bloccano il passaggio e' da provare (§8); non cambiato. Quella decodifica di War1gus e'
  parziale e in parte smentita dai dati: dice 0x40 bosco e 0x80 acqua, ma il confronto sopra prova che sui livelli foresta e
  palude 0x80 (128) e' il bosco; quindi anche "porta" per 0x0C vale poco.
- **War1gus e' d'accordo sulla roccia**: nel suo tileset del dungeon (`scripts\tilesets\dungeon.lua`, solo letto) le tegole
  52, 54, 55 della roccia sono "darkness" con il tipo dell'acqua (non passabili, **non** raccoglibili); i lavoratori nel dungeon
  raccolgono solo i forzieri ("treasure": tegole 253, 90, 91, oro) e la legna "fuori". Che la roccia non si tagli resta
  comunque **dedotto** per l'originale (§8.11), la tegola della roccia invece e' provata dai dati.

## 3. Cosa fa War1gus rispetto al remake

| Area | War1gus (Stratagus) | Remake in C / nostro port |
|---|---|---|
| Livelli | `war1tool` estrae da `DATA.WAR` mappe in `.smp`/`.sms` e le campagne in `campaigns\<razza>\NN_c.sms` (Lua) | legge il livello dal `DATA.WAR` (info, tegole visive, passabilita': `Level.*`) |
| Tileset | `scripts\tilesets\*_campaign.lua`: tegole con ruoli (muro, strada, rovine, alberi) per forest, swamp, dungeon | solo forest e swamp hanno raccordi; dungeon: le tegole di War1gus, un pezzo solo (dal 2026-12-27, §2; prima la palude) |
| Vittoria | trigger Lua per missione: M1 umani 6 fattorie + 1 caserma; M5-M6, M9-M11 nessun nemico (`GetNumOpponents == 0`); M7 nessun contadino del giocatore 4 e nessun nemico; M4 Lothar al punto di partenza; orchi 4 nessun nemico | tre `wcamp_check*Objectives` (`Campaign.Objectives`): oro/legna/edifici/distruzione; il remake gioca solo le due missioni della demo; vittoria controllata prima della sconfitta |
| Sconfitta | `TotalNumUnits == 0` per tutte le missioni (4: anche Lothar morto) | tutte le unita' o gli edifici del giocatore |
| Statistiche | `scripts\units.lua`, `balancing.lua`, `upgrade.lua`: una tabella per unita' (anche Wounded, Lothar, Medivh), rimescolata con valori propri di Stratagus | `unitStats[]` 28 voci, `buildingStats`, `upgradeStats` (nostro `Model.StatData`, generata dal C) |
| IA | script Lua (`scripts\ai\`), con ondate e costruzione | copione fisso di 408 righe di C (giocatore 1: municipio e lavoratori, poi pausa); ATTACK/DEFEND non esistono |
| Movimento | motore di Stratagus (A star, formazioni) | campi di flusso + RVO "non ORCA", nessuna formazione |
| Combattimento | formule di Stratagus (danno base/piercing, armatura) | formule del remake (`we_takeDamage`, 1..9 + casuale) |
| Salvataggio | stato di Stratagus | storia dei comandi, piu' lo snapshot dello stato su una mappa di campagna (nostro) |

Il remake e il nostro porting **non** sono quindi una riproduzione dell'originale; sono fedeli al remake (golden sul C). War1gus
e' una seconda interpretazione (con regole sue) e va usato come indizio, mai come oracolo.

## 4. Differenze note nostro port / remake / originale

1. Obiettivi: `wcamp_getCampaignData` ha la funzione solo per i tipi della demo del remake; per gli altri `checkObjectivesFunc` e' nullo. **Nel port** (2026-12-15) le missioni 3-12 hanno le regole lette in War1gus (`TWarMissionGoals`, `Games\War\CLAUDE.md`, "Obiettivi delle missioni 3-12").
2. Livello 123 (umani 4): si carica e si gioca con la regola dei feriti (§1); orchi 4 e' il livello 124 (`campaigns.golden.txt` e `Campaign.Data`: orchi, missione 4, tileset 2); la roccia dei dungeon non e' piu' un bosco (§2.1); muri, strade e rovine (che nessun dungeon ha all'inizio) hanno le tegole del dungeon di War1gus (dal 2026-12-27, §2; prima quelle della palude).
3. La musica suona sul MIDI di Windows (timbri GM, non il SoundFont del remake, che non ha una licenza dichiarata); musica ed effetti non ascoltati. Dal 2026-12-24 dopo l'ultima missione di una campagna il port suona il finale (`HFINALE`, `OFINALE`: scelta del port, come l'introduzione, non provata contro l'originale) e torna al menu. Dal 2026-12-26 introduzione e finali partono dal primo fotogramma dopo il nero della transizione (0,3 s dopo il logo, 1 s dopo l'ultima missione): prima l'introduzione ne saltava i primi 0,3 s e il finale era chiesto senza nero per non saltarne 1 s. Non collegati `WIN2`/`LOSE2` (sul disco mancano `WIN1`, `LOSE1` e i filmati HMAP/OMAP: quando mostrarli e' una scelta da fare dopo DOSBox).
4. IA: solo il copione del remake.
5. Il remake non ha formazioni, ne' comando di pattuglia, ne' colori per fazione (il remake e', in tutto, piu' povero dell'originale).
6. Caricamento di un salvataggio (il remake non salva): dalla #253 dallo snapshot dello stato su una mappa della campagna (decine di ms, qualunque sia la lunghezza), rigiocando la storia fuori da una mappa o se lo snapshot e' rifiutato; `-verifyload` confronta i due. I salvataggi delle versioni precedenti sono rifiutati (`WAR_SAVE_MODEL_VERSION` 10 dal 2026-12-26).
7. Debug: righe oblique con una coordinata in (-1, 0) e righe con alfa < 255 non uguali a SDL (limiti dichiarati in #197; sonde con alfa 128 nel README, "Il rasterizzatore delle righe": senza il sorgente della SDL3 non portati; solo nel disegno di debug, che le disegna opache). **Corretti il 2026-12-25** (`Games\War\CLAUDE.md`, "Disegno e interfaccia"): le alfa parziali delle texture nelle copie scalate e ritagliate (una divisione della somma, non il blitter impacchettato: 8 scenari su 500 del modo 1 differivano di 1 in un canale, ora 0 su 24000) e i contorni di una riga, di un pixel o rovesciati con alfa < 255 (fusi 2-3 e 8 volte come la SDL; prima 376 scenari su 500 del modo nuovo diversi, ora 0).
8. Operaio fermo accanto al cantiere (2026-12-15, prova a mano su umani 2): lo stato che spinge un follow (riparazione, attacco, ...) controlla la portata in caselle (`wu_unitInRange`, distanza di Chebyshev), il follow la distanza in pixel dal punto piu' vicino (`range * 16`). Su una casella in diagonale all'angolo dell'edificio, con l'evitamento che tiene l'unita' fuori dal centro della casella, l'unita' e' in portata ma a piu' di 16 pixel: il move finisce bloccato dopo 3 s, il follow ne spinge un altro e il C (senza `onResume`) gira cosi' per sempre, senza messaggio; l'edificio resta al 0%. Sui dati veri: circa 1 sito su 17 vicino al contadino di umani 2 e 1 su 11 di orchi 2, per qualunque edificio (non dipende dal tipo: fattoria, fucina e chiesa allo stesso sito). **Nel port**: dopo un move bloccato, essere in portata in caselle basta al follow (`TWarFollowState`, campo `ChildBlocked`); le storie senza move bloccati non cambiano.

9. Niente piu' costruzioni ne' unita' dopo qualche minuto (2026-12-15, prova a mano su umani 2, "dopo un'unita' che sfora il cibo non si costruisce piu' niente"): **il cibo non c'entra** (nel salvataggio dell'utente 11 unita' per 13 di cibo; l'addestramento oltre il cibo e' rifiutato con NOT ENOUGH FOOD come nel C, `we_checkFarmFood`, e le costruzioni non guardano il cibo, ne' nel C ne' nel port). Ogni suono e' un'entita' della piscina da 1024 posti (`wa_createAudio`); il C con un dispositivo audio la toglie quando il suono finisce (`wa_playWave`/`wa_playMidi` la segnano, `wg_updateGame` la rimuove), senza dispositivo (l'harness dei golden) non la toglie mai, e il port faceva sempre cosi'. Nel salvataggio dell'utente (41083 fotogrammi, circa 11 minuti) c'erano **957 entita' di suoni** su 1023 posti: `CreateBuilding` dava 0 (costruzione rifiutata in silenzio, soldi restituiti) e `CreateDude` dava 0 (la caserma resta al 100% per sempre: l'unita' "che non arriva"). **Nel port**: con un'uscita audio (il programma) un suono che non gira rende subito il posto e tiene l'id che ha preso; un brano (0..44) tiene l'entita'; senza uscita (golden, test) come il C senza dispositivo. Nella scena della mappa (`ExplainRefusals`) un edificio rifiutato perche' la piscina o gli stati sono pieni dice NO ROOM FOR MORE UNITS e addestramento e miglioramento rifiutati per oro o legna dicono NOT ENOUGH GOLD/LUMBER (il C tace: `we_enoughPlayerResources`; il modello da solo resta muto come il C per i golden 194). `WAR_SAVE_MODEL_VERSION` 5.

10. Partite lunghe senza finestra (2026-12-15, `Tests\Source\DelphiDoom.Tests.War.LongPlay.pas`, sul `DATA.WAR` vero, solo con `DELPHIDOOM_WAR_LONGPLAY`): ogni missione umana e orca 1..12 giocata 15 minuti (25 la prima) con ordini dati al modello come il pannello (raccolta, addestramento, fattorie e caserma, attacco del nemico piu' vicino, clic sulle unita' per i suoni). **Tenuti in tutte le 24**: nessuna eccezione, nessuna unita' con il centro fuori dalla mappa, al piu' 1 entita' di suono nella piscina (migliaia di suoni), ogni rifiuto con un messaggio, nessun lavoratore nascosto oltre 15 s (salvo chi costruisce: sta dentro l'edificio finche' non e' finito). **Trovato e corretto**: un edificio rifiutato perche' l'operaio ha gia' nello stesso tic una richiesta piu' forte o precedente (un altro ordine, la morte) diceva NO ROOM FOR MORE UNITS con la piscina quasi vuota; ora tace come il C e come gli altri ordini a chi non li accetta (`TWarConstructionCommands.TryPlaceBuilding`; il messaggio resta solo per piscina o stati pieni; solo testo dell'interfaccia, `WAR_SAVE_MODEL_VERSION` resta 5). **Corretto anche** (caso che nelle partite non si raggiunge): un lavoratore che esce dalla miniera senza posto per lo stato della consegna (512 per tipo) restava nascosto in miniera e prendeva 100 oro a ogni aggiornamento fino a vuotarla (il C scrive su un puntatore nullo); ora va inattivo col carico (`TWarMiningState.UpdateState`, test `GatherStates.DovrebbeUscireDallaMinieraSeNonSiPuoCreareLaConsegna`, falliva prima: 1000 oro presi). Nelle 24 partite gli stati di un tipo occupati non superano 95 su 512 (nessuna perdita), quindi `WAR_SAVE_MODEL_VERSION` resta 5. **Lavoratori fermi** (contati, non corretti): 59 note in 24 partite (fermo da 20 s mentre cammina verso miniera o municipio, o 120 s senza consegne); 36 lavoratori ripartono da soli (da 6 a 101 s dopo la nota, mediana 42), 9 sono ancora fermi alla fine, due per 648 s (umani 11, due contadini col carico d'oro sovrapposti a 0,3 pixel su una casella di una fattoria, accanto a un'altra fattoria e al municipio). Guardati da vicino solo 3 casi (`DELPHIDOOM_WAR_LONGPLAY_DUMP`): (a) orchi 12 a 90 s, un contadino tra due soldati fermi: togliendo uno dei due l'evitamento ridà una velocita'; (b) umani 11 a 252 s, il contadino sta su una casella fissa (la fattoria) che il campo di flusso non raggiunge, va dritto verso il municipio e l'evitamento lo ferma contro le fattorie (togliendo una delle due fattorie riparte); (c) orchi 12 a 124 s, soldati in marcia accanto. **Spiegazione dedotta, non provata contro il C**: l'evitamento e il campo di flusso sono uguali al C sui golden della #195 (non su questi scenari); le unita' non hanno collisione con le caselle fisse, quindi un'unita' puo' trovarsi dentro un edificio e da li' non ha direzione. Due regole del port provate e **tolte** perche' non correggevano il caso di umani 11 (la partita lunga dava lo stesso blocco di 648 s) e un test sintetico non riproduceva il blocco: rifiutare un edificio sopra un'unita' che cammina e far uscire dalla casella fissa verso la casella del campo piu' vicina. **Osservazione dell'utente** (contadino sparito, oro fermo per circa 6 minuti): non riprodotta sulla sua partita. Un lavoratore solo su ogni miniera di umani e orchi 1-2 consegna 13-21 volte in 6 minuti; da ogni casella libera a 4 dal municipio e dalla miniera (380 prove) entra e consegna; 5 lavoratori sulla stessa miniera per 6 minuti senza blocchi; il salvataggio rapido dell'utente (umani 2, 104286 fotogrammi) rigiocato con l'uscita audio non ha lavoratori nascosti ne' fermi, e rigiocato senza uscita (la piscina si riempie dopo 8 minuti come prima della correzione dei suoni) nemmeno. **Meccanismo piu' probabile**: un lavoratore fermo come in (b), sopra o dietro un edificio (disegnato sotto di esso: "sparito") e senza consegne per minuti, finche' il giocatore non lo sposta; in miniera (2 s) e dentro il municipio (1 s) un lavoratore esce dalla selezione e non e' disegnato, ma per pochi secondi.

11. Lavoratori fermi sopra un edificio o a un pixel dal municipio (2026-12-23, seguito del punto 10). **Causa del caso di umani 11 (648 s)**, letta dalla partita lunga con `DELPHIDOOM_WAR_LONGPLAY_DUMP`: i due contadini hanno il centro sulla casella 23,54, dentro la fattoria in 23,53 (2x2); su una casella fissa il campo di flusso non ha direzione (costo non raggiunto), l'unita' va dritta verso il punto del municipio attraverso due fattorie, e l'evitamento, che vede ogni fattoria come un'unita' ferma, sceglie la velocita' zero; il move finisce bloccato dopo 3 s, il follow ne spinge un altro, la ripresa rifa' il campo della meta ma la casella dell'unita' resta fissa: per sempre. Il remake non ha collisione con le caselle fisse (`updatePosition`); nell'originale e in War1gus (Stratagus) un'unita' non sta mai sulle caselle di un edificio. **Secondo caso** (umani 11, fattoria in 28,59, trovato dal test che prova ogni casella degli edifici): un contadino sotto l'angolo del municipio, in portata in caselle ma a 16,9 pixel dal punto del follow (16), tra due fattorie e un contadino fermo: lo stesso giro del punto 8, per la consegna invece della costruzione. **Regole del port** (solo con le regole del port, `PortMissions`, come le altre: `TWarModelContext.PortMovement`, predefinito False come il C, quindi golden 194, 195 e 197 uguali): (1) `TWarFlowSteering.PreferredPass`: su una casella che il campo non raggiunge (non la meta) l'unita' va verso il centro della vicina con il costo piu' basso; (2) il follow della consegna e della raccolta dell'oro (`TWarDeliverState`, `TWarGatherGoldState`) mette `EnoughInRange` come quello della riparazione, quindi finisce dopo un move bloccato se l'unita' e' in portata in caselle; i follow dell'attacco e degli ordini restano come nel C (una prima versione che lo applicava a ogni follow e' stata ristretta: nessuna prova lo chiedeva per il combattimento). **Misura** (le 24 partite lunghe, stesso pilota, base `1b43aa558` contro la correzione; con il cambio le partite divergono, quindi i numeri dicono la tendenza, non i singoli casi, e vittorie o tempi diversi non si attribuiscono alla correzione): note di lavoratori fermi 59 -> 55; con il centro su un edificio 13 -> 0; ancora fermi alla fine 9 -> 1 (il piu' lungo 648 s -> 30 s); ripartiti da soli 36 -> 34 (da 3 a 211 s); note su una casella libera 46 -> 53 (umani 11 da sola 15). **Umani 4** (dungeon, nessun lavoratore) non e' piu' persa a 145 s: finisce a 900 s senza risultato anche con la regola (2) ristretta, quindi la differenza viene dalla regola (1), che cambia il cammino dei combattenti che passano sulle caselle fisse (la roccia del dungeon e' fissa); non analizzato oltre. **Restano** le note su una casella libera: lavoratori fermi tra unita' ferme o in marcia (l'evitamento sceglie la velocita' zero, caso (a) del punto 10; non corretto qui: servirebbe una regola sull'evitamento, che i golden 195 fissano; **corretto dal punto 13** con una regola del port accesa solo con `PortMovement`) e 2 su "unita' ferma" che sono taglialegna nello stato del taglio (classificazione della nota, non un blocco). **Pannello**: nel C il menu dei contadini controlla la maschera del livello solo per la segheria, quindi offre fucina, chiesa e stalla dove il livello non le ha (umani 2: maschera `00201993`, fattoria, caserma, municipio, segheria); War1gus (`war1tool.cpp`, `SmsSaveAllowed`) vieta tutto (`DefineAllowHumanUnits("FFFF...")`) e permette solo le caratteristiche della maschera. Con le regole del port (`TWarMapCommandPanel.PortRules`) i menu offrono solo cio' che la maschera permette, e il menu avanzato degli orchi ha la fucina (il C ripeteva la caserma: gli orchi non potevano costruirla). Che Stratagus nasconda il bottone di un'unita' vietata e' un ricordo, non letto nel `Reference` (Stratagus non c'e'). `WAR_SAVE_MODEL_VERSION` **8**. Test: `DelphiDoom.Tests.War.StaticTileExit` (sul `DATA.WAR` vero: il caso delle due fattorie falliva prima, umani 11 1 casella su 34 falliva prima, umani 2 e orchi 2 0 su tutte), `FollowBlocked` (2 nuovi), `MapUiPanel` (2 nuovi).

12. Unita' del giocatore nelle partite personalizzate (issue #289, 2026-12-25, **differenza voluta dal C**). `wres_loadCustomStartEntities` (`war_resources.c:441`) a ogni giocatore di una posizione alloca un array nuovo e azzerato e continua a contare da `startEntitiesCount`: le unita' del giocatore 0, lette per prime, diventano unita' nulle (tipo 0 = fante, in (0, 0), giocatore 0) e restano solo quelle del computer. Nel C (e nel port fino a oggi) il giocatore di ogni partita personalizzata partiva con un fante (o un grunt) per unita' persa nell'angolo in alto a sinistra e la camera li'. **Formato** (dai dati, non indovinato): la lista del giocatore 0 ha lo stesso formato di quella del giocatore 1, che il C legge bene (x * 2, y * 2, tipo, un byte), e sui 42 livelli personalizzati di `DATA.WAR` (147..188) da' per ogni posizione un municipio e una fattoria sulle mappe di foresta e palude (i "segnaposto" del commento del C, `war_resources.c:647`) e un lavoratore sui dungeon, tutti dentro la mappa e con statistiche; in molte mappe le unita' del giocatore coincidono con quelle del computer in un'altra posizione (per esempio 147: il giocatore della posizione 3 e' dove sta il computer nella 0, 55,11 e 59,12). **Nel port**: `TWarLevelInfoReader` tiene le unita' di entrambi i giocatori (sempre); il difetto del C si rifa' in `TWarCustomGameMaker` con `TWarCustomGameOptions.ZeroPlayerUnitsAsInC`, che `TWarMapLauncher` accende solo **senza** le regole del port (`PortMissions` nil: i rig dei golden 197 `map_custom_*`, che restano uguali al C); `Warcraft32` (anche con `-script`) le ha, quindi il giocatore parte con le sue unita' e la camera su di loro. Il golden `levels` (riga `K`) e' quello del C: `LevelParity` vi confronta le unita' con quelle del giocatore 0 azzerate (`UnitsAsInC`). `WAR_SAVE_MODEL_VERSION` **9** (una partita personalizzata salvata prima si rigiocherebbe in modo diverso). Test: `Level.DovrebbeLeggereUnaMappaPersonalizzata` (falliva prima: unita' nulla al posto del municipio), `MapUiCustom.DovrebbeAzzerareLeUnitaDelGiocatoreSoloComeIlCSeLoSiChiede`, `DungeonConstructs.DovrebbeDareAlGiocatoreLeUnitaDellaSuaPosizioneInOgniMappaPersonalizzata` e `DovrebbeDareAlGiocatoreIlSuoLavoratoreSoloConLeRegoleDelPort` (falliscono prima). **Non provato**: una partita personalizzata a mano e l'originale in DOSBox (se il giocatore parte davvero con municipio e fattoria, o se i "segnaposto" sono sostituiti da altro).

13. Unita' ferme tra unita' ferme o in marcia (2026-12-26, decisione dell'utente, seguito dei punti 10 e 11): l'evitamento del remake (`TWarRvo`) da' velocita' zero a un'unita' che cammina stretta tra altre e il move finisce bloccato dopo 3 s; il follow ne spinge un altro uguale, per minuti (le 53 note "casella libera" della misura del punto 11). **Regola del port** (solo con `PortMovement`, quindi golden 194, 195 e 197 uguali): `TWarStuckEscape` (`Model.StuckEscape`, una passata del move dopo la velocita' scelta): un contadino o un peone (**dal punto 15 solo loro**; la misura qui sotto e' della prima versione, che muoveva ogni unita') con la velocita' scelta di al piu' 1 pixel al secondo da 2 s (`Progress.LowVelocityTime`, gia' contato dal remake e letto da nessuno: dopo i suoi recuperi a 0,5 e 1,5 s, prima della resa a 3 s) va dritta, senza l'evitamento, verso il centro della casella libera piu' vicina: prima le otto accanto, poi quelle a due, e tra quelle dello stesso giro la piu' vicina alla meta del move; libera = dentro la mappa, vuota per la griglia (niente edifici, alberi, unita' ferme) e senza il centro di un'altra unita'. Il conto del progresso continua: se il passo non avvicina alla meta il move si arrende a 3 s come prima, dalla casella nuova (e un follow in portata finisce, punto 11). Campi nuovi di `TWarStateMove` (`Escaping`, `EscapeTarget`, `EscapeTime`: 616 -> 632 byte, uguale a 32 e 64 bit, nello snapshot). **Misura** (le 24 partite lunghe, stesso pilota, base `68903e6c4` contro la regola; le partite divergono, quindi tendenza e non singoli casi): note di lavoratori fermi **55 -> 0** (su casella libera 53 -> 0, "unita' ferma" 2 -> 0), ancora fermi alla fine 1 -> 0; oro entrato 91408 -> 92488, legna 44200 -> 44200; le 12 prove mirate sulla raccolta uguali; vinte umani 1 (1045 -> 1032 s) e orchi 1 (1324 -> 1094 s), orchi 10 non piu' vinta in 15 minuti (608 s prima: partita diversa, analizzata nel punto 14: divergenza, non un difetto della regola). `WAR_SAVE_MODEL_VERSION` **10** (insieme ai filmati, punto 3). Test: `DelphiDoom.Tests.War.StuckEscape` (6; i tre in cui l'unita' si sposta falliscono senza la passata), `FollowBlocked` (le caselle intorno al contadino occupate: senza, il passo lo portava accanto alla fattoria e il test del punto 11 passava anche senza la regola (2)), `StaticTileExit` (umani 11: il lavoratore esce dalla fattoria con la regola (1) senza il passo). **Non provato**: una partita a mano, il confronto in DOSBox.

14. Orchi 10 non vinta in 15 minuti dopo il punto 13 (2026-12-27, seguito della misura del punto 13). **Divergenza, non un difetto della regola**: la missione (136, "Destroy the human camp") parte con 37 soldati e nessun lavoratore (oro e legna entrati 0), quindi ogni passo di `TWarStuckEscape` muove un combattente. Con la passata spenta (sonda temporanea, non nel repository) il seme 1 vince a **608 s come la base** `68903e6c4`: la differenza viene tutta dalla regola, non dai filmati. Sei semi (`DELPHIDOOM_WAR_LONGPLAY_SEED`, nuovo), regola accesa / spenta: 1: nessun risultato a 900 s (1 unita' contro 4) / vinta 608 s; 2: vinta 516 / 506; 3: vinta 523 / **eccezione a 247 s** (sotto), vinta a 672 s con la correzione; 4: vinta 553 / nessun risultato (1 contro 8); 5: vinta 491 / 552; 6: nessun risultato / nessun risultato. Vinte **4 su 6 in entrambi i casi**, quindi il seme 1 e' una partita diversa, non una tendenza; nessuna modifica alla regola. **Deciso il 2026-12-27: solo i lavoratori (punto 15)**. **Domanda posta allora all'utente** (la decisione del 2026-12-26 parla di "lavoratori fermi"): la regola muove anche i soldati; nella sonda tutti i passi contati erano di unita' con uno stato di attacco sulla pila (orchi 10: 125 in 900 s; umani 4, dungeon senza lavoratori: 1400-1800 per partita). Su umani 4, 7 semi, regola accesa / spenta: unita' del giocatore rimaste in tutto 17 / 35, nemici eliminati 1 / 3 partite, semi peggiori 3, migliori 2, pari 2; risultato 0 in tutte e 14 (nessuna vittoria: Lothar non arriva all'uscita col pilota): tendenza, non un esito diverso. Se la regola debba valere solo per i lavoratori, o non sotto un ordine di attacco (come la regola (2) del punto 11), resta una scelta dell'utente. La differenza di umani 4 del punto 11 (regola (1)) resta non analizzata: queste prove spengono il passo, non la regola (1). **Corretto** (differenza voluta, trovato dal seme 3 con la passata spenta, quindi presente anche su `master` prima del punto 13): un'unita' inattiva o in marcia attacca un nemico alla sua **posizione**, l'angolo in alto a sinistra dell'unita' (`CreateAttack(..., Position)` in `TWarIdleState` e nel controllo degli attacchi del move, come il C); con il centro del nemico sulla prima riga o colonna l'angolo e' fuori dalla mappa (fino a mezza casella). Morto il nemico, l'attacco spinge un move verso quel punto e `TWarFlowSteering` chiedeva il campo di flusso della casella (30, -1): `EWarException` e il programma si chiudeva (il C: `assert` o memoria prima dell'array). Ora `TWarFlowSteering.GoalTile` prende la casella del bordo per la meta (anche in `RefreshFlowField` e `PlanMove`); dentro la mappa la casella e' quella di prima, quindi cambiano solo storie che finivano con l'eccezione: golden 194, 195 e 197 uguali e `WAR_SAVE_MODEL_VERSION` resta 10 (come per `MoveMapEdge`). Test: `DelphiDoom.Tests.War.FlowSteeringMapEdge` (3, falliscono tutti prima con `The tile 30, -1 is not in the map` e `-1, 64`); suite War 2045 test, 2016 passati, 29 ignorati, 0 falliti a Win32 e a Win64. **Non provato**: una partita a mano, il confronto in DOSBox.
15. Il passo verso la casella libera vale solo per i lavoratori (2026-12-27, decisione dell'utente, seguito dei punti 13 e 14). `TWarStuckEscape` muove solo contadini e peoni (`TWarUnitClassifier.IsWorker`); un soldato stretto tra altri resta dove e', come nel remake. `WAR_SAVE_MODEL_VERSION` **11** (una partita della versione 10 con soldati fermi si rigiocherebbe in modo diverso). Test: `StuckEscape.DovrebbeLasciareFermoUnSoldato` (fante e grunt, falliscono senza la correzione) e `DovrebbeSpostareAncheUnPeone`. **Misura** (partite lunghe, stesso pilota; base `ea182a328`, che muove ogni unita'; i numeri della base rifanno quelli dei punti 13 e 14): 24 partite, seme 1: note di lavoratori fermi 0 -> **1** (55 senza la regola, punto 13; umani 9, un contadino su un edificio senza consegne da 120 s, che riparte 17 s dopo), ancora fermi alla fine 0 -> 0; oro entrato 92488 -> 98090, legna 44200 -> 43000. **Orchi 10** (nessun lavoratore: come "regola spenta" del punto 14), semi 1..7: vinte 4 -> 5 (608, 506, 672, nessun risultato, 552, nessun risultato, 583 s). **Umani 4**, semi 1..7: unita' del giocatore rimaste in tutto 17 -> 35, nemici eliminati in 1 -> 3 partite, nessuna vittoria in entrambi i casi. **Umani 1** con il seme 1 non e' piu' vinta in 25 minuti (la base la vince a 1032 s): sui semi 1..7 le vinte sono 4 -> 5, quindi partita diversa e non una tendenza. **Non provato**: una partita a mano, il confronto in DOSBox.

## 5. Lista di controllo per la giocata a mano (Warcraft32)

Per ogni voce annotare: missione, tempo di gioco, cosa succede, e se in DOSBox accade lo stesso.

- [ ] **Umani 1** (fattorie e caserma): costruire 6 fattorie e una caserma: arriva la vittoria? I contadini raccolgono oro e legna? Il cibo limita l'addestramento?
- [ ] **Umani 2 e 3**, **orchi 1-3**: condizione di vittoria e di sconfitta (distruggere tutti i nemici, perdere tutto); fine missione e passaggio al briefing successivo.
- [ ] **Umani 4**: si carica (dalla regola dei feriti `e1cf02c61`; `Tools\Verifica\200\Prova-Esecuzioni.ps1` lo prova con codice 0). In DOSBox osservare: dove sono i feriti e Lothar, come appaiono (sprite "wounded"), quanti punti ferita hanno, cosa serve per salvarli (avvicinarsi? un chierico?), cosa diventano, come si vince.
- [ ] **Orchi 4** (dungeon): si carica e la roccia ha le tegole del livello (§2.1, dal 2026-12-16); guardare se le pareti e i bordi della grotta sono come in DOSBox, quali mostri ci sono (§8.1). Nessuno costruisce nel dungeon (nessun lavoratore del giocatore).
- [ ] Missioni dungeon 8 (umani) e orchi 8: pareti della grotta, mostri (§8.1), Medivh, i peoni liberati di orchi 8 contro la roccia (§8.11).
- [ ] Costruzione: anteprima verde/rossa, costo, tempo, annulla (rimborso); riparazione; strade e muri; addestramento in coda e annullamento.
- [ ] Combattimento: frecce, catapulta, incantesimi (pioggia di fuoco, nube velenosa, risuscita, vista), morte e cadaveri, danno ai muri; portata e velocita' rispetto a DOSBox.
- [ ] Movimento: gruppi che si incrociano (evitamento RVO), bloccaggio dopo 3 secondi, percorso attorno ai muri; l'originale non ha formazioni.
- [ ] Nebbia: bersagli rivelati, alberi tagliati, minimappa.
- [ ] Menu F10: opzioni, velocita', volumi, obiettivi, ricomincia, fine; trucchi; Salva (F5) e Carica (F9): tempo di caricamento dopo 5, 15, 30 minuti di partita.
- [ ] Audio: se si sente (effetti con posizione), volume con la distanza; la musica sul MIDI di Windows (`-music midi`, predefinito).
- [ ] Filmati: introduzione dal menu "Replay introduction"; finale dopo "Continue" sull'ultima missione (il trucco `Yours truly` la vince).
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
8. Le voci "dedotte" del §7, nell'ordine del §8.

## 7. Statistiche, costi, tempi e stato iniziale: remake / War1gus / nostro (2026-12-16)

Fonti: remake = tabelle di `war_units.c` (nostro `Model.StatData`, **generato** dal golden del C: il nostro e' uguale al remake
in tutte le righe, salvo dove detto); War1gus = **solo i valori di base** di `scripts\units.lua`, `buildings.lua`, `upgrade.lua`,
`spells.lua` e i predefiniti di `helpers.lua` (velocita' 4, vista 3, armatura 3, portata 1). **Mai `balancing.lua`**: e' un
ribilanciamento di War1gus per il multigiocatore applicato sopra, acceso per predefinito (`RebalancedStats`). Sicurezza:
**letto** = scritto alla lettera nei due sorgenti; **dedotto** = interpretazione (unita' di misura diverse, formula diversa).
Statistiche, costi e tempi **non stanno nel `DATA.WAR`** (sono nell'eseguibile DOS): nessuna di queste differenze e' provabile
dai dati del gioco, quindi **nessuna e' stata cambiata**; quelle aperte vanno nella lista del §8.

### 7.1 Uguali (nessuna azione)

| Voce | Remake = nostro | War1gus | Sicurezza |
|---|---|---|---|
| Punti ferita di fante/grunt, contadino, arciere/lanciere, catapulta, cavaliere/predone, mago, chierico, Lothar, Medivh, Garona/Grizelda, ogre, ragno, melma, elementali, demone | 60, 40, 60, 120, 90, 40, 40, 50, 110, 30, 60, 30, 150, 200/250, 300 | stessi numeri | letto |
| Armatura (fante 2, arciere 1, cavaliere 5, Lothar 5, ogre 3, melma 10, gli altri 0) | come a sinistra | uguale | letto |
| Danno (minimo + casuale nel remake; perforante + base in War1gus): fante 1+9, cavaliere 1+13, Lothar 1+15, ogre 1+12, arciere 4, lanciere 5, maghi 6, catapulta 255 | come a sinistra | stessi numeri | letto (la **formula** e' diversa: dedotto, §8.9) |
| Portata: arciere 5, lanciere 4, catapulta 8, mago umano 3 / orco 2, chierico 1 / negromante 2, elementale dell'acqua 3 | come a sinistra | uguale | letto |
| Costi in oro e legna di unita' ed edifici (fattoria 500/300, municipio 400/400, caserma 600/500, segheria 600/500, stalla/canile 1000/400, fucina 900/400, chiesa/tempio 800/500, torre 1400/300; fante 400, contadino 400, arciere 450/50, catapulta 900/200, cavaliere 850, mago 900, chierico 700) | come a sinistra | uguale | letto |
| Punti ferita degli edifici (fattoria 400, municipio 2500, caserma 800, segheria 600, stalla 500, fucina 800, chiesa 700, torre 900, Stormwind/Blackrock 5000, miniera 25500) | come a sinistra | uguale | letto |
| Tempi di addestramento e costruzione | remake = War1gus x 0,8 in **tutte** le voci (fante 48/60, contadino 60/75, fattoria 80/100, chiesa 160/200, ...) | | dedotto: e' un cambio di unita' di misura, non una differenza |
| Costi dei miglioramenti e delle ricerche (750 / 1500 / 3000) | come a sinistra | uguale | letto |
| Oro, legna, razze, caratteristiche permesse e unita' di partenza dei livelli | letti dal `DATA.WAR` | estratti dallo stesso `DATA.WAR` da `war1tool` | letto (stessa fonte) |
| Vittoria e sconfitta delle missioni 3-12 | (remake: nessuna) | trigger Lua | nostro = War1gus, `TWarMissionGoals` (2026-12-15) |

### 7.2 Diverse (nessuna corretta: dedotte o non provabili dai dati)

| Voce | Remake = nostro | War1gus | Sicurezza |
|---|---|---|---|
| **Numeri dei tipi di unita' 20..29** (il byte del livello) | 20 ragno, 21 melma, 22 elementale del fuoco, 23 scorpione, 24 brigante, 25 "the dead", 26 scheletro, 27 demone, 28 elementale dell'acqua, 29 drago/ciclope/gigante | `war1tool.cpp:3326`: 20 sconosciuto, 21 ragno, 22 melma, 23 elementale del fuoco, 24 scorpione, 25 brigante, 26 sconosciuto, 27 scheletro, 28 demone, 29 sconosciuto | **dedotto, il piu' importante**: le due tabelle sono spostate di uno. Nei livelli: orchi 4 (124) ha 17 unita' di tipo 22 (remake elementali del fuoco, 200 PF e 40 di danno; War1gus melme); umani 8 (131) ha 21 x10, 22 x9, 23 x4, 27 x6, 28 x1; orchi 8 (132) 25 x10, 27 x4, 21 x4, 22 x4, 24 x1, 23 x1. I briefing dicono solo "Turok's band of Ogres" (orchi 4, tipo 19 per tutti e due) e "daemons" (umani 8). §8.1 |
| Scheletro e "the dead" | 25 "the dead": 30 PF, armatura 2, 1+9; 26 scheletro: 40 PF, armatura 1, 1+4, scompare (decay 45) | "Skeleton" (del dungeon): 30 PF, armatura 2, 1/9; "The dead" (evocato): 40 PF, armatura 1, 1/4 | dedotto: per statistiche il 25 del remake e' lo "Skeleton" di War1gus e il 26 (che scompare: e' l'evocato) il loro "The dead": stessi valori, **nomi scambiati**; non cambia il gioco se il numero del livello e' giusto (§8.1) |
| Brigante | armatura 1 | armatura 4 | letto, §8.2 |
| Medivh | portata 5 | portata 8 | letto, §8.2 |
| Elementale del fuoco | portata 1, in mischia | portata 1, ma con il proiettile della catapulta | letto |
| Vista (raggio in caselle) | fante e contadino 2, arciere 5, lanciere 4, catapulta 5, cavaliere 4, maghi 4/3, chierici 3, Medivh 5, mostri 2 | 3 per tutti (predefinito, non scritto per unita'); `balancing.lua` ne mette altri | dedotto, §8.3 |
| Velocita' | pixel/s: contadino, arciere, cavaliere 19,6 (cavaliere 22-26 con i miglioramenti), fante 16,7, catapulta 9,0, maghi e chierici 14,0, ragno, melma e scorpione 26,1, ogre ed elementali 17,9 | scala di Stratagus: fante e contadino 4, catapulta 2, cavaliere 5, maghi 3, ragno e scorpione 5, **melma 2**, elementali 5 | dedotto (scale diverse): l'ordine non e' lo stesso: nel remake la melma e' tra le piu' veloci, in War1gus la piu' lenta; il fante e' piu' lento del contadino solo nel remake. §8.4 |
| Tempi dei miglioramenti | frecce/lance 128, spade/asce 140, cavalli/lupi 140, incantesimi dei maghi 140, dei chierici 128, scudi 128 | spade/asce e scudi 120, frecce/lance e cavalli 140, maghi 140, chierici 120 | dedotto: non e' il rapporto 0,8 delle unita'; frecce e spade sembrano scambiate. §8.5 |
| Mana e costo degli incantesimi | mana 0..255; guarigione 6, vista lontana 70, invisibilita' 200, pioggia di fuoco 25, risuscita 50, vista oscura 50, armatura empia 100, nube 100, evocazioni 51/51/255/250 | mana 0..100; guarigione 2 (per punto), vista 35, invisibilita' 40, pioggia 20, risuscita 25, armatura 55, nube 7, evocazioni 30/30/60/60 | dedotto (scale e regole diverse), §8.6 |
| Oro di una miniera del livello | parola a 16 bit (`0xFE` + 256 x valore: con un valore 40, 10494) | secondo byte x 250 (con 40, 10000); `war1tool.cpp:3260` dice "non so leggere l'oro nel modo giusto" | dedotto, §8.7 |
| Stormwind e Blackrock | non costruibili (costo -1) | 500 oro, 250 legna, tempo 100 | letto; nel remake nessun bottone li costruisce (sono gli edifici delle ultime missioni). Nessuna azione |
| "Sorceress" | non esiste | 40 PF, armatura 4, 1/9, immagine di `contrib` (non del `DATA.WAR`) | letto: aggiunta di War1gus, nessuna azione |
| Ferito (16) | statistiche del port: 60 PF, armatura 0, vista 2, nessun danno | "Wounded" 60 PF; parte a 5 PF solo nello script di umani 4 (dichiarato "Hack") | gia' nel §1 |
| Porte e ingressi del dungeon (0x0C, 0x20 della mappa dei passaggi) | terreno libero | "Door (dungeon only)", "Dungeon entrance? no idea" | dedotto, §8.8 |
| Forzieri del dungeon | tegole qualsiasi (nessuna regola) | "treasure" (tegole 253, 90, 91 del dungeon): un contadino ne prende oro, 100 alla volta | letto in War1gus, dedotto per l'originale, §8.12 |

## 8. Da provare in DOSBox (per l'utente, in ordine di importanza)

Nessuna di queste voci e' stata cambiata nel gioco: la risposta di DOSBox decide se cambiarla (e con quale test).

1. **Mostri dei dungeon** (§7.2, numeri dei tipi): orchi 4 (sotto le Dead Mines) - oltre agli ogre e a Griselda, gli altri 17
   mostri sono **melme** (War1gus) o **elementali del fuoco** (remake)? Umani 8 (torre di Medivh): quanti **demoni** (remake 6,
   War1gus 1), ci sono **scheletri** (War1gus 6) o **ragni** e **melme**? Orchi 8: **briganti** (War1gus, 10) o **non morti**
   (remake)? Uno screenshot di ogni gruppo basta: se ha ragione War1gus, la tabella dei tipi 20..29 del remake e' spostata di uno.
2. **Brigante** (armatura 1 o 4) e **Medivh** (portata 5 o 8): quanti colpi di un fante servono per un brigante; da che
   distanza Medivh attacca.
3. **Vista**: quante caselle scopre un fante, un contadino, un arciere, una catapulta (remake 2/2/5/5, War1gus 3 per tutti).
4. **Velocita'**: un fante e un contadino partiti insieme arrivano insieme? Una melma e' lenta o veloce?
5. **Tempi dei miglioramenti** frecce e spade (cronometro): quale e' piu' lungo.
6. **Mana**: la barra del mago arriva a 100 o a 255? quanto costa una vista lontana e una pioggia di fuoco.
7. **Oro di una miniera** all'inizio di umani 1 (cliccare la miniera: il numero mostrato).
8. **Porte del dungeon**: in umani 4 e orchi 4 ci sono porte (caselle 0x0C) che si aprono o bloccano?
9. **Formula del danno**: un fante contro un fante, quanti colpi in media (remake: 1..9 casuale + 1 meno armatura; Stratagus
   usa base meno armatura piu' perforante, poi una frazione casuale).
10. ~~**Strade, muri e rovine nel dungeon**~~ **Non piu' da provare** (decisione dell'utente del 2026-12-27: si usano le tegole
    di War1gus, §2; resta qui per chi volesse confrontarle). (§2): nessun livello li ha; nel port, dalla correzione del lettore (§4 punto 12), il
    lavoratore del giocatore nelle partite personalizzate 162..167 li puo' costruire (§2.1, censimento della #289); se
    l'originale non permette di costruirli nel dungeon non serve altro. Se li permette (una partita
    a piu' giocatori su una mappa dungeon), uno screenshot di un muro, di una strada e di una rovina decide le tegole. La prova
    utile e' una **partita personalizzata su un dungeon** (municipio, strada, muro), non la campagna (la maschera dei quattro
    dungeon della campagna non permette nulla).
11. **Roccia del dungeon**: un contadino (orchi 8: i peoni liberati) mandato a raccogliere legna contro la parete della grotta
    la taglia? (nel port non piu': §2.1; War1gus nemmeno).
12. **Forzieri del dungeon**: un contadino puo' prendere oro da un forziere (War1gus si), o sono solo decorazione (remake e
    port)?
