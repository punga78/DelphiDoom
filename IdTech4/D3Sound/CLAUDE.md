# IdTech4\D3Sound — note per Claude

Issue #255, fase 7 del censimento (`docs\DOOM3_CENSIMENTO.md`): il mondo del suono di Doom 3 senza OpenAL. Uso e
unit: [README.md](README.md). Modulo `IdTech4` in `docs\Strati.psd1`; usa `Framework\Audio` (L2), `IdTech4\Decl`,
`Framework\Matematica\IdLib` e `Framework\Matematica\MathCore`, **mai** `IdTech4\D3Game` (e' il gioco che usa `D3Sound.Intf`).

## Classi

| C++ | Pascal |
|---|---|
| `idSoundWorld`/`idSoundEmitter` (la parte che chiama il gioco) | `ID3SoundWorld`, `ID3SoundEmitter` (`Intf`) |
| `idSoundWorldLocal` (`Init`, `Shutdown`, `AllocSoundEmitter`, `ClearAllSoundEmitters`, `PlaceListener`, `ForegroundUpdate`, `OffsetSoundTime`, `MixLoop`, il ramo software di `AddChannelContribution`, `StopAllSounds`, `Pause`/`UnPause`, `FadeSoundClasses`) | `TD3SoundWorld` (`World`) |
| `idSoundEmitterLocal` (`Clear`, `OverrideParms`, `CheckForCompletion`, `Spatialize`, `UpdateEmitter`, `Free`, `StartSound`, `ModifySound`, `StopSound`, `FadeSound`, `CurrentlyPlaying`, `Index`) | `TD3SoundEmitterLocal` (`Emitter`; `Free` e' `FreeEmitter`) |
| `idSoundChannel` (`Clear`, `Start`, `Stop`, `GatherChannelSamples`) | `TD3SoundChannel` (`Channel`, record) |
| `idSoundFade` | `TD3SoundFade` (`Fade`) |
| `idSampleDecoderLocal::Decode`/`DecodePCM`, `FetchFromCache`, `UpSamplePCMTo44kHz` | `TD3SampleDecoder` (`Decoder`) |
| `idSoundShader` visto dagli emettitori | `TD3SoundShader` (`Shader`), `ID3SoundShaderSource`, `TD3DeclSoundShaderSource` |
| `idSoundSystemLocal` (`AsyncUpdateWrite`, `GetCurrent44kHzTime`, `SetPlayingSoundWorld`, `SetMute`) | `TD3SoundSystem` (`System`), `ID3SoundClock`, `ID3SoundOutput`, `TD3NullSoundOutput` |

Riuso (nessuna copia): `TD3ChannelGainCalculator` (volume, `dB2Scale`, `CalcEars`), `TD3PortalSpatializer`
(`Spatialize`, `ResolveOrigin`), `TD3SpeakerMixer` (`MixSound*`, `MixedSoundToSamples`), `TSoundSampleCache` e
`TSoundSample` di `Framework\Audio`; `TSoundShaderParms` e `SSF_*` di `IdTech4\Decl`. Aggiunta a `IdTech4\Decl`: la
sola interfaccia `IDeclSoundSampleLists` (`Decl.Sound.SampleLists.Intf`: `GetNumLeadins`, `GetNumEntries`,
implementata da `TDeclSound`) perche' `IDeclSound.GetSound` da' una lista sola e lo shader sceglie
`leadins[choice]` o `entries[choice]`.

## Regole che costano

- **Proprieta'**: il sistema e' contato (tenerlo per interfaccia) e possiede il guadagno; tiene il mondo che suona e,
  quando muore, lo stacca (`DetachSystem`: il mondo legge il tempo 0 e non mescola). Il mondo e' contato e tiene un
  riferimento a ogni emettitore (lo slot 0 e' il segnaposto che non si da' mai); il gioco tiene un emettitore per
  interfaccia finche' non chiama `FreeEmitter`; quando il mondo muore stacca gli emettitori (`Detach`: da li' in poi
  non fanno nulla). Mondo -> orologio e emettitore -> mondo sono `[unsafe]`.
- **La cache dei campioni** non e' della libreria: deve vivere piu' del sistema, del mondo e degli shader (gli
  emettitori puntano ai `TSoundSample`).
- **I campioni si leggono alla prima scelta** (lo shader li chiede alla cache quando un emettitore li sceglie): il
  C++ li carica tutti alla lettura della dichiarazione. In `Doom3` il gestore delle dichiarazioni usa ancora il
  catalogo dei soli nomi (nessun file letto alla lettura dei `.sndshd`).
- **Tempo**: `GetCurrent44kHzTime` e' l'inizio dell'ultimo blocco mescolato; un suono parte al blocco dopo
  (`+ 4096`). `AsyncUpdateWrite(ms)` mescola il blocco di quel tempo e conta come saltati quelli in mezzo.
- **`PlaceListener` va chiamato a ogni fotogramma**: e' il solo punto dove i suoni che non ripetono finiscono
  (`ForegroundUpdate` -> `CheckForCompletion`). Un salto del tempo del gioco di piu' di 500 ms sposta indietro
  l'inizio dei suoni (`OffsetSoundTime`), come per una cinematica saltata.

## Difetti ed effetti del C++ conservati

- `NO_DUPS` confronta l'ultimo campione di ogni canale, acceso o spento (`Stop` non lo toglie, `StopSound` si').
- Lo stesso shader non parte due volte con lo stesso inizio (anche su canali diversi): fuori dallo stesso blocco si'.
- Il canale chiesto toglie solo il **primo** suono che lo usa; il nuovo prende il primo canale libero (spesso lo
  stesso).
- Lo spostamento dell'inizio dei loop secondo la diversita' e' sotto `!LengthIn44kHzSamples()`: non avviene mai.
- `DecodePCM` divide l'inizio e il conteggio per 2 o 4 (11025 e 22050 Hz): una frazione di campione sorgente e'
  silenzio.
- La durata in millisecondi e' `( int )( campioni * ( 1000 / 44100.0f ) )`, dimezzata per uno stereo.

## Scostamenti dichiarati

- Niente OpenAL, EFX, `idSlowChannel` (slow motion), scosse (`shakes`, `CurrentShakeAmplitudeForPosition`),
  `FindAmplitude`/`CurrentAmplitude`, tuta ambientale, demo, AVI, `s_showStartSound`, `s_drawSounds`, metro del
  livello, campioni `onDemand` (sono letti alla prima scelta comunque), salvataggi.
- Un OGG si legge decodificato dalla cache (`RealTimeDecoding` spento): il C++ con `s_realTimeDecoding` 1 decodifica
  durante il mixaggio in `float` senza passare dai 16 bit; qui i campioni sono quelli di `ReadShort`.
- `Pause` e `UnPause` di troppo non avvisano (il C++ stampa un avviso); `FadeSoundClasses` con una classe fuori da
  0..3 solleva `ED3SoundException` (il C++ `common->Error`); una classe fuori intervallo nei parametri di un canale non
  sfuma (il C++ legge fuori dall'array).
- `idSoundEmitterLocal::Clear` non tocca l'origine (come il C++) e ripristina distanza 10 m e area -1.
- Senza mondo dei portali (`ID3PortalWorld` nil) l'ascoltatore e' nell'area 0 e ogni suono si sente in linea retta.

## Prove

- Test (progetto `Tests\DelphiDoom.Tests.D3Host`): `D3Sound.Decoder` 6, `D3Sound.Emitter` 18, `D3Sound.World` 12,
  `D3Sound.NullOutput` 4, `D3Sound.RealData` 3 (si saltano senza `Reference\_dati\doom3`), `D3Game.SoundWorld` 7.
  Attesi ricavati a mano dal C++; **nessuna parita' col C++** (`snd_world.cpp` e `snd_emitter.cpp` non si
  compilano senza OpenAL, renderer e sistema). Tolleranza del 2% dove la distanza e' tra minima e massima
  (`LengthFast`).
- Dati veri: `ship_liftoff.wav` e `chair.ogg` di `mars_city1` si caricano dai PK4; il primo blocco del WAV a 6 m e'
  un quarto di quello a 0,5 m (minima 1, massima 11, caduta quadratica), entro il 2%; oltre la massima e' silenzio.
- Il dispositivo vero e le casse **non sono provati**.
