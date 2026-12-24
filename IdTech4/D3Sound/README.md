# IdTech4\D3Sound

Il mondo del suono di Doom 3 (issue #255, fase 7 di `docs\DOOM3_CENSIMENTO.md`): emettitori, canali, ascoltatore,
spazializzazione e mixaggio software di `sound\snd_world.cpp`, `snd_emitter.cpp`, `snd_decoder.cpp` e della parte di
`snd_system.cpp` che scrive i blocchi, sopra `Framework\Audio` (cache dei campioni, guadagno 3D, portali, mixer degli
altoparlanti) e le dichiarazioni `sound` di `IdTech4\Decl`.

| Unit | Ruolo |
|---|---|
| `Intf` | `ID3SoundWorld`, `ID3SoundEmitter`: il contratto che il gioco vede |
| `Types` | costanti (`D3_SOUND_MAX_CHANNELS`, `D3_SCHANNEL_ANY`, `D3_REMOVE_STATUS_*`), `TD3SoundWorldStatistics`, `ED3SoundException` |
| `Shader`, `ShaderSource.Intf`, `DeclShaderSource` | lo shader con i suoi campioni (letti dalla cache alla prima scelta) e la fonte sulle dichiarazioni |
| `Fade`, `Decoder`, `Channel` | `idSoundFade`, `DecodePCM` + `UpSamplePCMTo44kHz`, `idSoundChannel` |
| `EmitterHost.Intf`, `Emitter` | `idSoundEmitterLocal` |
| `Clock.Intf`, `World` | `idSoundWorldLocal` |
| `Output.Intf`, `NullOutput`, `System` | il dispositivo, quello nullo, `idSoundSystemLocal::AsyncUpdateWrite` |
| `PcmDeviceOutput`, `DigestOutput`, `WaveFileOutput`, `WaveFileHeader`, `SplitOutput` | la scheda audio (sopra `IGameHostPcmOutput`), l'impronta del mixaggio, un file WAV, lo stesso blocco a piu' dispositivi |
| `Factory` | il solo punto che conosce le classi concrete |

Uso: `TD3SoundFactory.CreateSystem(dispositivo, dichiarazioni, cache, cvar)`, `AllocSoundWorld(nil)`,
`SetPlayingSoundWorld`, poi a ogni fotogramma `PlaceListener` e `AsyncUpdateWrite(ms)`. Il programma `Doom3 -headless`
lo fa con `TD3EngineSound` (`IdTech4\Doom3`): sempre il contatore e l'impronta, con `-soundrecord` un WAV, con `-sound`
la scheda audio.

Licenza: le unit derivate dal sorgente di Doom 3 sono GPL v3 o successiva con gli Additional Terms
(`Reference\doom3\COPYING.txt`); `ShaderSource.Intf`, `DeclShaderSource`, `Clock.Intf`, `Output.Intf`, `NullOutput`,
`Factory`, `PcmDeviceOutput`, `DigestOutput`, `WaveFileOutput`, `WaveFileHeader`, `SplitOutput` e i test sono GPL v2 o
successiva. Dettagli e limiti: `CLAUDE.md`.
