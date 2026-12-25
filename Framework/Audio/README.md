# Framework\Audio

Effetti sonori (canali, voci, dispositivo) e musica (backend e player) del motore.

Il testo di riferimento (paragrafi spostati dal CLAUDE.md di radice, issue #178) sta in [CLAUDE.md](CLAUDE.md).

## Contenuto

- Unit nella cartella: 13 (nome a punti `DelphiDoom.Audio.*`).
- Sottocartelle: `D3` (`Audio.D3.*`) e `Q3` (`Audio.Q3.*`) secondo il prefisso del nome; le altre unit sono nella radice con l'include `DelphiDoom.Audio.inc` (i progetti hanno la radice e le sottocartelle nel percorso di ricerca).
- Interfacce dichiarate: `IAudioVoice`, `IExternalMusicCache`, `IExternalMusicClip`, `IExternalMusicSource`, `IMusicBackend`, `IMusicPlayer`, `ISfxPlayer`, `ISfxSampleSource`.
- Punto di creazione delle classi: `DelphiDoom.Audio.Factory`.
- Preset di riverbero EFX (`DelphiDoom.Audio.Efx.*`: `TEfxEffectsFile`, `TEfxReverbProperties`) e intestazione WAVE come la legge la cache dei suoni di Doom 3 (`TWaveHeaderReader`): issue #112, senza chiamanti nel motore, parita' col vero C++ (`Tests\Data\Audio`). Vedi CLAUDE.md.
- Unit nella cartella: 26 (nome a punti `DelphiDoom.Audio.*`; 16 sono il suono di Quake III, `DelphiDoom.Audio.Q3.*`).
- Interfacce dichiarate: `IAudioVoice`, `IExternalMusicCache`, `IExternalMusicClip`, `IExternalMusicSource`, `IMusicBackend`, `IMusicPlayer`, `ISfxPlayer`, `ISfxSampleSource`; per Quake III `IQ3SoundClock`, `IQ3SoundDevice`, `IQ3SoundFileSource`.
- Punto di creazione delle classi: `DelphiDoom.Audio.Factory` (motore di Doom) e `DelphiDoom.Audio.Q3.Factory` (`TQ3SoundSystemFactory`, suono di Quake III).

- Numeri dei suoni e delle musiche del motore (issue #243, fetta 2i): `TSfxNumberResolver`, `TMusicNumberResolver`, `TSfxRandomGroup`, `TPk3SoundNames` e le regole sui nomi `TSoundNames`, sopra le tabelle `ISfxTable` e `IMusicTable` (le tabelle `S_sfx` e `S_music` restano dati del motore). Vedi CLAUDE.md.

## Suono di Quake III (issue #128, prima fetta)

Strategia di `snd_dma.c`, `snd_mix.c` e `snd_mem.c` a classi, senza chiamanti nel motore di Doom (li usa `Quake3Server`): canali e scelta del canale (`TQ3ChannelPool`), spazializzazione (`TQ3Listener`: volume e pan da posizione, distanza e attenuazione), suoni in loop con doppler (`TQ3LoopSounds`), flusso grezzo per musica e video RoQ (`TQ3RawStream`, `TQ3RoqAudioSink` verso `Framework\Formati\Cinematic`), mixaggio e trasferimento nel buffer del dispositivo (`TQ3Mixer`, `TQ3Scheduler`), ricampionamento (`TQ3Resampler`) e caricamento dei WAV con `Framework\Audio\Formati\Sound` (`TQ3SoundLoader`), musica di sottofondo da file (`TQ3BackgroundTrack`, `.wav` e `.ogg`, dietro `IQ3BackgroundMusic`; la da' al sistema chi lo compone). Tempo, dispositivo e file sono iniettati (`IQ3SoundClock`, `IQ3SoundDevice`, `IQ3SoundFileSource`). Parita' sul C vero compilato con gcc (`Tools\Verifica\128`, `Tests\Data\Audio\Q3`); cosa e' portato, cosa no, difetti conservati e differenze volute: [CLAUDE.md](CLAUDE.md), sezione "Suono di Quake III".

## Prova

- Progetto di test in `Tests\`: `DelphiDoom.Tests.Audio` (222 test). Si compila con `Tools\build.bat` (vedi "Build e prove" nel [CLAUDE.md di radice](../../CLAUDE.md)).

## Legami

- Indice delle librerie e regole generali: [CLAUDE.md di radice](../../CLAUDE.md).
