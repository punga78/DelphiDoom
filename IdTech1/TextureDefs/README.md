# IdTech1\TextureDefs

Lettura delle definizioni delle texture (PNAMES, TEXTURE1..3, TEXTURE0) e dei flat (FLATINFO); scrittura di `PNAMES0` e `TEXTURE0` per le texture dei PK3.

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 11 (nome a punti `DelphiDoom.TextureDefs.*`).
- Interfacce dichiarate: `ITextureDefsFlatCatalog`, `ITextureDefsFlatInfoParser`, `ITextureDefsLoader`, `ITextureDefsLumpSource`, `ITextureDefsPatchNamesReader`, `ITextureDefsPk3Reader`, `ITextureDefsPk3Writer`, `ITextureDefsTextureLumpReader`.
- Punto di creazione delle classi: `DelphiDoom.TextureDefs.Factory`.

## Prova

- Progetto di test in `Tests\`: `DelphiDoom.Tests.TextureDefs`. Si compila con `Tools\build.bat` (vedi "Build e prove" nel [CLAUDE.md di radice](../../CLAUDE.md)).

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../CLAUDE.md).
