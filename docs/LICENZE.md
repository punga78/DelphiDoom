# Licenze dei componenti del repository

Documento della issue #175 (decisione 1) e #157. Aggiornato il 2026-11-17 (intestazioni di Doom 3 e OpenXcom uniformate, vedi "Stato delle intestazioni"). I fatti sono letti dai file `LICENSE`/`COPYING`/`README` e dalle intestazioni in `Reference\` (sola lettura) e dalle intestazioni delle unit del repository. **Le conclusioni giuridiche non sono verificate da un avvocato.**

## Decisioni dell'utente (2026-11-17)

Valgono **finche' il repository e' un fork**; se cambia la situazione vanno riviste.

1. Tutto il codice del repository e' **GPL v2 o successive**.
2. **xGreed: GPL v2.** L'intestazione delle unit di `Games\Greed` e' quella standard del repository (GPL v2 o successive) con una nota di provenienza: *port di xGreed (Valavanis) e del motore Raven 3D (c) 1996 Softdisk Publishing; l'utente dichiara di rilasciarlo GPL v2 o successive; il diritto sulle parti derivate dal codice Softdisk non e' verificato.* La nota e' nelle 169 unit/`.dpr` di `Games\Greed`.
3. Le unit derivate da **Doom 3** e da **OpenXcom**: **GPL v3 o successive** (Doom 3 con i suoi termini aggiuntivi, vedi sotto).
4. **Non si distribuiscono**: il SoundFont `GMGeneric.SF2` del remake war1, il font TTF "DooM" di DD_FONT, i dati di Mars3D (e nessun dato commerciale di nessun gioco).

## Tabella per componente

Licenza dichiarata dal repository: quella con cui il codice nostro e' distribuito. "Origine" e' la licenza del codice da cui deriva (fatto letto in `Reference\` o nelle intestazioni).

| Componente (cartella) | Derivato da | Origine: licenza | Licenza dichiarata dal repository | Note e avvertenze |
|---|---|---|---|---|
| Motore Doom, Heretic, Hexen, Strife (`IdTech1\Base`, `Common`, `Doom`, `Heretic`, `Hexen`, `Strife`, `OpenGl`) | DelphiDoom di Jim Valavanis | GPL v2 o successive (intestazioni) | GPL v2 o successive | Le intestazioni storiche dicono "GNU General Public License" (233 unit di `Base`); 63 unit di `Base` e alcune dei giochi non hanno testo di licenza. |
| Librerie del motore (`IdTech1\*` fredde, `Framework\*` generiche: Wad, Console, Palette, Video, ...) | scritte per il repository, a partire da DelphiDoom | - | GPL v2 o successive | Intestazione "Licensed under the GNU General Public License, version 2 or later". |
| `Framework\Zlib`, `Jpeg`, `Mp3`, `Mikmod`, `Sound`, `Xmi`, `Png`, `IdTech1\Glbsp` | DelphiDoom e, dove scritto, libogg, m2m, glBSP 2.24 | GPL v2 o successive (DelphiDoom); `Ogg` "libogg, BSD" e `M2m` "m2m, BSD" (intestazioni); glBSP 2.24 (Andrew Apted) | GPL v2 o successive | I testi BSD vanno conservati con le unit derivate (sono nelle intestazioni). Per `Sound` (libvorbis/libflac in Pascal) l'origine BSD e' riportata nelle unit `Ogg`, non verificata per le altre. |
| `Framework\Audio\Midi\Opl` | `fmopl.c` (MAME 0.37a, fork di OpenXcom) | LGPL 2.1 o successive (intestazioni) | GPL v2 o successive | LGPL e' compatibile con la GPL; l'avviso di copyright resta in `DelphiDoom.Opl.Types`. |
| `Framework\Yaml` | yaml-cpp 0.7.0 (Jesse Beder) | MIT (intestazioni) | GPL v2 o successive | Avviso MIT in `Framework\Yaml\README.md`. |
| `Framework\OpenGlBinding` (`dglOpenGL.pas`) | DGL-OpenGL-Portteam | Mozilla Public License (testata del file) | GPL v2 o successive per il resto; `dglOpenGL.pas` resta MPL | File di terzi non modificato nella licenza. |
| `Framework\PascalScript` | Pascal Script di RemObjects (Carlo Kok), come dice `Framework\PascalScript\README.md` | **non trovata nel repository** (ne' file di licenza ne' testo uniforme nelle unit) | **non dichiarata** | Terza parte modificata: da controllare prima di distribuire. |
| `Strumenti\DD_IDE` | SynEdit e altre terze parti | Mozilla Public License 1.0/1.1 (28 unit) | GPL v2 o successive per le unit nostre; MPL per quelle di terzi | Le unit MPL conservano la propria intestazione. |
| `Strumenti\*` (DD_Tools, EndoomEditor, Font, VoxelEditor, Ide, Launcher, ToolsCore) | ENDEDIT, DD_FONT, DD_VOXEL (GPL v2, `LICENSE`) | GPL v2 (`Reference\ENDEDIT\LICENSE`, `DD_FONT`, `DD_VOXEL`) | GPL v2 o successive | **TTF "DooM" di DD_FONT: freeware senza uso commerciale, non GPL: non portato, non si distribuisce.** |
| `Games\Greed` (`Greed32`) | xGreed di Jim Valavanis, motore Raven 3D (c) 1996 Softdisk Publishing | **nessun file di licenza**; GPL v2+ solo in 10 unit di xGreed su 45 (2020-2022 Valavanis); le 28 unit del gioco hanno solo l'avviso Softdisk | **GPL v2** (decisione dell'utente, intestazioni uniformate) | Il diritto sulle parti derivate dal codice Softdisk **non e' verificato**; BASS (Un4seen, proprietario) non e' usato. I dati (`GREED.BLO`) sono proprietari e fuori dal repository; esiste una demo che si dichiara "FREE DEMO. DISTRIBUTE FREELY." (`Reference\_dati\greed`). |
| `Games\Keen` (`Keen32`) | Commander Keen in Keen Dreams (id Software 1991) | GPL v2 o successive (`Reference\keen\LICENSE`, `README.md`: "GNU GPLv2+") | GPL v2 o successive | I dati `KDREAMS.*` sono proprietari (redistribuibili solo i `static\*.KDR`). |
| `Games\War` (`Warcraft32`), `Games\Racing` | war1 di Alejandro Coto Gutierrez (`Games\War`); Speed Haste (`Racing`) | war1: zlib (`Reference\war1\LICENSE`, 888 byte); Speed: GPL v2 (`Reference\Speed\LICENSE`) | GPL v2 o successive; le unit derivate da war1 dicono "zlib License" e rimandano a `Games\War\LICENSE-war1.txt` | zlib: versione alterata, va dichiarata (e' nell'intestazione); l'unione con GPL e' ammessa. **`GMGeneric.SF2` (3.900.960 byte, `war_audio.c:477`): provenienza non scritta, non redistribuibile con certezza: non distribuirlo.** Dati di Warcraft commerciali e fuori dal repository. |
| `IdTech1\Radix` (`Radix32`), `IdTech1\GameData` | Rad-X (fork di DelphiDoom 2.05, Valavanis) | GPL v2 (`Reference\Rad-X\LICENSE`) | GPL v2 o successive | Dati `RADIX.DAT` proprietari, fuori dal repository. |
| `IdTech1\Speed` (`Speed32`, `SpeedHaste32`) | Speed (fork di DelphiDoom 2.05) | GPL v2 (`Reference\Speed\LICENSE`) | GPL v2 o successive | Dati `SPEEDH.JCL` proprietari, fuori dal repository. |
| Mars3D (nessuna cartella: solo `TGameAliases` e `IdTech1\GameData` comuni) | fork di DelphiDoom 2.06 | **nessun `LICENSE`**; intestazione GPL v2+ in 366 `.pas` su 413 | n/a (non portato) | **I dati di Mars3D (`MARS.MAD`) non si distribuiscono**; il gioco originale e' (C) 1997 Engine Technology: da riconsiderare se si portano le regole di gioco. |
| `IdTech4\Aas`, `BotAi`, `Collision` (parte Q3), `Pmove`, `Qvm`, `Q3Host`, `NetQ3`, `Framework\Cinematic` (RoQ) | Quake III Arena (id Software) | GPL v2 (`Reference\quake3\COPYING.txt`); `unzip.c` (zlib) e `md4.c` (RSA) fuori dalla GPL | GPL v2 o successive | Dati di OpenArena (provati: 72 mappe, 12 `.qvm`): GPL v2 per "program and data" (`readme_088.txt`, citato in `MANIFESTO.md`); `CREDITS` cita asset di terzi da controllare uno a uno. Nessun asset di OpenArena e' nel repository. |
| `Framework\IdLib`, `Geometry`, `Compression`, `Models` (MD5), `Texture`, `Console`, `MathCore` (parti Doom 3), `Scanner`, `IdTech4\Collision` (parte Doom 3), `MapFile`, `Decl`, `DoomScript`, `Gui`, `Audio` (parte Doom 3) | Doom 3 GPL source (id Software 1999-2011) | **GPL v3 + "Additional Terms"** (`Reference\doom3\COPYING.txt` da riga 625; `README.txt` esclude curl, SGI GL, NVIDIA ...) | **GPL v3 o successive**, con i termini aggiuntivi di Doom 3 (intestazioni: "version 3, with the additional terms of the Doom 3 Source Code License") | Un'opera che contiene queste unit non si distribuisce piu' come "solo v2". I termini aggiuntivi impongono di riprodurre gli avvisi di marchio e copyright, di non spacciare per originale una versione alterata e una clausola di manleva (INDEMNIFICATION). **Intestazioni uniformate il 2026-11-17 a "version 3 or (at your option) any later version" + termini aggiuntivi (494 unit modificate, 9 gia' uniformi; le non classificabili sono in `docs\LICENZE_DA_VERIFICARE.md`).** Nessun eseguibile le usa; il file system `.pk4` commerciale non e' nel repository. |
| `Games\Xcom*`, `Games\OpenXcom` (`Xcom32`) | OpenXcom (e il suo yaml-cpp, fmopl, lodepng) | GPL v3 (`Reference\OpenXcom\LICENSE.txt`); `fmopl` LGPL 2.1; `lodepng` zlib; SDL_gfx modificato (LGPL, "with permission from author") | **GPL v3 o successive** | **Intestazioni uniformate il 2026-11-17**: 574 unit di `Games\Xcom*` e `Games\OpenXcom` dicono "GNU General Public License, version 3 or (at your option) any later version"; restano 40 unit che dicono "version 2 or later" e non dichiarano di derivare da OpenXcom (codice scritto per il repository: font, file atomici, log) e 12 con l'intestazione rovinata, elencate in `docs\LICENZE_DA_VERIFICARE.md`. `Xcom32` e' un eseguibile separato e non va confuso con il resto v2+. I dati di UFO/TFTD sono commerciali, fuori dal repository. |
| Dati, WAD, `.BLO`, `.DAT`, `.JCL`, `.MAD`, `DATA.WAR`, `.pk4` | giochi commerciali | proprietari | **non distribuiti** | Restano solo in `Reference\_dati` e in `bin\`, mai nel repository. |

## Cosa non e' risolto

- **xGreed**: la dichiarazione dell'utente (GPL v2) non sostituisce il consenso di chi detiene i diritti sul codice Softdisk/Raven 3D e sulle unit di xGreed senza licenza; stato esatto in `Games\Greed\README.md`.
- **Doom 3 e OpenXcom**: intestazioni uniformate il 2026-11-17 con `Tools\Verifica\157\Uniforma-Intestazioni.ps1` (1068 unit, solo le righe dell'intestazione, prova con `-Verify`); restano da decidere una per una le unit che lo script non sa classificare (unit miste Quake III + Doom 3, codice scritto per il repository che cita Doom 3 o OpenXcom e dice v2, 12 intestazioni rovinate): `docs\LICENZE_DA_VERIFICARE.md`.

## Stato delle intestazioni (2026-11-17)

| Componente | Unit uniformate | Gia' uniformi | Da verificare |
|---|---|---|---|
| Doom 3 (`Framework\{Audio, Compression, Console, Geometry, IdLib, Imaging, MathCore, Models, Scanner, Texture, Wad}`, `IdTech1\Net`, `IdTech4\{Aas, Collision, Decl, DoomScript, Gui, MapFile}`) | 494 | 9 (`IdTech4\D3Host`) + 6 (`IdTech4\D3Game`: Types, Errors, ClassBase, ClassSystem, Entity, Local) | 17 + 2 + 7 + 6 + 3 (e 63 file di `Tests\Source`) |
| OpenXcom (`Games\Xcom*`, `Games\OpenXcom`) | 574 | 0 | 12 rovinate + 4 miste + 36 senza derivazione dichiarata + 1 |
| `Games\Greed` (tornata precedente) | 169 | - | - |
- **`Framework\PascalScript`**: nessun testo di licenza uniforme nelle unit.
- **Dati e asset di terzi** (SoundFont di war1, TTF di DD_FONT, asset di OpenArena): vedi la tabella; il documento di analisi e' `docs\INTEGRAZIONE_REFERENCE.md` ("Decisioni di licenza che spettano all'utente").
