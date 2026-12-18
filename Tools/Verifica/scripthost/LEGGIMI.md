# Verifica di Framework\Scripting\ScriptHost (issue #173)

Rete di sicurezza rimasta dopo la pulizia del 2026-12-18 (decisione dell'utente): erano state tolte le dieci patch
`hook-*.patch` e gli script che le usavano (livello L2, confronto dei salvataggi con lo stato degli script, tempi,
screenshot), perche' non si applicavano piu' al layout attuale (issue #170). Restano nella storia di git.

| Livello | Cosa prova | Come |
|---|---|---|
| L1 | la registrazione: dichiarazioni verbatim di ogni unit di script, funzioni registrate (con parametri), tipi, membri di ogni classe, costanti, variabili | `Dump-L1.ps1 -Game <gioco>` (programma console, **non avvia il gioco**); golden in `Tests\Data\ScriptHost\<Gioco>.registration.golden.txt` |
| Spike | `RegisterDelphiMethod` (strada B del piano) a 32 e 64 bit | `spike\build.cmd` (programma console fuori dal motore) |

## L1: `Dump-L1.ps1`

Dal `ddc_<gioco>.dpr` fa un programma console `VshDump_<Gioco>` (stesse unit e define, `ComposeEngine` +
`DD_InitDoomEngine` come la DLL, poi `ScriptHostDump.pas` scrive il testo), lo compila con `Tools\build.bat`, lo esegue e
confronta con il golden (con `-Update` lo riscrive: solo su codice di cui ci si fida). Il compilatore di Pascal Script
libera le sue tabelle dopo `Compile`, quindi il dump si fa **dentro** `OnUses` (un wrapper chiama `PS_ScriptOnUses` e
scrive cio' che quella chiamata ha aggiunto). Per ogni gioco: `[declarations]` (le stringhe di `ps_import`, per unit),
`[surface all]` (`uses all`) e `[surface PS_FIXED|PS_GAME|PS_OVERLAY]`.

## Cio' che si e' perso e come si rifa

- **L2** (ogni funzione `PS_*` chiamata da uno script nel motore vero): se serve si rifa come test DUnitX su
  `ScriptHost` (suite `Tests\Source\DelphiDoom.Tests.ScriptHost.*`).
- **Salvataggi con lo stato degli script** (`mapvars`, `worldvars`, variabili globali dello script): oggi coperti solo in
  parte da `Tools\Verifica\harness\Prova-Salvataggi.ps1` (nessuno script con variabili globali).
- La prova degli script a runtime e' `Tools\Verifica\221\Prova-Script.ps1`.
