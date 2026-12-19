# IdTech4\D3Backend — note per Claude

Backend ARB2 di Doom 3 (issue #255, fase 8; progetto e fette in `docs\DOOM3_BACKEND_ARB2.md`). Strato: modulo
`IdTech4` (`docs\Strati.psd1`); usa `Framework\Sistema\OpenGlBinding` e il suo `Recorder` (L3), `Framework\Base\Logging`
(L0) e `IdTech4\Decl` (i `GLS_*` e `TMaterialCullType`). **Non e' collegato a nulla**: nessun eseguibile lo usa ancora
(il collegamento e' la fetta 9).

## Fetta 1 (2026-12-19): dispositivo GL e macchina a stati

- **Cosa c'e'**: `ID3GlDevice` (23 funzioni: quelle di `RB_SetDefaultGLState`, `GL_SelectTexture`, `GL_Cull`,
  `GL_TexEnv`, `GL_State`, `RB_SetGL2D`), `TD3GlDevice` su `dglOpenGL`, `TD3RecordingGlDevice` sul registratore,
  `ID3BackendSettings`/`TD3BackendSettings`, `ID3GlState`/`TD3GlState`. Le funzioni delle fette successive (programmi
  ARB, attributi, `glDrawElements`, stencil, texture) si aggiungono a `ID3GlDevice` quando servono, con lo stesso
  criterio: il tipo di ogni argomento in `TD3RecordingGlDevice` e' quello del thunk generato
  (`DelphiDoom.OpenGl.Recorder.Thunks`), altrimenti le righe non coincidono (un `GLboolean` e' un intero, un
  `GLclampd` un double, il terzo argomento di `glTexGenf` un float: `GL_OBJECT_LINEAR` diventa `#46100400`).
- **Oracolo**: `Tools\Verifica\255\Build-Harness-GlState.ps1` taglia da `Reference\doom3\neo` (mai copiato nel
  repository) `textureType_t`, `cullType_t`, `tmu_t`/`glstate_t`/`GLS_*` e le sette funzioni di `tr_backend.cpp`,
  le compila con bcc32c (nessuna idlib) dentro `harness_glstate.cpp`, i cui `qgl*` scrivono la riga di
  `TGlCallEncoder`. Scenari in `Tests\Data\D3Backend\glstate\scenarios\*.scn` (13: reset con 1, 4 e 8 unita',
  stato prima del reset, percorso forzato, fattori di fusione, errori, facce e specchi, scelta dell'unita' con poche e
  molte unita' di immagine, ambienti, vista 2D, e `random.scn` di 1500 comandi con seme 255 rifatto da `-Random`);
  golden in `golden\*.golden.txt`. Il test `TTestD3BackendGlStateParity` esegue gli stessi scenari su `TD3GlState` con
  `TD3RecordingGlDevice` e confronta riga per riga: **13 scenari uguali** (Win32 e Win64).
- **TD3GlDevice provato senza contesto**: `TTestD3BackendGlDevice` mette funzioni finte nelle 23 variabili di
  `dglOpenGL`, ci installa sopra i thunk del registratore e verifica che `TD3GlDevice` scriva **le stesse righe** (con la
  riga `FRAME` e la sua somma) di `TD3RecordingGlDevice`, sia chiamando ogni metodo sia facendo girare `TD3GlState`;
  verifica anche che passi `GL_TRUE` come 1 (un `ByteBool` fatto dal letterale `True` varrebbe `$FF`).
- **Difetti conservati** (provati dai golden): dopo il reset `faceCulling` e' 0 (front sided) ma `glCullFace` e'
  `GL_FRONT_AND_BACK`, quindi `Cull(FrontSided)` non chiama nulla; con una sola unita' il `GL_SelectTexture(0)` del
  ciclo non chiama nulla; prima del reset `forceGlState` e' falso e lo stato e' confrontato con 0; `GL_TexEnv` scrive
  l'ambiente non valido prima dell'errore (la seconda chiamata uguale non da' errore); `GL_State` con fattori di fusione
  non validi ha gia' chiamato `glDepthFunc` e non aggiorna `glStateBits`; un test alfa con piu' bit non fa nulla
  (l'`assert(0)` dell'originale, assente nella build di rilascio: l'oracolo e' compilato con `NDEBUG`); la profondita'
  senza bit e' `GL_LEQUAL`, non `GL_LESS`; `GLS_DEPTHFUNC_EQUAL` vince su `ALWAYS`.
- **Differenze dall'originale**: `common->Error` e' `ED3BackendException`, `common->Warning` va all'`ILog` iniettato;
  `GL_TexEnv` su un'unita' >= `MAX_MULTITEXTURE_UNITS` (permessa da `GL_SelectTexture` fino a
  `maxTextureImageUnits`) da' `ED3BackendException` invece di scrivere oltre l'array `tmu[8]` del C++ (comportamento
  indefinito, non nei golden); `TD3GlConfig.MaxTextureUnits` fuori da 1..8 e' rifiutato dal costruttore (l'originale lo
  limita quando crea il contesto); i campi `current2DMap`/`current3DMap`/`currentCubeMap`/`textureType` di `tmu_t`
  restano alla fetta 4 (immagini).
- **Non provato**: nessun contesto GL vero (ne' finestra ne' driver), nessun dato di `mars_city1` (la fetta 1 non ne ha
  bisogno: la macchina a stati non dipende dalla scena; le sequenze di `GL_State` di una scena vera arrivano con le
  passate, dalla fetta 2). `RB_LogComment` e' vuota come nell'originale senza `r_logFile`.
