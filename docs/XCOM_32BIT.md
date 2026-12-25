# Xcom32: disegno a 32 bit e interfaccia a risoluzione più alta (issue #183)

Analisi fatta **prima** di scrivere codice (fetta 1). Le fette successive aggiornano il capitolo "Stato" in fondo.

## 1. Com'è fatto oggi

- Ogni cosa che si vede è una `TXcomSurface` (`Games\Xcom\Surface`): pixel a **8 bit**, una palette di 256 `TXcomColor`,
  colore 0 trasparente. Gli stati copiano le loro superfici sulla **superficie base** dello schermo
  (`TXcomState.Blit` -> `TXcomScreen.GetSurface`), poi il gioco ci copia contatore dei fotogrammi e cursore
  (`TXcomGame`, `DelphiDoom.XcomEngine.Game.pas:684-687`).
- `TXcomScreen.Flip` (`DelphiDoom.XcomEngine.Screen.pas`) ingrandisce la base alla misura della finestra col pixel più
  vicino (`Zoom`, port di `Zoom::_zoomSurfaceY`) e dà al dispositivo **indici + palette**
  (`IXcomVideoDevice.Present`). Con `useOpenGL` il dispositivo riceve la base non ingrandita (`PresentUnscaled`).
- La conversione a colori avviene **una volta sola, alla fine, nel dispositivo**: GDI con una DIB a 8 bit e la tabella
  dei colori (`TGameHostWinGdiVideoDevice.Present`), OpenGL con una tabella di 256 `Cardinal`
  (`TGameHostWinOpenGlVideoDevice.Draw`).
- **Sullo schermo c'è sempre una sola palette** (`TXcomScreen.SetPalette`, differita al flip come `SDL_SetColors`).
  Le "palette miste" del gioco sono *una* palette di 256 colori composta a pezzi: la palette della schermata
  (`PAL_GEOSCAPE`, `PAL_BASESCAPE`, `PAL_BATTLESCAPE`...) più un blocco di 16 colori di `BACKPALS.DAT` in posizione
  224 (`TXcomState.SetPalette(nome, backpals)`, `State.pas:562-576`), o i 256 colori della battaglia in corso
  (`SetInterface` col terzo argomento, `State.pas:352-354`). Le superfici portano una copia della palette, ma al
  momento del `Blit` **contano solo gli indici**: un popup con un'altra palette cambia la palette di tutto lo
  schermo (come nel vero OpenXcom: è il motivo per cui il geoscape "cambia colore" sotto certi popup).

Conseguenza: la parità sui pixel col vero OpenXcom è parità **sugli indici della superficie base** e sulla palette
dello schermo. Tutto ciò che segue non deve toccare né gli uni né l'altra.

## 2. Censimento: dove il gioco dipende dalla palette a 8 bit

Per ogni voce: dove sta, che cosa fa con gli indici, l'equivalente a 32 bit, il rischio (B basso, M medio, A alto) e
l'ordine proposto (fetta della #183 o "dopo").

| # | Dipendenza | File e routine | Che cosa fa con gli indici | Equivalente a 32 bit | Rischio | Ordine |
|---|---|---|---|---|---|---|
| 1 | Palette unica dello schermo, differita | `XcomEngine.Screen` `SetPalette`/`Flip`; `XcomEngine.State` `SetPalette`, `Init` (`State.pas:427-435`) | gli indici si traducono al flip con la palette corrente | la traduzione si sposta dal dispositivo al **compositore** (stessa tabella, stesso momento): pixel identici | B | fetta 2 |
| 2 | Blocchi `BACKPALS` e palette della battaglia | `State.SetPalette(nome, backpals)`, `SetInterface`, `TXcomStateHost.BattlePalette` | sostituiscono 16 o 256 voci della palette unica | nessun cambiamento: restano voci della palette che il compositore applica | B | fetta 2 |
| 3 | Sfumature per offset d'indice nei controlli | `XcomUi.Window.pas:187-227`, `Frame.pas:101-113`, `TextButton.pas:193-240` (`Invert`), `Bar.pas:146-160`, `Cursor.pas:78-87`, `ArrowButton`, `ScrollBar`, `Slider`, `ComboBox` | il bordo è `colore + n` dentro un blocco di 16; il pulsante premuto è `Invert(mezzo)` | restano a 8 bit; ad alta risoluzione le **cornici** si ridisegnano alla scala vera con gli stessi indici (rettangoli concentrici di spessore 1 pixel vero o `s` pixel) | M | fetta 3, dopo il globo |
| 4 | Colore del testo per offset | `XcomUi.Text.pas:426-454` (`SetColor`, `SetInvert`, contrasto), `XcomSurface.Font` (i glifi hanno indici 1..5, `Offset(colore)`), `TextList.pas`, `NumberText` (`TXcomSurfaceShader`) | il glifo è una rampa di 5 indici spostata sul colore | **issue #184** (font TTF): il testo ad alta risoluzione non ha più una rampa d'indici ma copertura (alpha) per un colore RGB preso dalla palette (`colore + 1..5` -> interpolazione); aggancio dichiarato al §5 | A | #184 |
| 5 | Globo: ombra della notte | `XcomGeoscape.Globe.pas` `DrawShadow` (940-979), `ShadowValue`, `FShadeGradient`, rumore 60x60 | terra: `indice + ombra/3` saturato nel blocco di 16; mare (`OceanShading`): `OceanColor + ombra` su 32 indici | fetta 3: stesso calcolo per indice ma **per pixel vero** (normale della sfera calcolata alla risoluzione alta, rumore ingrandito). Fetta 4: ombra continua (moltiplicazione RGB, niente scalini da 16) | M | fetta 3 / 4 |
| 6 | Globo: terra a texture | `Globe.DrawLand` -> `TXcomGfx.DrawTexturedPolygon` (`XcomSurface.Gfx`), texture 32x32 di `TEXTURE.DAT` | poligoni riempiti con la texture ripetuta in coordinate di schermo | poligoni rasterizzati alla risoluzione vera, texture ingrandita col pixel più vicino (stesso disegno, bordi lisci) | M | fetta 3 |
| 7 | Globo: linee | `Globe.XuLine` (1052-1118: radar e rotte, **legge** il pixel sotto e lo schiarisce di `ombra`), `DrawDetail` (`TXcomGfx.DrawLine`, confini), `DrawOcean` (`DrawCircle`) | linee di 1 pixel base; `XuLine` dipende dall'indice che trova | le stesse routine su una superficie `s` volte più grande: linee di 1 pixel vero | M | fetta 3 |
| 8 | Globo: marcatori che lampeggiano | `Globe.Blink` (799-808): `FMarkerSet.GetFrame(i).Offset(±1)` | il lampeggio è uno spostamento d'indice | immagini originali ingrandite; il lampeggio resta lo stesso `Offset` | B | fetta 3 |
| 9 | Battlescape: luce delle tegole e delle unità | `XcomBattlescape.Map.pas` `BlitShade` (426-439), `DrawUnit` (944-952), `DrawTerrain`; `XcomSurface.Shade` (`TXcomStandardShade`: `indice + ombra` saturato nel blocco di 16, 16 livelli) | l'ombra è un passo dentro la rampa di 16 indici del colore | luce continua: `RGB * f(ombra)` con la curva ricavata dalle rampe della palette (o interpolata tra due livelli durante il passo: oggi `LUnitShade` è già un'interpolazione intera, 944) | A | fetta 4 |
| 10 | Battlescape: sprite ricolorati | `XcomBattlescape.UnitSprite*.pas` (`TXcomColorReplaceShade`, tabelle di ricolorazione di capelli/pelle/divisa), `Inventory`, `MedikitView`, `ModSprites` | sostituzione del blocco di 16 (`newBaseColor`) tenendo l'ombra | restano a 8 bit (sono *contenuto*): la ricolorazione avviene prima della composizione | B | non toccare |
| 11 | Battlescape: fumo e fuoco | `Map.pas` 953-969 (fotogrammi di `SMOKE.PCK` con ombra, copertura per densità), `Map.DrawParticles` (706-727) con `TXcomTransparencyTable` (`Mod::createTransparencyLUT`: per tinta, 4 opacità, l'**indice più vicino** al colore mescolato) | la trasparenza è una tabella indice->indice (256 colori: bande e colori sbagliati) | alpha vero: `dst = dst*(1-a) + tinta*a` sullo strato RGBA; per il fumo di `SMOKE.PCK` un alpha dalla densità al posto del fotogramma pieno | A | fetta 4 |
| 12 | Battlescape: proiettili, esplosioni, cursore 3D, frecce | `Map.pas` (`CreateArrow` 289-313, `Offset` 882-928), `Projectile`, `Explosion` | sprite a indici con `Offset` | restano a 8 bit, ingranditi | B | non toccare |
| 13 | Dissolvenze | `XcomMenu.VideoState.pas:346-373` (`FadeStep`: 20 passi sulla **palette** dello schermo), `XcomMenu` diapositive; `StartState` | la dissolvenza scala i 256 colori della palette | funziona da sé (la palette è applicata alla composizione); a 32 bit si potrebbe fare per pixel, ma non serve | B | nessuno |
| 14 | Cicli e lampeggi a indici | `XcomBattleStates.WarningMessage.pas` (colore che scende di un indice per passo), `XcomGeoscape.BaseDefenseState`, `DogfightState.pas` (`Offset`, radar, 15 accessi ai pixel), `TextList` (riga selezionata: `Offset`/`Invert`), `ScrollBar` | animazioni fatte spostando indici | restano a 8 bit | B | non toccare |
| 15 | Colore più vicino in palette | `XcomSurface.Sdl.FindColor`, `XcomSurface.Gfx` (`DrawLine`/`DrawString`: `SDL_MapRGBA`, tabella 3-3-2) | un RGB chiesto diventa l'indice più vicino | a 32 bit il colore chiesto si usa direttamente; riguarda solo `DrawString` (FPS, debug) | B | dopo |
| 16 | Immagini con palette propria | `XcomEngine.ModResources` (`.SCR/.BDY/.SPK/.LBM`, PNG a palette degli `extraSprites`), `XcomMenu.VideoState` (FLI/FLC: palette per fotogramma), `XcomUfopaedia.ArticleState` | l'immagine porta indici pensati per *una* palette; lo stato la impone allo schermo | restano così; una sola palette per fotogramma basta sempre (anche FLC) | B | nessuno |
| 17 | Screenshot e `-shot` | `Screen.DisplayPixels`, `Games\OpenXcom\ShotRunner.Shot`, `TXcomMemoryVideoDevice` | salvano indici + palette | il percorso a 8 bit resta com'è; con la composizione a 32 bit `-shot` salva il fotogramma RGB composto | B | fetta 2 |
| 18 | Filtri e shader OpenGL | `GameHost.Win.OpenGlVideoDevice` (`PresentUnscaled`: lo shader lavora sull'immagine 320x200) | lo shader riceve l'immagine base convertita | con la composizione a 32 bit lo shader riceve il fotogramma **già composto** alla misura della finestra (cambia il risultato degli shader che ingrandiscono: dichiarato) | M | fetta 2 |
| 19 | Minimappa, scanner, medikit, grafici | `XcomBattleStates.MiniMapView` (ombra per indice), `ScannerView`, `XcomGeoscape.GraphsState` (linee con `TXcomGfx.DrawLine`), `XcomBasescape.BaseView` | misto di sprite e linee | le **linee dei grafici** sono vettoriali: stesso meccanismo del globo (strato di dettaglio) | M | dopo il globo |

### I cinque punti più rischiosi

1. **Ordine di copia e strati di dettaglio (fetta 3).** Le superfici si copiano una sull'altra sulla base a 8 bit: chi
   disegna "alla risoluzione vera" non può scrivere sulla base. Serve uno strato ad alta risoluzione *per widget* e
   una regola per sapere, pixel per pixel, se quel widget è ancora visibile o è stato coperto (pulsanti, popup,
   cursore). Un errore qui si vede come dettagli del globo che bucano una finestra.
2. **Luce del Battlescape (voce 9).** L'ombra a 16 passi dentro la rampa è *il look* del gioco e le rampe della
   palette non sono lineari né uguali tra colori: una luce RGB continua cambia i colori (i blocchi con rampe corte
   saturano prima). Va ricavata dalle rampe vere, colore per colore.
3. **Fumo, fuoco e particelle (voce 11).** Oggi sono indici scelti da una tabella; l'alpha vero vuole che la mappa
   tattica si componga in RGBA (strato della mappa separato dal pannello), cioè un secondo bersaglio di disegno per
   `TXcomBattleMap` e l'ordine di disegno per tegola conservato.
4. **Testo (voce 4, #184).** Glifi a rampe d'indici contro glifi a copertura: due agenti sulla stessa classe
   (`TXcomText`). Qui non si tocca; si lascia l'aggancio (uno strato di dettaglio come quello del globo).
5. **Parità (tutte).** Ogni routine condivisa tra il percorso a 8 bit e quello nuovo (il globo che si disegna due
   volte, lo schermo che compone in due modi) può spostare un pixel del percorso vecchio. Regola: il percorso nuovo
   è **aggiunto** (oggetti in più creati solo se la strategia c'è), mai un ramo dentro un ciclo esistente; verifica
   byte per byte di `-shot`/`-script` e delle suite dopo ogni fetta.

## 3. Architettura proposta

```
stati e widget (8 bit, invariati) ──Blit──> superficie base (8 bit) ──┐
widget vettoriali (globo) ──strato di dettaglio (8 bit, s volte più grande)──┤
                                                                       v
TXcomScreen.Flip ── senza strategia ──> Zoom a indici ──> IXcomVideoDevice.Present(indici, palette)    [oggi, predefinito]
                └── IXcomFrameComposer ──> fotogramma BGRA alla misura della finestra ──> IXcomTrueColorDisplay.PresentTrueColor
```

- **Dove sta la conversione.** In una classe nuova di `Games\Xcom\Engine`, `TXcomTrueColorComposer`
  (`IXcomFrameComposer`): riceve dal flip la superficie base, la palette differita, la misura dello schermo e le
  bande nere, e produce un fotogramma `TArray<Cardinal>` (`$FFRRGGBB`, righe dall'alto) alla misura della finestra,
  ingrandendo con gli stessi passi di `Zoom` (stessa tabella dei passi: a qualunque scala il pixel scelto è lo
  stesso del percorso a 8 bit). La palette è applicata **qui**.
- **Quale interfaccia cambia.** Nessuna firma esistente. Si aggiungono:
  `IXcomFrameComposer` e `IXcomDetailLayers` (`DelphiDoom.XcomEngine.TrueColor.Intf`), l'interfaccia opzionale del
  dispositivo `IXcomTrueColorDisplay` (come `IXcomWindowStyle`/`IXcomFilteredDisplay`: chi non ce l'ha non è
  usato), e in `Framework\Sistema\GameHost` `IGameHostTrueColorDisplay` (unit nuova) implementata dai dispositivi GDI (DIB a 32
  bit) e OpenGL (la texture BGRA che già usa) e inoltrata dal selettore. `TXcomScreen.Create` prende un terzo
  argomento facoltativo (`AComposer = nil`).
- **Come si sceglie il percorso.** Nel composition root (`Games\OpenXcom\DelphiDoom.Xcom.GameComposition.pas`): se le
  impostazioni chiedono la composizione a 32 bit (`-truecolor` sulla riga di comando o `trueColor: true` in
  `options.cfg`) **e** il dispositivo è un `IXcomTrueColorDisplay`, lo schermo riceve un `TXcomTrueColorComposer`;
  altrimenti `nil` e lo schermo fa esattamente ciò che fa oggi. Nessun `{$IFDEF}`, nessun `if` nei widget: un widget
  chiede `Host.Screen.DetailLayers` e, se è `nil` o la scala è 1, non fa nulla di nuovo.
- **Strati di dettaglio (fetta 3).** `IXcomDetailLayers`: `DetailScale` (intero: finestra = base × s senza bande,
  altrimenti 1), `BeginLayer(base, rettangolo)` prima che il widget si copi sulla base e `EndLayer(base, dettaglio)`
  dopo. Il compositore tiene due copie del rettangolo (prima e dopo la copia del widget). Al flip, per ogni pixel
  base del rettangolo: se l'indice finale è ancora quello lasciato dal widget, i suoi `s × s` pixel veri vengono dallo
  strato di dettaglio (dove lo strato è trasparente, da ciò che c'era *prima* del widget); se è cambiato (un
  pulsante, un popup, il cursore sopra), si usa il pixel base ingrandito. Così l'ordine di copia resta quello del
  gioco senza toccare `TXcomSurface.Blit`. Limite dichiarato: un pixel coperto da qualcosa con lo **stesso indice**
  è preso per scoperto (l'errore è un dettaglio del widget dello stesso colore: non visibile).
- **Il globo.** `TXcomGlobe` non cambia le sue routine: quando c'è una scala di dettaglio possiede un **secondo
  globo** `s` volte più grande (stessa classe, costruito con le texture e i marcatori ingranditi col pixel più
  vicino), gli copia vista e stato prima di disegnare e ne dà la composizione come strato. Le routine sono le stesse:
  poligoni, cerchi e linee vengono rasterizzati alla risoluzione vera per costruzione.
- **Aggancio per #184 (testo TTF).** Lo strato di dettaglio è il punto d'ingresso: un `TXcomText` ad alta risoluzione
  si registrerà con `BeginLayer`/`EndLayer` come il globo. Finché #184 non c'è, le etichette del globo sono il testo
  a 8 bit ingrandito (`TXcomGlobe.BlitLabel`, unico punto da sostituire). Per l'alpha dei glifi servirà uno strato
  RGBA (oggi lo strato è a indici): `IXcomDetailLayers` andrà esteso con un `EndLayer` che prende pixel BGRA; il
  compositore ha già tutto il resto.

## 4. Che cosa non conviene fare

- **Portare `TXcomSurface` a 32 bit.** Tutto il contenuto, i controlli e gli effetti (voci 3, 8, 10, 12, 14) sono
  aritmetica sugli indici; i golden di centinaia di schermate sono impronte di indici. Si perderebbe la parità per
  guadagnare nulla: l'originale *è* a 256 colori.
- **Una palette per superficie alla composizione.** Lo schermo ne ha una sola per costruzione (§1); comporre "per
  superficie con la sua palette" cambierebbe i pixel dove oggi un popup ricolora lo sfondo, cioè romperebbe la
  parità a scala 1. La composizione per strato serve solo agli strati di dettaglio, che usano la stessa palette.
- **Filtri di ingrandimento (HQx, xBRZ) sul fotogramma composto**: inventano pixel; il mandato è immagini originali
  col pixel più vicino e vettori veri. **Decisione cambiata con la issue #207** (§11): l'ingrandimento liscio c'e',
  ma solo per la mappa del Battlescape, solo dietro un'opzione **spenta di default** e senza inventare colori
  (Scale2x/3x ripetono i pixel vicini).
- **Rasterizzare i vettori con l'antialiasing** in questa fase: richiede lo strato RGBA e cambia l'aspetto (linee
  grigie su terra a 256 colori). Prima la geometria vera a indici, poi (fetta 4) l'alpha.
- **Riscrivere `DrawTexturedPolygon`/`XuLine` con coordinate in virgola mobile "più precise"** nel percorso a 8 bit:
  sono port fedeli di SDL_gfx e di `Globe.cpp` e hanno i loro golden.
- **Far scalare l'immagine allo shader OpenGL quando c'è la composizione a 32 bit**: i due ingrandimenti non si
  compongono (lo strato di dettaglio esiste solo alla misura finale).

## 5. Ordine dei lavori

1. Fetta 2: compositore, interfacce, dispositivi, `-truecolor`, `-shot` RGB; verifica a scala 1 (pixel uguali) e a
   scala 2 (uguale allo zoom a indici convertito).
2. Fetta 3: strati di dettaglio e globo; poi cornici (`Window`, `Frame`, `TextButton`) e linee dei grafici.
3. Fetta 4 (solo dopo): strato RGBA, luce continua del Battlescape, fumo/fuoco/particelle con alpha.

## 6. Stato

- Fetta 1 (questo documento): fatta.
- **Fetta 2 (composizione finale in RGBA): fatta.** Come al §3. `TXcomScreen` riceve il compositore dal composition
  root (`TXcomGameComposition.CreateFrameComposer`: `-truecolor` o `trueColor: true` in `options.cfg`); senza, nulla
  cambia. Rispetto al progetto: lo zoom a indici (`DisplayPixels`) con il compositore si fa solo a richiesta; le
  bande nere hanno il colore 0 della palette come nel percorso a 8 bit. Numeri in `Games\Xcom\Engine\CLAUDE.md`:
  percorso a 8 bit 7 PNG su 7 identici byte per byte; con l'opzione a scala 1 e 2 zero pixel diversi dopo la palette
  (tolto il globo fine a scala 2).
- **Fetta 3 (scala intera piu' alta): fatto il globo del Geoscape**, come al §3 (secondo globo + strato di
  dettaglio; `Games\Xcom\Geoscape\CLAUDE.md`). La scala e' quella che il gioco ha gia' (misura della finestra diviso
  misura dell'immagine: 640x400, 960x600, 1280x800 su 320x200), non un'opzione nuova. **Non fatto**: le linee dei
  grafici (`GraphsState`: stesso meccanismo, uno strato per il riquadro del grafico), il radar del dogfight, la
  minimappa. **Cornici e pulsanti: deciso di non farli.** Sono rettangoli allineati agli assi: l'ingrandimento col
  pixel piu' vicino li rende gia' esatti, e ridisegnarli "alla risoluzione vera" li farebbe solo piu' sottili (un
  bordo di 5 pixel veri invece di 5 pixel del gioco), cambiando le proporzioni dell'interfaccia senza guadagno.
  Il testo e' della #184 (aggancio: `TXcomGlobe.BlitLabel` e, per i widget, `IXcomDetailLayers`).
- **Fetta 4 (trasparenze ed effetti veri): non iniziata**, per scelta (la 3 non e' completa). Che cosa serve, in
  ordine: (1) estendere lo strato di dettaglio a **BGRA con alpha** (`EndLayer` con pixel a colori; il compositore
  fa `dst = dst*(1-a) + src*a` al posto della copia) - serve anche alla #184; (2) dare a `TXcomBattleMap` un
  secondo bersaglio per fumo, fuoco e particelle: oggi `DrawParticles` scrive sulla mappa l'indice della tabella
  di `TXcomTransparencyTable` e il fumo e' un fotogramma pieno di `SMOKE.PCK`; nel percorso nuovo li registrerebbe
  (posizione, tinta, opacita' 1..4 o densita') in uno strato alla scala 1 che il compositore mescola in RGB, lasciando
  invariato cio' che scrive sulla superficie a 8 bit; l'ordine per tegola resta giusto solo se lo strato ricorda
  **dopo quale sprite** e' stato disegnato (stesso criterio "il pixel e' ancora quello che ho lasciato"); (3) la luce:
  `TXcomSurfaceShader.Blit` con ombra `n` sposta l'indice di `n` nella rampa; per una luce continua serve, per ogni
  blocco di 16 colori della palette, la curva di luminosita' della rampa (non e' lineare ne' uguale tra blocchi) e
  uno strato che porti "indice base + ombra frazionaria": si interpola tra i due colori vicini della **stessa
  rampa**, cosi' ai valori interi il risultato coincide col gioco. Il rischio e' quello detto al §2 (punti 2 e 3):
  vanno fatti uno alla volta con un confronto visivo, non c'e' un riferimento con cui fare parita'.
- **Prestazioni** (millisecondi per fotogramma, `-script`): opzione spenta invariata (menu 0,9, geoscape 1,7,
  battaglia 25); accesa a 2x menu 1,4, battaglia 25,6, geoscape 5,4; geoscape a 3x 9,2 e a 4x 15,2 (il globo fine
  si ridisegna per intero a ogni passo del tempo: e' il primo punto da ottimizzare, ridisegnando l'ombra solo
  quando il sole si e' mosso di un livello).

## 7. Seconda parte della #183 (stato per punto)

1. **Prestazioni del globo fine: fatto.** Composizione per righe (`TXcomTrueColorComposer` ricorda base, palette, strati e sfumature
   del fotogramma prima e ricompone solo le righe cambiate), terra del globo fine rasterizzata una volta per vista, ombra della
   notte a numeri interi (`TXcomGlobeNightShade`: tabella di altezze a 16 bit al posto di 20 MB di normali) ridisegnata solo
   quando il sole si sposta di un quarto di livello, `Overlay` che salta quattro pixel vuoti alla volta. Geoscape con
   `-truecolor`, ms per fotogramma, minimo (mediana) su 3 corse, binario di partenza -> nuovo: 2x 4,73 (5,04) -> 1,68 (2,57);
   3x 9,26 (9,78) -> 2,52 (2,79); 4x 15,42 (15,94) -> 3,06 (3,08). Col globo che **ruota** a 4x (rifa' la terra a ogni
   passo) 38,5 (38,7) -> 15,0 (15,1); il pavimento a 8 bit di quella scena e' 6,7: restano 8 ms di terra del globo fine
   (rasterizzare 1280x800 di poligoni; la misura per fase ha dato terra 4,2 e ombra 2,6 ms).
2. **Opzione nel gioco: fatta.** Riga "32-bit drawing" in una sezione "DELPHIDOOM" **in fondo alle opzioni avanzate**
   (`IXcomExtraOptions`, `TXcomTrueColorOption`: chiave `trueColor` di `options.cfg`); le schermate di OpenXcom sono quelle
   di prima salvo il cursore della barra della lista avanzata (224 pixel, la lista ha righe in piu'). `TXcomScreen`
   riceve il compositore a ogni `ResetDisplay` (`ComposerSource`): OK nelle opzioni accende e spegne senza riavviare.
3. **Resto della fetta 3: fatto in parte.** Linee dei grafici (`TXcomLineWidget`: a 8 bit le stesse linee, in piu' lo strato
   di dettaglio con penna larga quanto la scala), globo fine con confini, radar e rotte con penna `(scala+1)/2` e cerchi dei
   radar con `lati x scala` lati. **Non fatti**: radar e proiettili del dogfight e minimappa del Battlescape sono bitmap fatte
   pixel per pixel (nessuna linea vettoriale da rifare piu' fine); renderli piu' fini vorrebbe dire reinventarli.
4. **Fetta 4: fatta in parte.** `IXcomBlendLayers` (interfaccia opzionale del compositore, funziona a ogni scala) e
   `TXcomBlendOverlay`: la mappa del Battlescape dice quali pixel sono una sfumatura (**fumo e fuoco delle tegole** come veli
   con opacita' dalla densita', **ombra ellittica sotto le unita'**) e quale colore hanno; lo sprite resta nella superficie a
   8 bit come sempre, il compositore mette il colore mescolato dove il pixel e' ancora quello lasciato dal widget. L'ordine per
   tegola e' quello dei blit (ogni sprite solido toglie la sfumatura che copre). **Non fatti**: la luce continua (resta a rampe
   di 16: le rampe non sono lineari ne' uguali tra i blocchi e non c'e' un riferimento con cui controllare i colori), le
   particelle del vapore sott'acqua (la tinta RGB sta nelle tabelle di trasparenza, non nell'indice). Il fumo non e' stato
   visto in una battaglia vera (gli scenari di prova non ne hanno e non si riesce a metterne senza editare il formato
   binario delle tegole): e' provato coi test dell'overlay e del compositore; l'ombra delle unita' si vede ma e' sottile.
5. **Screenshot e shader: non fatto** (F12 salva ancora lo schermo a indici senza dettaglio; uno shader diverso da `Raw` con
   `-truecolor` riceve il fotogramma gia' alla misura della finestra: non verificato).
- **Testo (issue #184, seconda parte): fatto per `Text`, `TextButton`, `TextList`, `TextEdit` e le etichette del globo.** Non serve estendere `IXcomDetailLayers` (lo strato e' a indici, senza alpha): c'e' una seconda interfaccia, `IXcomInkLayers`, sullo stesso compositore, con un buffer di **inchiostro** (indice di palette + copertura, e contorno) a `s x s` per pixel del gioco; il compositore mescola in RGB con la palette del flip. L'immagine a 8 bit sotto resta il testo a bassa risoluzione, **non coperto**: e' lei a dire dove il testo e' ancora visibile (un pixel che il widget ha lasciato e che non e' stato ricoperto), e cio' che il testo copriva viene dalla faccia del widget. Dettagli e limiti in `Games\Xcom\Surface\CLAUDE.md`. Non fatto: numeri (`NumberText`), grafici, dogfight e altri disegni di testo fuori da quei widget (restano il testo a 8 bit ingrandito).

### Dopo l'unione con la seconda parte della #184 e punto 5

- **Unione**: `TXcomTrueColorComposer` ha insieme `IXcomInkLayers` (testo a risoluzione vera) e `IXcomBlendLayers`; la cache per righe tratta il rettangolo di uno strato di inchiostro come sempre da ricomporre (l'inchiostro si mescola sopra il fotogramma) e non confronta il dettaglio degli strati di inchiostro. Il compositore con cui si caricano i font e' il primo di `ComposerSource` e resta lo stesso se l'opzione si spegne e si riaccende. Prova con `-truecolor -fonts` (Tahoma) a 2x e 4x, schermata dei grafici: stessa schermata raggiunta con due storie diverse (tre clic sui pulsanti, o uno solo) **0 pixel diversi** su 256000 e su 1024000: nessuna riga stantia; testo nitido, linee dei grafici e globo fine insieme (catture nello scratchpad `ink_*`).
- **Punto 5 fatto in parte.** F12 nella finestra non faceva nulla (`OnScreenshot` non era collegato nel programma): ora salva `screenNNN.png` nella cartella utente; `TXcomScreen.Snapshot` da' il fotogramma del compositore (con testo e dettagli) o, a 8 bit, gli indici con la palette (PNG RGB, non piu' a palette). F12 a 4x con `-truecolor` uguale alla cattura della finestra a meno dell'orologio (888 su 1024000). Shader diversi da `Raw` con `-truecolor`: `Scale2x` si carica e si vede (7388 pixel diversi da `Raw` a 4x: lavora sul fotogramma gia' alla misura della finestra, quindi non ingrandisce piu'; l'effetto e' un lisciamento dei bordi, non un ingrandimento); non verificato a occhio con gli altri 22.
- **Finestra vera** (Mesa/SVGA3D, `PostMessage`, `PrintWindow`, `-truecolor`, geoscape): GDI contro OpenGL `Raw` a 2x 80 pixel diversi su 256000, 3x 694 su 576000, 4x 1540 su 1024000 (orologio e lampeggio). Non guardati: schermo intero e finestra ridimensionata, Battlescape in finestra.

## 8. Ultimo giro della #183 (chiusura)

Strumenti (`Tools\Verifica\176`): `Make-XcomSmokeScenario.ps1` (fumo e fuoco nei byte di `binTiles` di un salvataggio di battaglia: il campo e' base64 e ogni tegola e' un record di `tileTotalBytesPer` byte, indice, 4 id, 4 id di set, **fumo, fuoco**, flag), `Run-XcomBattleScene.ps1` (`Xcom32 -script` a scala 1..4 o 2,5, con e senza `-truecolor`, TFTD e UFO, `-Measure` per i secondi di CPU), `Run-XcomWindowPost.ps1` (la finestra vera con **soli `PostMessage` e `PrintWindow`**: movimento, clic, tasti, `SetWindowPos`, schermo intero; nessun input vero).

1. **Fumo e fuoco in una battaglia vera: fatto, nessun difetto.** Scenario: `g03_2` (TFTD) e `g07_3` (UFO) con 98 e 56 tegole con fumo da 1 a 15 e fuoco. Il fuoco **si disegna solo se la tegola ha anche fumo** (`TXcomBattleMap.Draw`: `Smoke <> 0` e scoperta): un fuoco senza fumo non si vede, come in OpenXcom. A 8 bit i PNG sono **identici byte per byte** al binario di `142d954e` (TFTD e UFO). Con `-truecolor` a scala 1, 2, 3 e 4 il fumo e' un velo con opacita' crescente con la densita' (sul pixel pieno dello sprite, i buchi del retino lasciano il fondo), il fuoco un velo a 208/256: **giudizio**: leggibile e piu' morbido dell'originale (i puntini dello sprite hanno meno peso), l'ordine per tegola e' quello dei blit (il soldato davanti al fumo e' coperto dal fumo della tegola davanti, come a 8 bit), nessun bordo ne' tegola mancante. Senza fumo, le sole differenze a 32 bit sono l'ombra ellittica sotto le unita' (588 pixel su 256000 a 2x). Catture nello scratchpad (`w\tftd{1..4}_tc{0,1}`, `ufo2_tc{0,1}`).
2. **Finestra vera: fatto** (Mesa/SVGA3D, `-truecolor`, `PostMessage` e `PrintWindow`). *Scala 2, 3, 4, GDI contro OpenGL `Raw`* (battaglia senza fumo, che anima): 268, 387 e 0 pixel diversi (bolle del respiro e orologio); con il fumo (anima per intero) decine di migliaia, ed e' il fumo che ruota: **a 3x la finestra GDI e' uguale al fotogramma di `-script` con 0 pixel su 576000**. *Schermo intero* (1920x1080): l'immagine e' allungata nel rettangolo 1728x1080 con le bande nere ai lati (il dispositivo allunga il fotogramma come a 8 bit; non c'e' dettaglio fine perche' la scala non e' intera): 0 e 2132 pixel diversi tra GDI e OpenGL a 4x, nessun residuo. *Finestra ridimensionata* (`Resizable`; 640x400 -> 800x500 -> 960x600 -> 1000x400 -> 640x400): dopo ogni misura il fotogramma e' uguale a quello di `-script` alla stessa misura a meno dell'orologio (800x500, non intera: 253 GDI e 270 OpenGL; 960x600: 63 e 0), con le bande a 1000x400, e il ritorno a 640x400 e' uguale al primo fotogramma (GDI 0 pixel): niente righe stantie ne' residui. *Battlescape in finestra*: caricato con soli messaggi. *Cambio a caldo dell'opzione "32-bit drawing"*: dal menu principale la schermata dopo OK e' uguale al fotogramma `-script` con `-truecolor` (GDI 0 pixel su 256000). **Difetto trovato (segnalato dall'utente) e corretto**: dalla battaglia e dal geoscape **OK delle opzioni non faceva nulla** (`TXcomMenuOptionsNavigator.Restart` gestiva solo il menu): l'impostazione non si applicava e la schermata restava aperta (anche con il binario di partenza). Ora toglie opzioni e pausa e il gioco torna in cima; in battaglia con GDI e OpenGL l'opzione accesa a caldo cambia la scena (960 e 928 pixel su 270 righe, contro 164-340 di rumore a opzione spenta di nuovo). Test `LeOpzioniDiUnaBattagliaDovrebberoTornareAlloStatoCheLeHaAperte`; `Games\Xcom\Menu\CLAUDE.md`. A 2x **a parita' di scena la voce cambia pochi pixel per scelta** (globo fine, linee dei grafici, testo con font, fumo, fuoco, ombra delle unita'): il resto e' lo stesso fotogramma di prima.
3. **Righe stantie: fatto, nessuna trovata.** `TTestXcomTrueColorStale` (21 test): una storia casuale ma fissa (xorshift) di pixel, palette e widget (dettaglio, sfumatura, inchiostro: compaiono, cambiano contenuto, si spostano, spariscono, coperti dopo) e a ogni fotogramma il frame del compositore che vive da piu' fotogrammi (la cache) e' confrontato con quello di un compositore nuovo (ricomposizione intera: un primo fotogramma con un'altra palette le fa rifare tutte le righe). Sette misure (1x, 2x, 3x, 4x, non intera, bande), il **ridimensionamento** con `ResetDisplay` a caso e lo **spegnimento e riaccensione dell'opzione** (`ComposerSource` che da' `nil`), anche insieme, piu' quattro scenari mirati (testo, grafico, fumo, lista che scorre). Il test ha un dente: togliendo dal compositore il confronto delle sfumature falliscono 10 test.
4. **Decisioni.**
   - (a) **Radar, proiettili del dogfight e minimappa: niente da rifare piu' fine.** `TXcomDogfightState`: l'unico disegno geometrico e' il righello di portata di ogni arma (`FRange`: `SetPixel` di una linea orizzontale a tratti di 1 pixel e una verticale, nella finestra del dogfight da 160 x 96); il radar e' un'immagine (`FWindow`, i raggi sono un'animazione di palette), l'UFO e i missili sono macchie `UFO_BLOBS` e `PROJECTILE_BLOBS` di 13x13 e 3x6 pixel il cui colore e' `pixel del radar - offset` (aritmetica sull'indice: e' lo stesso trucco della luce), i raggi sono colonne di un pixel; farli piu' fini vorrebbe dire sostituire la grafica di UFO con un'altra. `TXcomMiniMapView`: la mappa e' fatta di sprite da 4x4 pixel per tegola; le sole linee sono i quattro segmenti d'angolo che segnano la vista (`TXcomGfx.DrawLine`, 4-8 pixel, colore che pulsa): a 4x sarebbero piu' sottili del pixel della mappa che attraversano, come le cornici del §3 (lo stesso ragionamento: piu' sottili, non piu' fedeli).
   - (b) **Luce a rampe, per scelta.** L'ombra di una tegola e' un **intero** per tegola (`LTileShade`, da 0 a 15) e lo sprite sposta l'indice di quel numero nella rampa di 16 colori: nel gioco non esiste un valore frazionario da mostrare, e una luce continua tra due tegole sarebbe un'interpolazione inventata; le rampe non sono lineari ne' uguali tra i blocchi della palette e non c'e' un riferimento con una metrica oggettiva sui pixel.
   - (c) **Particelle del vapore: non fatte.** `DrawParticles` scrive l'indice che da' la tabella di trasparenza (`Mod::createTransparencyLUT`: il colore piu' vicino della palette alla miscela esatta di fondo e tinta); il velo a colori differirebbe dal gioco al piu' dell'errore di quantizzazione della palette e la nube e' fatta di punti da 1 o 2 pixel di gioco, solo sott'acqua e con un generatore non riproducibile: il guadagno non si vede.
   - (d) **Shader diversi da `Raw` con `-truecolor`** (OpenGL, 2x, scena senza fumo): `Scale2x`, `CRT-simple`, `scanline-3x` e `Curvature`. Lo shader riceve il fotogramma **gia' alla misura della finestra** (a 8 bit riceve l'immagine del gioco 320x200 e la ingrandisce lui). `Scale2x`: a 8 bit smussa le diagonali del pixel del gioco (14129 pixel diversi da `Raw`), a 32 bit lisci a meta' grana (6045): l'effetto c'e' ma e' piu' sottile, non sbagliato. `CRT-simple`: a 8 bit le righe di scansione sono una per riga del gioco, a 32 bit una per riga della finestra, piu' fitte, l'immagine e' piu' scura e meno sfocata (233997 pixel diversi tra i due modi). `scanline-3x`: dipende dalla posizione sullo schermo e non dalla misura dell'ingresso, quasi uguale (616 pixel). `Curvature`: non compila su Mesa (limite gia' noto, vedi `Games\Xcom\Engine\CLAUDE.md`): a 8 bit si vede senza filtro ma sfocato (lineare), a 32 bit identico a `Raw`. **Giudizio**: e' accettabile e non serve ingrandire a monte; chi vuole l'aspetto originale di uno shader (righe grosse, sfocatura) spegne "32-bit drawing" nelle opzioni avanzate (e' per questo una voce a parte); ingrandire a monte (dare allo shader l'immagine del gioco e fare il 32 bit dopo) vuol dire rinunciare al dettaglio fine che il 32 bit esiste per dare.
5. **Prestazioni finali**: PERF_TABLE
## 9. Prestazioni finali e chiusura (ultimo giro, 2026-11-12)

Misura: `-script` su TFTD con orologio manuale, millisecondi di CPU per fotogramma da 1/60 s calcolati come (CPU di una corsa da 12 s di orologio - CPU di una da 1,2 s) / 648 fotogrammi, cosi' il caricamento si toglie; tre corse per configurazione, ordine ruotato (riferimento, opzione spenta, opzione accesa), macchina scarica e nessuna build in corso. Riferimento = `Xcom32` compilato da `git archive 142d954e` (il master prima della #183); "off" = il binario nuovo senza `-truecolor`; "on" = con `-truecolor`. Minimo (mediana) in ms. Schermate: menu principale, Geoscape e Basescape dal salvataggio `save02`, Battlescape `g03_2` (senza fumo) e lo stesso con fumo e fuoco su 98 tegole (`Make-XcomSmokeScenario.ps1`).

| scena | scala | riferimento | off | on |
|---|---|---|---|---|
| menu | 1x | 0,07 (0,12) | 0,10 (0,17) | 0,05 (0,05) |
| menu | 2x | 0,53 (0,56) | 0,41 (0,55) | 0,36 (0,41) |
| menu | 3x | 1,13 (1,13) | 1,30 (1,35) | 0,56 (0,92) |
| menu | 4x | 2,39 (2,41) | 2,34 (2,44) | 1,30 (1,40) |
| geoscape | 1x | 0,94 (0,99) | 1,01 (1,04) | 0,87 (0,92) |
| geoscape | 2x | 1,37 (1,45) | 1,33 (1,40) | 1,40 (1,42) |
| geoscape | 3x | 2,10 (2,12) | 2,10 (2,15) | 1,90 (1,90) |
| geoscape | 4x | 3,16 (3,18) | 3,01 (3,11) | 2,73 (2,75) |
| basescape | 1x | 0,19 (0,19) | 0,12 (0,22) | 0,07 (0,07) |
| basescape | 2x | 0,53 (0,53) | 0,58 (0,63) | 0,36 (0,48) |
| basescape | 3x | 1,33 (1,35) | 1,30 (1,33) | 0,72 (0,79) |
| basescape | 4x | 2,31 (2,31) | 2,29 (2,31) | 1,33 (1,37) |
| battaglia | 1x | 20,35 (20,47) | 20,28 (20,42) | 20,21 (20,25) |
| battaglia | 2x | 20,88 (21,51) | 22,21 (22,96) | 21,97 (22,81) |
| battaglia | 3x | 22,11 (22,98) | 21,85 (22,04) | 21,99 (22,14) |
| battaglia | 4x | 23,29 (23,97) | 22,98 (23,08) | 22,16 (22,59) |
| battaglia con fumo | 1x | 22,43 (22,62) | 22,38 (22,59) | 23,61 (23,63) |
| battaglia con fumo | 2x | 22,59 (23,15) | 22,81 (22,86) | 24,26 (24,33) |
| battaglia con fumo | 3x | 23,22 (23,61) | 24,50 (24,86) | 24,26 (24,60) |
| battaglia con fumo | 4x | 24,67 (24,86) | 24,93 (24,93) | 25,56 (25,63) |

- La battaglia a 2x senza 32 bit era l'unico punto sospetto (+1,3 ms): ripetuta con **sei** corse per configurazione, mediane 20,94 (riferimento), 21,10 (off), 21,00 (on): e' rumore, nessuna regressione a 8 bit.
- Menu e Basescape sono schermate ferme: il compositore a 32 bit ricompone solo le righe cambiate e costa **meno** dell'ingrandimento a indici (1,3 contro 2,4 ms a 4x). Il Geoscape a 4x e' 2,7 ms (era 15 prima del globo con cache per righe: §7 punto 1). **Costo dell'opzione**: solo la battaglia con fumo (+1,2 ms a 1x, +1,7 ms a 2x, +0,6 ms a 4x, su 22-25: il 3-7%, la sfumatura per pixel), dentro il budget dei 16,7 ms non c'e' comunque: la battaglia vale 20 ms gia' a 8 bit (il riferimento), per la mappa e non per il compositore.
- **Parita' a 8 bit**: PNG di menu, Geoscape, Basescape, battaglia e battaglia con fumo a 1x, 2x e 3x: **15 su 15 identici byte per byte** al binario di `142d954e` (dopo la correzione dell'OK delle opzioni).
- Suite (Release, una alla volta): XcomEngine 1048, XcomSurface 158, XcomGeoscape 104, XcomUfopaedia 82, XcomTour 179, XcomBattleStates 203 (+4 ignorati), Xcom 248, GameHost 41; 0 errori e 0 avvisi su Xcom32.

## 10. Il testo: la scelta del font nelle opzioni del gioco (issue #184, ultimo giro, 2026-11-12)

Il punto "testo" del §2 (riga 4) e' chiuso: il testo nitido ha bisogno di tre cose (font di sistema scelto, "32-bit drawing" acceso, scala intera >= 2) e la **scelta del font non e' piu' solo un file**.

- **Dove**: opzioni avanzate, sezione `DELPHIDOOM` (dopo "32-bit drawing"): per ciascuno dei quattro font del gioco il font (Original o uno dei font comuni che Windows ha), la dimensione, grassetto, bordi sfumati, restringimento. Il cambio si applica all'OK senza riavviare e si salva in `fonts.cfg` della cartella utente; `options.cfg` resta quello di OpenXcom; `-fonts <file>` prevale (le righe diventano una riga di testo). Original e' il predefinito: i confronti pixel col vero OpenXcom valgono con quello.
- **Accendere "32-bit drawing" e confermare** rifa' l'overlay con il compositore che c'e' ora: il testo diventa nitido senza riavviare (prima il compositore dei font era quello del primo avvio).
- **Se il font non entra** il giocatore vede una finestra con il motivo e il suggerimento (dimensione piu' piccola, restringimento); il log ha la riga tecnica. All'avvio, da un `fonts.cfg` scritto a mano, resta solo il log.
- **Verifica**: percorso predefinito 18 PNG su 18 identici al binario di partenza (con e senza `-truecolor`); opzioni avanzate: righe di OpenXcom identiche, cambia la barra di scorrimento; XcomEngine 1048 -> 1092, XcomSurface 158 -> 171; le altre suite come prima (XcomGeoscape 104, XcomUfopaedia 82, XcomTour 179, XcomBattleStates 203 + 4 ignorati, Xcom 248, XcomMod 130, GameHost 41). Dettaglio, limiti e catture in `Games\Xcom\Engine\CLAUDE.md` e `Games\Xcom\Surface\CLAUDE.md`.
- **Leggibilita'** (2x e 3x, Tahoma e Consolas, russo, giapponese, coreano, cinese tradizionale, `.ttc`, battaglia a 3x e 4x, OpenGL a 2x e 3x): Tahoma molto meglio dell'originale, Consolas leggibile ma largo; elenco aggiornato dei punti dove il testo non entra in `Games\Xcom\Surface\CLAUDE.md`.

## 11. Bordi lisci e movimento fluido (issue #207 e #208)

Cinque righe in piu' in fondo alle opzioni avanzate (sezione `DELPHIDOOM`), tutte **spente di default**: `smoothSprites`,
`smoothMovement`, `smoothCamera`, `smoothGlobe` e `smoothFlights` di `options.cfg`. La lista piu' lunga cambia il pollice della barra di scorrimento di quella
schermata; con le opzioni spente tutto il resto e' il disegno di prima. La logica di gioco (tic, numeri casuali,
salvataggi) non le legge.

**Smooth sprites (#207)**. Solo con "32-bit drawing", a scala intera 2x, 3x o 4x senza bande (alle altre scale non
cambia nulla). La mappa del Battlescape dichiara il suo rettangolo al compositore (`IXcomSmoothLayers`, solo la parte
libera dal pannello delle icone) e il compositore ingrandisce quei pixel con Scale2x, Scale3x o Scale2x due volte
(`TXcomEdgeScaler`, `Games\Xcom\Surface`) sui colori del fotogramma, sfumature di fumo, fuoco e ombre comprese. Cio'
che e' disegnato dopo la mappa (cursore, finestre, testi) resta col pixel piu' vicino e non entra nel calcolo. Non
nascono colori nuovi: ogni pixel dello schermo e' uno dei pixel vicini. Pannello, testi, geoscape e basi non cambiano.
Uno strato con una riga da ricomporre si ricompone tutto. xBRZ non c'e'.

**Smooth unit movement (#208), fatto in parte**. Il passo di un'unita' (una fase ogni 30 ms di default, 2 pixel di
gioco alla volta) si disegna con un passo di ritardo, percorrendo l'ultima fase nel tempo che dura
(`TXcomWalkSmoother`, `Games\Xcom\Battlescape`): a 60 fotogrammi al secondo il movimento e' di un pixel di gioco alla
volta. Non si indovina il passo successivo: un'unita' che si ferma o gira non va mai oltre la sua posizione. Vale
anche senza "32-bit drawing"; la risoluzione resta quella del gioco (320x200), quindi il guadagno e' di un passaggio
intermedio per fase, di piu' con velocita' di battaglia lente. **Camera (smoothCamera, terza riga)**: quando la camera si centra su una posizione allo stesso livello
(TXcomCamera.CenterOnPosition con ridisegno: selezione dell'unita', cammino che la segue, minimappa) il salto diventa
uno scorrimento (TXcomCameraGlide, Games\Xcom\Battlescape): la mappa e' disegnata dal vecchio offset al nuovo in 150 ms
(60-250 ms, la durata e' il tempo tra due salti, cosi' chi segue un'unita' che cammina non si ferma in mezzo; salti
piu' lunghi di 640 pixel restano salti; cambio di livello e proiettili in volo restano come prima). La camera, la
scelta delle tegole col mouse e la logica hanno l'offset vero: TXcomBattleMap.Draw sposta l'offset solo mentre
disegna e lo rimette. Lo scorrimento ai bordi e con i tasti andava gia' a 15 ms.
**Globo (smoothGlobe, quarta riga)**: `TXcomGlobe` ha due centri. Quello vero (`FCenLon`/`FCenLat`, `CenterLongitude`,
il salvataggio) cambia subito come prima; quello di disegno (`FViewLon`/`FViewLat`) e' letto da ogni proiezione
(`PolarToCart`, `CartToPolar`, `PointBack`, `CachePolygons`, ombra, velo della #212, globo fine), quindi il clic
sceglie cio' che si vede. Senza l'opzione i due centri sono sempre uguali. Con l'opzione `Center` (clic destro, popup di
UFO, missioni e basi aliene, intercettazione, velivolo) lascia il disegno dov'era e `TXcomGlobeGlide`
(`Games\Xcom\Geoscape`) lo porta al centro nuovo in 300 ms, piu' lento alla fine, dalla parte corta della longitudine;
il tempo e' quello del fotogramma (`TXcomGlobe.Blit`, prima della copia: il fotogramma, il globo fine e il velo vedono
lo stesso centro) e ogni passo ridisegna il globo con `Invalidate`, cache dei poligoni compresa. La rotazione con i
tasti (gia' a passi di 10 ms) muove il centro del salvataggio come senza l'opzione e la svolta continua sopra di lei:
il salvataggio non dipende mai dall'opzione ne' dai millisecondi (il clic destro si', ma e' una scelta su cio' che si
vede). **Voli (smoothFlights, quinta
riga)**: i marcatori di velivoli e UFO sono disegnati un passo del tempo (80 ms) in ritardo, da dove erano disegnati a
dove sono, nel tempo tra le ultime due mosse (`TXcomFlightSmoother`: non indovina il passo dopo; un salto oltre 0,5
radianti, cioe' bersaglio nuovo o velivolo rimesso alla base, non e' seguito; un bersaglio che sparisce si dimentica
alla fine del fotogramma, la chiave e' solo confrontata: un UFO liberato e uno nuovo allo stesso indirizzo nello stesso
fotogramma sono presi per lo stesso e scivolano fino a 0,5 radianti, caso raro non gestito). Si ridisegnano solo i marcatori (e quelli del globo fine);
il clic sui bersagli (`GetTargets`) usa le posizioni vere. **Radar e rotte (2026-12-25)**: il cerchio del radar dei
velivoli e le rotte seguono il velivolo disegnato; si ridisegnano da soli, sopra la copia della terra senza ombra che
`Draw` tiene mentre l'opzione e' accesa (`FUnshadedPicture`). Anche dopo un salto (tempo veloce) marcatori e linee si
ridisegnano una volta: prima restavano al posto vecchio fino al `Draw` successivo (test `GlobeSmoothing`, a 1x e 2x).
**Non fatto**: il costo per
fotogramma durante una svolta del globo non e' misurato (ogni fotogramma rifa' poligoni, ombra e, a 2x-4x, il globo
fine e il velo). **Gambe (con `smoothMovement`, 2026-12-15)**: prima lo sprite prendeva il fotogramma dalla fase
della battaglia mentre il corpo era disegnato fino a una fase indietro (gambe avanti di una fase). Ora la fase di
disegno e' scelta in un solo punto, `TXcomSpritePhase` (`Games\Xcom\Battlescape`): la fase precedente (7 prima di 0)
finche' resta piu' di mezzo passo da percorrere, quella della battaglia altrimenti. `TXcomUnitSpriteBase` ha
`FWalkingPhase` (la fase dell'unita' da `SetBattleUnit`, sostituita con `SetWalkingPhase`) e le otto letture delle
routine (`UnitSprite` e `UnitSpriteUfo`) leggono quella. `TXcomBattleMap.Draw`, prima di disegnare le tegole, chiede
al `TXcomWalkSmoother` quanto resta per le unita' visibili con un disegno in cache (la stessa domanda di
`CalculateWalkingOffset`: stessa risposta nel fotogramma) e rifa' il disegno in cache di chi deve mostrare un'altra
fase; `CacheUnit` disegna con la fase scelta e la ricorda. Il widget crea la classe con il `TXcomWalkSmoother` (proprieta'
`TXcomBattleMap.SpritePhase`, nil di norma): **senza l'opzione nessuna riga nuova viene eseguita** e lo sprite legge
la fase dell'unita' come prima. **Limite con l'opzione accesa**: i fotogrammi dei set sono condivisi e il C++ li
sposta prima di disegnarli (`Games\Xcom\Battlescape\CLAUDE.md`); rifare un disegno in cache in piu' cambia quale
unita' li ha spostati per ultima, quindi con l'opzione accesa il disegno di altre unita' puo' differire da OpenXcom
oltre alle gambe (per esempio il braccio sinistro senza oggetto). Disegni intermedi tra due fasi non esistono.
Verifica: `TTestXcomSpritePhase` (16 test con chiavi finte); parita' dei pixel di `Map::draw` a opzione spenta
(`DovrebbeDisegnareLaMappaComeIlVeroMapDraw`, TFTD e UFO) verde a 32 e 64 bit; `Xcom32 -script` con
`smoothMovement=true` su `g01_2` e un cammino: nessun errore. **Non guardato**: le gambe a occhio nella finestra vera.
**Verifica (issue #208, globo e voli)**: `Xcom32 -script` sul geoscape del salvataggio `save02` (fermo, clic destro,
dopo 50 e 550 ms), a 8 bit e con `-truecolor` a 2x, **6 PNG su 6 identici byte per byte** al binario di partenza a
opzioni spente; con le opzioni accese il globo gira verso il punto del clic (guardato a occhio). Non guardati: i voli
nella finestra vera, le righe nuove delle opzioni avanzate (cambia il pollice della barra, come per le righe di prima).

**Verifica (issue #207, identita' a opzioni spente, 2026-12-24)**. Win32 Release, `Run-XcomBattleScene.ps1`
(`Xcom32 -script`, nessuna finestra). Lo script non ha un riferimento proprio: il riferimento e' `Xcom32` compilato da
`8dd00da25` (il padre di `498fa9c4c`, il commit che ha introdotto `smoothSprites`), contro `e869ce8c8`. Dati di
`Reference\_dati\xcom_tftd` e `xcom_ufo` (sola lettura; `bin\OpenXcom` non ha `openxcom_user\options.cfg`, che lo
script richiede). Scene: menu (TFTD); Geoscape e base (TFTD e UFO, `save02`, con un clic destro sul globo);
battaglia `g03_2` e la stessa con fumo e fuoco su 98 tegole (cursore, cambio di soldato, clic su una tegola,
scorrimento al bordo). Ciascuna a scala 1, 2, 3 e 4, a 8 bit e con `-truecolor`: 40 configurazioni, **216 PNG su 216
identici byte per byte** (108 a 8 bit, 108 a 32 bit). Controprova con `smoothSprites=true` sulla battaglia `g03_2`
senza fumo, contro lo stesso riferimento: a 8 bit 36 su 36 identici; a 32 bit 9 su 9 identici a 1x e 9 su 9 diversi a
2x, 3x e 4x (a 3x, su un ritaglio guardato a occhio, i bordi diagonali del pavimento e della freccia sono lisci).

**Non fatto**: i millisecondi per fotogramma a coppie con `smoothSprites` acceso (richiesti dalla #207; le misure di
tempo nella VM non sono affidabili), l'aspetto a occhio nella finestra vera e il cammino di un'unita' (nelle catture
sopra non si vede un cammino completo).

## 12. Luce continua, bagliori e ombre (issue #211)

Quattro righe in fondo alle opzioni avanzate (sezione `DELPHIDOOM`), tutte **spente di default**: `smoothLight`,
`battleGlows`, `softShadows`, `vaporColors` di `options.cfg`. Valgono solo con il disegno a 32 bit (scrivono solo nel
`TXcomBlendOverlay`: la superficie a 8 bit, la visibilita', i tic, i numeri casuali e i salvataggi non cambiano). Le
scelte §8(b) e (c) sono superate per chi accende l'opzione. Stanno in `Games\Xcom\Battlescape`, decise da
`TXcomBattleMap.Effects`.

- **Luce continua** (`TXcomTileLight`, `TXcomLightPainter`): per tegola una griglia 3x3 di ombre (centro = ombra della
  tegola, lati e angoli = media con le vicine scoperte e non separate da un muro), proiettata sul rombo del pavimento
  (un pixel sopra il pavimento prende il valore del piede della sua colonna). Si applica subito dopo il blit di
  pavimento, muri, oggetti e oggetti a terra disegnati con l'ombra della tegola; il colore e' interpolato tra
  `pal[gruppo+n]` e `pal[gruppo+n+1]` partendo dal pixel dello sprite (oltre 15 il colore 15, come `StandardShade`).
  Dove il valore e' quello intero della tegola non si scrive nulla. Le unita' che camminano prendono la luce del punto
  dei piedi; quelle ferme restano come sono.
- **Bagliori** (`TXcomGlowLayer`): fuoco delle tegole e delle unita', testa dei colpi colorati, esplosioni e colpi a
  segno. Colore e centro sono quelli dei pixel piu' luminosi dello sprite; la luce e' additiva; dove due si
  sovrappongono vale la piu' forte per canale (sommate, una fila di tegole in fiamme diventava bianca).
- **Ombre morbide**: ellisse 14x6, opacita' 184/256, piena al centro e sfumata, ritagliata sulla maschera dell'unita'.
- **Colori del vapore**: la miscela di `TXcomTransparencyTable.Build` senza l'arrotondamento alla palette
  (`TXcomTransparencyTable.Blend`); la superficie a 8 bit riceve l'indice di sempre.

**Limiti**. (1) La luce continua mette nel fotogramma colori intermedi: `smoothSprites` (§11) trova meno pixel uguali e
liscia meno bordi. (2) Il limite dei veli (un pixel coperto dopo da qualcosa con lo stesso indice e' preso per
scoperto) riguarda ora piu' pixel: il pannello delle icone e' escluso, finestre e scritte sopra la mappa no. (3) Il
bagliore di un fuoco dietro un muro illumina anche il muro davanti. (4) Il cursore, le frecce del percorso, i numeri e
i proiettili non ricevono la luce continua.

**Verifica** (Win32 Release, TFTD, `-script`). A opzioni spente `g03_2` e lo stesso con fumo e fuoco, a 1x e 2x con
`-truecolor` e a 2x a 8 bit, 6 fotogrammi su 6 identici byte per byte al binario di partenza; a opzioni accese quelli a
8 bit restano identici. CPU per fotogramma a 2x, due misure (scarto entro 0,2 ms): `g01_2` 7,5 ms di partenza, 7,6
spente, 9,3 accese; `g03_2` con fumo e fuoco 23,3 di partenza, 23,4 spente, 34 accese, quasi tutto della luce continua
(bagliori, ombre e vapore sotto il millisecondo). **Non guardati a schermo**: vapore a colori, bagliore di plasma ed
esplosioni, luce di un'unita' che cammina (solo i test sui buffer); finestra vera non provata. A Win64 `Xcom32` e le
suite XcomSurface, XcomEngine e XcomBattle compilano, con i soli avvisi che c'erano gia'.

**Costo della luce continua ridotto (2026-12-15).** Misura: `g03_2` fermo, `-truecolor`, `Run-XcomBattleScene.ps1
-Measure` (`wait:6000`, 416 disegni della mappa), secondi di processore, minimo di 5 prove alternando vecchio e nuovo,
macchina condivisa con altri processi (tra parentesi minimo-massimo). A 2x: senza opzioni 10,20 (10,20-12,47) prima e
10,27 (10,27-11,41) dopo; con `smoothLight` 15,00 (15,00-16,09, +47%) prima e **10,94** (10,94-12,05, **+6,5%**) dopo.
A 4x: senza opzioni 10,89 e 10,94; con `smoothLight` 15,61 (+43%) prima e **11,92** (11,92-12,73, **+9,0%** sui minimi,
circa +12% sulle mediane) dopo. Dove andava il tempo (diagnostica temporanea, 416 disegni): `PaintField` 4,2-4,7 s,
`Cover` 1,4 s (0,05 senza l'opzione: l'overlay pieno toglieva la scorciatoia), `PrepareTileLight` 0,17 s; dopo:
ridare i colori dalla cache 0,7 s, `Cover` 0,5-0,6 s, `PrepareTileLight` invariato. Il resto del fotogramma (circa
9,5 s su 10) e' il blit a 8 bit degli sprite (`TXcomSurfaceShader.Blit`), uguale con e senza opzioni. Cosa e' cambiato
e come e' provato: `Games\Xcom\Battlescape\CLAUDE.md` (#211). Con la camera che si muove gli sprite cambiati si
ricalcolano (e si copiano nella cache): con un tasto freccia ogni 50 ms per 6 s (sinistra e destra alternate), a 2x,
minimo di 3 prove, senza opzioni 17,97 prima e 17,59 dopo, con `smoothLight` 25,14 (+40%) prima e 19,98 (+14%) dopo:
in movimento il costo resta sopra il 10%, ma sotto quello di prima. Visibilita' e luce che cambiano non sono misurate.

## 13. Globo con atmosfera, nuvole e luci delle citta' (issue #212)

Tre righe in fondo alle opzioni avanzate (sezione `DELPHIDOOM`), tutte **spente di default**: `globeAtmosphere`,
`globeClouds`, `globeCityLights` di `options.cfg` (`TXcomGlobeOptions`, `Games\Xcom\Engine`, collegate nella
composizione). Valgono solo con il disegno a 32 bit: non scrivono nell'immagine a 8 bit, nel globo fine, nel tempo,
nei numeri casuali ne' nei salvataggi.

- **Un'interfaccia nuova** (`IXcomTintLayers`, `TXcomScreen.TintLayers`, `TXcomTrueColorComposer`): un **velo** a colori
  (`$AARRGGBB`, alla risoluzione dello schermo: `TintScale` pixel di velo per pixel del gioco) che si mescola sul
  fotogramma **dopo tutto il resto**, anche dopo gli strati di dettaglio. E' il motivo per cui non si e' usato
  `IXcomBlendLayers`: le sfumature stanno **sotto** il dettaglio e sono per pixel del gioco, quindi a 2x-4x sarebbero
  state coperte dal globo fine. Regola dei pixel come per le sfumature (la base conserva cio' che il widget ha
  lasciato: quel che si disegna dopo resta pulito). Il velo non si copia: ha una **versione** e il compositore non lo
  guarda se la versione e' quella di prima (un velo fermo non costa nulla, righe comprese). Cache per righe: il
  cambio di versione ricompone solo le righe del velo.
- **Dove sta** (`Games\Xcom\Geoscape`, una classe per unit): `TXcomGlobeAtmosphere` (alone fuori dal bordo e velatura
  del limbo dentro, piu' chiaro dal lato del sole, un po' di blu anche di notte), `TXcomGlobeClouds` (nuvole
  procedurali: rumore di valore a 3 dimensioni sulla sfera, fattore 4 ottave, **legato alla terra** e portato attorno
  ai poli dal tempo del gioco, un giro in 45 giorni; nessun numero casuale; chiare di giorno, quasi spente di notte),
  `TXcomGlobeCityLights` (un alone caldo a ogni citta' dei dati del geoscape, `FCities`, solo dal lato che si vede e
  nella notte, piu' fioca verso il limbo), `TXcomGlobeFinish` (compone i tre in un velo e lo tiene finche' vista,
  scala, effetti e sole non cambiano di piu' di una soglia), `TXcomGlobeNoise`, `TXcomGlobeLight`, `TXcomTintPixel` e
  i tipi in `GlobeFinish.Types`. `TXcomGlobe.Blit` lo chiede subito dopo la propria copia sulla base, prima di radar,
  confini e marcatori: i pixel di queste cose restano puliti (le righe, i marcatori e le etichette non si velano).
- **Limiti dichiarati**: la maschera e' per pixel del gioco, quindi dove sta una linea o un marcatore (1 pixel del gioco)
  il velo manca per tutto quel pixel; le nuvole si calcolano alla risoluzione del gioco e si interpolano (bordi morbidi
  ma non piu' fini del gioco); le luci sono un alone gaussiano e non una vera sagoma di citta' (non ci sono dati di
  popolazione: ogni citta' brilla uguale); il globo del dogfight e i grafici non hanno velo; la finestra senza un
  compositore a colori ignora le tre opzioni (provato).

**Verifica** (Win32 Release, TFTD, `-script`, salvataggio `save02` con ora e zoom cambiati). Prova a occhio a 2x, zoom 0:
a mezzanotte l'alone azzurro attorno al globo, il limbo velato e le luci delle citta' sul lato scuro; a mezzogiorno le
nuvole bianche sopra il mare e la terra; alone e luci non coprono il cursore ne' i marcatori. **CPU per fotogramma**
(globo fermo a zoom 0, mezzanotte, 11 s di orologio manuale meno 1, due corse, ms per 1/60 s): a 2x spento 1,5-1,9,
accese le tre 2,4-2,6; a 4x spento 1,7-1,8, accese le tre 1,7-1,9 (rumore di misura +/-0,4): un globo fermo non costa
nulla perche' il velo si fa una volta per vista. **Non misurato**: il costo quando il globo gira (il velo si rifa'
a ogni passo: le nuvole a 4x sono la parte piu' cara). **Non fatto**: texture ad alta risoluzione (la #212 la chiama
"opzionale"), ombra delle nuvole sul suolo, nuvole nel globo del dogfight.

## 14. Pacchetto HD di sprite, PNG e SVG (issue #217)

Una riga in fondo alle opzioni avanzate (sezione `DELPHIDOOM`), **spenta di default**: `hdSprites` di `options.cfg`
("HD sprites (32-bit)", `TXcomHdSpriteOptions`). Vale solo con il disegno a 32 bit a scala intera 2 o piu' senza bande:
a 8 bit, a scala 1 o non intera nulla cambia. Della parte 3 c'e' il generatore del pacchetto dai dati dell'utente (sotto);
gli sprite ridisegnati a mano non ci sono: il repository non ha asset oltre ai file di prova costruiti nei test.

- **Generatore (parte 3)**: `Xcom32 -data <gioco> -hdpack <cartella> -pck TERRAIN\PORT01.PCK [-pck UFOGRAPH\CURSOR.PCK]...
  [-scale 2..4] [-sharp] [-pal n] [-w n] [-h n]` (modo di esportazione, senza finestra). Ogni fotogramma diventa
  `<cartella>\<set>\<indice>.png`: il nome del set e' senza estensione per i file di `TERRAIN\`, con estensione per gli
  altri (`TXcomHdPackBuilder.SetNameOf`); i fotogrammi vuoti non hanno file; **un file gia' presente (PNG o SVG) non si
  sovrascrive mai** (ritocchi a mano). La palette predefinita e' la 4 (battaglia). L'ingrandimento
  (`TXcomHdUpscaler`, soli interi) usa le regole di `TXcomEdgeScaler` sugli indici; senza `-sharp` ingrandisce del
  doppio e fa la media di 2 x 2: colori intermedi **tra due colori**, mentre la sagoma verso il trasparente resta quella
  del gioco (lo scaler non liscia verso un buco, e il pittore HD la tiene comunque). Non e' xBRZ (che non e' portato) e
  non c'e' l'ingrandimento con rete neurale. I PNG derivano dai dati del gioco: restano sul computer del giocatore, non
  si distribuiscono. Un `-w`/`-h` vale per tutti i `-pck` della riga (i set di un'altra misura, per esempio
  `BIGOBS.PCK` 32 x 48, vanno in un comando a parte). **Dal 2026-12-25** senza `-w`/`-h` ogni set ha la misura che il
  gioco gli da' per nome (`TXcomSpriteFrameSize` di `Games\Xcom\Formats`, usata anche da `TXcomModSprites`: `BIGOBS.PCK`
  32 x 48, `X1.PCK` 128 x 64, gli altri 32 x 40), quindi un solo comando basta. Non provato sui dati veri del gioco ne' visto nel disegno: solo
  dati geometrici sintetici.

- **Il pacchetto** e' una cartella (`Xcom32 -hd <cartella>`, predefinita `hd\` della cartella utente): una cartella per
  set col nome che il gioco usa (`CURSOR.PCK`, `SMOKE.PCK`, un terreno come `XBASES01`), un file per sprite col suo
  indice (`7.png` o `7.svg`; se ci sono tutti e due vince il PNG). **Parziale per costruzione**: uno sprite senza file
  resta quello del gioco (con l'ingrandimento liscio della #207 se acceso). Un PNG deve essere lo sprite un numero intero
  di volte piu' grande, uguale sui due lati (quella e' la sua scala); si porta alla scala dello schermo con interi
  (`TXcomHdResampler`: media dei quadrati quando la scala dello schermo divide quella del file, altrimenti il pixel piu'
  vicino). Un SVG si disegna alla misura dello sprite per la scala dello schermo (il viewBox la riempie; senza viewBox le
  unita' sono i pixel dello sprite). Il catalogo (`TXcomHdCatalog`) tiene le immagini e le rifa' **solo quando la scala
  cambia**; un file che non si legge, una cartella che non e' ne' un set ne' un terreno, uno sprite che il set non ha
  sono avvisi nel log del programma (`WARN hd: ...`) e lo sprite resta quello del gioco.
- **Dove si aggancia** (come chiede il §3: il contenuto resta a 8 bit, il percorso nuovo e' aggiunto): `TXcomBattleMap`
  ha `HdPainter` (nil di norma); in `BlitShade`, solo se c'e', chiede se lo sprite ha un'immagine nel pacchetto
  (`TXcomHdSpriteIndex`: dal fotogramma, che durante una battaglia non cambia, al set e all'indice) e annota il blit
  (`TXcomHdSpritePainter.BeginSprite/EndSprite`: il riquadro prima e dopo). A fine disegno il pittore fa, alla
  risoluzione dello schermo, l'immagine degli sprite del pacchetto e `TXcomMapWidget` la consegna al compositore come
  velo (`IXcomTintLayers`, opacita' 255 dove si vede uno sprite del pacchetto, 0 altrove): **nessuna interfaccia nuova
  nel compositore**, ne' firme cambiate. Le regole per pixel: (1) lo sprite HD si disegna solo dove lo sprite del gioco
  ha un pixel (la sagoma resta quella del gioco); (2) e' scurito come il gioco ha scurito quel pixel (rapporto tra la
  luminosita' del colore disegnato e quella del colore dello sprite: le rampe della palette pixel per pixel, ombra e
  nebbia comprese); (3) sotto c'e' il colore che il pixel aveva prima del blit, o lo sprite HD disegnato li' prima se
  nel frattempo non e' stato disegnato altro; (4) un pixel che qualcosa disegnato dopo ha cambiato (un'unita', uno sprite
  senza file, una particella, una finestra sopra la mappa) mostra l'immagine a 8 bit. Il pittore ricalcola **solo i
  pixel cambiati** rispetto al fotogramma prima (piazzamenti e immagine a 8 bit confrontati); un fotogramma uguale non
  cambia la versione del velo e il compositore non lo guarda.
- **Limiti dichiarati**: (a) le **unita'** e gli oggetti in mano non sono coperti: si disegnano in una superficie in
  cache composta da piu' pezzi ricolorati e copiata con `TXcomSurfaceShader.Blit`, non da `BlitShade`; (b) gli sprite
  ricolorati (marcatori del percorso, `ANewBaseColor`) restano del gioco; (c) la luce continua, i bagliori, le ombre
  morbide e il vapore della #211 **spariscono sotto i pixel HD** (il velo va sopra le sfumature: lo sprite HD prende solo
  l'ombra della tegola); (d) il limite di sempre: un pixel coperto dopo da qualcosa con lo stesso indice e' preso per
  scoperto; (e) il velo si mescola dopo l'inchiostro dei testi: il bordo sfumato di un testo scritto sopra la mappa,
  nelle celle libere vicine alle lettere, e' coperto dallo sprite HD (non provato nel programma: nessuna scena di prova
  ha testo con font di sistema sopra la mappa; **corretto il 2026-12-25**: il velo del pacchetto si compone prima dell'inchiostro, `AddTintLayer(..., AUnderInk)`; sotto i pixel del testo stesso resta l'immagine a 8 bit); (f) il velo vale solo per la parte di mappa che il pannello delle icone lascia libera (come `LeaveSmoothing`: prima della correzione 36 pixel a 2x e 144 a 4x del pannello, quelli con lo stesso indice della tegola sotto, prendevano il colore dello sprite); solo la mappa del Battlescape: Geoscape, basi, Ufopaedia e pannello
  non hanno aggancio; (g) la riga nuova delle opzioni avanzate cambia il pollice della barra di scorrimento.
- **Rasterizzatore SVG** (`Games\Xcom\Surface\DelphiDoom.XcomSurface.Svg*`, nessuna dipendenza): elementi svg (viewBox,
  preserveAspectRatio `none` o centrato), g, path (M L H V C S Q T A Z assoluti e relativi, archi compresi), rect (anche
  arrotondato), circle, ellipse, line, polyline, polygon; fill e stroke (colori `#rgb`, `#rrggbb`, `rgb()`, nomi,
  `currentColor`, `url(#gradiente)`, `none`), fill-rule, stroke-width, linecap, linejoin (miter con limite, round,
  bevel), le opacita' (opacity di un elemento e' uno strato a parte), transform (matrix, translate, scale, rotate anche
  attorno a un punto, skewX, skewY), display/visibility, attributi e `style`. Gradienti lineari e radiali con stop
  (offset, stop-color, stop-opacity), gradientUnits, gradientTransform, spreadMethod (pad, reflect, repeat), href agli
  stop e agli attributi di un altro. **Non fatti**: testo, immagini, use, pattern, marker, filtri, clip, maschere,
  tratteggi, CSS in un elemento style, il fuoco di un gradiente radiale (fx, fy), svg annidati con un viewport proprio.
  **Solo interi**: coordinate a 16 bit di frazione, coefficienti delle matrici a 20, seno e arcotangente con serie in
  30 bit, radice intera, copertura con 16 x 16 campioni per pixel, curve e archi a pezzi di circa un pixel, miscela con
  alpha premoltiplicato e arrotondamenti espliciti: nessun `Double`, nessun `Extended`, nessuna funzione della RTL in
  virgola mobile. **Avvisi (2026-12-25)**: un SVG che chiede qualcosa della lista dei "non fatti" si usa lo stesso, con
  un avviso nel log che dice cosa manca (`TXcomSvgUnsupported`, una volta per sprite; `none` e il fuoco nel centro non
  contano). Stessi byte a 32 e 64 bit: impronta di un disegno con tutte le parti
  (`LImprontaDovrebbeEssereLaStessaA32EA64Bit`) uguale sulle due piattaforme.

**Verifica** (Win32 Release, TFTD, `-script`; pacchetto sintetico fatto nello scratchpad, 600 PNG 128x160 a righe
oblique per i set di `g03_2`, e lo stesso con un SVG di prova; nessun file nel repository). **Identita' a 8 bit e a opzione spenta**: binario nuovo contro il binario di master (`bin\Win32\Release\OpenXcom\Xcom32.exe` del checkout principale), stessi passi: menu, geoscape e basescape (`save02`), battaglia `g03_2` (fermo e cursore mosso), `g03_2` con fumo e fuoco (`Make-XcomSmokeScenario.ps1`), `g03_2` con le quattro luci della #211 accese; a 1x e 2x, a 8 bit e con `-truecolor`: **28 PNG su 28 identici byte per byte**, e ancora 28 su 28 con `hdSprites` acceso senza pacchetto. Con il pacchetto sintetico e l'opzione accesa: a 8 bit (1x e 2x) e con `-truecolor` a 1x i PNG restano identici al binario di partenza (6 + 3 su 9), a 2x e 4x cambiano (gli sprite del pacchetto si vedono sulle tegole, unita', cursore e pannello no; guardato a occhio, anche lo SVG di prova disegnato su ogni tegola a 4x). **32/64 bit**: XcomSurface 282 su 282 a Win32 e a Win64, compresa l'impronta `67DD7BB3` del disegno SVG completo.

**Prestazioni** (CPU di `Xcom32 -script`, `g03_2`, `-truecolor`, minimo di 3 prove; macchina condivisa con altri
agenti). A 8 bit il costo nullo e' provato dall'identita' dei PNG (nessuna riga nuova nel percorso a 8 bit, che non ha compositore), non misurato. Con `-truecolor` e senza pacchetto resta un controllo `Assigned` per blit della mappa: tutte le misure qui sotto sono con `-truecolor`, e quelle `off` coincidono con il binario di partenza entro il rumore (fermo, 6 s di orologio, minimo di 3: 2x 12,45 contro 12,39 s, 4x 13,09 contro 13,42). Con il pacchetto sintetico (tutte le tegole dei sei terreni di `g03_2` sostituite: il caso peggiore), secondi di CPU, minimo di 3 prove:

| scena | scala | senza pacchetto | con pacchetto | in piu' per fotogramma (360 in 6 s) |
|---|---|---|---|---|
| ferma, differenza 7,2 s - 1,2 s di orologio | 2x | 8,77 | 9,94 | +3,2 ms |
| ferma, differenza 7,2 s - 1,2 s di orologio | 4x | 9,02 | 10,69 | +4,6 ms |
| camera che si muove (freccia ogni 50 ms per 6 s) | 2x | 17,64 | 21,80 | +11,6 ms (+24%) |
| camera che si muove (freccia ogni 50 ms per 6 s) | 4x | 19,00 | 26,80 | +21,7 ms (+41%) |

Le righe `ferma` sono del pittore prima dell'ultima accelerazione del ciclo interno (rosso e blu in un prodotto, pixel opachi senza miscela), quelle `in movimento` dopo; la decodifica dei 600 PNG all'avvio (0,3-1 s) e' dentro le righe in movimento. Con la prima versione del pittore (rifaceva tutto a ogni fotogramma diverso) la scena ferma costava 17,25 s a 2x e 20,44 s a 4x (contro 12,8 e 13,0). **Dove va il tempo in movimento**: la camera sposta ogni piazzamento, quindi ogni fotogramma ridipinge tutti gli sprite del pacchetto (con la sovrapposizione: pavimenti coperti da muri e oggetti si dipingono e poi si coprono) e il compositore ricompone tutte le righe del velo perche' la versione cambia. Strade allora proposte: (1) dipingere solo il proprietario che resta visibile in ogni pixel, (2) dire al compositore quali righe del velo sono cambiate, (3) spostare il velo quando cambia solo la camera. Fatte la (3) e la (1), sotto; la (2) non serve con la camera in movimento (ogni riga della base a 8 bit cambia, quindi il compositore ricompone comunque tutto).

**Costo con la camera in movimento ridotto (2026-12-17).** Due passi, ognuno in un commit, nessun pixel cambiato:

- **Il velo segue la camera** (`TXcomHdSpritePainter.SetOrigin`, chiamato da `TXcomBattleMap.Draw` con l'offset della camera, glide compreso). Se l'origine si e' spostata di (dx, dy) il pittore sposta di tanto tinte, proprietari e immagine a 8 bit del fotogramma prima (`ShiftBlock`, sul posto) e confronta un piazzamento con quello del fotogramma prima **nello stesso punto della mappa**: i piazzamenti si appaiano per contenuto (stesso sprite, stessa immagine, stessa posizione meno lo spostamento, stesso ritaglio, stessi byte prima e dopo il blit) con una tabella a indirizzamento aperto, non piu' per numero d'ordine; le coppie devono mantenere l'ordine, cosi' un pixel coperto solo da coppie e' coperto nello stesso ordine di prima. Si rifanno le bande scoperte, i piazzamenti senza coppia (dove sono e dove erano) e i pixel della base cambiati; le colonne sporche si tengono per riga. Prima bastava che il numero dei piazzamenti cambiasse (una tegola che entra nella vista) per ridipingere tutto. L'origine e' solo un'indicazione: sbagliata, i piazzamenti non trovano la coppia e si rifanno (provato nei test).
- **Si dipinge solo da cio' che si vede** (`FindStart`, `TXcomHdImage.OpaqueCells`). Un primo giro dei piazzamenti senza colori trova per ogni pixel da rifare l'ultimo sprite che nasconde quelli sotto: nessuno sprite del pacchetto visto attraverso (regola 3: allora scrive tutti i suoi `s x s` pixel da solo) oppure una cella dell'immagine tutta opaca; `Paint` parte da li'. Prima pavimenti, muri e oggetti si dipingevano tutti e si ricoprivano.

**Identita'** (`Xcom32 -script`, TFTD, `g03_2`, pacchetto sintetico rifatto: 574 PNG 128x160 a righe oblique opache, trasparenti e a meta', uno per fotogramma dei sei terreni; binario di partenza `5aec7f9a` contro i nuovi). Con l'opzione accesa a 2x e 4x, ferma, dopo uno scroll a sinistra, due a destra, uno in su, due in giu', cursore sulla mappa e scroll in diagonale: **14 PNG su 14 identici** byte per byte dopo ciascun passo; a 8 bit (1x e 2x), con `-truecolor` a 1x, 2x e 4x senza l'opzione, e con l'opzione a 8 bit e a 1x: **28 su 28**. **Test**: il pittore com'era a `5aec7f9a` e' copiato in `Tests\Source\DelphiDoom.Tests.XcomSurface.HdPainterReference.pas` e le due storie casuali (60 fotogrammi fermi; 160 con la camera che si muove di poco o di molto, un'indicazione dell'origine sbagliata ogni 9 fotogrammi, sprite tolti dal mondo, immagini opache, a meta', miste) confrontano ogni pixel del velo con lui. Mutazioni provate: proprietari spostati nella direzione sbagliata (fallisce la storia della camera), inizio della pittura sempre dall'ultimo sprite (falliscono tre test; prima del riferimento le storie confrontavano il pittore con un pittore nuovo dello stesso codice e non se ne accorgevano).

**Misura** (stesso metodo di sopra: CPU di `Xcom32 -script`, `-truecolor`, 360 fotogrammi; ferma = `wait:7200` meno `wait:1200`; in movimento = una freccia ogni 50 ms per 6 s; 4 prove alternando partenza e nuovo; mediana e, tra parentesi, minimo-massimo; macchina condivisa con altri agenti: le due corse **senza** pacchetto, che eseguono lo stesso codice, differiscono fino a 0,3-0,8 s sulle mediane, ed e' il rumore di fondo):

| scena | scala | senza pacchetto (partenza / nuovo) | con pacchetto, partenza | con pacchetto, nuovo | in piu' per fotogramma, partenza -> nuovo |
|---|---|---|---|---|---|
| in movimento | 4x | 20,78 (20,38-20,80) / 20,50 (19,75-20,84) | 29,98 (29,19-30,11) | 24,39 (23,23-25,25) | +25,6 ms (+44%) -> **+10,8 ms (+19%)** |
| in movimento | 2x | 19,70 (18,67-20,08) / 19,47 (18,25-19,83) | 24,28 (23,66-24,97) | 22,52 (21,44-22,91) | +12,7 ms (+23%) -> +8,5 ms (+16%) |
| ferma | 4x | 9,69 (8,53-9,84) / 9,95 (9,22-12,11) | 11,20 (10,74-11,70) | 10,55 (10,19-11,20) | +4,2 ms -> +1,7 ms (sui minimi +6,1 -> +2,7) |
| ferma | 2x | 9,20 (8,50-9,66) / 8,92 (8,05-9,22) | 9,95 (9,83-10,42) | 10,17 (9,70-10,91) | +2,1 -> +3,5 ms: dentro il rumore |

**Passo per passo** (una corsa a parte, solo 4x in movimento, 5 prove alternando partenza, primo passo e secondo passo; mediana e minimo-massimo): senza pacchetto 19,33 (18,34-20,02); con pacchetto partenza 28,08 (26,05-30,31), **+8,75 s (+45%)**; dopo il primo passo 22,42 (21,00-22,59), +3,09 s (+16%); dopo il secondo 22,13 (21,47-22,97), **+2,80 s (+14%, +7,8 ms per fotogramma)**. La differenza tra i due passi (0,3 s) e' dentro il rumore di queste misure: il guadagno del secondo passo si vede solo con la diagnostica qui sotto. Le tre corse danno numeri diversi per lo stesso binario (il commit del primo passo riporta +12% da una prima corsa di 3 prove; la tabella sopra +19% per il secondo passo, questa +14%): il carico della macchina cambia tra una corsa e l'altra e le corse vanno confrontate solo al loro interno. Anche la partenza (+25,6 ms qui, +21,7 ms nella tabella piu' in alto) cambia per questo e perche' il pacchetto sintetico e' stato rifatto (574 PNG invece di 600: la cartella della prima misura non c'era piu').

Il secondo passo da solo (diagnostica temporanea con `TStopwatch` attorno a `EndFrame`, ai blit annotati e a `ComposeTint`, 4x in movimento, 697 disegni della mappa, non nel codice): `Paint` 2,45 -> 1,52 s, ferma 0,69 -> 0,33 s. **Dove va ancora il tempo a 4x in movimento** (circa 3,5 s su 697 disegni): `EndFrame` 1,8 s (pittura delle bande e dei piazzamenti senza coppia 1,5, confronto dei piazzamenti e della base 0,3-0,5), copia dei riquadri prima e dopo ogni blit annotato 0,6 s (anche da fermi: e' la base del confronto), `ComposeTint` 0,75 s (16 sottopixel per pixel del gioco a ogni fotogramma con il velo cambiato), il resto del compositore 0,15 s. **Non fatto**: riuso dei buffer dei riquadri senza riallocarli quando cambiano misura, una scorciatoia per i sottopixel opachi in `ComposeTint` o un passaggio unico con `ComposeBase` (tocca il compositore comune: andrebbe provato con `TTestXcomTrueColorStale`), tabella per riga della luce (`Light` e la divisione per pixel). Le animazioni delle tegole (8 fotogrammi) restano piazzamenti senza coppia e si ridipingono anche da fermi.

**Test**: XcomSurface 201 -> 282 -> **289** con il costo ridotto (catalogo, file, ricampionamento, indice, pittore con 60 fotogrammi casuali
contro un pittore nuovo, numeri, XML, rasterizzatore con attesi calcolati a mano: quadrato, mezzo pixel, cerchio con
gradiente radiale, gradiente lineare, area sotto una parabola, curva dritta, arco, rotazione, tratto, pari-dispari,
opacita' di gruppo, viewBox, coordinate relative, impronta 32/64; decoder SVG con la cache per scala); XcomEngine 1315 -> 1326
(opzione, PNG HD sintetico creato nel test, composizione col compositore vero: sprite alla risoluzione vera, resto del
gioco, finestra sopra la mappa, senza pacchetto).

**Metodo ricostruito (2026-12-18)**: `Tools\Verifica\211\Misura-Xcom.ps1` rifa' le misure di questo paragrafo e del par. 12 (CPU di `Xcom32 -script -truecolor`, `g03_2`, corse base `wait:1200`, ferma `wait:7200`, in movimento 120 frecce sinistra/destra in 6 s; costo = scena - base su 360 fotogrammi; opzioni spente, `smoothLight`, luce completa, pacchetto HD sintetico di 574 PNG 128x160 generato dallo script, sempre uguale; `options.cfg` di partenza in `Tools\Verifica\211\options.base.cfg`), alternando vecchio e nuovo, con mediana e minimo-massimo; la misura rumorosa e' etichettata. Si esegue sull'ospite con il pacchetto di `Tools\Verifica\Prepara-Pacchetto-Misure.ps1` (`docs\PARITA_MOTORE.md`, par. 4).
