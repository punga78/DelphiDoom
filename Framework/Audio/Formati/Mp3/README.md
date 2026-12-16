# Framework\Audio\Formati\Mp3

Decoder MP3 (MPEG-1/2 layer III).

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 10 (nome a punti `DelphiDoom.Mp3.*`).
- Interfacce dichiarate: `IMp3`, `IMp3Decoder`.
- Punto di creazione delle classi: `DelphiDoom.Mp3.Provider`.
- Progetti nella cartella: `DDMp3`.

## Prova

- Progetto di test in `Tests\`: `DelphiDoom.Tests.Mp3`. Si compila con `Tools\build.bat` (vedi "Build e prove" nel [CLAUDE.md di radice](../../../../CLAUDE.md)).

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../../../CLAUDE.md).

(issue #224) La libreria non ha piu' la cartella `Shim` e non usa `Base` ne' `Common`: vedi `CLAUDE.md`.
