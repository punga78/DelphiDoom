# Games\Xcom\Audio - musica ed effetti di OpenXcom

Issue #176. Il mixer (i canali di SDL_mixer), il player della musica (la parte musicale di `Mod`) e le tracce di OpenXcom a classi, senza SDL. **I decoder non sono qui**: i file di suono si leggono con `Framework\Audio\Formati\Sound` (WAV, OGG Vorbis, FLAC e gli altri), gli MP3 con `Framework\Audio\Formati\Mp3`, i moduli con il tracker di `Framework\Audio\Formati\Mikmod`, i MIDI con il lettore di `Framework\Audio\Midi\Midi`/`Framework\Audio\Midi\M2m`, l'Adlib con `Framework\Audio\Midi\Opl`; qui ci sono solo gli adattatori verso il mixer. Il dispositivo vero e' `TXcomWinPcmOutput` (waveOut) in `Games\OpenXcom\`; in test si usa `TXcomManualPcmOutput`, che si fa chiedere i campioni da chi lo prova.

| Unit | Ruolo |
|---|---|
| `DelphiDoom.XcomAudio.Intf` | `IXcomMusicTrack`, `IXcomMusicSink`, `IXcomMusicSettings`, `IXcomAdlibSongs`, `IXcomMixerMeter`, `IXcomSampleDecoder`, `IXcomChannelMixer`, `IXcomMusicFormatLoader`, `IXcomMusicPreparation` |
| `DelphiDoom.XcomAudio.Types` | formati di musica, costanti, eccezione |
| `DelphiDoom.XcomAudio.SndfileDecoder` | `IXcomSampleDecoder` su `ISndfile` (`Framework\Audio\Formati\Sound`): WAV, OGG, FLAC, AIFF... a 16 bit stereo |
| `DelphiDoom.XcomAudio.Mp3Decoder` | `IXcomSampleDecoder` su `IMp3` (`Framework\Audio\Formati\Mp3`) |
| `DelphiDoom.XcomAudio.Resampler` | cambio di rate (campione piu' vicino per i rapporti di potenza di due, come SDL 1.2; lineare per gli altri) |
| `DelphiDoom.XcomAudio.Mixer` | 16 canali, canali scelti, loop, posizione, volumi, musica agganciata, statistiche |
| `DelphiDoom.XcomAudio.AdlibTrack` | brano Adlib |
| `DelphiDoom.XcomAudio.DigitalTrack` | brano digitale (FLAC, OGG, MP3, WAV): decodificato a `Prepare`, liberato a `Stop` |
| `DelphiDoom.XcomAudio.TrackerTrack` | brano MOD/S3M/XM/IT sul sequencer di `Framework\Audio\Formati\Mikmod`, senza dispositivo |
| `DelphiDoom.XcomAudio.GmConverter` | una voce di `GM.CAT` come file MIDI (`GMCatFile::loadMIDI`) |
| `DelphiDoom.AudioMix.MidiSynth` (in `Framework\AudioMix`, prima `XcomAudio.MidiSynth`) | sintetizzatore software semplice (32 voci, 4 forme d'onda, rumore per la batteria), `IPcmMidiSynth` |
| `DelphiDoom.XcomAudio.MidiTrack` | brano MIDI: `TMidiSequenceLoader` di `Framework\Audio\Midi\Midi` e il sintetizzatore |
| `DelphiDoom.XcomAudio.AdlibMusicLoader` / `.DigitalMusicLoader` / `.TrackerMusicLoader` / `.MidiMusicLoader` | un formato di musica ciascuno (`IXcomMusicFormatLoader`) |
| `DelphiDoom.XcomAudio.MusicPlayer` | regole `musics:`, ordine dei formati, `playMusic` |
| `DelphiDoom.XcomAudio.CatSongs` | `ADLIB.CAT` e `AINTRO.CAT` |
| `DelphiDoom.XcomAudio.OptionsSettings` | `Mute`, `musicAlwaysLoop`, `preferredMusic` dalle opzioni |
| `DelphiDoom.XcomAudio.ManualOutput` | uscita per i test |
| `DelphiDoom.XcomAudio.Factory` | unico punto che conosce le classi: `CreateAudio`, `CreateSoundDecoder`, `CreateMp3Decoder`, `CreateLoaders` |

Dettagli, trappole e cosa non e' portato: `CLAUDE.md`. Licenza: derivato da OpenXcom (GPL v3 o successiva), la decide l'utente.
