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
| `idAudioHardware` in scrittura (il dispositivo) | `TD3PcmDeviceSoundOutput` (`PcmDeviceOutput`: coda di blocchi sopra `IGameHostPcmOutput`), `TD3DigestSoundOutput` (`DigestOutput`: FNV-1a 64 dei byte), `TD3WaveFileSoundOutput` (`WaveFileOutput`, `WaveFileHeader`: un WAV), `TD3SplitSoundOutput` (`SplitOutput`: lo stesso blocco a piu' dispositivi) |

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
- **I campioni**: lo shader li chiede alla cache quando un emettitore li sceglie. In `Doom3` (dal 2026-12-23) il
  gestore delle dichiarazioni registra `sound` sul catalogo della cache (`TSoundCacheCatalog`), quindi un `.sndshd`
  letto carica subito tutti i suoi campioni come `idSoundShader::Parse` + `idSoundCache::FindSound`; senza catalogo
  (le librerie e i test) restano i soli nomi. Quali shader si leggono lo decide il gioco: `CacheDictionaryMedia` di
  `D3Game` e' ancora vuoto (`TD3ScriptBridge`), quindi su `mars_city1` si leggono solo gli shader che il gioco chiede
  (202 campioni), non tutti i `snd*` delle entita' come nel C++.
- **Il dispositivo vero** (`TD3PcmDeviceSoundOutput`): `Write` spinge un blocco in una coda (4 blocchi), il thread di
  `IGameHostPcmOutput` la tira con `Render` (silenzio se e' vuota; un "buco" e' un blocco arrivato dopo che la coda si era vuotata, quindi
  il silenzio dopo l'ultimo blocco non conta); con la coda
  piena `Write` aspetta (al piu' 2 s, poi il blocco si scarta): chi mescola piu' in fretta del tempo vero va al passo
  della scheda. **Chi mescola piu' piano** (fotogrammi di piu' di 16 ms) chiede `NeedsBlock` (la coda ha meno della sua
  scorta, un blocco meno della coda: con 4 blocchi, 3 blocchi, circa 280 ms) e mescola `TD3SoundSystem.WriteNextBlock`
  (il blocco dopo l'ultimo, qualunque sia il tempo): cosi' fa `TD3EngineSound.AsyncUpdate` di `Doom3` dopo il blocco
  del tic (2026-12-28: prima la scheda restava vuota a ogni blocco, `300 underruns` su 311 blocchi nella prova a mano
  N1, suono a scatti; il test `Doom3.Application.SuUnaMacchinaLentaLaSchedaNonDovrebbeRestareSenzaSuono` dava 34 buchi
  su 35 blocchi col codice di prima, ora al piu' 1). Il blocco scritto dalla scorta non aspetta mai; i tic che
  arrivano dopo un tempo gia' mescolato non fanno nulla (nessun blocco saltato). Senza scheda nulla cambia: i blocchi e
  l'impronta seguono i tic. Con la scheda i blocchi seguono la scheda (l'impronta `sound mix` dipende dalla macchina).
  `Close` lascia suonare la coda e chiude; l'uscita tiene la sorgente come riferimento debole, quindi
  l'oggetto vive fino a `Close`. Lo crea solo `Doom3 -sound` (la fabbrica sta in `TD3EngineEnvironment.SoundDevice`,
  data da `Doom3.dpr`): i test usano un'uscita finta senza thread.
- **Tempo**: `GetCurrent44kHzTime` e' l'inizio dell'ultimo blocco mescolato; un suono parte al blocco dopo
  (`+ 4096`; con la scheda e la scorta, circa 3 blocchi dopo cio' che suona). `AsyncUpdateWrite(ms)` mescola il blocco di quel tempo e conta come saltati quelli in mezzo.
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
  `D3Sound.NullOutput` 5, `D3Sound.RealData` 3 (si saltano senza `Reference\_dati\doom3`), `D3Game.SoundWorld` 7,
  `D3Sound.SplitOutput` 3, `D3Sound.DigestOutput` 3, `D3Sound.WaveFileOutput` 4, `D3Sound.PcmDeviceOutput` 8 (uscita
  finta, nessun thread ne' attesa), `D3Sound.MixGolden` 3. Gli attesi degli altri sono ricavati a mano dal C++, con
  tolleranza del 2% dove la distanza e' tra minima e massima (`LengthFast`).
- **Parita' col C++ vero del mixaggio di un canale (2026-12-23)**: `Tools\Verifica\255\Build-Harness-Sound.ps1`
  compila con `bcc32c` (sopra la build di `Tools\Verifica\108`, idlib e `Simd_Generic.cpp` veri) i **veri**
  `idSoundWorldLocal::AddChannelContribution` (senza il ramo OpenAL, mai preso dal mixaggio software) e `CalcEars`,
  `idSoundSystemLocal::dB2Scale` con il ciclo di `Init` che riempie `volumesDB`, `idSoundFade::FadeDbAt44kHz` e i
  `MixSound*`/`MixedSoundToSamples` di `Simd_Generic`; le classi di `snd_local.h` sono finte e `GatherChannelSamples`
  da' i campioni di una formula (la stessa nel test). Scenari in `Tests\Data\D3Sound\mix\scenarios` (`db` 319 valori
  di dB, `edges` 55 casi di bordo a 2 e 6 altoparlanti, `mix` 60 gruppi casuali di canali, dissolvenze e cvar; fatti
  da `Make-Scenarios-Sound.ps1`), golden in `...\golden` (2872 righe). `TTestD3SoundMixGolden` rifa ogni scenario con
  `TD3ChannelGainCalculator`, `TD3SoundFade` e `TD3SpeakerMixer` come li chiama il mondo: comandi, flag e interi
  uguali, float con tolleranza (volumi 16 ulp, buffer 1e-5 relativo + 0,01, campioni di uscita 1). Misurato a Win32
  e a Win64 (stessi numeri) dopo la correzione: `db` 9 float diversi (al piu' 1 ulp), `edges` 13 (al piu' 3 ulp), `mix` 165 (al piu' 16 ulp
  sul buffer), **0 campioni di uscita diversi**. La tolleranza c'e' perche' l'x87 del C++ (e quello di Windows a 53 bit
  del Doom 3 originale) tiene piu' bit di un `Single` tra due operazioni, il Pascal arrotonda ogni passo (a Win64 con
  SSE). **Difetto trovato e corretto** (`Framework\Audio\CLAUDE.md`): il passo della tabella di `dB2Scale`
  (`-0,1` dB dava il passo di `-0,1` invece di quello di `-0,2` del C++) e le costanti `0.1f` e `1.0f / 6.0f` scritte
  come `Extended`.
- Dati veri: `ship_liftoff.wav` e `chair.ogg` di `mars_city1` si caricano dai PK4; il primo blocco del WAV a 6 m e'
  un quarto di quello a 0,5 m (minima 1, massima 11, caduta quadratica), entro il 2%; oltre la massima e' silenzio.
- `Doom3 -headless` su `mars_city1` (600 fotogrammi): `sound samples: 202 asked for (201 loaded, 1 defaulted, 0
  stereo), 32148268 samples, 62789 kB, 1418771 ms as listSounds, 1415360 ms of sound` e `sound mix: 104 blocks, 851968
  values, digest 8fbcb88423a9539a`, **uguali a Win32 e a Win64**; con `-soundrecord` i due WAV sono uguali byte per
  byte. Il campione mancante e' `guisounds.wav` (lo stesso avviso di prima: `warnings: 1` non cambia).
- Il dispositivo vero e le casse **non sono provati** (ne' aperti in nessuna prova automatica): la voce per ascoltare e'
  N1-N2 di `docs\PROVE_A_MANO.md`.
