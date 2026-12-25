# Framework\Formati\Anm

Decoder dei file `.ANM` di Deluxe Paint Animation (256 colori, 320x200), i filmati `PASS*.ANM` e `CHAP*.ANM` di Mars3D. Strato Formati (`L1`), nessuna dipendenza da altre librerie.

- `DelphiDoom.Anm.Types`: intestazione e descrittore delle pagine su disco, `EAnmFormatException`.
- `DelphiDoom.Anm.Decoder`: `TAnmDecoder` (dai byte del file: `ApplyFrame`, `Screen`, `Color`, `FrameCount`).

Prova: `Tools\build.bat Tests\DelphiDoom.Tests.Anm`. Dettagli in [CLAUDE.md](CLAUDE.md).
