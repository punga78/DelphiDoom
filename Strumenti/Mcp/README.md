# Strumenti\Mcp

Server MCP (Model Context Protocol, issue #47) per lavorare sui WAD con un'intelligenza artificiale: il programma console `DDMcp` parla JSON-RPC 2.0 su stdin/stdout (un messaggio per riga, UTF-8) e offre venti strumenti sopra `Framework\Formati\Wad`, `IdTech1\Glbsp`, `IdTech1\Blockmap`, (fetta 3) le librerie di immagini, palette, suoni, musica e script e (fetta 4) il gioco avviato senza finestra. Modulo `Strumenti` di `docs\Strati.psd1`. Progetto completo, fette e decisioni: [docs/MCP_SERVER.md](../../docs/MCP_SERVER.md).

```
Tools\build.bat Strumenti\Mcp\DDMcp            # bin\<Piattaforma>\<Configurazione>\Tools\DDMcp.exe
Tools\build.bat Tests\DelphiDoom.Tests.Mcp     # test (trasporto finto, WAD in memoria e in una cartella temporanea)
DDMcp --workspace <cartella> [--read-only <cartella>]... [--game <gioco>=<eseguibile>]...
```

Strumenti: `wad_info`, `wad_list_lumps`, `wad_read_lump`, `wad_create`, `wad_put_lump`, `wad_remove_lump`, `wad_rename_lump`, `wad_move_lump`, `level_check`, `level_create` (una mappa da stanze, linee e cose in JSON, con i nodi di glBSP), `level_edit` (cose, settori, linee e vertici per indice), `image_import`/`image_export` (PNG <-> patch, sprite e flat con la palette di un gioco o di un PLAYPAL), `palette_create` (PLAYPAL e COLORMAP da una palette di base), `sound_import`/`sound_export` (WAV e altri formati <-> lump DMX), `music_import` (MIDI, MUS, XMI -> MUS o MIDI), `script_compile` (ACS nel BEHAVIOR di una mappa; DDScript con le `ddc_<gioco>.dll` accanto al server), `defs_edit` (DEHACKED e UMAPINFO controllati dai parser del motore, ACTORDEF e DECORATE nella forma, nel loro lump), `game_run` (il gioco dato con `--game`, senza finestra, col pilota automatico su una mappa per N tic: esito, errori e avvisi del log, stato del giocatore e il fotogramma come immagine). Il server scrive solo dentro `--workspace`; le cartelle `--read-only` (gli IWAD) si leggono e basta; `game_run` avvia solo l'eseguibile di `--game` e il gioco scrive solo nella cartella della corsa dentro `--workspace`. Dettagli in [CLAUDE.md](CLAUDE.md).

Esempio (FreeDoom nel repository principale, sola lettura):

```
DDMcp --workspace C:\lavoro --read-only C:\Progetti\DelphiDoom\bin\Doom --game doom=C:\Progetti\DelphiDoom\bin\Win32\Release\Doom\Doom32.exe
```
