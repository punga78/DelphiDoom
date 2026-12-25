# Misure di tempo sull'ospite (issue #284)

La VM non dà tempi affidabili: le misure a coppie si eseguono sul computer fisico, con un pacchetto di eseguibili già compilati.

## 1. Generare il pacchetto (nella VM)

Dalla radice del repository, su `master`:

```
powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\Prepara-Pacchetto-Misure.ps1 -Destinazione D:\Progetti\DelphiDoom\bin\Misure
```

Compila il nuovo, il nuovo con `DD_PASCAL_FIXED`, il vecchio (`824b95887` per i quattro giochi, `5aec7f9aa` per Xcom32) e prova che ogni eseguibile parte e finisce. Il pacchetto precedente nella stessa cartella viene sovrascritto: le sue `risultati\` restano.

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

## 3. Durata

La durata sull'ospite **non è nota**: non è mai stata misurata. Nella VM (2 processori, occupati da altri lavori) la prova breve ha dato circa 1-3 minuti per ogni misura dei giochi con 1 coppia, 1 modo e 1-2 giochi, e 22 minuti per Xcom32 con 1 ripetizione alla sola scala 2x. Scalando ai parametri predefiniti vengono circa 2 ore per Xcom32 e, per le quattro misure dei giochi, da 1,5 a 4 ore: in tutto **tra 4 e 6 ore nella VM**, da considerare un limite alto. Conviene lasciare una mezza giornata.

Si può spezzare con `-Salta`: per esempio `-Salta xcom` un giorno e `-Salta assembler,vecchionuovo,parallelo` un altro.

## 4. Cosa restituire

L'intera cartella `risultati\<data>\` del pacchetto:

- `riepilogo.md`: macchina, esito e minuti di ogni misura, tabelle (basta questo per decidere);
- un `.txt` per misura (`assembler`, `vecchionuovo`, `parallelo2`, `parallelo4`, `xcom`) con ogni corsa;
- `console.txt`.

La cartella `lavoro\` si può cancellare. Una riga "rumorosa" va ripetuta prima di decidere.

## 5. Cosa copre

| misura | issue | confronto |
|---|---|---|
| `assembler` | #276 | nuovo con asm contro nuovo con `DD_PASCAL_FIXED` |
| `vecchionuovo` | #266, #275, #277, #279 | prima e dopo, differenza cumulata di tutte le modifiche tra i due commit |
| `parallelo2`, `parallelo4` | #269 | stesso eseguibile con e senza `-renderparallel N` (pavimenti e soffitti) |
| `xcom` | #211, #217, #207, #208 | Xcom32 vecchio e nuovo; costo di ogni opzione rispetto a opzioni spente |

**Limite di precisione**: `-timedemo` conta in tic reali (1/35 s) e le demo di Heretic, Hexen e Strife sono corte (nella prova: Heretic circa 50 tic reali, Strife circa 60). Con 50 tic un solo tic vale il 2%, e su una macchina più veloce di più: per quei giochi una differenza di pochi punti non è distinguibile. Doom (`demo1`, circa 540 tic) è il dato più fine.

Non coperto:

- #269, muri in parallelo: non c'è codice (decisione del 2026-12-24: aspetta la misura sui pavimenti);
- #292 (`P_TryMove` di Radix): non c'è ancora codice da misurare;
- #283 punto 3 (`R_CreateZColumnCache`): correzione non approvata, non è nel codice;
- #208: passo delle unità (nella scena nessuna cammina), `smoothGlobe` e `smoothFlights`.
