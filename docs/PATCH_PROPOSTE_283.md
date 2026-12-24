# Correzioni proposte per i quattro possibili difetti della #283

Decisione dell'utente del 2026-12-24: **applicate la 2 (A_WeaponSound) e la 4 (W_InitMultipleFiles)**; la 1
(A_ChangeSpriteFlip) e la 3 (R_CreateZColumnCache) **non sono approvate per ora** e non sono nel codice. I golden
(`Tools\Verifica\185\Confronta-Golden.ps1`) non sono stati eseguiti. Per le due non applicate i test di
caratterizzazione di `Tests\DelphiDoom.Tests.Base` documentano il comportamento attuale e quello proposto
(test `LaProposta_*`).

Tutti e quattro i punti sono identici al codice originale di jval1972 (storia di git: `7d5aa61fe`, `8b36da2ab`,
`a3544c974`, `f1578fcd2`; le copie in `Reference\Mars3D` e `Reference\Rad-X` hanno la stessa riga dove la funzione c'e').

## 1. A_ChangeSpriteFlip (IdTech1\Base\p_common.pas) - non approvata per ora

```diff
-  if actor.flags3_ex or MF3_EX_FLIPSPRITE <> 0 then
+  if actor.flags3_ex and MF3_EX_FLIPSPRITE <> 0 then
```

Effetto: l'azione alterna davvero il flag (oggi lo spegne soltanto, come `A_RandomNoFlipSprite`).
Golden: nessun dato dei corpus la richiama (`Doom32.swd`, `Heretic32.swd`, `Hexen32.swd`, `Strife32.swd`,
`DOOM1.WAD` non contengono il nome). Non provato eseguendo i golden. Cambia i mod che la usano.

## 2. A_WeaponSound (IdTech1\Base\p_common.pas) - applicata

Nessun test di regressione: `p_common` non si linka in un progetto di test (dipende da tutto il motore) e il test di
caratterizzazione, che copiava la logica invece di chiamarla, e' stato tolto. Non ascoltata in gioco.

```diff
-    fullsound := psp.state.params.IntVal[0] <> 0;
+    fullsound := psp.state.params.IntVal[1] <> 0;
```

Effetto: il secondo argomento (MBF21 `args[1]`) decide se il suono parte senza origine; oggi parte sempre senza origine
(`IntVal[0]` e' l'id del suono, maggiore di zero in quel ramo). `deh_main` registra l'azione con due argomenti
(`[0, 0]` predefiniti), quindi `IntVal[1]` esiste sempre dopo `P_CheckStateArgs`.
Golden: nessun dato dei corpus la richiama (vedi sopra); l'unica differenza e' l'origine passata a `S_StartSound`
(audio), non lo stato. Non provato eseguendo i golden.

## 3. R_CreateZColumnCache (IdTech1\Base\r_zbuffer.pas) - non approvata per ora

```diff
-  for i := yh to yl do
+  for i := yl to yh do
```

Effetto: la cache considera anche gli span (pavimenti e soffitti) di `Zspans`, come fa `R_ZBufferAt` pixel per pixel;
oggi li considera solo se la colonna e' alta una riga (i due chiamanti di `r_softlights.pas` escono prima se
`yh < yl`, quindi non c'e' mai `yh = yl - 1`). Cambia i pixel dei fotogrammi software a 32 bit con lightmap sui
masked (golden dei fotogrammi da rifare, per decisione esplicita) e aggiunge un ciclo per colonna in un percorso caldo:
da misurare con `Tools\Misura-Coppie.ps1` (budget 5%) prima di adottarlo.

## 4. W_InitMultipleFiles (IdTech1\Base\w_wad.pas) - applicata

`TWadLocalRoutines.W_FreeRuntimeList` libera oggetti e lista e azzera il puntatore; la chiamano
`W_InitMultipleFiles` e `W_ShutDown`. Test di regressione in `Tests\DelphiDoom.Tests.Base`
(`TTestBaseWadRuntimeList`, la `w_wad` vera con gli shim di `Tests\Shim\Wad`): sul codice precedente il file caricato a
runtime restava aperto dopo il secondo init e un secondo `W_ShutDown` andava in violazione di accesso. Non provato
con un retry reale di `d_main`.

Analisi fatta prima della correzione. Il test non va semplicemente invertito: `if not Assigned(rtllist)` non azzera piu' le voci della chiamata precedente,
e `d_main` richiama `W_InitMultipleFiles` fino a tre volte (retry di CHEX/HACX/FREEDOOM e dei `*.wad` trovati) con una
directory nuova a ogni chiamata, mentre le voci (`startlump`, `sourceindex`) sono della directory vecchia:
`W_RuntimeLoad` dello stesso file le riuserebbe. Oggi la lista viene sostituita (effetto voluto, per caso) ma quella
vecchia non viene liberata. Correzione minima proposta, da provare con un retry reale:

```diff
-  if Assigned(TWadData.rtllist) then
-    TWadData.rtllist := TDStringList.Create;
+  W_FreeRuntimeList;  // oggetti rtlinfo_t e lista, come in W_ShutDown, poi rtllist := nil
```

con `W_FreeRuntimeList` che sostituisce anche il blocco finale di `W_ShutDown` (che oggi non azzera il puntatore).
Da verificare: `rtlinfo_t.Destroy` libera lo stream, che le vecchie `wad_handles` (azzerate con `SetLength(..., 0)`
senza liberare) non devono piu' usare.
Golden: la chiamata singola (avvio normale e demo dei corpus) non cambia (lista nil); cambia solo il ripiego del
retry, dove si libera memoria.
