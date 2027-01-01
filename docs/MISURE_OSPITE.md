# Misure di tempo sull'ospite (issue #284)

La VM non dà tempi affidabili: le misure a coppie si eseguono sul computer fisico, con un pacchetto di eseguibili già compilati.

## 1. Generare il pacchetto (nella VM)

Dalla radice del repository, su `master`:

```
powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\Prepara-Pacchetto-Misure.ps1 -Destinazione D:\Progetti\DelphiDoom\bin\Misure
```

Compila il nuovo, il vecchio (`824b95887` per i quattro giochi, `5aec7f9aa` per Xcom32) e prova che ogni eseguibile parte e finisce. Il pacchetto precedente nella stessa cartella viene sovrascritto: le sue `risultati\` restano.

## 2. Eseguire (sull'ospite)

Fermare o sospendere la VM, chiudere gli altri programmi, poi dalla cartella del pacchetto:

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1
```

I dati dei giochi si leggono da `D:\Progetti\DelphiDoom\bin`; altrimenti `-DataRoot <cartella bin>`. Le finestre dei giochi si aprono e si chiudono da sole: non usare il computer nel frattempo.

Prova breve, per controllare che tutto parta (i numeri non valgono):

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1 -Coppie 1 -Ripetizioni 1 -Giochi Doom -Modi 8 -ThreadParalleli 2 -Scale 2
```

### Solo il parallelo a 1920x1080 (#269)

```
powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1 -Salta vecchionuovo,xcom -Risoluzione 1920x1080 -ThreadParalleli 2,4
```

`-Risoluzione` cambia `soft_screenwidth` e `soft_screenheight` dei quattro giochi, per il riferimento e per la variante; la risoluzione usata è scritta in `riepilogo.md` e in ogni `.txt`.

## 3. Durata

Sull'ospite la corsa intera del 2026-12-30 è durata 90 minuti (con la misura `assembler`, poi tolta). La stima fatta prima, nella VM: con la VM (2 processori, occupati da altri lavori) la prova breve ha dato circa 1-3 minuti per ogni misura dei giochi con 1 coppia, 1 modo e 1-2 giochi, e 22 minuti per Xcom32 con 1 ripetizione alla sola scala 2x. Scalando ai parametri predefiniti vengono circa 2 ore per Xcom32 e, per le quattro misure dei giochi, da 1,5 a 4 ore: in tutto **tra 4 e 6 ore nella VM**, da considerare un limite alto. Conviene lasciare una mezza giornata.

Si può spezzare con `-Salta`: per esempio `-Salta xcom` un giorno e `-Salta vecchionuovo,parallelo` un altro.

## 4. Cosa restituire

L'intera cartella `risultati\<data>\` del pacchetto:

- `riepilogo.md`: macchina, esito e minuti di ogni misura, tabelle (basta questo per decidere);
- un `.txt` per misura (`vecchionuovo`, `parallelo2`, `parallelo4`, `xcom`) con ogni corsa;
- `console.txt`.

La cartella `lavoro\` si può cancellare. Una riga "rumorosa" va ripetuta prima di decidere.

## 5. Cosa copre

| misura | issue | confronto |
|---|---|---|
| `vecchionuovo` | #266, #275, #277, #279 | prima e dopo, differenza cumulata di tutte le modifiche tra i due commit |
| `parallelo2`, `parallelo4` | #269 | stesso eseguibile con e senza `-renderparallel N` (pavimenti e soffitti) |
| `xcom` | #211, #217, #207, #208 | Xcom32 vecchio e nuovo; costo di ogni opzione rispetto a opzioni spente |

**Limite di precisione**: `-timedemo` conta in tic reali (1/35 s) e le demo di Heretic, Hexen e Strife sono corte (nella prova: Heretic circa 50 tic reali, Strife circa 60). Con 50 tic un solo tic vale il 2%, e su una macchina più veloce di più: per quei giochi una differenza di pochi punti non è distinguibile. Doom (`demo1`, circa 540 tic) è il dato più fine.

Non coperto:

- #269, muri in parallelo: non c'è codice e non si farà (deciso il 2027-01-01, issue chiusa: l'opzione `-renderparallel` resta, spenta di default);
- #292 (`P_TryMove` di Radix): non c'è ancora codice da misurare;
- #283 punto 3 (`R_CreateZColumnCache`): correzione non approvata, non è nel codice;
- #208: passo delle unità (nella scena nessuna cammina), `smoothGlobe` e `smoothFlights`.

## Risultati del 2026-12-30 (pacchetto da `46a5442c2`)

Core i7-11800H (8 core), Windows 11, 90 minuti, 0 corse fallite. Giochi a **640x480**, `-timedemo`, 5 coppie, mediane. Un tic vale 28,6 ms: nelle demo corte (Heretic e Strife, circa 47 tic) un solo tic è il 2%, quindi differenze più piccole non si vedono.

| Misura | Doom 8 / 32 | Heretic 8 / 32 | Hexen 8 / 32 | Strife 8 / 32 |
|---|---|---|---|---|
| Pascal al posto dell'assembler (#276) | +6,9% / +6,1% | 0% / 0% (r) | +1,6% (r) / 0% | 0% / +1,5% |
| Vecchio `824b95887` contro nuovo | -0,6% / -0,4% | 0% / 0% | 0% (r) / -3,2% | 0% / 0% |
| `-renderparallel 2` (#269) | +2,9% / +0,4% | 0% / 0% | +3,2% / +1,1% | +4,3% / +3,0% |
| `-renderparallel 4` (#269) | +5,3% / +0,9% | 0% / 0% (r) | +6,6% (r) / +1,1% | +8,5% / +6,0% |

Positivo = più lento; (r) = misura rumorosa.

- **#276**: il costo del Pascal si vede solo in Doom: `demo1` passa da 175 a 187 tic per 5026 gametic, cioè circa 0,07 ms per gametic. Supera la regola del 5%. **Deciso il 2026-12-30**: l'utente accetta il costo, l'assembler è stato tolto e la misura `assembler` non è più nel pacchetto.
- **#266, #275, #277, #279**: nessun rallentamento.
- **#269**: a 640x480 il parallelo dei pavimenti non è mai più veloce, e con 4 thread va peggio che con 2. **Non misurato a risoluzioni più alte**, dove i pavimenti pesano di più.
- **Xcom32** (#207, #208, #211, #217): quasi tutte le misure sono rumorose e non mostrano una regressione netta. Il pacchetto HD a 4x in movimento scende da 39,1 a 29,2 ms per fotogramma (la misura nuova è rumorosa); a 4x in movimento la luce costa 5-7 ms e l'HD circa 8 ms per fotogramma.

## Risultati del 2026-12-31: parallelo a 1920x1080 (#269, pacchetto da `0142de44f`)

Stessa macchina, 69 minuti, `-timedemo`, 5 coppie, mediane, tutte le misure riuscite con etichetta "affidabile". Negativo = il parallelo è più veloce.

| Misura | Doom 8 / 32 | Heretic 8 / 32 | Hexen 8 / 32 | Strife 8 / 32 |
|---|---|---|---|---|
| `-renderparallel 2` | non misurato / -4,6% | 0% / 0% | +0,4% / -3,1% | 0% / -2,3% |
| `-renderparallel 4` | -2,9% / -6,7% | -1,6% / -2,8% | 0% / -3,9% | +0,7% / -3,5% |

- A 1920x1080 con 4 thread il parallelo dei pavimenti guadagna dal 3% al 7% a 32 bit e quasi nulla a 8 bit; a 640x480 con 4 thread invece rallentava fino all'8,5%. In Doom a 32 bit sono 76 tic su 1133 per 5026 gametic, circa 0,4 ms per gametic.
- **Doom a 8 bit con 2 thread non è misurato**: la prima corsa, quella senza l'opzione, non è finita in 900 secondi. La cartella di lavoro contiene i nodi di E1M1, creati 3 secondi dopo quelli di E1M5 (la mappa di `demo1`): due corse normali da cartella vuota non caricano mai E1M1. È quindi partita una partita nuova, probabilmente per tasti premuti nella finestra del gioco. Dopo aver lanciato le misure non toccare la tastiera.
