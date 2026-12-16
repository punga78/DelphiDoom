# Framework\Sistema\Screenshot

Scrittura degli screenshot (TGA, PNG, JPEG).

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 11 (nome a punti `DelphiDoom.Screenshot.*`).
- Interfacce dichiarate: `IScreenshotEncoder`, `IScreenshotFileSink`, `IScreenshotFolders`, `IScreenshotTargets`, `IScreenshotWriter`.
- Punto di creazione delle classi: `DelphiDoom.Screenshot.Factory`.

## Prova

- Progetto di test in `Tests\`: `DelphiDoom.Tests.Screenshot`. Si compila con `Tools\build.bat` (vedi "Build e prove" nel [CLAUDE.md di radice](../../../CLAUDE.md)).

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../../CLAUDE.md).
