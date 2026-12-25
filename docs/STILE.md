# Stile del codice: audit, cancello sul diff e registro delle unit conformi (issue #260)

Regola decisa il 2026-12-09: **tutto il codice toccato si porta a norma nello stesso commit**.

- unit nuove e `DelphiDoom.*`: per intero;
- unit storiche piccole o medie: per intero (se si tocca una riga, si porta a norma l'unit);
- unit storiche **enormi** (oltre 3000 righe, o elencate in `docs\StileEnormi.txt`): funzione per funzione, cioe' solo le routine che contengono una riga modificata;
- **terze parti escluse** (`docs\StileEsclusi.txt`): `Framework\Scripting\PascalScript`, `Framework\Sistema\OpenGlBinding\dglOpenGL.pas`, `Strumenti\DD_IDE\SynEdit`, `Reference\`, `.claude\`, `bin\`, `dcu\`, `logs\`, `__history`, `Win32\`, `Win64\` e i dati di prova di questo strumento;
- **fuori dalle regole** (decisione del 2026-12-25, #262, stesso elenco): `Tools\Verifica\` (strumenti di verifica e harness) e `Tests\Source\DelphiDoom.Tests.AsmParity.Oracles.pas` (copia del vecchio assembler usata come oracolo).

Il riferimento dello stile e' `D:\Progetti\Skema\SupervisioneNats\lib\delphi-neon` (CLAUDE.md, "Stile del codice"). Lo strumento e' `Tools\Verifica\Controlla-Stile.ps1` (PowerShell 5.1, **sola lettura**: non modifica mai i sorgenti). Il lessico e le regole girano in un motore C# compilato al volo con `Add-Type` (C# 5), per scandire circa 7000 unit in una decina di secondi.

Decisioni dell'utente del 2026-12-24 (#265, #283):

- le regole **S03, S05, S06 e S16** si correggono **solo nel codice che si tocca**: nessun lotto di pulizia;
- `uPSC_dll.pas`, `uPSR_dll.pas` e `uPSDisassembly.pas` (`Framework\Scripting\ScriptHost`) **restano originali** perche' di terzi e sono in `docs\StileEsclusi.txt`.

## Modi

```
Tools\Verifica\Controlla-Stile.ps1 -Completo                 # tutto il repository: docs\STILE_STATO.md e logs\stile.csv
Tools\Verifica\Controlla-Stile.ps1 -Diff HEAD~3..HEAD        # le unit e le routine toccate da un intervallo di commit
Tools\Verifica\Controlla-Stile.ps1 -Indice                   # quelle dell'indice di git (git diff --cached): il cancello prima del commit
Tools\Verifica\Controlla-Stile.ps1 -Lavoro                   # indice e albero di lavoro rispetto a HEAD, piu' i file non tracciati
Tools\Verifica\Controlla-Stile.ps1 -Prova                    # i casi di Tests\Data\Stile (82)
Tools\build.bat stile                                        # -Prova e poi -Indice, senza compilare
```

- Senza nessun modo si usa `-Diff HEAD~1..HEAD`. `-Diff <base>` vale `<base>..HEAD`.
- Nei modi su git le righe toccate vengono da `git diff -U0` e il testo analizzato e' quello descritto dal diff (`git show <head>:percorso`, `git show :percorso` per `-Indice`); solo `-Lavoro` legge l'albero di lavoro. Un file nuovo e' controllato per intero. Una cancellazione pura segna come toccata la riga che la precede.
- **Uscita**: 0 se non ci sono violazioni, 1 se ce ne sono, 2 per errori d'uso. Ogni violazione e' stampata come `percorso(riga) Sxx messaggio`, con ` [procedurale]` per S08/S09/S10 nelle routine che non sono metodi di classe.
- Opzioni: `-Regole S11,S12` (solo queste), `-Escludi S13` (tutte tranne queste), `-SogliaEnorme <righe>` (3000), `-Radice <cartella>` (radice diversa, per le prove), `-Dettaglio` (con `-Completo` stampa ogni violazione), `-Campione <N>` (con `-Completo`, N violazioni per regola con la riga di codice: serve a rivedere i falsi positivi), `-Rapporto` e `-Csv` (percorsi di uscita), `-Verbose` (dettaglio degli errori dello strumento).

## Regole

Il testo e' ripulito da commenti (`//`, `{ }`, `(* *)`) e stringhe prima di applicare le regole (mascherati, non cancellati: i numeri di riga restano). Una sola segnalazione per riga, regola e messaggio.

| Id | Gravita | Cosa verifica |
|---|---|---|
| S02 | media | intestazione di licenza `{****...` nelle prime 5 righe, oppure l'intestazione storica del progetto originale (blocco `//` che comincia con trattini e nomina la GNU General Public License, accettata il 2026-12-11) (non nei `.dpr`) |
| S03 | media | `{$I <file>}` subito dopo la riga `unit` (non `{$I+}`; mai nei `.dpr`) |
| S04 | bassa | `{$IFDEF/IFNDEF/ELSE/ENDIF/IF/IFEND/ELSEIF/IFOPT}` a colonna 0 (quelle dentro commenti e stringhe non contano) |
| S05 | alta | una sola classe, record o interfaccia di primo livello nella sezione `interface`; escluse le eccezioni (`class(Exception...)`), le dichiarazioni anticipate, i tipi annidati e le unit `*.Types`. E' applicata alla lettera: comprende anche i record e le unit `*.Intf` con piu' interfacce |
| S06 | media | nomi dei tipi: classi e record `T` + PascalCase, interfacce `I`, eccezioni (discendenti di `Exception` o `E...`) `E` |
| S07 | media | campi `private`/`strict private`/`protected` di classi e record con prefisso `F` + maiuscola (i record di soli dati pubblici non hanno sezioni private: non scattano; non i campi pubblici, non le property) |
| S08 | media | parametri con prefisso `A` + maiuscola, nelle dichiarazioni e nelle implementazioni (metodi e routine) |
| S09 | media | variabili locali (blocchi `var` delle routine e `var` inline) con prefisso `L` + maiuscola |
| S10 | media | parametri `string`, `AnsiString`, `UnicodeString`, `WideString`, `RawByteString`, `Utf8String`, `ShortString`, `TRect`, `TPoint`, `TSize`, `TGUID`, `TFormatSettings`, `TSystemTime`, `TFileTime` e i record dichiarati nella stessa unit, per valore, senza `const`/`var`/`out` |
| S11 | alta | `except` seguito subito da `end` (anche se tra i due c'e' solo un commento) |
| S12 | media | `begin` con altro codice sulla stessa riga (`then begin`, `do begin`, `else begin`, `: begin`, `begin X; end;`) |
| S13 | bassa | membri `public`/`published` (procedure, function, constructor, destructor, property) di classi, record e interfacce di primo livello (il messaggio dice quale; la lettura stretta "solo classi" si ottiene restringendo la regola) della sezione `interface`, senza `/// <summary>` (o `<inheritdoc>`) nelle righe `///` contigue subito prima (gli attributi `[...]` in mezzo si saltano). Esclusi gli `override` e i membri con `[Test`, `[Setup`, `[TearDown`, `[Ignore`. **Non vale per i sorgenti di test** (tutto cio' che sta sotto `Tests\`, deciso il 2026-12-24, issue #264) |
| S14 | media | `= nil` e `<> nil` al posto di `Assigned()` (non `:= nil`, non i valori predefiniti e le costanti tipizzate `Nome: Tipo = nil`) |
| S15 | bassa | TAB nei sorgenti |
| S16 | alta | `asm` e `{$L file}` / `{$LINK file}` nel codice (non `{$L+}`) |
| S17 | bassa, **informativa** | righe oltre 120 colonne. **Non fa fallire il controllo**: si stampa con ` (info)` e fa fallire solo se la regola e' chiesta con `-Regole S17` |
| S18 | media | `raise E...Create('letterale')` e `CreateFmt('letterale', ...)` con stringa letterale invece di una costante `S...`. Esclusi `EArgumentNilException`, `EAbort` e `EArgument*Exception.Create('ANome')` (il testo e' il nome di un parametro) |

Esenzioni di S08: `Self`, `Result`, `Sender: TObject` (gestori di eventi della VCL), le routine `external` e i tipi procedurali / metodi anonimi (i loro parametri non si controllano). Le property non si controllano (S08 e S10 compresi gli indici).

## Eccezioni esplicite

Un commento `// stile-ok: S12 motivo` (anche `S12, S14 motivo`) **sulla riga della violazione o sulla riga prima** la annulla per quelle regole. Il motivo e' obbligatorio per chi legge, non per lo strumento: senza motivo il commento non passa la revisione. Non esiste un'eccezione per file o per regola intera: per quello si usa `docs\StileEsclusi.txt` (terze parti) o si toglie la regola con `-Escludi`.

## Registri

- `docs\StileEsclusi.txt`: una voce per riga (`#` per i commenti). `percorso\relativo` e' un prefisso (cartella o file) rispetto alla radice; `**\nome` vale per ogni cartella o file con quel nome. Le cartelle escluse non si scandiscono nemmeno.
- `docs\StileEnormi.txt`: unit storiche trattate come enormi anche se sotto la soglia (per ora vuoto: le 31 sopra 3000 righe si riconoscono da sole).

## Come si legge `docs\STILE_STATO.md`

Si rigenera con `-Completo` (non si modifica a mano; il CSV `logs\stile.csv`, ignorato da git, ha un conteggio per regola e per unit, separatore `;`).

- **Riepilogo**: unit scansionate, conformi (zero violazioni escluse le informative), violazioni, enormi, escluse, non analizzate (errore dello strumento: va guardato, non e' stile).
- **Violazioni per regola**: totali, unit coinvolte e, per S08/S09/S10, quante in routine procedurali.
- **Per cartella** (primo e secondo livello): dove sta il debito; e' la base per i lotti di pulizia (meccanico -> rinomine -> strutturale).
- **Le 50 unit con piu' violazioni**, **unit enormi**, **esclusioni** e il **registro delle unit conformi**: il codice toccato di queste unit deve restare a norma.

## Correzioni meccaniche (`Tools\Verifica\Correggi-Stile.ps1`, issue #261)

Porta a norma S02 (intestazione di licenza), S04 (direttive a colonna 0), S12 (`begin` su riga propria) e S15 (TAB); S11 (`except end`) lo segnala soltanto, perche' cosa fare dell'errore lo decide l'autore. Cambia solo spazi, fine riga e il commento in testa: BOM, terminatori di riga e byte restano; dopo ogni file prova che il testo senza spazi e' uguale a prima (a parte l'intestazione) e, se non lo e', non scrive. I casi che non sa riscrivere in modo sicuro li lascia e li elenca.

```
Tools\Verifica\Correggi-Stile.ps1 -Cartella Tests -Prova                  # a secco: conteggi e casi lasciati
Tools\Verifica\Correggi-Stile.ps1 -Cartella Tests\Source -Regole S12,S04   # scrive i file
Tools\Verifica\Correggi-Stile.ps1 -Autotest                               # casi di Tests\Data\CorreggiStile (Prima/Atteso)
```

Dopo l'uso: `Controlla-Stile.ps1 -Completo -Regole S02,S04,S11,S12,S15` e build con i test. Esclude `Data`, `bin`, `dcu` e `docs\StileEsclusi.txt`. Un caso nuovo si aggiunge in `Tests\Data\CorreggiStile\<nome>` con `Prima.pas.txt` e `Atteso.pas.txt` (estensione `.txt` perche' non siano scandite come sorgenti), `Regole.txt` e `Note.txt` facoltativi.

## Limiti noti

- **Il parsing e' leggero** (lessico, blocchi, intestazioni, corpi): non e' un compilatore. Le `{$IFDEF}` con ramo `{$ELSE}` si analizzano due volte (ramo `IF` e ramo `ELSE`) e le violazioni si fondono; intestazioni alternative in `{$IFDEF}` **senza** `{$ELSE}` (come in `IdTech1\ScriptEngine\dd_compiler.pas`) si leggono tutte insieme e possono dare segnalazioni di troppo o di meno nei parametri di quella routine.
- Routine il cui corpo arriva da un `{$I file.inc}` (`r_segs2.pas`): l'intervallo per il diff va dalla loro intestazione alla riga prima della routine seguente; le violazioni dentro il file incluso non si vedono (il `.inc` non si scandisce).
- S13 non sa se un metodo sovrascrive o implementa un'interfaccia (solo `override` e gli attributi di test sono esenti): i metodi che implementano un'interfaccia vanno documentati o marcati con `stile-ok: S13`.
- S10 riconosce i record solo se sono dichiarati nella stessa unit o nell'elenco sopra.
- S14 non distingue un confronto con `nil` in un'espressione costante da una dichiarazione oltre ai casi `Nome: Tipo = nil`.
- Il motore legge i file con la codifica rilevata da .NET (BOM, altrimenti UTF-8): i byte ANSI fuori da commenti e stringhe non cambiano i numeri di riga.

## Prove (`Tests\Data\Stile`)

Ogni cartella e' un caso: `Radice\` (i `.pas` finti, con eventuali `docs\StileEsclusi.txt` e `StileEnormi.txt` propri), `Atteso.psd1` (`Uscita`, `Regole`, `Escludi`, `Soglia`, `Contiene`, `NonContiene`, `Conta` per regola) e, per i casi sul diff, `Prima\` (lo stato precedente: le righe toccate si ricavano con `git diff --no-index -U0`, senza repository). `-Prova` li esegue tutti nello stesso processo; `-Prova -Caso <nome>` uno solo. Ogni regola ha almeno un caso che la fa scattare e uno che non la fa scattare, piu' i casi su maschera di commenti e stringhe, eccezioni `stile-ok`, selezione delle regole, esclusi, enormi e diff.

Per **aggiungere una regola**: implementarla nel motore (`Stile.Analyzer`, dentro `Controlla-Stile.ps1`), una riga in `$script:TabellaRegole`, almeno due casi in `Tests\Data\Stile`, una riga in questa tabella, poi `-Prova` e `-Completo` per aggiornare `docs\STILE_STATO.md`.
