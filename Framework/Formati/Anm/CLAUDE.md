# Framework\Formati\Anm - note per Claude

`TAnmDecoder` (issue #291) è il port di `TANMFile` (`Base\anm_lib.pas` del fork Mars3D, GPL v2 o successiva): una parte di formato di Mars3D che non ha bisogno dei dati del gioco per essere scritta. I filmati FLC di Mars3D (`Base\flc_lib.pas` del fork) sono FLI/FLC comuni: per loro c'è `Framework\Formati\Flic`, non si porta altro (non provato sui file veri).

**Non collegata**: nessun programma la usa (il gioco Mars3D non è portato). **Non provata sui file veri**: i `.ANM` di Mars3D non ci sono e non si distribuiscono (`docs\LICENZE.md`); la parità è con una copia del decoder del fork (`DelphiDoom.Tests.Anm.Reference`) su file costruiti nei test.

## Differenze dal vecchio

- Dai byte in memoria, non da uno stream; `ApplyFrame` applica **un** delta. Il `GetFrameImage8(n)` del fork applica ogni volta i fotogrammi 0..n allo schermo com'è (costo quadratico): chi volesse lo stesso risultato richiama `ApplyFrame` da 0 a n.
- La firma `LPF ` si controlla (il fork non controlla nulla).
- Sono `EAnmFormatException` i casi che il fork lascia indefiniti: file più corto di 2816 byte, fotogramma fuori da 0..`FrameCount`-1 (il fork accetta i negativi e non disegna nulla) o in nessuna pagina, pagina oltre il file, lettura oltre i 64 KB della pagina, scrittura fuori dallo schermo, ripetizione o copia di 0 pixel (nel fork 65536 giri).

## Comportamenti del fork conservati

- Il numero dei fotogrammi è la parola bassa di `nRecords` (comprende il delta dall'ultimo al primo).
- La tabella delle pagine sta a 1280 (il campo `lpfTableOffset` è ignorato), lo schermo è sempre 320x200 (larghezza e altezza ignorate).
- Un record di lunghezza 0 non vale "nessun cambiamento": si decodifica ciò che segue.
- Il buffer della pagina non si azzera tra una pagina e l'altra: una pagina corta lascia i byte di quella prima.
- Il colore tiene il quarto byte del file nel byte alto.
