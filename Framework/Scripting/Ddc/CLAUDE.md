# Framework\Scripting\Ddc — note per Claude

Il paragrafo che riguarda questa libreria sta nel CLAUDE.md di `Framework\Scripting\ScriptHost`: [Framework/Scripting/ScriptHost/CLAUDE.md](../ScriptHost/CLAUDE.md).

Test (issue #270): `Tools\build.bat Tests\DelphiDoom.Tests.Ddc`. `TDdcCommandLine` riceve console e compilatore dal costruttore; `ddc_base` riceve il caricatore delle DLL con `TDdcLibraryRoutines.Configure` (predefinito: Windows). `ddc_base` e' compilata anche dai giochi e da DD_IDE: una unit nuova nelle sue `uses` va aggiunta a tutti i `.dpr` che la elencano. Senza `dll_loadlibrary` ogni lettura carica la DLL, la libera e ne azzera l'handle (prima restava e la lettura seguente lo riusava senza ricaricare: in DD_IDE disassemblato ed elenchi vuoti).

La sezione "Progetto" del [CLAUDE.md di radice](../../../CLAUDE.md) descrive la riorganizzazione della cartella degli script (issue #172).
