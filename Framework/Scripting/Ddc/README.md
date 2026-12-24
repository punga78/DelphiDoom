# Framework\Scripting\Ddc

> Note per Claude e paragrafi di dettaglio (issue #178): [CLAUDE.md](CLAUDE.md).

Il **compilatore degli script da riga di comando e in DLL** (issue #172, spostato qui da `SCRIPT\`).

| File | Ruolo |
|---|---|
| `ddc.dpr`, `ddc.dproj`, `ddc_icon.res` | il programma `ddc.exe` (console; uscita in `bin\Win32\Release\Tools`) |
| `cmdline_compiler.pas` | composition root di `ddc.exe`: passa argomenti, console e compilatore a `TDdcCommandLine` |
| `DelphiDoom.Ddc.CommandLine.pas` | lettura dei parametri, compilazione del file indicato e scrittura del `.ddout` |
| `DelphiDoom.Ddc.Console.*`, `DelphiDoom.Ddc.ScriptCompiler.*`, `DelphiDoom.Ddc.LibraryApi.*` | interfacce e adattatori (schermo e tastiera, compilatore, caricamento delle DLL) |
| `ddc_base.pas` | trasporto verso la DLL `ddc_<gioco>.dll`: le usa anche DD_IDE (`Strumenti\DD_IDE\DelphiDoom.Ide.Win.DdcLibrary`) |
| *(`dd_compiler.pas`)* | spostato in `IdTech1\ScriptEngine` (issue #221): e' l'implementazione delle DLL `ddc_<gioco>` e usa `deh_*`, `info*` e `sc_*` dei giochi |

I progetti `ddc_doom`, `ddc_heretic`, `ddc_hexen` e `ddc_strife` (le DLL, una per gioco) restano nelle cartelle dei giochi e usano `..\Framework\Scripting\Ddc\ddc_base.pas` e `..\IdTech1\ScriptEngine\dd_compiler.pas`: sono loro il composition root dei compilatori per gioco. Questa cartella non usa piu' `Base`, i giochi ne' `Common`.

Compilare: `Tools\build.bat ddc` (e `ddc_doom`, ...); i parametri sono in `DelphiDoom.Ddc.CommandLine.pas`. Test: `Tools\build.bat Tests\DelphiDoom.Tests.Ddc`.
