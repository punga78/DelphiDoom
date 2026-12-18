# Framework\Sistema\OpenGlBinding\Recorder

Registratore delle chiamate OpenGL, criterio di parità per le fette del renderer OpenGL.

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 12 (nome a punti `DelphiDoom.OpenGl.Recorder.*`), piu' `DelphiDoom.OpenGl.Recorder.inc` (regola S03).
- Funzioni registrate: 101 (quelle del renderer OpenGL storico e, in coda, quelle del backend ARB2 di Doom 3, issue #255).
- Interfacce dichiarate: `IGlCallRecorder`, `IGlHookTable`.

## Prova

- Nessuna cartella `Tests\DelphiDoom.Tests.Recorder*` dedicata: vedi [CLAUDE.md](CLAUDE.md) per come è provata.

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../../../CLAUDE.md).
