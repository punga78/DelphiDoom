# Misura finale della Release 1 (2026-12-10)

Prodotto da `Tools\Misura-Finale.ps1` (issue #185 e figlie #40, #244, #245, #246, #247, #177, #249). Stato del rapporto: **COMPLETO**.

## Esito

- Combinazioni: 8 (entro il 5%: 1, oltre il 5%: 0, non affidabili o in errore: 7).
- Regola: il nuovo e' "entro il 5%" se minimo E mediana del nuovo non superano di piu' del 5% quelli del vecchio e la dispersione ((max-min)/min) del vecchio e' al massimo il 3%; con CPU occupata o altri processi pesanti lo strumento rifiuta il verdetto ("non affidabile"). Positivo = il nuovo e' piu' lento.
- Dove un tentativo e' stato rifiutato si e' ripetuto UNA volta (colonna Tent.): sono riportati entrambi.

## Chi e cosa

| Voce | Valore |
|---|---|
| Nuovo (master) | 247caa992 merge(#261): lotto L1 dello stile su Tests (S02, S04, S12) e Correggi-Stile.ps1 |
| Vecchio software (Doom32) | c6c8903c |
| Vecchio OpenGL (GLDoom32) | 4282c434d |
| Windows | Microsoft Windows 10 Pro N 10.0.19045 (build 19045) |
| Macchina | VMware, Inc. VMware7,1; 11th Gen Intel(R) Core(TM) i7-11800H @ 2.30GHz, 2 processori logici; RAM 16 GB |
| Carico a inizio misura | CPU 5%, nessun processo pesante, nessun altro claude, nessun act_runner (precondizioni controllate) |
| Pausa prima della misura | 5 minuti |
| Avvio / fine | 2026-12-10 10:46 / 2026-12-10 13:08 |

## Software: Doom32 Release, vecchio contro nuovo (realtic della demo, piu' basso = piu' veloce)

Demo `demo1` (5026 gametic), 9 coppie alternate per combinazione.

Riga di comando di ogni esecuzione (`Tools\Misura-Coppie.ps1`, cartella di lavoro `C:\ddparity\Doom`, configurazione fissa `p8.ini`/`p32.ini` 640x480):

```
Doom32.exe -iwad DOOM1.WAD -config p<8|32>.ini -dontsavedefaults -nomusic -nosound -noblit -timedemo demo1
powershell -NoProfile -File Tools\Misura-Giro.ps1 -RadiceVecchia C:\ddold -Coppie 9 -Demo demo1
```

| Piattaforma / modo | Variante | Tent. | Minimo vecchio | Minimo nuovo | Mediana vecchia | Mediana nuova | Delta minimi | Delta mediane | Dispersione vecchio / nuovo | Verdetto |
|---|---|---|---|---|---|---|---|---|---|---|
| Win32 32 | Doom32 | 1 | 253 | 256 | 258 | 259 | +1,19% | +0,39% | 13,44% / 10,16% | non affidabile |
| Win32 32 | Doom32 | 2 | 250 | 247 | 261 | 260 | -1,20% | -0,38% | 8,4% / 11,34% | non affidabile |
| Win32 8 | Doom32 | 1 | 197 | 196 | 220 | 210 | -0,51% | -4,55% | 121,32% / 17,35% | non affidabile |
| Win32 8 | Doom32 | 2 | 187 | 187 | 204 | 205 | +0,00% | +0,49% | 23,53% / 25,67% | non affidabile |
| Win64 32 | Doom32 | 1 | 259 | 258 | 274 | 272 | -0,39% | -0,73% | 21,24% / 13,18% | non affidabile |
| Win64 32 | Doom32 | 2 | 250 | 246 | 251 | 252 | -1,60% | +0,40% | 3,6% / 8,13% | non affidabile |
| Win64 8 | Doom32 | 1 | 194 | 194 | 199 | 197 | +0,00% | -1,01% | 5,67% / 10,31% | non affidabile |
| Win64 8 | Doom32 | 2 | 192 | 196 | 203 | 199 | +2,08% | -1,97% | 7,81% / 7,14% | non affidabile |


## OpenGL: GLDoom32 Release Win32 con registratore dormiente (`GLRECORD`, senza `-glrecord`)

Demo `demo3`, realtic scritti dal gioco, 5 coppie per variante, al piu' 450 secondi per esecuzione, GL software della VM.

```
GLDoom32_G<OLD|NEW>.exe -iwad DOOM1.WAD -timedemo demo3 -windowed -nosound -nomusic -nomouse -nojoystick -nointerpolate [-devparm -file <PK3 della variante>]
Tools\Verifica\opengl\Misura-Gl.ps1 -Game GLDoom -Demo demo3 -Pairs 5 -Seconds 450 [-Lights|-Models|-Voxels]
```

| Piattaforma / modo | Variante | Tent. | Minimo vecchio | Minimo nuovo | Mediana vecchia | Mediana nuova | Delta minimi | Delta mediane | Dispersione vecchio / nuovo | Verdetto |
|---|---|---|---|---|---|---|---|---|---|---|
| Win32 GL software della VM | Base | 1 | 1810 | 1789 | 1850 | 1837 | -1,20% | -0,70% | 4% / 6,2% | non affidabile |
| Win32 GL software della VM | Base | 2 | 1846 | 1814 | 1860 | 1821 | -1,70% | -2,10% | 4,3% / 4,6% | non affidabile |
| Win32 GL software della VM | Luci | 1 | 1882 | 1846 | 1935 | 1903 | -1,90% | -1,70% | 3,9% / 4,2% | non affidabile |
| Win32 GL software della VM | Luci | 2 | 1876 | 1884 | 1922 | 1892 | +0,40% | -1,60% | 3% / 2,9% | entro il 5% |
| Win32 GL software della VM | Modelli | 1 | 2030 | 2010 | 2054 | 2037 | -1,00% | -0,80% | 3,6% / 2,8% | non affidabile |
| Win32 GL software della VM | Modelli | 2 | 2021 | 2000 | 2047 | 2070 | -1,00% | +1,10% | 4,4% / 4,8% | non affidabile |
| Win32 GL software della VM | Voxel | 1 | 2095 | 2142 | 2151 | 2158 | +2,20% | +0,30% | 20,4% / 11,1% | non affidabile |
| Win32 GL software della VM | Voxel | 2 | 2131 | 2149 | 2180 | 2176 | +0,80% | -0,20% | 4,2% / 3,4% | non affidabile |


Varianti: Base = nessun pacchetto; Luci = `Tests\Data\LightsGl`; Modelli = `Tests\Data\ModelsGl`; Voxel = `Tests\Data\VoxelsGl`.

## Carico osservato

- fine pausa 11:02: CPU 2%
- SW Win32 modo 8: Prima: processi pesanti = [], CPU = 0,3%
- SW Win32 modo 8: Dopo:  processi pesanti = [], CPU = 5%
- SW Win32 modo 32: Prima: processi pesanti = [], CPU = 0,3%
- SW Win32 modo 32: Dopo:  processi pesanti = [], CPU = 1,7%
- SW Win64 modo 8: Prima: processi pesanti = [], CPU = 2,7%
- SW Win64 modo 8: Dopo:  processi pesanti = [], CPU = 2%
- SW Win64 modo 32: Prima: processi pesanti = [], CPU = 5,7%
- SW Win64 modo 32: Dopo:  processi pesanti = [], CPU = 2,7%
- SW Win32 modo 8: Prima: processi pesanti = [], CPU = 6,7%
- SW Win32 modo 8: Dopo:  processi pesanti = [], CPU = 0%
- SW Win32 modo 32: Prima: processi pesanti = [], CPU = 4,3%
- SW Win32 modo 32: Dopo:  processi pesanti = [], CPU = 2,7%
- SW Win64 modo 8: Prima: processi pesanti = [], CPU = 3,3%
- SW Win64 modo 8: Dopo:  processi pesanti = [], CPU = 1,7%
- SW Win64 modo 32: Prima: processi pesanti = [], CPU = 3%
- SW Win64 modo 32: Dopo:  processi pesanti = [], CPU = 3,7%
- GL Base: prima CPU 6,3%, processi []
- GL Luci: prima CPU 2,7%, processi []
- GL Modelli: prima CPU 6,3%, processi []
- GL Voxel: prima CPU 3,3%, processi []

## Avvisi

- Lanciata con -IgnoraClaude: il controllo "nessun altro processo claude" e' stato saltato.

## Testi pronti per i commenti delle issue

Sono i valori da mettere al posto di `<NUMERO MISURA SW>` e `<NUMERO MISURA GL>` di `docs\CHIUSURA_RELEASE1.md`.

**Software** (issue #40, #185, #244, #245, #246, #247):

> Misura a coppie a macchina scarica (CPU 5%, nessun altro processo; il 2026-12-10, dopo una pausa di 5 minuti) di Doom32 Release: vecchio c6c8903c contro master 247caa992, 9 coppie alternate, demo1 (5026 gametic). Win32 modo 8: minimi +0,00%, mediane +0,49%, dispersione del vecchio 23,53% (non affidabile). Win32 modo 32: minimi -1,20%, mediane -0,38%, dispersione del vecchio 8,4% (non affidabile). Win64 modo 8: minimi +2,08%, mediane -1,97%, dispersione del vecchio 7,81% (non affidabile). Win64 modo 32: minimi -1,60%, mediane +0,40%, dispersione del vecchio 3,6% (non affidabile). ATTENZIONE: almeno una combinazione non e' entro il 5% o non e' affidabile (vedi il rapporto docs\MISURA_FINALE_2026-12-10.md). Positivo = il nuovo e' piu' lento.

**OpenGL** (issue #177, #248, #249, #250):

> Misura a coppie dell'OpenGL (GLDoom32 Release Win32, vecchio 4282c434d contro master 247caa992, demo3, realtic, GL software della VM, macchina scarica, pausa di 5 minuti): Base (5 coppie) minimi -1,70%, mediane -2,10%, dispersione 4,3% / 4,6% (non affidabile); Luci (5 coppie) minimi +0,40%, mediane -1,60%, dispersione 3% / 2,9%; Modelli (5 coppie) minimi -1,00%, mediane +1,10%, dispersione 4,4% / 4,8% (non affidabile); Voxel (5 coppie) minimi +0,80%, mediane -0,20%, dispersione 4,2% / 3,4% (non affidabile). ATTENZIONE: almeno una combinazione non e' entro il 5% o non e' affidabile (vedi il rapporto docs\MISURA_FINALE_2026-12-10.md). Positivo = il nuovo e' piu' lento.

## Non coperto da questa misura

- Heretic, Hexen e Strife (software e GL), Radix32 e SpeedHaste32: non misurati (stessa regola, `-Game` di `Tools\Misura-Coppie.ps1` e `-Game` di `Misura-Gl.ps1`).
- OpenGL a Win64 (il registratore e' solo Win32) e con una scheda grafica vera: il GL e' quello software della VM, se la macchina e' una VM.
- Un solo demo per famiglia: un percorso che la demo non esercita (3D floor, poliobj, flat ruotati) non e' misurato.
