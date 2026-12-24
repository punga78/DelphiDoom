# Framework\Scripting\Ddc — note per Claude

Il paragrafo che riguarda questa libreria sta nel CLAUDE.md di `Framework\Scripting\ScriptHost`: [Framework/Scripting/ScriptHost/CLAUDE.md](../ScriptHost/CLAUDE.md).

Test (issue #270): `Tools\build.bat Tests\DelphiDoom.Tests.Ddc`. `TDdcCommandLine` riceve console e compilatore dal costruttore; `ddc_base` riceve il caricatore delle DLL con `TDdcLibraryRoutines.Configure` (predefinito: Windows). `ddc_base` e' compilata anche dai giochi e da DD_IDE: una unit nuova nelle sue `uses` va aggiunta a tutti i `.dpr` che la elencano. Difetto noto, fissato da un test: senza `dll_loadlibrary` le letture liberano la DLL ma conservano l'handle, che la lettura seguente riusa.

La sezione "Progetto" del [CLAUDE.md di radice](../../../CLAUDE.md) descrive la riorganizzazione della cartella degli script (issue #172).
