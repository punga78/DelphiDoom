# Tools\Verifica

Programmi, harness e patch temporanei con cui sono state verificate le singole issue (una cartella per issue).
Non fanno parte della build.

## Patch storiche

I file `*.patch` (per esempio `harness151\hook151.patch`, `harness\hook-*-save.patch`)
modificano `Doom32.dpr`, `Heretic32.dpr`, `Hexen32.dpr`, `Strife32.dpr`, `GLDoom32.dpr` e `IdTech1\Base\...` **nelle posizioni
che avevano prima della riorganizzazione della radice** (issue #170: i progetti `.dpr`/`.dproj` stanno ora in `IdTech1\Doom\`,
`IdTech1\Heretic\`, `IdTech1\Hexen\`, `IdTech1\Strife\`, ...). Sono quindi storiche: valgono solo per i commit fino a `bf1c87fb`
(l'ultimo prima della riorganizzazione) e non vanno riscritte. Per riusarle su un albero attuale si applicano su un
checkout di `bf1c87fb`, oppure si rifa l'aggancio a mano nel `.dpr` nuovo (clausole `uses` con percorsi `..\IdTech1\Base\...`).

Per lo stesso motivo gli script che generano le patch (`harness\Genera-Patch*.ps1`, `harness\Prepara-Patch.ps1`,
`harness151\apply-hook.pl`) lavorano sul vecchio layout; gli script che compilano (`Compila-*.ps1`) chiamano
`Tools\build.bat` e funzionano con il layout nuovo una volta applicata una patch compatibile.

## Documenti

I documenti `RUN*.md` citati nei commenti dei programmi sono in `docs\`.

## Banchi tolti

Il 2026-12-15 (issue #271) sono stati tolti 149, 152, 153, 154 (parita' delle luci, delle porte, dei pavimenti e delle piattaforme), con le patch harness\hook-*-all.patch e -plane.patch, harness_exit, Genera-Patch.ps1, Compila-Harness.ps1, le varianti H e P di Prepara-Patch.ps1 e i documenti docs\RUN-149/152/153/154.md: erano confronti con il codice vecchio di passi chiusi e il loro oracolo vive nelle suite DUnitX (Tests\Source, per esempio OldDoors). Restano nella storia di git.
