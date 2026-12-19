# IdTech4\D3Backend — backend ARB2 di Doom 3

Il backend che disegna con OpenGL cio' che il frontend di `IdTech4\D3Render` decide (`TD3SceneResult`,
`TD3DrawViewPlan`). Progetto e fette in `docs\DOOM3_BACKEND_ARB2.md` (issue #255, fase 8). **Fetta 1** (2026-12-19):
il dispositivo GL e la macchina a stati di `tr_backend.cpp`, nient'altro (niente cache dei vertici, immagini, programmi,
passate).

## Unit

| Unit | Contenuto |
|---|---|
| `DelphiDoom.D3Backend.Types` | `GLS_POLYMODE_LINE`, `GLS_ATEST_*`, `GLS_DEFAULT` (gli altri `GLS_*` sono in `DelphiDoom.Decl.Material.Types`), `MAX_MULTITEXTURE_UNITS`, `ED3BackendException`, `TD3GlConfig` (i campi di `glconfig_t` che lo stato legge) |
| `DelphiDoom.D3Backend.GlDevice.Intf` | `ID3GlDevice`: le 23 funzioni GL della fetta 1, un metodo per funzione, tipi Delphi |
| `DelphiDoom.D3Backend.GlDevice` | `TD3GlDevice`: `ID3GlDevice` sul contesto corrente, l'unica unit del backend che usa `dglOpenGL` per chiamare |
| `DelphiDoom.D3Backend.RecordingGlDevice` | `TD3RecordingGlDevice`: `ID3GlDevice` senza contesto, ogni chiamata diventa la riga di `TGlCallEncoder` su un `IGlCallRecorder` |
| `DelphiDoom.D3Backend.Settings.Intf` / `.Settings` | `ID3BackendSettings` (`r_useStateCaching`, `r_useScissor`) e `TD3BackendSettings` con i valori di default dell'originale |
| `DelphiDoom.D3Backend.GlState.Intf` / `.GlState` | `ID3GlState` / `TD3GlState`: `RB_SetDefaultGLState`, `GL_SelectTexture`, `GL_Cull`, `GL_TexEnv`, `GL_ClearStateDelta`, `GL_State`, `RB_SetGL2D` e il vettore `glstate_t` |

## Uso

```pascal
LDevice := TD3GlDevice.Create;                                  // o TD3RecordingGlDevice.Create(Recorder)
LState := TD3GlState.Create(LDevice, TD3BackendSettings.Create, Log, TD3GlConfig.Make(1024, 768, 4, 16));
LState.SetDefaultState;                                         // RB_SetDefaultGLState
LState.SetMirrorView(View.IsMirror);
LState.State(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE or GLS_DEPTHMASK or GLS_DEPTHFUNC_EQUAL);
LState.Cull(Material.GetCullType);
```

Test: `Tests\DelphiDoom.Tests.D3Backend` (44, Win32 e Win64). Oracolo C++: `Tools\Verifica\255\Build-Harness-GlState.ps1`.
