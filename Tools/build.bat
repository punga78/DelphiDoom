@echo off
rem ---------------------------------------------------------------------------
rem  Compila i progetti DelphiDoom con Delphi 11 (XE11) senza IDE.
rem
rem  Uso:   Tools\build.bat [progetto|all|giochi|strumenti|strati|stile] [Release|Debug] [Win32|Win64|both] [clean]
rem         (si puo' chiamare da qualsiasi cartella: la radice del repository si
rem          ricava dal percorso di questo file; i log vanno in <radice>\logs)
rem
rem  Il progetto si indica per nome (Doom32, ddc_hexen, DDWad, DelphiDoom.Tests.Wad...)
rem  oppure per percorso senza estensione (IdTech1\Doom\Doom32, Framework\Formati\Wad\DDWad, Tests\DelphiDoom.Tests.Wad).
rem  Le liste GIOCHI, STRUMENTI, LIBRERIE e TESTS sono la tabella nome -> percorso.
rem
rem    build.bat                    Doom32, Release
rem    build.bat all                tutti i progetti
rem    build.bat giochi             i 8 eseguibili di gioco (software + OpenGL)
rem    build.bat strumenti          Launcher, DD_IDE, DD_Tools, ddc e le 4 DLL ddc_*
rem    build.bat quake3             il server dedicato di Quake III (Quake3Server: console, serve i dati di OpenArena, non e' in GIOCHI, e' in all)
rem    build.bat doom3              il programma Doom3 senza renderer (console, serve i dati di Doom 3, non e' in GIOCHI, e' in all)
rem    build.bat librerie           le DLL delle librerie (DDZlib, DDJpeg, DDMp3, DDXmi, DDSndfile, DDMikmod, DDGlbsp, DDPng, DDScript, DDWad -> bin\<Piattaforma>\<Configurazione>\Libs)
rem    build.bat strati             controllo degli strati delle librerie (#219): prova dello script e controllo del repository; non compila
rem    build.bat stile              controllo dello stile (#260): prova dello script e controllo del codice nell'indice di git (docs\STILE.md); non compila
rem    build.bat tests              librerie + un progetto di test DUnitX per libreria (bin\<Piattaforma>\<Configurazione>\Tests); li esegue
rem    build.bat Heretic32 Debug    un solo progetto, configurazione Debug
rem    build.bat all Release clean  cancella prima i dcu di quella piattaforma e configurazione (dcu\<Piattaforma>\<Configurazione>)
rem    build.bat all Release Win64  tutti i progetti a 64 bit (dcc64); i progetti che non
rem                                 compilano ancora a 64 bit (#41, #42, #43) sono elencati a parte
rem    build.bat tests Release Win64  librerie e test a 64 bit, li esegue (DLL e exe della stessa bitness)
rem    build.bat all Release both   Win32 e poi Win64, riepilogo per piattaforma
rem  La piattaforma e il clean si possono dare in qualsiasi ordine dopo la configurazione;
rem  predefinita Win32 (comportamento di sempre).
rem
rem  Cartelle (tutte dentro il progetto; ogni combinazione piattaforma x configurazione ha le sue, issue #230):
rem    bin\<Piattaforma>\<Configurazione>\Doom|Heretic|Hexen|Strife   eseguibili dei giochi (es. bin\Win32\Release\Doom\Doom32.exe)
rem    bin\<Piattaforma>\<Configurazione>\Tools                       DD_IDE, ddc, ddc_*.dll
rem    bin\<Piattaforma>\<Configurazione>\Libs                        DDZlib.dll (Win32) e DDZlib64.dll (Win64), ...
rem    bin\<Piattaforma>\<Configurazione>\Tests                       i progetti di test
rem    bin\<Piattaforma>\<Configurazione>                             Launcher
rem    dcu\<Piattaforma>\<Configurazione>\<progetto>                  file .dcu
rem    logs\<progetto>.log (Win32), logs\Win64\<progetto>.log         log completo di ogni build
rem  I DATI dei giochi (WAD, *.swd, .ini, DATA, salvataggi, log di gioco) restano in bin\<Gioco> (non si copiano):
rem  il gioco avviato da bin\<Piattaforma>\<Configurazione>\<Gioco> li cerca li' da solo (o con -data <cartella>).
rem  Codice di uscita: errori di Win32 -> 1; i progetti che non compilano a 64 bit non lo alzano.
rem
rem  Variabili opzionali:
rem    BDS_DIR  cartella di installazione di Delphi, es.
rem             C:\Program Files (x86)\Embarcadero\Studio\22.0
rem    DD_MSBUILD_ARGS     argomenti in piu' per msbuild (le uscite di una variante, issue #276); le da'
rem                        Tools\Compila-Interbloccato.ps1 -Define/-Etichetta, non si impostano a mano
rem    DD_BUILD_ETICHETTA  i log vanno in logs\<etichetta> (logs\Win64\<etichetta>) invece che in logs
rem ---------------------------------------------------------------------------
setlocal EnableDelayedExpansion

set "WHAT=%~1"
if "%WHAT%"=="" set "WHAT=Doom32"
set "CONFIG=%~2"
if "%CONFIG%"=="" set "CONFIG=Release"
set "CLEAN="
set "PLATS=Win32"
for %%A in (%3 %4) do (
  if /i "%%~A"=="clean" set "CLEAN=clean"
  if /i "%%~A"=="Win32" set "PLATS=Win32"
  if /i "%%~A"=="Win64" set "PLATS=Win64"
  if /i "%%~A"=="both"  set "PLATS=Win32 Win64"
)

rem --- Gruppo strati (issue #219): non compila nulla, controlla gli strati delle librerie ---
rem  Prima prova lo script sui casi di Tests\Data\Strati, poi lo esegue sul repository
rem  (manifesto docs\Strati.psd1, spiegato in docs\STRATI.md). Uscita 0 solo se entrambi passano.
if /i "%WHAT%"=="strati" (
  set "STRATI_USCITA=0"
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Verifica\219\Prova-Controlla-Strati.ps1"
  if errorlevel 1 set "STRATI_USCITA=1"
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Verifica\219\Controlla-Strati.ps1" -Riepilogo
  if errorlevel 1 set "STRATI_USCITA=1"
  exit /b !STRATI_USCITA!
)

rem --- Gruppo stile (issue #260): non compila nulla, controlla lo stile del codice toccato ---
rem  Prima prova lo script sui casi di Tests\Data\Stile, poi controlla le unit e le routine
rem  dell'indice di git (regole e modi in docs\STILE.md). Uscita 0 solo se entrambi passano.
if /i "%WHAT%"=="stile" (
  set "STILE_USCITA=0"
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Verifica\Controlla-Stile.ps1" -Prova
  if errorlevel 1 set "STILE_USCITA=1"
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Verifica\Controlla-Stile.ps1" -Indice
  if errorlevel 1 set "STILE_USCITA=1"
  exit /b !STILE_USCITA!
)

set "GIOCHI=IdTech1\Doom\Doom32 IdTech1\Radix\Radix32 IdTech1\Speed\SpeedHaste32 IdTech1\Speed\GLSpeedHaste32 IdTech1\Doom\GLDoom32 IdTech1\Heretic\Heretic32 IdTech1\Heretic\GLHeretic32 IdTech1\Hexen\Hexen32 IdTech1\Hexen\GLHexen32 IdTech1\Strife\Strife32 IdTech1\Strife\GLStrife32"
set "STRUMENTI=Strumenti\Launcher\Launcher Strumenti\DD_IDE\DD_IDE Strumenti\DD_Tools\DD_Tools Framework\Scripting\Ddc\ddc IdTech1\Doom\ddc_doom IdTech1\Heretic\ddc_heretic IdTech1\Hexen\ddc_hexen IdTech1\Strife\ddc_strife Games\Keen\Keen32 Games\Greed\Greed32 Games\War\Warcraft32 IdTech1\Speed\Speed32 Games\OpenXcom\Xcom32 IdTech1\Parity\ParityTool IdTech1\TableExport\GeneraInfoData Strumenti\Mcp\DDMcp"
set "LIBRERIE=Framework\Formati\Zlib\DDZlib Framework\Formati\Jpeg\DDJpeg Framework\Audio\Formati\Mp3\DDMp3 Framework\Audio\Midi\Xmi\DDXmi Framework\Audio\Formati\Sndfile\DDSndfile Framework\Audio\Formati\Mikmod\DDMikmod IdTech1\Glbsp\DDGlbsp Framework\Formati\Png\DDPng Framework\Scripting\Script\DDScript Framework\Formati\Wad\DDWad"
set "TESTS=Tests\DelphiDoom.Tests Tests\DelphiDoom.Tests.Anm Tests\DelphiDoom.Tests.Jpeg Tests\DelphiDoom.Tests.Mp3 Tests\DelphiDoom.Tests.Xmi Tests\DelphiDoom.Tests.Sndfile Tests\DelphiDoom.Tests.Mikmod Tests\DelphiDoom.Tests.Glbsp Tests\DelphiDoom.Tests.M2m Tests\DelphiDoom.Tests.Ogg Tests\DelphiDoom.Tests.Png Tests\DelphiDoom.Tests.Script Tests\DelphiDoom.Tests.Wad Tests\DelphiDoom.Tests.IdTech Tests\DelphiDoom.Tests.CommandLine Tests\DelphiDoom.Tests.Configuration Tests\DelphiDoom.Tests.Logging Tests\DelphiDoom.Tests.Base Tests\DelphiDoom.Tests.Clock Tests\DelphiDoom.Tests.GameHost Tests\DelphiDoom.Tests.Input Tests\DelphiDoom.Tests.Video Tests\DelphiDoom.Tests.Audio Tests\DelphiDoom.Tests.Common Tests\DelphiDoom.Tests.Acs Tests\DelphiDoom.Tests.Udmf Tests\DelphiDoom.Tests.Specials Tests\DelphiDoom.Tests.Scanner Tests\DelphiDoom.Tests.Net Tests\DelphiDoom.Tests.MapInfo Tests\DelphiDoom.Tests.DynLights Tests\DelphiDoom.Tests.Dehacked Tests\DelphiDoom.Tests.Dehacked.Strife Tests\DelphiDoom.Tests.ActorDef Tests\DelphiDoom.Tests.MusInfo Tests\DelphiDoom.Tests.TextureDefs Tests\DelphiDoom.Tests.Definitions Tests\DelphiDoom.Tests.Palette Tests\DelphiDoom.Tests.MathCore Tests\DelphiDoom.Tests.Console Tests\DelphiDoom.Tests.Imaging Tests\DelphiDoom.Tests.GlMath Tests\DelphiDoom.Tests.Models Tests\DelphiDoom.Tests.Texture Tests\DelphiDoom.Tests.Collision Tests\DelphiDoom.Tests.IdLib.Hashing Tests\DelphiDoom.Tests.IdLib.Containers Tests\DelphiDoom.Tests.IdLib.Text Tests\DelphiDoom.Tests.IdLib.Math Tests\DelphiDoom.Tests.Ide Tests\DelphiDoom.Tests.Obituary Tests\DelphiDoom.Tests.Iwad Tests\DelphiDoom.Tests.Zone Tests\DelphiDoom.Tests.Platform Tests\DelphiDoom.Tests.Endoom Tests\DelphiDoom.Tests.Voxel Tests\DelphiDoom.Tests.Automap Tests\DelphiDoom.Tests.Actions Tests\DelphiDoom.Tests.Screenshot Tests\DelphiDoom.Tests.Nodes Tests\DelphiDoom.Tests.Blockmap Tests\DelphiDoom.Tests.Serializer Tests\DelphiDoom.Tests.TableExport Tests\DelphiDoom.Tests.Threading Tests\DelphiDoom.Tests.Thinkers Tests\DelphiDoom.Tests.Midi Tests\DelphiDoom.Tests.AsmParity Tests\DelphiDoom.Tests.Renderer Tests\DelphiDoom.Tests.Keen Tests\DelphiDoom.Tests.ToolsCore Tests\DelphiDoom.Tests.EndoomEditor Tests\DelphiDoom.Tests.GameData Tests\DelphiDoom.Tests.Speed Tests\DelphiDoom.Tests.Racing Tests\DelphiDoom.Tests.Radix Tests\DelphiDoom.Tests.Launcher Tests\DelphiDoom.Tests.ScriptHost Tests\DelphiDoom.Tests.Greed Tests\DelphiDoom.Tests.OpenGl Tests\DelphiDoom.Tests.RendererMenu Tests\DelphiDoom.Tests.OpenGl.Doom Tests\DelphiDoom.Tests.OpenGl.Heretic Tests\DelphiDoom.Tests.OpenGl.Hexen Tests\DelphiDoom.Tests.OpenGl.Strife Tests\DelphiDoom.Tests.Xcom Tests\DelphiDoom.Tests.Yaml Tests\DelphiDoom.Tests.XcomSurface Tests\DelphiDoom.Tests.XcomMod Tests\DelphiDoom.Tests.XcomSave Tests\DelphiDoom.Tests.Opl Tests\DelphiDoom.Tests.XcomEngine Tests\DelphiDoom.Tests.Font Tests\DelphiDoom.Tests.FontEditor Tests\DelphiDoom.Tests.VoxelEditor Tests\DelphiDoom.Tests.XcomBattle Tests\DelphiDoom.Tests.XcomGeoscape Tests\DelphiDoom.Tests.XcomStrategy Tests\DelphiDoom.Tests.XcomDebriefing Tests\DelphiDoom.Tests.XcomBattleStates Tests\DelphiDoom.Tests.XcomTour Tests\DelphiDoom.Tests.XcomUfopaedia Tests\DelphiDoom.Tests.Parity Tests\DelphiDoom.Tests.Hud Tests\DelphiDoom.Tests.InfoTables Tests\DelphiDoom.Tests.EngineSystem Tests\DelphiDoom.Tests.War Tests\DelphiDoom.Tests.Win64 Tests\DelphiDoom.Tests.Cinematic Tests\DelphiDoom.Tests.MapFile Tests\DelphiDoom.Tests.Compression Tests\DelphiDoom.Tests.Decl Tests\DelphiDoom.Tests.BotAi Tests\DelphiDoom.Tests.Gui Tests\DelphiDoom.Tests.Flic Tests\DelphiDoom.Tests.Bytes Tests\DelphiDoom.Tests.AudioMix Tests\DelphiDoom.Tests.Aas Tests\DelphiDoom.Tests.Geometry Tests\DelphiDoom.Tests.Qvm Tests\DelphiDoom.Tests.Q3Host Tests\DelphiDoom.Tests.Q3Render Tests\DelphiDoom.Tests.Quake3 Tests\DelphiDoom.Tests.DoomScript Tests\DelphiDoom.Tests.Pmove Tests\DelphiDoom.Tests.Demo Tests\DelphiDoom.Tests.D3Host Tests\DelphiDoom.Tests.D3Game Tests\DelphiDoom.Tests.D3Render Tests\DelphiDoom.Tests.D3Backend Tests\DelphiDoom.Tests.D3BackendScene Tests\DelphiDoom.Tests.Rules Tests\DelphiDoom.Tests.Rules.Heretic Tests\DelphiDoom.Tests.Rules.Hexen Tests\DelphiDoom.Tests.Rules.Strife Tests\DelphiDoom.Tests.Ddc Tests\DelphiDoom.Tests.Mcp"
set "QUAKE3=IdTech4\Quake3\Quake3Server"
set "DOOM3=IdTech4\Doom3\Doom3"
set "LISTA="
if /i "%WHAT%"=="all"        set "LISTA=%LIBRERIE% %GIOCHI% %STRUMENTI% %QUAKE3% %DOOM3%"
if /i "%WHAT%"=="librerie"   set "LISTA=%LIBRERIE%"
if /i "%WHAT%"=="tests"      set "LISTA=%LIBRERIE% %TESTS%"
if /i "%WHAT%"=="giochi"     set "LISTA=%GIOCHI%"
if /i "%WHAT%"=="strumenti"  set "LISTA=%STRUMENTI%"
if /i "%WHAT%"=="quake3"     set "LISTA=%QUAKE3%"
if /i "%WHAT%"=="doom3"      set "LISTA=%DOOM3%"
if not defined LISTA (
  rem un solo progetto: se e' indicato per nome si cerca nella tabella
  set "LISTA=%WHAT%"
  for %%P in (%LIBRERIE% %GIOCHI% %STRUMENTI% %QUAKE3% %DOOM3% %TESTS%) do (
    if /i "%%~nxP"=="%WHAT%" set "LISTA=%%P"
  )
)

rem --- Radice del repository: la cartella sopra Tools\ ----------------------
cd /d "%~dp0.."

rem --- Trova Delphi ---------------------------------------------------------
if not defined BDS_DIR (
  for %%V in (22.0 23.0 21.0 20.0) do (
    if not defined BDS_DIR if exist "%ProgramFiles(x86)%\Embarcadero\Studio\%%V\bin\rsvars.bat" set "BDS_DIR=%ProgramFiles(x86)%\Embarcadero\Studio\%%V"
    if not defined BDS_DIR if exist "%ProgramFiles%\Embarcadero\Studio\%%V\bin\rsvars.bat" set "BDS_DIR=%ProgramFiles%\Embarcadero\Studio\%%V"
  )
)
if not defined BDS_DIR (
  for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Embarcadero\BDS\22.0" /v RootDir 2^>nul ^| find "RootDir"') do set "BDS_DIR=%%B"
)
if not defined BDS_DIR (
  echo ERRORE: Delphi non trovato.
  echo Imposta BDS_DIR, ad esempio:
  echo    set BDS_DIR=C:\Program Files ^(x86^)\Embarcadero\Studio\22.0
  exit /b 2
)
if "%BDS_DIR:~-1%"=="\" set "BDS_DIR=%BDS_DIR:~0,-1%"
if not exist "%BDS_DIR%\bin\rsvars.bat" (
  echo ERRORE: "%BDS_DIR%\bin\rsvars.bat" non esiste.
  exit /b 2
)

call "%BDS_DIR%\bin\rsvars.bat"
echo Delphi: %BDS_DIR%
echo Configurazione: %CONFIG%, %PLATS%
echo Progetti: %LISTA%
echo.

if not exist logs mkdir logs
rem Forza l'aggiornamento di dimensioni/date dei file (cartelle condivise con una VM
rem possono restituire dimensioni vecchie e far vedere i sorgenti troncati)
echo Aggiornamento elenco file...
dir /s /a-d *.pas *.inc *.dpr *.dproj *.dfm *.res >nul 2>&1
if /i "%CLEAN%"=="clean" (
  for %%Q in (%PLATS%) do (
    echo Pulizia cartella dcu\%%Q\%CONFIG%...
    if exist "dcu\%%Q\%CONFIG%" rd /s /q "dcu\%%Q\%CONFIG%"
  )
)

set "RCTOT=0"

for %%Q in (%PLATS%) do (
  set "PLAT=%%Q"
  set "OK="
  set "KO="
  set "PBIN=bin\%%Q\%CONFIG%"
  if /i "%%Q"=="Win64" (
    set "PLOG=logs\Win64"
  ) else (
    set "PLOG=logs"
  )
  if defined DD_BUILD_ETICHETTA set "PLOG=!PLOG!\!DD_BUILD_ETICHETTA!"
  if not exist "!PLOG!" mkdir "!PLOG!"
  if exist "!PLOG!\_riepilogo_errori.txt" del "!PLOG!\_riepilogo_errori.txt"
  echo ################ %%Q ################
  echo.

  for %%P in (%LISTA%) do (
    if not exist "%%P.dproj" (
      echo [%%P] ERRORE: %%P.dproj non esiste.
      set "KO=!KO! %%P"
      set "RCTOT=1"
    ) else (
      echo ===== %%~nxP ^(%%Q^) =====
      msbuild "%%P.dproj" /t:Build /p:Config=%CONFIG% /p:Platform=%%Q /nologo /v:n /nr:false !DD_MSBUILD_ARGS! > "!PLOG!\%%~nxP.log" 2>&1
      if errorlevel 1 (
        findstr /R /B /C:"[A-Za-z].*: error [A-Z][0-9]" "!PLOG!\%%~nxP.log" | sort /unique
        echo [%%~nxP] FALLITA ^(%%Q^) - log: !PLOG!\%%~nxP.log
        set "KO=!KO! %%P"
        if /i "%%Q"=="Win32" set "RCTOT=1"
        set "PRIMO="
        for /f "delims=" %%E in ('findstr /R /C:"error [A-Z][0-9]" "!PLOG!\%%~nxP.log"') do if not defined PRIMO (
          set "PRIMO=1"
          >> "!PLOG!\_riepilogo_errori.txt" echo   %%~nxP: %%E
        )
        if not defined PRIMO >> "!PLOG!\_riepilogo_errori.txt" echo   %%~nxP: nessun errore di compilazione nel log, vedi !PLOG!\%%~nxP.log
      ) else (
        findstr /B /C:"    Avvisi" /C:"    Warning(s)" "!PLOG!\%%~nxP.log"
        echo [%%~nxP] OK
        set "OK=!OK! %%P"
      )
      echo.
    )
  )

  if /i "%WHAT%"=="tests" (
    rem I test cercano Tests\Data risalendo dalla cartella dell'exe (bin\<Piattaforma>\<Configurazione>\Tests):
    rem non serve copiare nulla.
    for %%T in (!PBIN!\Tests\DelphiDoom.Tests*.exe) do (
      echo ===== esecuzione %%~nxT ^(%%Q^) =====
      "%%T" --exitbehavior:Continue | findstr /B /C:"Tests " /C:"  DelphiDoom" /C:"  Message"
    )
  )
  set "OK_%%Q=!OK!"
  set "KO_%%Q=!KO!"
)

echo ---------------------------------------------------------------
for %%Q in (%PLATS%) do (
  echo [%%Q]
  if defined OK_%%Q (echo   Riuscite :!OK_%%Q!) else echo   Riuscite : nessuna
  if defined KO_%%Q (
    if /i "%%Q"=="Win64" (echo   Non ancora a 64 bit ^(primo errore di ciascuno; sbloccano #41, #42, #43^):) else echo   Fallite  :!KO_%%Q!
    if /i "%%Q"=="Win64" if exist logs\Win64\_riepilogo_errori.txt type logs\Win64\_riepilogo_errori.txt
  )
)
echo ---------------------------------------------------------------
exit /b %RCTOT%