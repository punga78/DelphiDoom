# Strumenti\Mcp

Server MCP (Model Context Protocol, issue #47) per lavorare sui WAD con un'intelligenza artificiale: il programma console `DDMcp` parla JSON-RPC 2.0 su stdin/stdout (un messaggio per riga, UTF-8) e offre sei strumenti sopra `Framework\Formati\Wad`. Modulo `Strumenti` di `docs\Strati.psd1`. Progetto completo, fette e decisioni: [docs/MCP_SERVER.md](../../docs/MCP_SERVER.md).

```
Tools\build.bat Strumenti\Mcp\DDMcp            # bin\<Piattaforma>\<Configurazione>\Tools\DDMcp.exe
Tools\build.bat Tests\DelphiDoom.Tests.Mcp     # test (trasporto finto, WAD in memoria e in una cartella temporanea)
DDMcp --workspace <cartella> [--read-only <cartella>]...
```

Strumenti: `wad_info`, `wad_list_lumps`, `wad_read_lump`, `wad_create`, `wad_put_lump`, `level_check`. Il server scrive solo dentro `--workspace`; le cartelle `--read-only` (gli IWAD) si leggono e basta. Dettagli in [CLAUDE.md](CLAUDE.md).
