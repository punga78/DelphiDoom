# Framework\Formati\Palette

Palette, colormap e tabelle di traduzione come classi pure.

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 23 (nome a punti `DelphiDoom.Palette.*`).
- Interfacce dichiarate: `IColorMatcher`, `IColormapPreparer`, `IPaletteConverter` (con `TPaletteConverter` in `DelphiDoom.Palette.Converter`, dal 2026-11-15: prima era di `Video`), `IGammaTables`, `ILightTableCalculator`, `IPaletteBufferFixer`, `IPaletteBuilder`, `IPaletteUnpacker`, `IPlayerTranslations`.
- Punto di creazione delle classi: `DelphiDoom.Palette.Factory`.

## Prova

- Progetto di test in `Tests\`: `DelphiDoom.Tests.Palette`. Si compila con `Tools\build.bat` (vedi "Build e prove" nel [CLAUDE.md di radice](../../../CLAUDE.md)).

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../../CLAUDE.md).
