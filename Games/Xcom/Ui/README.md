# Games\Xcom\Ui

> Note per Claude: [CLAUDE.md](CLAUDE.md).

I widget di `Interface\` di **OpenXcom** a classi e senza SDL (issue #176): derivano da `TXcomWidget` / `TXcomInteractiveSurface` di `Games\Xcom\Engine` e disegnano su `TXcomSurface` di `Games\Xcom\Surface`. Licenza: derivato da OpenXcom, GPL v3 o successiva (da decidere per l'opera, `Games\Xcom\Formats\README.md`).

| C++ | Delphi | Stato |
|---|---|---|
| `Text` (misura, a capo per parole o lettere, rientro, allineamenti, colori, `PaletteShift`, scorrimento) | `TXcomText`, `TXcomPaletteShift` | portato, parita' sui pixel col vero OpenXcom |
| `Window` (bordo in 5 sfumature o sottile, sfondo, popup) | `TXcomWindow` | portato, parita' sui pixel |
| `TextButton` (bordo, inversione, gruppo, combo) | `TXcomTextButton`, `TXcomButtonGroup` | portato, parita' sui pixel |
| `Frame`, `NumberText`, `Cursor`, `FpsCounter` | `TXcomFrame`, `TXcomNumberText`, `TXcomCursor`, `TXcomFpsCounter` | portati (il cursore con TXcomGfx.DrawLine, e' nel frame confrontato) |
| `ToggleTextButton` | `TXcomToggleTextButton` | portato (l'interruttore Ironman e' nel frame confrontato) |
| `TextList`, `ComboBox`, `TextEdit`, `Slider`, `ScrollBar`, `ArrowButton`, `Bar`, `ImageButton`, `BattlescapeButton` | | **non portati** |

Differenze: il suono dei pulsanti e dei popup non c'e'; `TextButton.SetGroup` prende un `TXcomButtonGroup` (il `TextButton **` del C++); `SetComboToggle` prende una chiusura (il `ComboBox *`). Test e copertura: `Tests\DelphiDoom.Tests.XcomEngine` (96%).

Aggiornamento (sessione "schermate mancanti", #176): il suono dei pulsanti e dei popup ora c'e' (`IXcomUiSounds`). Vedi `CLAUDE.md`.
